"""Generate original kitchen materials only; never touch menu or garage art."""
from pathlib import Path
import random
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/backgrounds'
N=1024

def generate():
 rng=np.random.default_rng(20261222)
 noise=rng.normal(0,6,(N,N,1))
 base=np.zeros((N,N,3))+np.array([94,91,80])+noise
 counter=Image.fromarray(np.uint8(np.clip(base,0,255)))
 d=ImageDraw.Draw(counter,'RGBA');r=random.Random(89)
 for _ in range(7500):
  x,y=r.randrange(N),r.randrange(N);rad=r.choice([1,1,1,2,3]);c=r.choice([(218,204,173,40),(31,39,35,55),(188,185,158,60)])
  d.ellipse((x,y,x+rad,y+rad),fill=c)
 for j in range(14):
  y=r.randrange(N);points=[]
  for x in range(-40,N+40,16):
   y+=r.randint(-8,8);points.append((x,y))
  d.line(points,fill=(227,216,188,23),width=r.choice([1,2,3]))
 counter.save(OUT/'kitchen_counter.png',optimize=True)
 floor=Image.new('RGB',(N,N));d=ImageDraw.Draw(floor)
 for row in range(8):
  for col in range(8):
   x,y=col*128,row*128;c=(133,106,82) if (row+col)%2 else (168,143,111)
   d.rectangle((x,y,x+127,y+127),fill=(83,75,64));d.rounded_rectangle((x+3,y+3,x+125,y+125),radius=3,fill=c)
   d.line((x+5,y+5,x+123,y+5),fill=tuple(v+12 for v in c),width=2)
 a=np.asarray(floor).astype(float);a+=rng.normal(0,2,(N,N,1));Image.fromarray(np.uint8(np.clip(a,0,255))).save(OUT/'kitchen_floor.png',optimize=True)
 print('Generated ONLY kitchen_counter.png and kitchen_floor.png (1024x1024)')
if __name__=='__main__':generate()
