import numpy as np, random
from PIL import Image, ImageDraw
from colorsys import hsv_to_rgb
from pathlib import Path
root=Path(__file__).resolve().parents[1]
for name,stops in dict(Veilwing='080921 1b1950 45369c 8f63ee c29eff 70ebff efffff',Silver='0e142a 253355 596587 98a9cc e0e8ff b7f5ff ffffff',Golden='210f23 552036 a04226 f88f23 ffce52 fff29a fffff8',Diamond='051636 074475 1077b4 20c6ef a9fffc 72eeff ffffff',Abyssal='070417 180c28 440e47 961652 ed3077 ff7991 ffe5fc',Rainbow='170832 371557 682e9e ac56d4 fcb6ff 6cfaff ffffff').items():
 p=np.array([list(bytes.fromhex(c)) for c in stops.split()])
 y,x=np.mgrid[0:1024,0:1024]/1024
 def col(q):
  return np.stack([np.interp(q,np.arange(7),c) for c in p.T],axis=-1)
 v=y*2
 q=.38+1.73*x+1.91*v+.32*np.sin(14*x+v*7)+.2*np.cos(x*26-v*12)+.32*np.sin(28*x+16*v)**6
 q+=1.4*np.exp(-((v-.94)/.04)**2)
 a=col(q)
 if name=='Rainbow':
  a*=.25
  a+=np.array([hsv_to_rgb(i/1024,.78,1) for i in range(1024)])[None,:,:]*np.clip(q[:,:,None]*46,0,200)
 for i in range(7):
  a[512+i*72:584+i*72]=col(i+.25*np.sin(np.pi*x[:72])-.16)
 if name=='Rainbow' and i==6:
  for k in range(2,5):a[512+72*k:584+72*k]=np.array([hsv_to_rgb((i/1200+.56)%1,.77,.27+.145*k) for i in range(1024)])[None,:,:]*255
 im=Image.fromarray(np.uint8(np.clip(a,0,255))); d=ImageDraw.Draw(im);random.seed(42)
 for i in range(750):
  u=random.randrange(1024);w=random.randrange(511);r=random.choice([0,0,1,1,2]);d.ellipse((u-r,w-r,u+r,w+r),fill=tuple(p[random.choice([4,5,6])]))
 for j in range(6):
  pts=[(int(55+j*145+k*33),random.randint(65,430)) for k in range(5)]
  d.line(pts,tuple(p[5]),3)
  for u,w in pts:
   r=random.randrange(7,18);d.polygon([(u,w-r),(u+2,w-2),(u+r,w),(u+2,w+2),(u,w+r),(u-2,w+2),(u-r,w),(u-2,w-2)],tuple(p[6]))
 im.save(root/'Textures'/(name+'.png'))
