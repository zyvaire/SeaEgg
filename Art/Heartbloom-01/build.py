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
P='942453 ba3256 e5465b ff8180 7f1953 b91865 e92782 ff4a9b ff78b3 ff9ccc ffbe22 f97815 fff788 00b8a0 1df9bc b9fff5 323b82 5054ad 677bca 96a4eb c58a58 f2bb75 ffd990 ac354a f76556 ff9374 ffd391 a139bb cb63ff eaaaff e63a18 ff7800 ffb414 ffe05b a9420a 007863 00b676 18e4ac 95ffd9 82c528 c9ec38'.split()
im=b.data.images.new('HeartbloomPalette',256,256)
im.pixels=[u for y in range(256) for x in range(256) for u in [*[int(P[((y//32)*8+x//32)%len(P)][i:i+2],16)/255 for i in (0,2,4)],1]]
im.filepath_raw=str(D/'Exports/Palette.png'); im.file_format='PNG';im.save()
mat=b.data.materials.new('Heartbloom');mat.use_nodes=True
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
   for i in range(21):
    a=i*pi/10.5;w=r*m*(1+.049*cos(7*a)+.031*sin(4*a+.2))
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
def reef():
 def rock(x,y,d,r,h,c):
  u,v,w=xyz(x,y,d);a=R(0,.4)
  loft([ring(u,v,z,r*k/80,h*k/80,8,a) for z,k in [(0,1),(.92*w,.863),(w,.828)]],[c,c+1,c+1])
 rock(433,610,39,216,159,16)
 for i in range(11):
  a=i*pi/10;rock(430+250*cos(a),R(580,657),160*sin(a),R(57,100),76,16 if i%4 else 20)
 for x,y,d,r,h,c in [(149,667,-23,58,58,16),(225,613,-35,59,64,16),(304,640,-85,68,60,16),(656,588,-13,67,75,16),(730,643,-12,39,40,16),(742,694,-38,46,67,20),(685,668,-60,58,62,20),(656,718,-137,76,68,16),(634,713,-124,59,55,20),(299,674,-157,58,64,16),(375,675,-161,87,64,16),(410,648,-142,143,63,20),(500,645,-144,78,49,16),(487,675,-178,81,40,16),(385,733,-232,42,39,16),(455,732,-248,43,43,16),(563,754,-235,84,48,16),(183,740,-159,52,50,20),(254,752,-209,56,39,20),(214,716,-93,51,65,16)]:
  rock(x,y,d,r,h,c)
 for x,y,d,s in [(251,568,0,54),(731,643,-21,48),(612,742,-188,47),(190,738,-155,23),(437,642,-166,20),(278,556,105,43),(606,609,112,58)]:
  sprig(horn,x,y,d,s)
 for x,y,d,s in [(252,755,-211,32),(711,666,-58,22),(147,666,-26,19),(270,559,-16,19),(528,600,129,42)]:
  sprig(lambda:kelp(True),x,y,d,s)
 sprig(kelp,671,600,29,64)
 sprig(lambda:sponge(True),502,650,-148,54)
 sprig(lambda:sponge(True),477,648,-175,23)
 sprig(plate,515,777,-260,89)
 sprig(plate,206,645,-115,90)
 sprig(plate,602,639,170,74)
 sprig(plate,241,649,167,87)
 for x,y,d,s in [(381,646,-154,30),(184,741,-169,32),(282,560,-15,19)]:
  k=len(cs);sprig(sponge,x,y,d,s)
  cs[k:]=[(39 if c in (30,31) else 40 if c in (32,33) else 35) if x!=184 else (7 if c==31 else 8 if c in (32,33) else 5) for c in cs[k:]]
def limb(data,c,n=9):
 pts=[V((*xyz(x,y,d),r/80)) for x,y,d,r in data];sm=[]
 for j in range(len(pts)-1):
  a,p,q,h=pts[max(j-1,0)],pts[j],pts[j+1],pts[min(len(pts)-1,j+2)]
  for t in (0,.5):sm.append(.5*(2*p+(q-a)*t+(2*a-5*p+4*q-h)*t*t+(3*p-3*q+h-a)*t**3))
 if c==2:
  bands=[]
  for j,v in enumerate(sm):
   q=(sm+[pts[-1]])[j+1]
   bands.extend([v,v.lerp(q,.85)])
   bands[-1][3]*=1.057
  sm=bands
 stalk(sm+[pts[-1]],c,n)
def wood():
 for back in [False,True]:
  def branch(points,c=0):
   limb([(x if not back else 858-x+(106 if y<190 and x>325 and x<480 else 0),y,d if not back else 26-d,r) for x,y,d,r in points],c)
  if not back:
   branch([(482,403,-50,26),(483,355,-91,25),(491,305,-96,30),(495,272,-94,26)],1)
   branch([(493,364,-86,19),(451,326,-98,21),(401,299,-88,23),(367,253,-53,15),(373,159,-22,12)],1)
   branch([(487,362,-86,22),(534,321,-99,20),(572,306,-81,18),(604,252,-69,14)],1)
  branch([(458,654,-83,34),(411,561,-94,32),(432,512,-83,33),(497,477,-61,34),(511,414,-32,35),(528,377,-29,30),(624,364,-25,20),(708,310,-19,14),(745,261,-19,11)])
  branch([(653,728,-100,25),(638,576,-66,29),(606,543,-61,29),(526,523,-21,37),(485,452,-12,44),(421,373,-20,32),(337,359,-20,22),(268,367,-20,16),(176,326,-21,13),(111,295,-18,10)],4)
  branch([(580,703,-96,31),(555,600,-83,34),(482,562,-50,35),(457,469,-33,39),(420,371,-53,32),(364,337,-61,26),(305,309,-81,17),(298,214,-91,13)],0)
  branch([(311,623,-72,23),(365,561,-60,37),(420,464,-42,37),(404,370,-11,30),(326,324,-8,19),(298,228,1,16),(355,171,0,14)],1)
  branch([(419,631,-123,32),(408,548,-127,28),(448,491,-113,31),(480,447,-107,26)],1)
  branch([(438,440,-45,32),(433,369,-50,25),(380,346,-67,22),(277,333,-78,17),(233,295,-88,13),(214,204,-95,13)],1)
  branch([(224,727,-121,24),(245,648,-127,24),(314,620,-112,30),(355,505,-94,31),(416,467,-111,33),(477,436,-109,32),(540,371,-94,28),(576,353,-91,20),(631,341,-101,18),(669,304,-108,16),(684,218,-100,12)],2)
  branch([(331,617,-83,30),(353,530,-102,31),(425,495,-110,29),(465,454,-109,22)],1)
  branch([(471,425,-55,32),(500,352,-56,29),(570,324,-70,22),(609,277,-67,15),(591,158,-61,16)],0)
  branch([(491,431,-17,34),(481,322,-21,32),(401,236,-31,22),(430,159,-18,18),(390,131,-22,14)],4)
  branch([(421,356,-24,27),(344,305,-6,18),(332,211,-13,16),(392,129,-20,14)],0)
  branch([(488,331,-57,30),(533,253,-25,18),(547,147,-18,14)],1)
  branch([(473,353,-33,23),(443,243,-10,21),(409,144,-19,13)],0)
  branch([(197,317,-22,14),(158,271,-48,15),(157,182,-42,12)])
  branch([(637,338,-58,14),(688,303,-38,14),(741,211,-30,12)])
def bloom():
 def crown(x,y,d,w,h):
  for i,j,z,m in [(0,0,0,.43),(-.18,.04,.03,.41),(.16,.01,-.04,.38),(-.295,.205,0,.42),(.29,.215,0,.4),(-.09,.23,-.21,.42),(.13,.19,-.2,.38),(-.24,.34,-.26,.42),(.0,.455,-.31,.43),(.24,.39,-.27,.43),(-.4,.43,-.09,.37),(.39,.43,-.08,.42),(-.32,.62,-.12,.4),(.32,.6,-.11,.36),(-.11,.69,-.23,.4),(.14,.68,-.23,.36),(.02,.8,-.09,.33)]:
   size=m*w*.55
   block(*xyz(x+w*i+R(-5,5),y+h*j+size*.46+R(-5,5),d+w*z),size/80,size*.83/80,rng.choice([7,8,8,9] if j<.18 else [7,8] if j<.45 else [5,6,7]))
 for x,y,d,w,h in [(379,87,7,205,121),(330,90,7,128,94),(594,114,5,170,101),(168,145,7,138,96),(730,189,2,131,83),(105,258,-4,139,92),(772,248,-15,122,81),(219,177,-87,212,106),(690,173,-89,175,103),(293,166,-62,123,94),(569,141,-53,104,66)]:
  crown(x,y,d,w,h)
  crown(x,y+R(-6,7),60-d,w*.95,h)
  block(*xyz(x,y+.55*h,34),w*.53/80,h*.62/80,5)
def jewels():
 for x,top,end,r,n in [(135,314,424,9,3),(177,243,459,12,5),(199,237,380,8,4),(231,213,400,10,4),(263,353,465,9,3),(317,296,462,9,4),(340,362,430,7,2),(581,358,439,8,2),(604,350,490,10,4),(628,353,441,7,3),(704,244,382,8,3),(721,243,402,9,4),(755,235,454,11,5),(777,295,388,8,3)]:
  for d in [(-52 if x in [135,777,755,721] else -98 if x in [263,317,340,581,604,628] else -126),105]:
   u,v,z=xyz(x,end,d)
   a=V((u,v,z+(end-top)/80))
   near=min((tree.find_nearest(a) for tree in supports),key=lambda q:q[-1])
   stalk([(u,v,z+.15,.019),(*a,.019),(*near[0].lerp(a,-.25),.021)],13,5)
   for k in range(n):
    h=z+(r*1.68+k*(end-top-r*1.7)/n)/80;a=r*(1 if not k else .69)/80
    loft([ring(u,v,h+m*a,a*w,n=6) for m,w in [(-1.64,.02),(-.18,1),(1.65,.02)]],[14,14])
    for i in [4,10]:cs[-1-i]=15
def heart():
 # scalloped outer rim and inset fan
 outline=[(489,244),(503,222),(522,208),(546,203),(566,207),(582,221),(591,241),(592,260),(584,279),(568,295),(547,305),(523,314),(504,332),(491,355),(475,334),(458,320),(432,310),(409,301),(391,286),(379,267),(378,243),(384,223),(399,207),(418,199),(440,199),(459,206),(478,221)]
 rows=[]
 for d,m in [(-60,.68),(-98,.96),(-114,1),(-128,.949),(-139,.82),(-142,.77),(-141,.68),(-140,.32),(-139,.12)]:
  rows.append([xyz(488+(x-488)*m,267+(y-267)*m,d) for x,y in outline])
 loft(rows,[4,6,7,7,3,2,11,11])
 for j in [-3,3,-2,2,-1,1]:
  s=1 if j>0 else -1;dx,y,w=[(12,253,11),(38,237,11),(65,246,12)][abs(j)-1]
  rows=[]
  for t,q in [(0,.03),(.26,.26),(.51,.56),(.75,.97),(.88,1),(.96,.7),(1,.1)]:
   x=490+s*(dx*(1-(1-t)**1.34));h=315-(315-y)*t-8*sin(pi*t)
   rows.append([xyz(x+w*q*cos(i*pi/5),h+s*w*q*cos(i*pi/5)*.44,-149+4*q*sin(i*pi/5)-3*(3-abs(j))) for i in range(10)])
  loft(rows,12 if abs(j)==1 else 10)
def mesh(name,fn):
 reset();fn();m=b.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
 ob=b.data.objects.new(name,m);S.collection.objects.link(ob);m.materials.append(mat)
 uv=m.uv_layers.new(name='UVMap')
 for f,c in zip(m.polygons,cs):
  for j,i in enumerate(f.loop_indices):
   a=j*2*pi/len(f.vertices);uv.data[i].uv=((c%8+.5+.18*cos(a))/8,(c//8+.5+.18*sin(a))/8)
 return ob
from mathutils.bvhtree import BVHTree
pieces=[mesh('Reef',reef),mesh('Braid',wood),mesh('Canopy',bloom)]
supports=[BVHTree.FromPolygons([v.co for v in o.data.vertices],[f.vertices[:] for f in o.data.polygons]) for o in pieces[1:]]
library={'Heartbloom':pieces+[mesh('Pendants',jewels),mesh('Heart',heart)]}
for n,f in [('PlateCoral',plate),('Staghorn',horn),('TubeSponge',sponge),('Kelp',kelp)]:library[n]=[mesh(n,f)]
manifest={}
for n,obs in library.items():
 b.ops.object.select_all(action='DESELECT')
 for ob in obs:ob.select_set(True)
 b.context.view_layer.objects.active=obs[0];b.context.view_layer.update()
 manifest[n]={ob.name:sum(len(p.vertices)-2 for p in ob.data.polygons) for ob in obs}
 b.ops.export_scene.fbx(filepath=str(D/f'Exports/{n}.fbx'),use_selection=True,bake_anim=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True,apply_scale_options='FBX_SCALE_UNITS')
print(manifest);(D/'Triangles.json').write_text(json.dumps(manifest,indent=2))
im.pack()
for ob,strength in [(library['Heartbloom'][-1],0.22),(library['Heartbloom'][-2],.42)]:
 glow=mat.copy();ob.data.materials[0]=glow;tree=glow.node_tree;shader=tree.nodes.get('Principled BSDF')
 tex=next(n for n in tree.nodes if n.type=='TEX_IMAGE')
 tree.links.new(tex.outputs[0],shader.inputs['Emission Color'])
 shader.inputs['Emission Strength'].default_value=strength
b.ops.object.light_add(type='POINT',location=xyz(489,270,-181))
o=b.context.object;o.data.energy=9;o.data.color=(1,.39,.074);o.data.shadow_soft_size=.65
for j,ob in enumerate(list(library.values())[1:]):
 ob[0].location=(8+2.4*j,0,0)
S.world=b.data.worlds.new('Midnight');S.world.use_nodes=True
bg=S.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.31,.38,.64,1);bg.inputs[1].default_value=.83
S.render.engine='CYCLES';S.cycles.samples=72;S.cycles.max_bounces=3;S.cycles.use_denoising=False
S.render.film_transparent=True;S.use_nodes=True
nodes=S.node_tree.nodes;nodes.clear()
rl=nodes.new('CompositorNodeRLayers');mix=nodes.new('CompositorNodeAlphaOver');mix.inputs[1].default_value=(.005,.012,.045,1);out=nodes.new('CompositorNodeComposite')
S.node_tree.links.new(rl.outputs[0],mix.inputs[2]);S.node_tree.links.new(mix.outputs[0],out.inputs[0])
S.view_settings.view_transform='Khronos PBR Neutral'
def lamp(pos,w,color):
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=w;o.data.color=color;o.data.shape='DISK';o.data.size=6;o.rotation_euler=(V((0,0,4))-V(pos)).to_track_quat('-Z','Y').to_euler()
lamp((-5,-7,12),1650,(1,.83,.76));lamp((4,3,11),2500,(.82,.82,1));lamp((5,-6,6),615,(.8,.9,1))
b.ops.object.camera_add();cam=b.context.object;S.camera=cam;cam.data.type='ORTHO'
def camera(x,z,width,angle,tilt,w,h):
 off=V((sin(angle),-cos(angle),tilt))*19;cam.location=V((x,0,z))+off;cam.rotation_euler=(-off).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=width;S.render.resolution_x=w;S.render.resolution_y=h
def render(n):
 S.render.filepath=str(D/f'Previews/{n}.jpg');S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=95;b.ops.render.render(write_still=True)
camera(0,3.87,10.75,0,.14,1290,1170)
b.ops.wm.save_as_mainfile(filepath=str(D/'Heartbloom.blend'),compress=True)
for g in list(library.values())[1:]:g[0].hide_render=True
render('Heartbloom')
S.cycles.samples=32
camera(0,3.94,12,pi+.07,.155,960,800);render('Reverse')
camera(0,3.94,11.6,1.11,.16,960,800);render('Side')
for group in list(library.values())[1:]:
 o=group[0];o.hide_render=False;o.location.x-=11.6;o.location.y=-3.2
for o in library['Heartbloom']:o.hide_render=True
camera(0,.005,9.4,.015,.32,1560,510);render('Garden')
