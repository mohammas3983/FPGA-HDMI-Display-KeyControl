from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
from pathlib import Path
p=Path(__file__).parent
W,H=640,480
rng=np.random.default_rng(11)
# Artistic grayscale landscape, then dither to pure 1-bit data.
y,x=np.mgrid[:H,:W]
arr=np.ones((H,W),dtype=np.float32)*234
# distant sky gradients and stratified clouds
arr -= 10*(y/H)
arr -= 13*np.exp(-((y-105)/47)**2) * (.5+.5*np.sin(x*.025+np.sin(x*.004)))
arr += 14*np.exp(-((x-475)**2+(y-88)**2)/(2*74**2))
arr=np.clip(arr,0,255).astype('uint8')
im=Image.fromarray(arr,'L')
d=ImageDraw.Draw(im)
# sun
d.ellipse((442,55,558,171), fill=250,outline=28,width=4)
# layered peaks with deterministic jagged profile
peaks1=[(0,275),(61,215),(89,239),(156,164),(206,229),(270,184),(337,259),(402,169),(460,224),(531,171),(640,256)]
poly=peaks1+[(640,480),(0,480)]
d.polygon(poly,fill=159)
d.line(peaks1,fill=38,width=3,joint='curve')
# snow ridges
for i in [(156,164,119,210,148,196,157,224,168,200,183,217),(402,169,380,204,396,192,405,220,417,196,430,213),(531,171,512,204,529,194,540,218,552,199)]:
    d.polygon([(i[j],i[j+1]) for j in range(0,len(i),2)], fill=251)
# far foothills
pts=[(0,306),(50,271),(94,295),(152,257),(220,310),(285,281),(337,305),(400,256),(465,311),(512,287),(583,316),(640,292),(640,480),(0,480)]
d.polygon(pts,fill=95)
# lake in foreground
d.polygon([(0,343),(92,333),(155,348),(244,337),(342,352),(432,340),(512,356),(603,338),(640,351),(640,480),(0,480)], fill=190)
for i in range(65):
    yy=int(rng.uniform(355,466)); xx=int(rng.uniform(20,603)); leng=int(rng.uniform(15,72))
    shade=int(rng.choice([48,95,233,249]))
    d.line([(xx,yy),(min(W-10,xx+leng),yy)],fill=shade,width=int(rng.choice([1,2])))
# tree silhouettes in foreground
for j in range(95):
    xx=int(rng.uniform(0,W)); yy=int(rng.uniform(395,485)); hh=int(rng.uniform(13,57)); ww=int(hh*.28)
    c=int(rng.choice([16,35,48]))
    d.polygon([(xx,yy-hh),(xx-ww,yy),(xx+ww,yy)],fill=c)
    d.rectangle((xx-1,yy,xx+1,yy+5),fill=c)
# a river valley, to reinforce contrast
d.line([(0,414),(120,422),(221,412),(341,440),(462,427),(640,447)], fill=250,width=4)
# title label with monospaced font
try:
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',21)
    small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',15)
except:
    font=ImageFont.load_default(); small=font
d.rounded_rectangle((20,20,316,87),radius=11,fill=250,outline=20,width=2)
d.text((38,29),'ZYNQ / HDMI',font=font,fill=10)
d.text((39,59),'640x480  |  1-BIT',font=small,fill=40)
# Dither to 1-bit, black & white (without gray)
bw=im.convert('1', dither=Image.Dither.FLOYDSTEINBERG)
bw.save(p/'image_bw_640x480.png', optimize=True)
# COE row major: 1 is white, 0 is black
pixels=np.asarray(bw.convert('L')) > 0
assert pixels.shape==(480,640)
flat=pixels.astype(np.uint8).ravel()
assert len(flat)==307200
with (p/'image_bw_640x480.coe').open('w',encoding='ascii',newline='\n') as f:
    f.write('memory_initialization_radix=2;\nmemory_initialization_vector=\n')
    for i,bit in enumerate(flat):
        f.write(('1' if bit else '0') + (';\n' if i==len(flat)-1 else ',\n'))
with (p/'image_bw_640x480.mem').open('w',encoding='ascii',newline='\n') as f:
    f.write('\n'.join('1' if bit else '0' for bit in flat)+'\n')
print('one_bit',pixels.shape,'bytes',len(flat)//8,'white',flat.sum())
