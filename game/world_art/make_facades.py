"""Build original facade atlases from drawn architectural details (Pillow)."""
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
import random
out=Path(__file__).parent
for style in range(4):
 r=random.Random(23+style)
 tile=128
 img=Image.new('RGB',(tile*4,tile*4))
 d=ImageDraw.Draw(img)
 walls=[(220,199,171),(181,186,177),(180,150,131),(96,127,130)]
 for y in range(4):
  for x in range(4):
   ox=x*tile; oy=y*tile
   def rect(coords,color):
    a,b,c,e=coords; d.rectangle((ox+a,oy+b,ox+c,oy+e),fill=color)
   w=walls[style]
   rect((0,0,127,127),w)
   for i in range(1500):
    a=r.randrange(128);b=r.randrange(128);v=r.randrange(-13,9)
    rect((a,b,a,b+r.randrange(1,4)),tuple(max(0,min(255,k+v)) for k in w))
   left,top,right,bot=[(13,16,115,96),(6,19,121,103),(21,22,107,98),(2,6,125,115)][style]
   rect((left-3,top-3,right+3,bot+5),tuple(int(k*.67) for k in w))
   rect((left,top,right,bot),(34,44,44))
   lit=r.random()<.28
   glass=(110+r.randrange(40),101+r.randrange(25),78+r.randrange(20)) if lit else (54+r.randrange(20),78+r.randrange(20),85+r.randrange(20))
   for j in range(top+2,bot-1):
    v=(bot-j)/(bot-top)*.36+.66
    rect((left+2,j,right-2,j),tuple(int(k*v) for k in glass))
   if r.random()<.75:
    curtain=r.randint(13,38)
    for k in range(curtain):
     v=1-abs((k%6)-3)*.038
     rect((left+2+k,top+2,left+2+k,bot-2),tuple(int(q*v) for q in ((175,160,131) if lit else (118,130,125))))
   if r.random()<.35:
    end=r.randrange(14,49)
    for k in range(2,end,3):
     rect((left+2,top+k,right-2,top+k+1),(134,142,134))
   mid=(left+right)//2
   rect((mid-1,top,mid+1,bot),(38,45,44))
   rect((left,top+14,right,top+16),(47,55,55))
   rect((left-3,bot+3,right+3,bot+6),tuple(min(255,int(k*1.08)) for k in w))
   rect((0,121,127,123),tuple(int(k*.75) for k in w));rect((0,124,127,127),w)
 img.save(out/('facade%d.jpg'%style),quality=94)
