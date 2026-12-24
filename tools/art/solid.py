# Plain boxes that follow the rock of each model. Thin corals are ignored: a cell needs most of its samples at a height.
import bpy as b,sys,json
from pathlib import Path
from mathutils import Vector as V
D=Path(sys.argv[-1]);out={}
def load(p):
 b.ops.wm.read_factory_settings(use_empty=True);b.ops.import_scene.fbx(filepath=str(p),use_image_search=False);b.context.view_layer.update();return list(b.context.scene.objects)
def grid(o,nx,ny,flip=False):
 pts=[o.matrix_world@v.co for v in o.data.vertices];lo=[min(p[k] for p in pts) for k in range(3)];hi=[max(p[k] for p in pts) for k in range(3)]
 inv=o.matrix_world.inverted();R=inv.to_3x3();cx=(hi[0]-lo[0])/nx;cy=(hi[1]-lo[1])/ny;H=[[0]*nx for _ in range(ny)]
 for j in range(ny):
  for i in range(nx):
   hs=[]
   for a in range(5):
    for c in range(5):
     x=lo[0]+(i+(a+.5)/5)*cx;y=lo[1]+(j+(c+.5)/5)*cy
     hit,p,_,_=o.ray_cast(inv@V((x,y,20)),(R@V((0,0,-1))).normalized())
     hs.append((o.matrix_world@p).z if hit else 0)
   hs.sort();H[j][i]=round(hs[9]*5)/5   # 60% of the cell is at least this high
 used=[[False]*nx for _ in range(ny)];boxes=[]
 for j in range(ny):
  for i in range(nx):
   if used[j][i] or H[j][i]<.25:continue
   h=H[j][i];w=1
   while i+w<nx and not used[j][i+w] and abs(H[j][i+w]-h)<.21:w+=1
   d=1
   while j+d<ny and all(not used[j+d][k] and abs(H[j+d][k]-h)<.21 for k in range(i,i+w)):d+=1
   for q in range(j,j+d):
    for k in range(i,i+w):used[q][k]=True
   boxes.append([lo[0]+(i+w/2)*cx,lo[1]+(j+d/2)*cy,h/2,w*cx,d*cy,h])
 return boxes
for f in sorted((D/'v2/Exports').glob('*.fbx'))+[D/'v1/Exports/Heartbloom.fbx']:
 n=f.stem
 if n[:4] in('Rock','Vine','Isla'):continue
 obs=load(f)
 if n[:4]=='Arch':
  o=[o for o in obs if 'Stone' in o.name][0];pts=[o.matrix_world@v.co for v in o.data.vertices];bx=[]
  inv=o.matrix_world.inverted();R=inv.to_3x3();top=max(p.z for p in pts);N=9
  for s in range(N):
   z0=top*s/N;z1=top*(s+1)/N;L=[];M=[];LO=[];HI=[]
   for z in [z0+(z1-z0)*q for q in(.2,.5,.8)]:
    for y in(-1.6,-1.1,-.6,-.1,.4):
     xs=[];x=-9
     while True:
      hit,p,_,_=o.ray_cast(inv@V((x,y,z)),(R@V((1,0,0))).normalized())
      if not hit:break
      x=(o.matrix_world@p).x+.001;xs.append(x)
     if len(xs)<2:continue
     LO.append(xs[0]);HI.append(xs[-1])
     left=[q for q in xs if q<0];right=[q for q in xs if q>0]
     if left and right and min(right)-max(left)>1:L.append(max(left));M.append(min(right))
   if not LO:continue
   md=lambda a:sorted(a)[len(a)//2]
   if len(L)>len(LO)/2:
    for a,c in((md(LO),md(L)),(md(M),md(HI))):bx.append([(a+c)/2,-.6,(z0+z1)/2,c-a,2.6,z1-z0])
   else:bx.append([(md(LO)+md(HI))/2,-.6,(z0+z1)/2,md(HI)-md(LO),2.6,z1-z0])
  out[n]=bx
 else:
  o=[o for o in obs if o.name.split('_')[-1].split('.')[0] in('Reef','Shelf','Stone')][0]
  out[n]=grid(o,7 if n=='Heartbloom' else 5,6 if n=='Heartbloom' else 4)
(D/'solids.json').write_text(json.dumps(out))
for n,v in out.items():print('S',n,len(v),[[round(q,2) for q in x] for x in v][:3])
