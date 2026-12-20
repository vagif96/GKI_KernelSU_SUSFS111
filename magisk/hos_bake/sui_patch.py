#!/usr/bin/env python3
"""Status bar icons a little higher, baked into SystemUI itself (no overlay, no module).

MiuiSystemUI.apk (eb9616fe = 3.3, c2be3657 = 3.4; OS4.0.7.0.XEOEUXM) keeps resources.arsc STORED,
so dimen/status_bar_padding_bottom (0x7f071935, one default-config compact entry, 0dp) is
4 bytes at a fixed place in the file.  The patch is 3 in-place writes of 4 bytes each, the
file size and everything else stay as they are:
  1. the value  0dp -> N dp (complex: N << 8 | unit dip; same encoding as the frro overlay),
  2. the CRC-32 of resources.arsc in its local header,
  3. the same CRC-32 in the central directory.
dex entries are untouched (oat/vdex stay valid); the APK Signing Block is untouched (Android
reads certificates from system partitions without verifying the digests, like the plugin).
Because nothing moves, the patch can be written with dd while SystemUI is running and needs
no free space on system_ext.  Undo = the same 3 writes with the old bytes.

usage: sui_patch.py <MiuiSystemUI.apk (eb9616fe or c2be3657)> <out-dir> [dp=20] [--apk out.apk]
  out-dir gets sui.map ("name offset" per line) and name.old / name.new (4 bytes each),
  and prints the md5 of the patched file.  --apk also writes the whole patched APK (repack)."""
import hashlib, os, struct, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'hos_settings_lib'))
import apk_patch as A  # noqa: E402

STOCK = {'eb9616fe1ad440ddd84e603439ba6551': '3.3',
         'c2be3657a4fd2ab61c9eee65f8626aa0': '3.4 (17.03.260226)'}
RID = 0x7f071935


def pool(d, o):
    _, hs, _, cnt, _, flags, so, _ = struct.unpack_from('<HHIIIIII', d, o)
    out = []
    for x in struct.unpack_from('<%dI' % cnt, d, o + hs):
        p = o + so + x
        if flags & 0x100:
            p += 2 if d[p] & 0x80 else 1
            n = d[p]; p += 1
            if n & 0x80:
                n = ((n & 0x7f) << 8) | d[p]; p += 1
            out.append(d[p:p + n].decode('utf-8', 'replace'))
        else:
            n = struct.unpack_from('<H', d, p)[0]; p += 2
            if n & 0x8000:
                n = ((n & 0x7fff) << 16) | struct.unpack_from('<H', d, p)[0]; p += 2
            out.append(d[p:p + 2 * n].decode('utf-16-le', 'replace'))
    return out


def find_value(d, type_name, key_name):
    """[(resid, config_is_default, offset of the 4-byte value in arsc)] for every config."""
    _, hs, _, npk = struct.unpack_from('<HHII', d, 0)
    o = hs + struct.unpack_from('<I', d, hs + 4)[0]
    hits = []
    for _ in range(npk):
        _, phs, psz, pid = struct.unpack_from('<HHII', d, o)
        tso, _, kso = struct.unpack_from('<III', d, o + 268)
        types, keys = pool(d, o + tso), pool(d, o + kso)
        p = o + phs
        while p < o + psz:
            ct, chs, csz = struct.unpack_from('<HHI', d, p)
            if ct == 0x0201 and types[d[p + 8] - 1] == type_name:
                tid, flags = d[p + 8], d[p + 9]
                ec, es = struct.unpack_from('<II', d, p + 12)
                cs = struct.unpack_from('<I', d, p + 20)[0]
                default = not any(d[p + 24:p + 20 + cs])
                if flags & 1:
                    ents = [(i, o4 * 4) for i, o4 in (struct.unpack_from('<HH', d, p + chs + 4 * j) for j in range(ec))]
                elif flags & 2:
                    ents = [(i, v * 4) for i, v in enumerate(struct.unpack_from('<%dH' % ec, d, p + chs)) if v != 0xffff]
                else:
                    ents = [(i, v) for i, v in enumerate(struct.unpack_from('<%dI' % ec, d, p + chs)) if v != 0xffffffff]
                for i, off in ents:
                    e = p + es + off
                    a, ef, b = struct.unpack_from('<HHI', d, e)
                    if ef & 0x8:          # compact entry: key16, flags16 (type in high byte), data32
                        key, voff, vtype = a, e + 4, ef >> 8
                    else:
                        key, voff, vtype = b, e + a + 4, d[e + a + 3]
                    if keys[key] == key_name:
                        hits.append(((pid << 24) | (tid << 16) | i, default, voff, vtype))
            p += csz
        o += psz
    return hits


