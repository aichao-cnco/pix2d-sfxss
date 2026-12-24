# tests/png_valid.py FILE WIDTH HEIGHT: the file is a PNG (signature, every chunk CRC, the size, the data inflate to the right length): read with Python's zlib, not with the engine.
import sys, zlib, struct
d = open(sys.argv[1], 'rb').read(); W = int(sys.argv[2]); H = int(sys.argv[3])
assert d[:8] == b'\x89PNG\r\n\x1a\n', 'signature'
i = 8; idat = b''; size = None
while i < len(d):
    n, = struct.unpack('>I', d[i:i+4]); tag = d[i+4:i+8]; body = d[i+8:i+8+n]; crc, = struct.unpack('>I', d[i+8+n:i+12+n])
    assert zlib.crc32(tag + body) & 0xffffffff == crc, 'CRC of ' + tag.decode()
    if tag == b'IHDR': size = struct.unpack('>II', body[:8])
    if tag == b'IDAT': idat += body
    i += 12 + n
assert size == (W, H), 'size %r' % (size,)
assert len(zlib.decompress(idat)) == H * (1 + 3 * W), 'data length'
print('png_valid: ok')
