#!/usr/bin/env python3
"""Android boot / init_boot / vendor_boot (header v3/v4) inspector and kernel swapper.
Pure Python, no magiskboot needed.

  bootimg.py info IMG [IMG ...]
      md5, header, kernel release, cmdline, OS version / patch level, AVB footer,
      root markers in the kernel (SU forks, SUSFS, APatch) and in the ramdisk (LKM / Magisk),
      vendor_boot: vendor ramdisks, module count and the modules' vermagic.

  bootimg.py swap --base NEW_STOCK_boot.img --kernel-from ROOTED_boot.img --out boot_ksu.img
                  [--reproduce OLD_STOCK_boot.img]
      NEW stock boot with the kernel of the rooted boot (GKI mode: root + SUSFS live in the
      kernel). Everything else comes from the base: header fields, cmdline, OS patch level,
      boot signature, AVB vbmeta blob; the AVB footer is moved like magiskboot does
      (original_image_size / vbmeta_offset updated), file padded to the base size.
      --reproduce: first rebuild the rooted image from OLD stock + its kernel and require
      a byte-exact match (proves the method = what the root installer did on the phone).
"""
import argparse, hashlib, re, struct, sys, zlib

PAGE = 4096
LZ4_LEGACY = b'\x02\x21\x4c\x18'


def align(n, a=PAGE):
    return (n + a - 1) // a * a


def md5(b):
    return hashlib.md5(b).hexdigest()