def build(src, dp):
    buf = bytearray(src)
    entries, cd_off, _ = A.read_central_dir(src)
    p = cd_off
    for ent in entries:
        nlen, xlen, clen = struct.unpack_from('<HHH', src, p + 28)
        if ent['name'] == b'resources.arsc':
            cd_rec = p
            break
        p += 46 + nlen + xlen + clen
    else:
        raise SystemExit('resources.arsc not found')
    assert ent['method'] == 0 and not ent['flag'] & 8, 'resources.arsc must be stored, no data descriptor'
    lho = ent['lho']
    nlen, xlen = struct.unpack_from('<HH', src, lho + 26)
    start = lho + 30 + nlen + xlen
    arsc = bytes(src[start:start + ent['usize']])
    assert zlib.crc32(arsc) & 0xffffffff == ent['crc'] == struct.unpack_from('<I', src, lho + 14)[0]
    hits = find_value(arsc, 'dimen', 'status_bar_padding_bottom')
    assert len(hits) == 1 and hits[0][0] == RID and hits[0][1] and hits[0][3] == 5, hits
    voff = hits[0][2]
    old_v = arsc[voff:voff + 4]
    assert old_v == struct.pack('<I', 1), 'expected 0dp, got %r' % old_v
    new_v = struct.pack('<I', (dp << 8) | 1)
    narsc = arsc[:voff] + new_v + arsc[voff + 4:]
    old_c = struct.pack('<I', ent['crc'])
    new_c = struct.pack('<I', zlib.crc32(narsc) & 0xffffffff)
    writes = [('val', start + voff, old_v, new_v), ('lcrc', lho + 14, old_c, new_c), ('ccrc', cd_rec + 16, old_c, new_c)]
    for _, off, old, new in writes:
        assert buf[off:off + 4] == old
        buf[off:off + 4] = new
    out = bytes(buf)
    # re-read: the zip is consistent and the value is the new one
    e2, _, _ = A.read_central_dir(out)
    r = [x for x in e2 if x['name'] == b'resources.arsc'][0]
    a2 = out[start:start + r['usize']]
    assert zlib.crc32(a2) & 0xffffffff == r['crc'] and a2[voff:voff + 4] == new_v
    assert A.signing_block(out) == A.signing_block(src) and len(out) == len(src)
    return out, writes


if __name__ == '__main__':
    args = sys.argv[1:]
    apk_out = None
    if '--apk' in args:
        i = args.index('--apk'); apk_out = args[i + 1]; del args[i:i + 2]
    sui, outdir = args[:2]
    dp = int(args[2]) if len(args) > 2 else 20
    src = open(sui, 'rb').read()
    m = hashlib.md5(src).hexdigest()
    assert m in STOCK, 'unknown MiuiSystemUI %s' % m
    print('stock', m, STOCK[m])
    out, writes = build(src, dp)
    os.makedirs(outdir, exist_ok=True)
    with open(os.path.join(outdir, 'sui.map'), 'w') as m:
        for name, off, old, new in writes:
            m.write('%s %d\n' % (name, off))
            open(os.path.join(outdir, name + '.old'), 'wb').write(old)
            open(os.path.join(outdir, name + '.new'), 'wb').write(new)
    if apk_out:
        open(apk_out, 'wb').write(out)
    print('patched md5', hashlib.md5(out).hexdigest(), 'dp', dp, [(n, o) for n, o, _, _ in writes])
