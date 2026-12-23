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
im=b.data.images.new('Reef02Palette',256,256)
im.pixels=[u for y in range(256) for x in range(256) for u in [*[int(P[((y//32)*8+x//32)%len(P)][i:i+2],16)/255 for i in (0,2,4)],1]]
im.filepath_raw=str(D/'Exports/Palette.png'); im.file_format='PNG';im.save()
mat=b.data.materials.new('Reef02');mat.use_nodes=True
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
def arch(i,layer):
 # The arch feet and crown follow the approved board in pixel coordinates.
 def loc(x,z,d):return ((x-454)/80,d/80,(800-z)/80)
 def calc(x,z):return (x-454)*[1,1.19,.8][i]+454,z+[0,92,-80][i]*(800-z)/600
 for sign in [-1,1]:
  tiers=[(329,800,130),(326,739,114),(334,689,92),(322,647,98),(336,598,90),(307,553,95),(286,506,94),(277,465,91),(251,419,92),(222,380,108),(168,345,116),(108,308,130),(65,264,138)]
  if layer==0:
   for j,(r,z,w) in enumerate(tiers):
    if j==12 and sign>0:continue
    x=454+sign*r
    if sign==1:x+=R(-19,11)
    x,z=calc(x,z)
    if j==12:x=449
    zz=calc(x,tiers[j+1][1] if j<12 else 212)[1]
    if j==12:w=184
    col=49 if j in ([1,3,7] if sign<0 else [1,5,8]) else rng.choice([50,51,51])
    stone(*loc(x,z,0),w/80*(1.02 if i!=1 else 1.12),R(1.01,1.26),(z-zz+8)/80,col,0,sign*R(-.26,.03))
   for x,z,w,h,d in [(731,788,84,118,-87),(781,671,58,74,-60),(143,791,46,115,-49),(340,344,61,46,-70),(462,270,90,28,-90)]:
    if (x>454)!=(sign==1):continue
    x,z=calc(x,z)
    stone(*loc(x,z,d),w/80,.73,h/80,51,1)
   for j in range(6):
    x,z=calc(454+sign*(193+40*j),800)
    rock(*loc(x,z,-76-48*sin(j*.65)),R(.65,1.15),j%5)
   for x,z,d,w in [(200,509,-94,65),(299,345,-94,61),(615,276,-66,70),(775,648,-81,75),(474,240,-73,72)]:
    if (x>454)==(sign==1):
     x,z=calc(x,z);stone(*loc(x,z,d),w/80,.58,.28,50,0)
  if layer==1:
   for x,z,d,s,typ in [(77,798,-171,.88,kelp),(154,799,-202,.84,partial(sponge,True)),(266,796,23,1.05,horn),(584,798,-10,.91,horn),(830,795,-186,.75,partial(sponge,True)),(750,672,-137,.47,partial(sponge,True)),(715,384,9,1.91,horn),(187,428,29,1.21,horn),(243,348,15,1.3,horn),(407,225,20,1.12,horn),(582,220,29,.85,kelp),(163,420,-49,.53,partial(sponge,True)),(761,403,-53,.62,partial(sponge,True))]:
    if (x>454)==(sign==1):
     x,z=calc(x,z);place(typ,*loc(x,z,d),s)
   for x,z,d,w in [(214,492,-128,.78),(288,336,-125,.9),(444,234,-94,1.09),(783,636,-123,1.33)]:
    if (x>454)==(sign==1):
     x,z=calc(x,z);place(plate,*loc(x,z,d),w,.08*sign)
   for x,z,d,w in [(178,503,-101,1),(480,218,-107,1.4),(266,319,-118,1.52),(619,250,-91,1.32),(783,498,-94,1.21),(700,662,-107,.84),(122,443,-38,.8)]:
    if (x>454)==(sign==1):
     x,z=calc(x,z);moss(*loc(x,z,d),w)
  if layer==2:
   for x,z,d,l in [(164,482,-118,1.86),(489,221,-114,2.51),(675,347,-109,2.58)]:
    if (x>454)==(sign==1):
     x,z=calc(x,z);place(partial(hanging,l,3,0 if i!=2 else 1),*loc(x,z,d),1)
def strata(x,y,w,d,levels,colors):
 a=R(-.21,.21)
 profile=[(R(.945,1.05),a+pi/8+k*pi/4) for k in range(8)]
 rows=[[(x+w*r*m*cos(t),y+d*r*m*sin(t),z) for r,t in profile] for z,m in levels]
 loft(rows,colors)
def terrace(i,gold):
 layout=[[(0,.4,1,1),(-.65,-.32,.71,.67),(.69,-.57,.63,.4)], [(-.6,.15,.81,.77),(.39,.36,.84,1),(.28,-.66,.7,.48)], [(-.85,.34,.58,.8),(.04,.42,.79,1),(.88,.19,.62,.82),(0,-.44,.68,.37)], [(0,.34,1,1),(-.81,-.18,.56,.45),(.81,-.22,.61,.68)], [(-.6,.46,.8,1),(.54,.41,.87,.67),(-.36,-.59,.61,.45),(.66,-.45,.61,.26)],[(0,.2,.81,1),(.62,-.36,.57,.6),(-.61,-.2,.57,.38)],[(0,.48,1.18,1),(.14,-.42,.91,.64),(-.2,-.94,.74,.39)],[(0,0,.84,1),(-.64,-.28,.46,.34),(.44,-.6,.43,.55)]][i]
 h=([1.4,1.75,1.12,1.68,.97,1.46] if gold else [2.59,3.42,2.25,3.28,2.56,3.74,2.09,3.88])[i]
 for j,(x,y,r,k) in enumerate(layout):
  w=r*1.68;d=r*1.29;z=k*h
  col=42 if j%2 else 41
  if gold:
   strata(x*1.64,y*1.42,w,d,[(z*t,m) for t,m in [(0,1),(.24,.973),(.29,.91),(.81,.87),(.83,.929),(.964,.912),(1,.865)]],[50,47,48,50,51,52])
  else:
   strata(x*1.64,y*1.42,w,d,[(z*t,m) for t,m in [(0,1),(.56,.904),(.64,.924),(.715,.911),(.838,.89),(.865,.93),(.972,.917),(1,.883)]],[col,42,43,45 if j%2 else 44,43,50,51])
  if k==1 or j==2:garden(x*1.64,y*1.42,z,.84+.16*r,i+j)
  if k==1:place(partial(sponge,True),x*1.64+r*.63,y*1.42-.19,z-.03,.35)
  else:sprout(x*1.64,y*1.42,z-.04,.86)
 if not gold:
  for j in range(3):rock(-1.6+.48*j,-1.38,0,.69-.13*j,j+4)
def island(i,layer):
 for j,(x,y,r) in enumerate([(0,0,1.56),(-1.57,.22,1.04),(1.49,.18,1.18),(.36,-.9,.85),(-.89,-.67,.8)][:5-i]):
  h=[1.35,.92,1.73][i]*(1-.14*j)
  if layer==0:
   strata(x,y,r,r*.82,[(h*t-j*.016,m) for t,m in [(-1,.44),(-.77,.62),(-.71,.8),(-.45,.81),(-.39,.94),(-.21,.95),(-.16,1),(-.04,.99),(0,.95)]],[41,42,43,42,45,44,50,51])
   garden(x,y,-j*.016,1.08 if j==0 else .65,i+j)
   if j==0:place(sponge,x-.76,y-.25,-.05,.54)
  else:
   place(partial(hanging,(1.36+.46*i)*R(.69,1.38),3 if j<3 else 1,[3,1,0,2,0][j]),x,y,-h+.14,1)
def ember(i,layer):
 # Solid vent columns with separate raised lava inserts on their front faces.
 for lane in range(3):
  x=(lane-1)*1.21;h=[1.75,2.81,2.25][lane]*[1,.62,1.21,.79,1.05][i]
  if i%2:h*=1.38-lane*.26
  for j in range(4):
   z=h*[1,.81,.51,.19][j];y=1.24-j*.83
   if layer==0:
    loft([[(x+a*.723*m,y+b*.63*m,z*t) for a,b in [(-.67,-1),(.67,-1),(1,-.71),(1,.71),(.67,1),(-.67,1),(-1,.71),(-1,-.71)]] for t,m in [(0,1.084),(.971,1),(1,.961)]],[54 if j%2 else 53,55,55])
    if lane!=1:stone(x*1.52,y+.11,0,.51,.61,z*.67,54,2)
   elif lane==1 or lane==i%2*2 and j>0:
    a=x+.214*sin(2*j+i);v=x+.214*sin(2*j+2+i);end=h*([.81,.51,.19,.01][j])
    for w,c in [(.132,57),(.084,58),(.033,59)]:
     lift=.026+(.13-w)*.22
     coords=[(a,y+.13,z+lift),(v,y-.675,z+lift),(v,y-.701,end+lift)]
     for p,q in zip(coords,coords[1:]):
      rows=[]
      for u,bv,t in [p,q]:
       rows.append([(u-w,bv-.02-lift,t+.005),(u+w,bv-.02-lift,t+.005),(u+w,bv+.036,t-.044),(u-w,bv+.036,t-.044)])
      loft(rows,c)
 if layer==0:
  for j in range(5):stone(-2+j,-1.365,0,.55,.5,.19+.12*abs(sin(j)),54,2)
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
for i in range(3):add('Arch'+str(i+1),elements(arch,i,['Stone','Garden','Fronds']))
for i in range(8):add('Cliff'+str(i+1),{'Reef':partial(terrace,i,False)})
for i in range(6):add('Sand'+str(i+1),{'Shelf':partial(terrace,i,True)})
for i in range(12):add('Rock%02d'%(i+1),{'Blue':partial(boulder,i)})
for i in range(3):add('Island'+str(i+1),elements(island,i,['Reef','Fronds']))
for i in range(5):add('Vine'+str(i+1),{'Fronds':partial(hanging,[1.7,2.3,2.6,1.8,3.1][i],[3,1,4,2,5][i],[1,2,0,3,1][i])})
for i in range(5):add('Ember'+str(i+1),elements(ember,i,['Stone','Lava']))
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
camera(0,4,11.5,.112,.161,1360,1080)
b.ops.wm.save_as_mainfile(filepath=str(D/'Reef02.blend'),compress=True)
clear();show('Arch1',0,4,10);render('Arch')
clear()
for name,x,z,w in [('Cliff1',-4.72,6,4.49),('Sand1',.05,6,4.15),('Island1',4.76,6,4.23),('Rock01',-5,1.94,2.93),('Rock05',-3.95,1.35,1.85),('Rock09',-5.95,1.05,1.32),('Vine1',-1.24,1.95,3.44),('Vine2',1.25,2.05,2.82),('Vine4',.06,2,3.05),('Ember1',4.64,2,4.58)]:
 show(name,x,z,w,(-1 if name in ['Rock05','Rock09'] else 0),.18 if name.startswith(('Island','Cliff','Ember')) else 0)
camera(0,4,14.75,0,.215,1680,980);render('Modules')
clear()
S.cycles.samples=15
for j,name in enumerate(lib):show(name,((j%7)-3)*2,9-2*(j//7),1.72,0,.13)
camera(0,4,14.4,0,.17,1820,1510);render('Inventory')
