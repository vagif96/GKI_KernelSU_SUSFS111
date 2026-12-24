#!/usr/bin/env python3
"""Status bar icons on the line of the island: DevicesOverlay.apk (product/overlay).

This overlay of the ROM has priority over SystemUI's own resources and sets
status_bar_padding_top 38px / status_bar_padding_bottom 20px, so a value inside MiuiSystemUI.apk is
never used.  Bottom 20px -> 20dp (43px at 344dpi): the content, centred between the paddings,
goes up by 11.5px - the same as the hos_sbl overlay of the old module gave.
In place, same size: one 4-byte value + the CRC-32 of resources.arsc in both zip headers.

usage: dov_patch.py <DevicesOverlay.apk (aba17c98)> <out.apk>"""
import hashlib, os, struct, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sui_patch as S  # noqa: E402  (find_value + the zip helpers)

STOCK = 'aba17c9825aef4f0756c15ce554d5da4'
PX20, DP20, PX38 = 20 << 8, 20 << 8 | 1, 38 << 8


def build(src):
    assert hashlib.md5(src).hexdigest() == STOCK, 'unknown DevicesOverlay.apk'
    entries, cd_off, _ = S.A.read_central_dir(src)
    p = cd_off
    for ent in entries:
        if ent['name'] == b'resources.arsc':
            break
        p += 46 + sum(struct.unpack_from('<HHH', src, p + 28))
    assert ent['method'] == 0 and not ent['flag'] & 8
    lho = ent['lho']
    start = lho + 30 + sum(struct.unpack_from('<HH', src, lho + 26))
    arsc = src[start:start + ent['usize']]
    assert zlib.crc32(arsc) == ent['crc'] == struct.unpack_from('<I', src, lho + 14)[0]
    top, = S.find_value(arsc, 'dimen', 'status_bar_padding_top')
    bot, = S.find_value(arsc, 'dimen', 'status_bar_padding_bottom')
    val = lambda h: struct.unpack_from('<I', arsc, h[2])[0]
    assert (bot[0], bot[1], bot[3], val(bot)) == (0x7f030002, True, 5, PX20), bot
    assert (top[0], top[1], top[3], val(top)) == (0x7f030003, True, 5, PX38), top
    narsc = arsc[:bot[2]] + struct.pack('<I', DP20) + arsc[bot[2] + 4:]
    crc = struct.pack('<I', zlib.crc32(narsc))
    old = struct.pack('<I', ent['crc'])
    w = [(start + bot[2], struct.pack('<I', PX20), struct.pack('<I', DP20)), (lho + 14, old, crc), (p + 16, old, crc)]
    out = bytearray(src)
    for off, a, b in w:
        assert out[off:off + 4] == a
        out[off:off + 4] = b
    return bytes(out), w


if __name__ == '__main__':
    out, w = build(open(sys.argv[1], 'rb').read())
    open(sys.argv[2], 'wb').write(out)
    print(hashlib.md5(out).hexdigest(), w)
