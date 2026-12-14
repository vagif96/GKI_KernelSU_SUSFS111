# Strip the debug / adb-root additions (force_debuggable, adb_debug.prop, allow_shell=1)
# from a KernelSU-patched init_boot (boot header v4, lz4 legacy ramdisk, AVB footer kept).
# usage: python3 initboot_strip_debug.py <patched.img> <out.img>
import sys, struct, hashlib
import os
if os.environ.get('PYLZ4'): sys.path.insert(0, os.environ['PYLZ4'])  # else: pip install lz4
import lz4.block
src, dst = sys.argv[1], sys.argv[2]
b = open(src,'rb').read()
rs = struct.unpack('<I', b[12:16])[0]
rd = b[4096:4096+rs]
assert rd[:4] == b'\x02\x21\x4c\x18'
n = struct.unpack('<I', rd[4:8])[0]; assert 8+n == rs
raw = lz4.block.decompress(rd[8:8+n], uncompressed_size=8<<20)
# parse newc cpio keeping header fields
p = 0; ents = []
while True:
    h = raw[p:p+110]; assert h[:6] == b'070701', h[:6]
    f = [int(h[6+8*i:14+8*i],16) for i in range(13)]
    nlen = f[11]; name = raw[p+110:p+110+nlen-1].decode()
    q = (p+110+nlen+3)&~3; data = raw[q:q+f[6]]; p = (q+f[6]+3)&~3
    ents.append([name, f, data])
    if name == 'TRAILER!!!': break
DROP = {'force_debuggable', 'adb_debug.prop'}
out = bytearray(); kept = []
for name, f, data in ents:
    if name in DROP: continue
    if name == 'ksu_config':
        assert data == b'allow_shell=1 bundled=1', data
        data = b'allow_shell=0 bundled=1'
    f = list(f); f[6] = len(data); f[11] = len(name)+1
    hdr = b'070701' + b''.join(b'%08X' % v for v in f)
    out += hdr + name.encode() + b'\0'
    while len(out) % 4: out += b'\0'
    out += data
    while len(out) % 4: out += b'\0'
    kept.append(name)
# trailing padding like original (cpio often padded to 512)
tailpad = len(raw) - p
out += b'\0' * tailpad
comp = lz4.block.compress(bytes(out), mode='high_compression', compression=12, store_size=False)
assert lz4.block.decompress(comp, uncompressed_size=len(out)) == bytes(out)
newrd = b'\x02\x21\x4c\x18' + struct.pack('<I', len(comp)) + comp
img = bytearray(len(b))
img[:4096] = b[:4096]
struct.pack_into('<I', img, 12, len(newrd))
img[4096:4096+len(newrd)] = newrd
end = 4096 + ((len(newrd)+4095)//4096)*4096
ft = b[-64:]; orig, voff, vsz = struct.unpack('>QQQ', ft[12:36])
img[end:end+vsz] = b[voff:voff+vsz]
nft = bytearray(ft); struct.pack_into('>QQQ', nft, 12, end, end, vsz)
img[-64:] = nft
open(dst,'wb').write(img)
print('entries', len(ents), '->', len(kept), 'raw', len(raw), '->', len(out), 'ramdisk', rs, '->', len(newrd), 'end', end)
print('md5', hashlib.md5(img).hexdigest())
