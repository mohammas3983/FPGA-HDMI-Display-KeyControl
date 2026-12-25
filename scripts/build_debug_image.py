"""Deterministic binary geometry test pattern, no external dependencies."""
from pathlib import Path
import struct
import zlib

W, H = 640, 480
folder = Path(__file__).resolve().parent
def pixel(x, y):
    # Solid rectangle, circle, triangle and a small orientation marker.
    rect = 60 <= x < 280 and 55 <= y < 200
    circle = (x - 470)**2 + (y - 128)**2 <= 78**2
    triangle = 255 <= y <= 415 and abs(x - 320)*160 <= (y - 255)*120
    marker = 55 <= x < 95 and 360 <= y < 400
    return int(rect or circle or triangle or marker)

pixels = bytes(pixel(x, y) for y in range(H) for x in range(W))
edge = bytes(int((x > 0 and pixels[y*W+x] != pixels[y*W+x-1]) or
                 (y > 0 and pixels[y*W+x] != pixels[(y-1)*W+x]))
             for y in range(H) for x in range(W))

def png(name, data):
    def chunk(tag, payload):
        return struct.pack('>I', len(payload)) + tag + payload + struct.pack('>I', zlib.crc32(tag+payload))
    rows = b''.join(b'\x00' + bytes(255*b for b in data[y*W:(y+1)*W]) for y in range(H))
    (folder/name).write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W,H,8,0,0,0,0)) + chunk(b'IDAT', zlib.compress(rows)) + chunk(b'IEND', b''))

assert len(pixels) == 307200 and set(pixels) == {0, 1}
bits = [str(b) for b in pixels]
(folder/'image_bw_640x480.coe').write_text('memory_initialization_radix=2;\nmemory_initialization_vector=\n' + ',\n'.join(bits) + ';\n', encoding='ascii', newline='\n')
(folder/'image_bw_640x480.mem').write_text('\n'.join(bits)+'\n', encoding='ascii', newline='\n')
png('image_bw_640x480.png', pixels)
png('debug_expected_edges.png', edge)
print(f'Pixels: {len(pixels)}, white: {sum(pixels)}, edge white: {sum(edge)}')
