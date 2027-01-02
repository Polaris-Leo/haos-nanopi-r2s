"""Read an uncompressed R2S Lite image on stdin. No device writes."""
import struct
import sys
import uuid
import zlib

f = sys.stdin.buffer
f.read(512)
hdr = bytearray(f.read(512))
assert hdr[:8] == b'EFI PART'
crc = struct.unpack_from('<I', hdr, 16)[0]
hdr[16:20] = bytes(4)
assert zlib.crc32(hdr[:92]) == crc
count, size, crc = struct.unpack_from('<III', hdr, 80)
assert 9 <= count <= 512 and size == 128
table = f.read(count * size)
assert zlib.crc32(table) == crc
pos = 1024 + len(table)
names = ['uboot', 'hassos-boot', 'hassos-kernel0', 'hassos-system0',
         'hassos-kernel1', 'hassos-system1', 'hassos-bootstate',
         'hassos-overlay', 'hassos-data']
state = b'ae57016e-82f6-459f-9357-247952be9b0c'
for i, name in enumerate(names):
    e = table[i*size:(i+1)*size]
    start, end = struct.unpack_from('<QQ', e, 32)
    assert e[56:].decode('utf-16-le').rstrip(chr(0)) == name
    assert pos <= start * 512 and start <= end
    while pos < start * 512:
        data = f.read(min(1024**2, start * 512 - pos))
        assert data
        pos += len(data)
    if name == 'hassos-boot':
        data = f.read(16 * 1024**2)
        assert b"R2S 06 kernel handoff" in data and b"heartbeat" in data
        assert state in data and b'rk3328-nanopi-r2s.dtb' in data
        pos += len(data)
    if name == 'hassos-bootstate':
        assert (start, end-start+1) == (1212416, 16384)
        assert str(uuid.UUID(bytes_le=e[16:32])).encode() == state
        data = f.read(32768)
        assert zlib.crc32(data[4:]) == int.from_bytes(data[:4], 'little')
        assert b'BOOT_ORDER=A B\0' in data
        pos += len(data)
while f.read(1024**2):
    pass
print('PASS Lite GPT, SD script, A/B slots and state CRC')
