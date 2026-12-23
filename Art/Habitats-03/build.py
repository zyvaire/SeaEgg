# Blender 4.3.2 --factory-startup --background --python build.py
import bpy as b, math, random, os, json, sys
from math import pi,cos,sin
from mathutils import Vector as V
from pathlib import Path
D=Path(__file__).resolve().parent
for d in ['Exports','Previews']:(D/d).mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
S=b.context.scene
rng=random.Random(39)
R=rng.uniform
P='942453 ba3256 e5465b ff8180 7f1953 b91865 e92782 ff4a9b ff78b3 ff9ccc ffbe22 f97815 fff788 00b8a0 1df9bc b9fff5 323b82 5054ad 677bca 96a4eb c58a58 f2bb75 ffd990 ac354a f76556 ff9374 ffd391 a139bb cb63ff eaaaff e63a18 ff7800 ffb414 ffe05b a9420a 007863 00b676 18e4ac 95ffd9 82c528 c9ec38 233575 3549a6 5366c5 7480ec 9157cb b574d3 b48667 eab059 ffc260 d4b79d f3d7ba fff2d1 211c35 352940 493650 72556d e94513 ff7900 ffea21 3e971b 8fd900 009959 a2fff4'.split()
im=b.data.images.new('Habitats03Palette',256,256)
im.pixels=[u for y in range(256) for x in range(256) for u in [*[int(P[((y//32)*8+x//32)%len(P)][i:i+2],16)/255 for i in (0,2,4)],1]]
im.filepath_raw=str(D/'Exports/Palette.png'); im.file_format='PNG';im.save()
mat=b.data.materials.new('Habitats03');mat.use_nodes=True
nt=mat.node_tree;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;t.location=(-550,210)
sh=nt.nodes.get('Principled BSDF');sh.inputs['Roughness'].default_value=.68
nt.links.new(t.outputs[0],sh.inputs['Base Color'])
def reset():
 global vs,fs,cs
 vs=[];fs=[];cs=[]
reset()
def loft(rows,c,cap=True):
 k=len(vs);n=len(rows[0])
 for row in rows:vs.extend(row)
 if isinstance(c,int):c=[c]*len(rows)
 if cap:fs.append(tuple(range(k+n-1,k-1,-1)));cs.append(c[0])
 for j in range(len(rows)-1):
  for i in range(n):
   a=k+i;d=k+(i+1)%n
   fs.append((a,d,d+n,a+n));cs.append(c[j])
  k+=n
 if cap:fs.append(tuple(range(k,k+n)));cs.append(c[-1])
def ring(x,y,z,r,h=None,n=8,off=0):
 return [(x+r*cos(i*2*pi/n+off),y+(r if h==None else h)*sin(i*2*pi/n+off),z) for i in range(n)]
def stalk(path,c,n=8):
 pts=[V(p[:3]) for p in path];rows=[];up=V((0,1,0))
 for j,p in enumerate(pts):
  w=(pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)]).normalized()
  u=up.cross(w).normalized();up=w.cross(u)
  rows.append([p+path[j][3]*(u*cos(2*pi*i/n)+up*sin(2*pi*i/n)) for i in range(n)])
 loft(rows,c)
def block(x,y,z,a,h,c):
 rows=[]
 for dz,m in [(-.5,.94),(.38,1),(.5,.88)]:
  rows.append([(x+a*m*i/2,y+a*m*j/2,z+dz*h) for i,j in [(-.8,-1),(.8,-1),(1,-.8),(1,.8),(.8,1),(-.8,1),(-1,.8),(-1,-.8)]])
 loft(rows,[c,min(c+1,9),min(c+1,9)])
def sponge(violet=False):
 for x,y,h,r,dx in [(-.185,-.03,.81,.184,-.19),(-.04,.14,1.255,.226,.177),(.126,-.2,.704,.168,.25)]:
  rows=[]
  for z,m in [(0,.72),(.1,.77),(.964,1),(1,.96),(1,.71),(.95,.68),(.45,.54)]:
   rows.append([(a,b,h*z-(a-x-dx*z)*dx/h*z) for a,b,_ in ring(x+dx*z,y,0,r*m,n=8,off=.23)])
  loft(rows,[27,28,29,29,27,4] if violet else [30,31,32,33,34,34])
def plate():
 for x,y,z,r in [(.27,.22,.92,.59),(-.12,.03,.68,.59),(-.54,-.015,.43,.404),(.23,-.26,.367,.59)]:
  rows=[]
  for h,m in [(0,.28),(.6,.4),(.87,.87),(.9,1),(.985,1),(1,.91),(.996,.84),(.925,.44),(.91,.10)]:
   row=[]
   for i in range(14):
    a=i*pi/7;w=r*m*(1+.049*cos(7*a)+.031*sin(4*a+.2))
    row.append((x*(.58+.42*h)+w*cos(a),y+.75*w*sin(a),z*h+w*.038*sin(4*a)))
   rows.append(row)
  loft(rows,[23,23,24,25,26,26,25,24])
def horn():
 def limb(data,rad,tip=True):
  p=[V(((x-1360)/132,d/132,(554-y)/132)) for x,y,d in data]
  path=[(*v,(rad-(rad-9)*i/(len(p)-1))/132) for i,v in enumerate(p)]
  dr=(p[-1]-p[-2]).normalized()
  path.extend([(*(p[-1]+dr*.018),.055),(*(p[-1]+dr*.012),.034),(*(p[-1]-dr*.012),.029)])
  stalk(path,[6]*(len(p)-2)+[7,8,8,5],8)
 limb([(1364,556,0),(1369,519,1),(1395,483,0),(1390,459,0),(1363,431,1),(1353,393,0)],20)
 limb([(1364,522,0),(1332,500,0),(1291,491,0),(1267,470,-3),(1254,446,-2)],15)
 limb([(1291,491,0),(1271,486,-2),(1254,487,-3)],10)
 limb([(1327,499,1),(1321,478,-3),(1296,458,-4),(1283,430,-3)],13)
 limb([(1320,480,-3),(1331,454,-5),(1330,434,-7)],10)
 limb([(1393,484,0),(1418,472,-4),(1435,444,-6),(1434,421,-8)],12)
 limb([(1423,462,-6),(1450,457,-2),(1470,440,0)],10)
 limb([(1367,534,0),(1403,511,5),(1429,511,8),(1450,498,10)],12)
 limb([(1404,511,4),(1413,490,2)],9)
 limb([(1366,431,0),(1389,421,1),(1404,404,5)],12)
 limb([(1391,420,1),(1388,389,0)],9)
def kelp(grass=False):
 for j,(h,centers) in enumerate([(1.29,[-.43,-.46,-.52,-.50,-.4,-.33,-.33,-.4,-.46,-.47,-.41]),(1.85,[-.06,-.115,-.16,-.12,-.018,.048,.02,-.074,-.058,.046,.18]),(1.39,[.35,.41,.42,.355,.33,.366,.46,.51,.49,.44,.33])]):
  rows=[]
  for i,x in enumerate(centers):
   w=[.093,.101,.12,.133,.132,.124,.133,.127,.107,.064,.006][i]*(1 if j==1 else .69)
   z=i*h/10;y=.04*cos(j*3+i*.65)-.045*(j==1)
   rows.append([(x+w*a,y+w*(.46*d+.2*a*sin(i*.6)),z) for a,d in [(-1,0),(-.29,-1),(.82,-.42),(1,0),(.1,.83)]])
  loft(rows,[39]*5+[40]*5 if grass else [35,35,36,36,36,37,37,37,38,38])
def place(fun,x,y,z,s,rot=0):
 k=len(vs);fun()
 for i in range(k,len(vs)):
  a,d,h=vs[i];vs[i]=(x+s*(a*cos(rot)-d*sin(rot)),y+s*(a*sin(rot)+d*cos(rot)),z+s*h)
# Front layout in drawing coordinates. Depth is positive toward the rear.
def xyz(x,y,d):return ((x-430)/80,d/80,(748-y-.14*d)/80)
def sprig(fn,x,y,d,s,rot=0):place(fn,*xyz(x,y,d),s/80,rot)
def mesh(name,fn):
 reset();fn();m=b.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
 ob=b.data.objects.new(name,m);S.collection.objects.link(ob);m.materials.append(mat)
 uv=m.uv_layers.new(name='UVMap')
 for f,c in zip(m.polygons,cs):
  for j,i in enumerate(f.loop_indices):
   a=j*2*pi/len(f.vertices);uv.data[i].uv=((c%8+.5+.18*cos(a))/8,(c//8+.5+.18*sin(a))/8)
 return ob
# Blue strata 41-46, limestone 47-52, basalt 53-56, magma 57-59.
from functools import partial
def stone(x,y,z,w,d,h,c,style=0,lean=0):
 n=[8,7,6,9][style%4];a=R(-.2,.2)+pi/n
 rr=[R(.91,1.09) for i in range(n)]
 if style==0:
  bx=R(.48,.76);by=R(.45,.77)
  xy=[(-bx,-1),(bx,-1),(1,-by),(1,by),(bx,1),(-bx,1),(-1,by),(-1,-by)]
 else:xy=[(cos(a+i*2*pi/n),sin(a+i*2*pi/n)) for i in range(n)]
 shape=[(0,.98),(.08,1),(.91,.93),(1,.88)] if style!=2 else [(0,1),(.94,.83),(1,.76)]
 loft([[(x+w*q*m*rr[i]+lean*t,y+d*v*m*rr[i],z+t*h) for i,(q,v) in enumerate(xy)] for t,m in shape],c)
def boulder(i):
 n=[7,6,8,5][i%4];w=[.86,.61,.7,.95][i%4];h=[1.04,.64,.42][i//4];d=w*R(.64,.96)
 a=R(0,1);u=R(-.26,.26);v=R(-.14,.14)
 r=[R(.84,1.12) for j in range(n)]
 rows=[]
 for z,m in [(0,1),(.42,.96),(.86,.74),(1,.5)]:
  rows.append([(u*z+w*m*r[j]*cos(a+j*pi*2/n+.22*z),v*z+d*m*r[j]*sin(a+j*pi*2/n+.22*z),z*h*(1+R(-.1,.1))) for j in range(n)])
 k=len(fs);loft(rows,[41,42,43,44])
 # Individual diagonal facets
 for j in range(k+1,len(fs)-1):
  f=fs[j];fs[j]=f[:3];fs.append((f[0],f[2],f[3]));cs.append(cs[j])
def rock(x,y,z,s,i):place(partial(boulder,i),x,y,z,s,R(-1,1))
def sprout(x,y,z,s,col=39):
 for j in range(5):
  a=j*2.4;h=R(.22,.48)*s;dx=cos(a)*s*.15;dy=sin(a)*s*.15
  stalk([(x+dx*.45,y+dy*.45,z,.044*s),(x+dx,y+dy,z+.58*h,.057*s),(x+1.6*dx,y+1.6*dy,z+h,.009*s)],[col,col+1],5)
def moss(x,y,z,s):
 for j in range(11):
  a=x+R(-.45,.45)*s;h=s*R(.16,.225)
  stone(a,y+R(-.07,.07)*s,z-.115*s,.1*s,.2*s,h,rng.choice([39,60,61]),0)
def hanging(length,count,kind):
 for j in range(count):
  off=(j-(count-1)*.5)*.148;L=length*(1 if j==count//2 else R(.56,.93));rows=[]
  for k in range(17):
   t=k/16;phase=t*(8+length*2)+j*.81
   w=.087*(.47+.62*sin(.21+pi*t))*(.24 if k==16 else 1)
   x=off+.074*sin(phase);y=.06*cos(t*7+j);a=.64*sin(phase+.7)
   rows.append([(x+w*(p*cos(a)-q*sin(a)),y+w*(q*cos(a)+p*sin(a)),-L*t) for p,q in [(1,0),(.24,-.6),(-1,0),(-.25,.55)]])
  loft(rows,([60,60,61,61]*4 if kind<2 else [35,62,36,37]*4))
  if kind and (j==count//2 or kind==3):
   for l in range(2):
    h=-L-.132-.272*l
    loft([ring(x,y,h+dz,r,n=5) for dz,r in [(-.15,.004),(-.027,.096),(.154,.004)]],[14,63])
def garden(x,y,z,s,mode):
 if mode%3==0:place(horn,x,y,z-.045,s*.74,.07)
 if mode%3==1:place(partial(sponge,True),x,y,z-.04,s*.54)
 if mode%3==2:place(kelp,x,y,z-.035,s*.51)
 sprout(x-s*.4,y-.09,z-.026,s*.86)
 sprout(x+s*.37,y-.045,z-.03,s*.7)
def strata(x,y,w,d,levels,colors):
 a=R(-.21,.21)
 profile=[(R(.945,1.05),a+pi/8+k*pi/4) for k in range(8)]
 rows=[[(x+w*r*m*cos(t),y+d*r*m*sin(t),z) for r,t in profile] for z,m in levels]
 loft(rows,colors)
import bmesh
lib={};catalog={}
def add(name,funcs):
 rng.seed(name)
 obs=[]
 for role,fn in funcs.items():
  ob=mesh(name+'_'+role,fn);m=ob.data
  bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(m);bm.free()
  assert not m.validate(),name
  obs.append(ob)
  if role=='Lava':
   hot=mat.copy();ob.data.materials[0]=hot;hot.name='Magma'
   tree=hot.node_tree;shader=tree.nodes.get('Principled BSDF');tex=next(n for n in tree.nodes if n.type=='TEX_IMAGE')
   tree.links.new(tex.outputs[0],shader.inputs['Emission Color']);shader.inputs['Emission Strength'].default_value=1.28
 lib[name]=obs;b.context.view_layer.update()
 lo,hi=[V([f(v.co[j] for o in obs for v in o.data.vertices) for j in range(3)]) for f in (min,max)]
 catalog[name]={'dimensions':[round(k,4) for k in hi-lo],'pivot':'top' if name.startswith(('Island','Vine')) else 'ground','triangles':{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs}}
def elements(fn,i,roles):return {role:partial(fn,i,j) for j,role in enumerate(roles)}
# Reef 03. Shared palette. Keep high-frequency dressing on the close meshes.
def bead(x,y,z,r,c,n=8,sz=1):
 loft([ring(x,y,z+r*h*sz,r*k,n=n,off=.2) for h,k in [(-.98,.12),(-.57,.82),(.07,1),(.74,.7),(.98,.11)]],c)
def tint(fn,colors,*args):
 k=len(cs);fn(*args);cs[k:]=[colors.get(c,c) for c in cs[k:]]
def plume(x,y,z,h,c=6):
 for side in [-1,1]:
  stalk([(x,y,z,.126*h),(x+.2*side*h,y,z+.32*h,.086*h),(x+.26*side*h,y,z+.64*h,.071*h),(x+.39*side*h,y,z+.82*h,.04*h)],c,6)
  stalk([(x+.25*side*h,y,z+.57*h,.055*h),(x+.09*side*h,y,z+.81*h,.033*h)],c+1,5)
 stalk([(x,y,z,h*.081),(x+.01,y+.12*h,z+h*.8,.055*h),(x-.09*h,y+.12*h,z+h,.032*h)],c+1,6)
def ledge(x,y,z,r,top=24,lip=26):
 rows=[]
 for h,m in [(0,.32),(.34,.54),(.46,1),(.57,1),(.59,.86),(.51,.24)]:
  row=[]
  for k in range(18):
   a=k*pi/9;rad=m*r*(1+.078*sin(6*a+.33)+.04*sin(3*a))
   row.append((x+cos(a)*rad,y+sin(a)*rad*.77,z+r*h+rad*.043*sin(3*a)))
  rows.append(row)
 loft(rows,[23 if top==24 else 48,top,lip,lip,top])
def branch(x,y,z,s):
 stalk([(x,y,z,.22*s),(x-.1*s,y,z+.5*s,.19*s),(x+.18*s,y,z+.96*s,.16*s),(x,y,z+1.5*s,.13*s),(x+.05*s,y,z+1.96*s,.08*s)],0,7)
 for j in [-1,1]:
  stalk([(x,y,z+.68*s,.16*s),(x+.39*j*s,y,z+s,.124*s),(x+.85*j*s,y,z+1.12*s,.1*s),(x+1.04*j*s,y,z+1.52*s,.065*s)],1,6)
 for dx,dy,h,w in [(0,.03,1.94,.71),(-.94,.04,1.56,.56),(.96,0,1.52,.54),(-.41,-.33,1.67,.54),(.53,.34,1.68,.45)]:
  for k in range(6):
   a=k*pi*.4;f=w*s
   block(x+s*dx+(.65*f*cos(a) if k<5 else 0),y+dy*s+(.54*f*sin(a) if k<5 else 0),z+h*s+(.43*f if k==5 else R(-.06,.04)*s),f*.86,f*.66,8 if k==5 else rng.choice([6,7,8]))
def skyline(i):
 for j in range(7):
  x=(j-3)*1.48;y=.35*cos(j*2)
  h=[3.5,5.3,4.28,6.33,5,3.4,4.2][(j+i*3)%7]
  strata(x,y,1.59,1.37,[(0,1),(.47*h,.94),(.56*h,.94),(.58*h,.84),(.82*h,.87),(.92*h,.86),(.935*h,.91),(h,.87)],[41,42,45,42,43,50,51])
  if j%3==i:branch(x,y,h-.065,.83)
  else:plume(x,y,h-.04,.67)
  h*=R(.34,.77)
  strata(x,-1.12,1.43,1.09,[(0,1),(.64*h,.87),(.78*h,.86),(.9*h,.89),(h,.85)],[42,43,46,51])
  if j%2:plume(x,-1.07,h-.06,.92)
  else:
   for k in range(3):ledge(x+.14*k,-1.89,h-.69+.31*k,.53-.055*k)
def cascade(x,y,z,dx,dz,r,c):
 # Geometric ribbon with a hot inner seam down each basalt ledge.
 for width,depth,col in [(r,.012,57),(.72*r,.036,58),(.29*r,.066,59)]:
  path=[(x,y,z),(x+dx*.54,y-.44,z),(x+dx*.8,y-.53,z-dz*.54),(x+dx,y-.64,z-dz)]
  rows=[[(u+side*width,v+dv-depth,h+dh+depth) for side,dv,dh in [(-1,0,0),(1,0,0),(1,.095,-.095),(-1,.095,-.095)]] for u,v,h in path]
  loft(rows,col)
def wall(i,layer):
 for j in range(9):
  x=(j-4)*1.26;h=[3.45,4.9,6.44,4.5,5.14,5.72,4.32,5.51,3.84][(j+i*3)%9]
  hot=(j in ([2,5,7] if not i else [1,4,6]))
  if not layer:
   stone(x,.69,0,1.12,.99,h+.58,54,2,.15)
   stone(x-.28,1.23,0,.66,.56,h+1.02,53,2,-.12)
  for k in range(5):
   y=.025-k*.64;z=h*[1,.835,.54,.315,.139][k]
   if not layer:
    loft([[(x+a*w,y+d*t,level) for a,d in [(-.75,-1),(.74,-1),(1,-.64),(1,.84),(.67,1),(-.68,1),(-1,.71),(-1,-.62)]] for level,w,t in [(0,.81,.539),(z-.058,.689,.445),(z,.657,.415)]],[53+(j+k)%2,55,55])
    if not hot and k==4:
     stone(x,-3.01,0,.65,.74,.58,54,2)
     if j%2:plume(x,-2.97,.5,1.44,1)
     else:
      for a in range(3):ledge(x-.18*a,-3,.49+.26*a,.62-.086*a)
   elif hot:
    end=h*[.835,.54,.315,.139,.003][k]
    u=[-.19,.21,.16,-.25,.175,.12]
    cascade(x+u[k],y,z,u[k+1]-u[k],z-end,.19 if j%2 else .15,58)
def vent(i,layer):
 for x,y,h,r in [(0,.1,1.72,.98),(.85,-.44,.84,.56),(-.79,-.21,1.12,.51)][:3-i]:
  if not layer:
   strata(x,y,r,r,[(0,1.21),(.17*h,1.14),(.19*h,.96),(.52*h,.85),(.58*h,.92),(.79*h,.73),(.87*h,.81),(.958*h,.77),(h,.71),(.98*h,.51),(.71*h,.42)],[53,55,54,53,54,55,54,55,53,53])
  else:
   for m,k in [(.185,1.09),(.565,.93),(.934,.795)]:
    loft([ring(x,y,h*(m+t),r*(k+q),n=8,off=.35) for t,q in [(-.029,-.12),(-.022,.059),(.014,.063),(.027,-.12)]],[57,58,59])
   loft([ring(x,y,h*t,r*k,n=8) for t,k in [(.87,.65),(.967,.56),(.98,.37)]],[57,58,59])
def crystal(x,y,z,h,r,lean):
 loft([ring(x+lean*t,y,z+t*h,r*m,n=6,off=.14) for t,m in [(0,.86),(.16,1),(.76,.88),(.88,.68),(1,.018)]],[43,44,14,63])
 for j in range(6):
  cs[-13+j]=[14,44,63,44,14,15][j]
  cs[-19+j]=[43,44,14,43,44,15][j]
def lunar(i):
 for j in range(6):
  x=cos(j*pi/3)*1.26;y=sin(j*pi/3)*.75
  stone(x,y,0,.86,.79,.53+.18*sin(j),41,1)
  crystal(x,y,.31,.87+(.55 if j%2 else 0),.26,x*.34)
 for j in [-1,0,1]:crystal(j*.55,0,.02,[3.12,2.45,3.91][i]*(1 if not j else .74),.51,j*.59)
 for j in range(5):bead(-.99+j*.42,-1.17,.24,.13,63,6)
def gild(i):
 for j in [-1,0,1]:
  stone(j*1.07,0,0,1,.88,.59 if not j else .41,48,1)
  if j==0:tint(place,{6:32,7:10,8:12,5:48},horn,0,.12,.47,1.49+i*.35,.12)
  else:
   for k in range(3):ledge(j*1.24-.16*k,-.29,.31+.34*k,.74-.093*k,32,12)
 for j in range(5):bead(-.64+j*.28,-.81,.17,.16+.049*sin(j),12,7)
def scallop(w,c):
 # Ridged fan with alternating radial flutes.
 for j in range(-5,6):
  a=.24*j;r=w*(1-.009*j*j)
  stalk([(0,0,.01,.074*w),(.55*r*sin(a),.55*r*cos(a),.073*w,.125*w),(.91*r*sin(a),.91*r*cos(a),.14*w,.128*w),(r*sin(a),r*cos(a),.153*w,.067*w)],c+(j%2),6)
def clam():
 stone(0,0,0,1.05,.81,.22,43,1)
 for side in [0,1]:
  k=len(vs);scallop(1.23,7 if side else 8)
  for j in range(k,len(vs)):
   x,y,z=vs[j];vs[j]=(x,.44-y*.38-z if side else .44-y,.31+y*.98-z if side else z+.18)
 bead(0,-.2,.63,.367,52,12);bead(-.11,-.497,.82,.047,12)
def star():
 for j in range(5):
  a=j*pi*.4
  stalk([(0,0,.082,.116),(.23*cos(a),.23*sin(a),.106,.089),(.55*cos(a+.12),.55*sin(a+.12),.042,.022)],24,6)
  bead(.196*cos(a),.196*sin(a),.187,.028,26,5)
 bead(0,0,.123,.13,25,7,.56)
def gate():
 for s in [-1,1]:
  for j in range(5):
   stone(3.15*s,0,.71*j,.486,.51,.77,[41,43,45,43,44][j],0)
  for j in range(3):loft([ring(s*3.15,0,z,.671,n=8) for z in [.17+j*1.48,.27+j*1.48]],10)
 for j in range(17):
  a=pi*j/16;u=cos(a);v=sin(a)
  stalk([(2.93*u,0,3.4+2.93*v,.29),(3.88*u,.09,3.4+3.88*v,.439),(4.38*u,.24,3.4+4.38*v,.44),(4.64*u,.27,3.4+4.64*v,.11)],[45,7,9],8)
  stalk([(3.13*u,-.259,3.4+3.13*v,.206),(4.01*u,-.24,3.4+4.01*v,.308),(4.28*u,-.184,3.4+4.28*v,.074)],8,7)
 for r,y,width,c in [(3.06,-.51,.247,43),(2.83,-.5,.054,14),(3.29,-.51,.056,10)]:
  stalk([(r*cos(j*pi/24),y,3.4+r*sin(j*pi/24),width) for j in range(25)],c,7)
 bead(0,-.62,6.62,.464,32,9);bead(0,-.939,6.62,.28,12,9)
def post():
 for z,w,h,c in [(0,.26,.22,0),(.17,.185,1.24,47),(.27,.204,.082,32),(1.08,.219,.17,13),(1.26,.23,.085,10),(1.34,.26,.14,48)]:
  stone(0,0,z,w,w,h,c)
 bead(0,0,1.513,.139,12)
def rail():
 for a,h in [(.26,.97),(.97,.26),(.98,.98),(.24,.24)]:stalk([(-1.5,0,a,.061),(1.5,0,h,.061)],47,5)
 bead(0,-.08,.622,.131,10,6)
def station():
 for z,w,c in [(0,1.2,41),(.21,1.17,43),(.38,1.14,14),(.46,1.09,32),(.53,1,42)]:
  loft([ring(0,0,z,w,n=12),ring(0,0,z+.13,w*.98,n=12)],c)
 for j in range(3):
  a=j*2*pi/3;bead(cos(a),sin(a),.716,.126,63,7)
 place(clam,0,0,.62,.77)
def bed(i):
 for j in range(3):
  x=j*1.28-1.28;rock(x,0,0,.96,j+4)
  if i==1:plume(x,.16,.35,1.45+j*.41,1)
  else:plume(x,.26,.44,1.38+j*.36)
  if j==0:
   for k in range(4):ledge(x+.207*k,-.61,.21+k*.28,.78-.05*k)
  elif j==1:place(sponge,x,-.71,.02,.89)
  else:place(partial(sponge,True),x,-.43,.12,.62)
  sprout(x+.49,-.78,0,1.18)
 if not i:place(kelp,1.94,0,0,1.41)
def grass():
 for j in range(5):sprout(.264*j-.6,.27*cos(j*2),0,1.7+.48*sin(j))
def lightgarden():
 # Same Arch1 stone from previous kit. Keep the silhouette at distance.
 for x,z in [(-4.1,4.9),(3.32,5.16),(-.51,7.19)]:plume(x,.15,z,1.32)
 for x,z in [(-3.27,3.82),(-2.12,5.85),(.04,7.14),(4,2.29)]:
  for j in range(2):ledge(x+.27*j,-1.23,z+.34*j,.74)
 for s in [-1,1]:
  for j in range(4):rock(s*(3.11+j*.57),-1.32,0,.89,j+4)
for i in range(2):add('Caldera'+str(i+1),elements(wall,i,['Basalt','Lava']))
for i in range(3):add('Vent'+str(i+1),elements(vent,i,['Stone','Lava']))
for i in range(3):add('Bluff'+str(i+1),{'Rock':partial(skyline,i)})
for i in range(3):add('Moon'+str(i+1),{'Ice':partial(lunar,i)})
for i in range(2):add('Crown'+str(i+1),{'Gold':partial(gild,i)})
for i in range(2):add('Bed'+str(i+1),{'Coral':partial(bed,i)})
for k,fn in [('Blossom',partial(branch,0,0,0,1)),('ShellGate',gate),('Clam',clam),('Scallop',partial(scallop,.62,25)),('Star',star),('Grass',grass),('Post',post),('Rail',rail),('Station',station),('ArchLite',lightgarden)]:add(k,{'Body':fn})
(D/'Catalogue.json').write_text(json.dumps(catalog,indent=2))
for name,obs in lib.items():
 b.ops.object.select_all(action='DESELECT')
 for ob in obs:ob.select_set(True)
 b.context.view_layer.objects.active=obs[0];b.context.view_layer.update()
 b.ops.export_scene.fbx(filepath=str(D/f'Exports/{name}.fbx'),use_selection=True,bake_anim=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True,apply_scale_options='FBX_SCALE_UNITS')
im.pack()
S.world=b.data.worlds.new('Midnight');S.world.use_nodes=True
bg=S.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.31,.38,.64,1);bg.inputs[1].default_value=.56
S.render.engine='CYCLES';S.cycles.samples=40;S.cycles.max_bounces=3;S.cycles.use_denoising=False
S.render.film_transparent=True;S.use_nodes=True
nodes=S.node_tree.nodes;nodes.clear()
rl=nodes.new('CompositorNodeRLayers');mix=nodes.new('CompositorNodeAlphaOver');mix.inputs[1].default_value=(.005,.012,.045,1);out=nodes.new('CompositorNodeComposite')
S.node_tree.links.new(rl.outputs[0],mix.inputs[2]);S.node_tree.links.new(mix.outputs[0],out.inputs[0])
S.view_settings.view_transform='Khronos PBR Neutral'
def lamp(pos,w,color):
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=w;o.data.color=color;o.data.shape='DISK';o.data.size=4;o.rotation_euler=(V((0,0,4))-V(pos)).to_track_quat('-Z','Y').to_euler()
lamp((-5,-7,12),1190,(1,.83,.76));lamp((4,3,11),1680,(.82,.82,1));lamp((5,-6,6),380,(.8,.9,1))
b.ops.object.camera_add();cam=b.context.object;S.camera=cam;cam.data.type='ORTHO'
def camera(x,z,width,angle,tilt,w,h):
 off=V((sin(angle),-cos(angle),tilt))*19;cam.location=V((x,0,z))+off;cam.rotation_euler=(-off).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=width;S.render.resolution_x=w;S.render.resolution_y=h
def render(n):
 S.render.filepath=str(D/f'Previews/{n}.jpg');S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=95;b.ops.render.render(write_still=True)
def clear():
 for group in lib.values():
  for o in group:o.hide_render=True
def show(name,x,z,size,y=0,turn=0):
 obs=lib[name];lo,hi=[V([f(v.co[j] for o in obs for v in o.data.vertices) for j in range(3)]) for f in (min,max)]
 mid=(hi+lo)*.5;scale=size/max((hi-lo).x,(hi-lo).z)
 for o in obs:
  o.hide_render=False;o.scale=(scale,)*3;o.rotation_euler.z=turn
  o.location=V((x,y,z))-scale*V((mid.x*cos(turn)-mid.y*sin(turn),mid.y*cos(turn)+mid.x*sin(turn),mid.z))
def gallery():
 for j,(name,obs) in enumerate(lib.items()):
  show(name,(j%7)*12,4,(10 if j<3 else 6),12*(j//7))
gallery()
camera(0,4,12.55,.16,.21,1280,880)
b.ops.wm.save_as_mainfile(filepath=str(D/'Habitats03.blend'),compress=True)
S.cycles.samples=36
for label,items in [('Guardians',['Caldera1','Vent1','Bed2','Crown2','Moon1','Vent3']),('Sanctuary',['Bluff1','ShellGate','Blossom','Bed1','Station','Clam'])]:
 clear()
 for j,key in enumerate(items):show(key,(j%3-1)*4.7,5.96-(j//3)*3.94,3.94 if j%3==0 else 3.56,0,.24)
 camera(0,4,14.3,0,.197,1440,828);render(label)
