# tests/png_check.py FILE: reads a PNG written by pix2d with Python's zlib and struct (independent of the engine): the signature, every chunk CRC, the size and the colours of the
# 3 x 2 picture of tests/pix2d_test.jex (red at (0,0), blue at (2,1), the background 0x102030 elsewhere).
import sys, zlib, struct
d = open(sys.argv[1], 'rb').read()
assert d[:8] == b'\x89PNG\r\n\x1a\n', 'signature'
i = 8; idat = b''; w = h = 0
while i < len(d):
    n, = struct.unpack('>I', d[i:i+4]); tag = d[i+4:i+8]; body = d[i+8:i+8+n]; crc, = struct.unpack('>I', d[i+8+n:i+12+n])
    assert zlib.crc32(tag + body) & 0xffffffff == crc, 'CRC of ' + tag.decode()
    if tag == b'IHDR': w, h = struct.unpack('>II', body[:8])
    if tag == b'IDAT': idat += body
    i += 12 + n
raw = zlib.decompress(idat)
assert (w, h) == (3, 2) and len(raw) == h * (1 + 3 * w), 'size'
px = []
for y in range(h):
    row = raw[y*(1+3*w):(y+1)*(1+3*w)]; assert row[0] == 0
    px.append([tuple(row[1+3*x:4+3*x]) for x in range(w)])
assert px[0][0] == (255, 0, 0) and px[1][2] == (0, 0, 255) and px[0][1] == (0x10, 0x20, 0x30), px
print('png_check: ok')
