"""Use the previously generated camera artwork, thresholded at 320x240
and enlarged 2x without interpolation for crisp binary edges."""
from pathlib import Path
import base64, hashlib, struct, zlib

packed = zlib.decompress(base64.b64decode(
    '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'
))
assert hashlib.sha256(packed).hexdigest() == 'cc772cad209496ecb0143c7830c9f8bdb49c0ad1c62364f9e990aa5724e15ed0'
W,H = 640,480
p = Path(__file__).resolve().parent
pixels = bytes((packed[(y//2)*40+(x//2)//8] >> (7-(x//2)%8)) & 1 for y in range(H) for x in range(W))
edge = bytes(int((x>0 and pixels[y*W+x]!=pixels[y*W+x-1]) or (y>0 and pixels[y*W+x]!=pixels[(y-1)*W+x])) for y in range(H) for x in range(W))
def png(name,data):
    def chunk(t,d):
        return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    rows = b''.join(b'\x00'+bytes(255*b for b in data[y*W:(y+1)*W]) for y in range(H))
    (p/name).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,0,0,0,0))+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b''))
bits = [str(b) for b in pixels]
(p/'image_bw_640x480.coe').write_text('memory_initialization_radix=2;\nmemory_initialization_vector=\n'+',\n'.join(bits)+';\n',encoding='ascii',newline='\n')
(p/'image_bw_640x480.mem').write_text('\n'.join(bits)+'\n',encoding='ascii',newline='\n')
png('image_bw_640x480.png',pixels)
png('camera_expected_edges.png',edge)
print(f'Camera: {len(pixels)} bits, {sum(pixels)} white, {sum(edge)} edge pixels')
