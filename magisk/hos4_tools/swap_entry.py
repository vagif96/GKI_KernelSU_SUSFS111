#!/usr/bin/env python3
"""Replace one entry of an APK in place (surgical): swap_entry.py <apk> <entry> <newfile> <out> <align>

The new entry keeps the original compression method. All following local headers are moved
by a delta padded (through the local-header extra field) to a multiple of <align> (use 16384),
so stored .so (16 KB) and resources.arsc (4 B) stay aligned. Central-directory offsets and the
entry's crc/sizes are patched; the original signing block is left as is.
"""
import sys, struct, zlib, zipfile
apk, entry, newf, out, align = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5])
d = bytearray(open(apk, 'rb').read()); z = zipfile.ZipFile(apk)
zi = z.getinfo(entry); off = zi.header_offset
offs = sorted(i.header_offset for i in z.infolist())
nxt = min(o for o in offs if o > off)
eocd = d.rfind(b'PK\x05\x06'); cd_off = struct.unpack('<I', d[eocd+16:eocd+20])[0]
assert d[off:off+4] == b'PK\x03\x04'
flags = struct.unpack('<H', d[off+6:off+8])[0]; meth = struct.unpack('<H', d[off+8:off+10])[0]
nl = struct.unpack('<H', d[off+26:off+28])[0]; el = struct.unpack('<H', d[off+28:off+30])[0]
name = bytes(d[off+30:off+30+nl]); extra0 = bytes(d[off+30+nl:off+30+nl+el])
raw = open(newf, 'rb').read(); crc = zlib.crc32(raw) & 0xffffffff
if meth == 8:
    co = zlib.compressobj(9, zlib.DEFLATED, -15); comp = co.compress(raw) + co.flush()
else:
    comp = raw
def build(pad):
    extra = extra0 + b'\x00' * pad
    h = bytearray(b'PK\x03\x04') + d[off+4:off+6] + struct.pack('<H', flags & ~8) + struct.pack('<H', meth) + d[off+10:off+14]
    h += struct.pack('<III', crc, len(comp), len(raw)) + struct.pack('<HH', nl, len(extra)) + name + extra
    return bytes(h) + comp
e = build(0); delta = len(e) - (nxt - off); pad = (-delta) % align
assert len(extra0) + pad < 65536
e = build(pad); delta = len(e) - (nxt - off); assert delta % align == 0
cd = bytearray(d[cd_off:eocd]); eo = bytearray(d[eocd:]); p = 0; moved = 0; hit = 0
while p < len(cd):
    assert cd[p:p+4] == b'PK\x01\x02'
    n = struct.unpack('<H', cd[p+28:p+30])[0]; x = struct.unpack('<H', cd[p+30:p+32])[0]; c = struct.unpack('<H', cd[p+32:p+34])[0]
    lo = struct.unpack('<I', cd[p+42:p+46])[0]
    if lo > off: cd[p+42:p+46] = struct.pack('<I', lo + delta); moved += 1
    if bytes(cd[p+46:p+46+n]) == name:
        cd[p+8:p+10] = struct.pack('<H', struct.unpack('<H', cd[p+8:p+10])[0] & ~8)
        cd[p+16:p+28] = struct.pack('<III', crc, len(comp), len(raw)); hit += 1
    p += 46 + n + x + c
assert hit == 1
eo[16:20] = struct.pack('<I', cd_off + delta)
open(out, 'wb').write(bytes(d[:off]) + e + bytes(d[nxt:cd_off]) + bytes(cd) + bytes(eo))
print(f"{entry}: raw={len(raw)} comp={len(comp)} pad={pad} delta={delta} (delta%{align}={delta % align}) moved={moved}")