# ---------- decompression ----------
def lz4_block(src, out):
    i, n = 0, len(src)
    while i < n:
        tok = src[i]; i += 1
        lit = tok >> 4
        if lit == 15:
            while True:
                b = src[i]; i += 1; lit += b
                if b != 255:
                    break
        out += src[i:i + lit]; i += lit
        if i >= n:
            break
        off = src[i] | (src[i + 1] << 8); i += 2
        ml = tok & 15
        if ml == 15:
            while True:
                b = src[i]; i += 1; ml += b
                if b != 255:
                    break
        ml += 4
        start = len(out) - off
        if off >= ml:
            out += out[start:start + ml]
        else:
            chunk = bytes(out[start:start + off])
            out += (chunk * (ml // off + 1))[:ml]


def lz4_legacy(data):
    out = bytearray()
    i = 4
    while i + 4 <= len(data):
        if data[i:i + 4] == LZ4_LEGACY:
            i += 4
            continue
        sz = struct.unpack_from('<I', data, i)[0]
        if sz == 0 or sz > (16 << 20) or i + 4 + sz > len(data):
            break
        lz4_block(data[i + 4:i + 4 + sz], out)
        i += 4 + sz
    return bytes(out)


def unpack_any(data):
    """-> (format, decompressed bytes)"""
    if data[:4] == LZ4_LEGACY:
        return 'lz4-legacy', lz4_legacy(data)
    if data[:2] == b'\x1f\x8b':
        return 'gzip', zlib.decompressobj(16 + zlib.MAX_WBITS).decompress(data)
    if data[:4] == b'\x04\x22\x4d\x18':
        return 'lz4-frame (not decoded)', b''
    if data[:6] == b'\xfd7zXZ\x00':
        import lzma
        return 'xz', lzma.decompress(data)
    if len(data) > 0x40 and data[0x38:0x3c] == b'ARM\x64':
        return 'raw arm64 Image', data
    if data[:6] == b'070701':
        return 'cpio (uncompressed)', data
    return 'unknown', data


def cpio_list(data):
    ents, i = [], 0
    while i + 110 <= len(data) and data[i:i + 6] in (b'070701', b'070702'):
        f = [int(data[i + 6 + 8 * k:i + 14 + 8 * k], 16) for k in range(13)]
        mode, fsize, nsize = f[1], f[6], f[11]
        name = data[i + 110:i + 110 + nsize - 1].decode('utf-8', 'replace')
        i = align(i + 110 + nsize, 4)
        if name == 'TRAILER!!!':
            break
        ents.append((name, mode, data[i:i + fsize]))
        i = align(i + fsize, 4)
    return ents


# ---------- parsing ----------
def os_ver(v):
    if not v:
        return '-'
    ver, lvl = v >> 11, v & 0x7ff
    return '%d.%d.%d, patch %04d-%02d' % (ver >> 14, (ver >> 7) & 0x7f, ver & 0x7f, (lvl >> 4) + 2000, lvl & 0xf)


def avb_footer(data):
    if len(data) >= 64 and data[-64:-60] == b'AVBf':
        mj, mn, osz, voff, vsz = struct.unpack_from('>IIQQQ', data, len(data) - 60)
        return {'major': mj, 'minor': mn, 'orig': osz, 'voff': voff, 'vsz': vsz}
    return None


def parse_boot(data):
    if data[:8] != b'ANDROID!':
        raise SystemExit('not an Android boot image (no ANDROID! magic)')
    hv = struct.unpack_from('<I', data, 40)[0]
    if hv not in (3, 4):
        raise SystemExit('header v%d: only v3/v4 (GKI) supported' % hv)
    ks, rs, osv, hs = struct.unpack_from('<IIII', data, 8)
    cmd = data[44:44 + 1536].split(b'\0')[0].decode('utf-8', 'replace')
    ss = struct.unpack_from('<I', data, 1580)[0] if hv == 4 else 0
    ko = PAGE
    ro = ko + align(ks)
    so = ro + align(rs)
    end = so + align(ss)
    return {'hv': hv, 'ks': ks, 'rs': rs, 'ss': ss, 'osv': osv, 'hs': hs, 'cmd': cmd,
            'kernel': data[ko:ko + ks], 'ramdisk': data[ro:ro + rs], 'sig': data[so:so + ss],
            'end': end, 'avb': avb_footer(data)}


MARKERS = [b'KernelSU', b'kernelsu', b'SukiSU', b'ReSukiSU', b'KernelSU-Next', b'MKSU', b'susfs',
           b'SUSFS', b'KernelPatch', b'APatch', b'magisk']


def kernel_report(k):
    fmt, raw = unpack_any(k)
    print('  kernel     : %d B, %s, md5 %s' % (len(k), fmt, md5(k)))
    m = re.search(rb'Linux version [0-9][\x20-\x7e]{10,400}', raw)
    print('  release    :', m.group(0).decode() if m else '(not found)')
    found = []
    for mk in MARKERS:
        c = raw.count(mk)
        if c:
            found.append('%s x%d' % (mk.decode(), c))
    print('  root marks :', ', '.join(found) if found else 'none (stock kernel)')
    samples = set()
    for mm in re.finditer(rb'[\x20-\x7e]{0,40}(?:KernelSU|SukiSU|susfs|KernelPatch)[\x20-\x7e]{0,40}', raw):
        samples.add(mm.group(0).decode())
        if len(samples) >= 12:
            break
    for s in sorted(samples):
        print('               "%s"' % s)


def ramdisk_report(r, label='ramdisk'):
    fmt, raw = unpack_any(r)
    ents = cpio_list(raw) if raw[:6] in (b'070701', b'070702') else []
    print('  %-11s: %d B, %s, %d cpio entries' % (label, len(r), fmt, len(ents)))
    names = [e[0] for e in ents]
    flags = [n for n in names if re.search(r'kernelsu|ksu|magisk|\.backup|overlay\.d|apatch|kpatch', n, re.I)]
    print('  ramdisk root:', ', '.join(flags) if flags else 'none (stock ramdisk)')
    kos = [e for e in ents if e[0].endswith('.ko')]
    if kos:
        vm = re.search(rb'vermagic=([\x20-\x7e]+)', kos[0][2])
        print('  modules    : %d .ko, vermagic %s' % (len(kos), vm.group(1).decode() if vm else '?'))
    return ents


def info(path):
    data = open(path, 'rb').read()
    print('== %s  (%d B, md5 %s)' % (path, len(data), md5(data)))
    if data[:8] == b'VNDRBOOT':
        hv, ps = struct.unpack_from('<II', data, 8)
        vrs = struct.unpack_from('<I', data, 24)[0]
        cmd = data[28:28 + 2048].split(b'\0')[0].decode('utf-8', 'replace')
        hs, dtbs = struct.unpack_from('<II', data, 2096)
        print('  vendor_boot v%d, page %d, vendor ramdisk %d B, dtb %d B' % (hv, ps, vrs, dtbs))
        print('  cmdline    :', cmd)
        ro = align(hs, ps)
        if hv >= 4:
            tsz, tn, tes = struct.unpack_from('<III', data, 2112)
            to = ro + align(vrs, ps) + align(dtbs, ps)
            for k in range(tn):
                sz, off, typ = struct.unpack_from('<III', data, to + k * tes)
                name = data[to + k * tes + 12:to + k * tes + 44].split(b'\0')[0].decode()
                ramdisk_report(data[ro + off:ro + off + sz], 'vramdisk %s' % (name or k))
        else:
            ramdisk_report(data[ro:ro + vrs], 'vramdisk')
        return
    b = parse_boot(data)
    print('  header v%d, kernel %d, ramdisk %d, signature %d, content end %d' % (b['hv'], b['ks'], b['rs'], b['ss'], b['end']))
    print('  os         :', os_ver(b['osv']))
    print('  cmdline    :', b['cmd'] or '(empty)')
    if b['avb']:
        a = b['avb']
        print('  AVB footer : v%d.%d, image %d, vbmeta @%d (%d B)' % (a['major'], a['minor'], a['orig'], a['voff'], a['vsz']))
    else:
        print('  AVB footer : none')
    if b['ks']:
        kernel_report(b['kernel'])
    if b['rs']:
        ramdisk_report(b['ramdisk'])
    if b['ss']:
        print('  boot sig   : md5 %s' % md5(b['sig']))


def build(base_data, kernel):
    b = parse_boot(base_data)
    hdr = bytearray(base_data[:PAGE])
    struct.pack_into('<I', hdr, 8, len(kernel))
    out = bytearray(hdr)
    for part in (kernel, b['ramdisk'], b['sig']):
        out += part + b'\0' * (align(len(part)) - len(part))
    a = b['avb']
    if a:
        total = len(out)
        out += b'\0' * (align(total) - total)
        voff = len(out)
        out += base_data[a['voff']:a['voff'] + a['vsz']]
        if len(out) + 64 > len(base_data):
            raise SystemExit('new image does not fit into the base partition size')
        out += b'\0' * (len(base_data) - len(out))
        foot = bytearray(base_data[-64:])
        struct.pack_into('>QQ', foot, 12, total, voff)
        out[-64:] = foot
    else:
        tail = base_data[b['end']:]
        if tail.strip(b'\0'):
            raise SystemExit('base has unknown data after the boot signature - not handled')
        out += b'\0' * max(0, len(base_data) - len(out))
    return bytes(out)


def compare(a, b):
    n = min(len(a), len(b))
    if a[:n] != b[:n]:
        i = next(k for k in range(n) if a[k] != b[k])
        return 'DIFFER at offset %d' % i
    rest = (a[n:] or b[n:])
    if rest.strip(b'\0'):
        return 'same for %d B, the longer one has %d B of non-zero tail' % (n, len(rest))
    return 'IDENTICAL' + (' (+%d B zero tail)' % len(rest) if rest else '')


def main():
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest='cmd', required=True)
    p = sp.add_parser('info'); p.add_argument('img', nargs='+')
    p = sp.add_parser('swap')
    p.add_argument('--base', required=True); p.add_argument('--kernel-from', required=True)
    p.add_argument('--out', required=True); p.add_argument('--reproduce')
    a = ap.parse_args()
    if a.cmd == 'info':
        for x in a.img:
            info(x)
        return
    rooted = open(a.kernel_from, 'rb').read()
    kernel = parse_boot(rooted)['kernel']
    if a.reproduce:
        r = build(open(a.reproduce, 'rb').read(), kernel)
        res = compare(r, rooted)
        print('reproduce rooted boot from', a.reproduce, '->', res)
        if not res.startswith('IDENTICAL'):
            raise SystemExit('method does not reproduce the phone image - stopped')
    out = build(open(a.base, 'rb').read(), kernel)
    nb = parse_boot(out)
    assert nb['kernel'] == kernel and nb['cmd'] == parse_boot(open(a.base, 'rb').read())['cmd']
    open(a.out, 'wb').write(out)
    print('wrote %s  %d B  md5 %s' % (a.out, len(out), md5(out)))


if __name__ == '__main__':
    main()
