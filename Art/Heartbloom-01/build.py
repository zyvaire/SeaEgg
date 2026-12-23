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
P='952451 c73260 e94c68 ff8180 7f1953 b91865 e92782 ff4a9b ff78b3 ff9ccc ffd094 ff9237 fff796 00b8a0 44ffe1 b9fff5 323b82 5054ad 677bca 96a4eb c58a58 f2bb75 ffd990 ac354a f76556 ff9374 ffd391 a139bb cb63ff eaaaff e63a18 ff7800 ffb414 ffe05b a9420a 007863 00b676 18e4ac 95ffd9 82c528 c9ec38'.split()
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
 for i,(x,y,h,r,dx) in enumerate([(-.25,0,.84,.17,-.19),(0,.1,1.23,.23,.09),(.23,-.1,.66,.155,.25)]):
  loft([ring(x+dx*z,y,h*z,r*m) for z,m in [(0,.7),(.94,1),(1,.95),(1,.68),(.94,.64),(.47,.54)]],[27,28,29,27,4] if violet else [31,32,33,34,34])
def plate():
 for x,y,z,r in [(0,.16,1,.55),(-.4,0,.64,.53),(.36,-.14,.49,.52),(-.04,-.35,.31,.37)]:
  rows=[]
  for h,m in [(0,.21),(.52,.35),(.9,1),(.98,1),(1,.86),(.96,.52),(.97,.16)]:
   row=[]
   for i in range(14):
    a=i*pi/7;w=r*m*(1+.075*cos(5*a)+.05*sin(3*a))
    row.append((x*(.65+.35*h)+w*cos(a),y+.85*w*sin(a),z*h+w*.08*sin(3*a)))
   rows.append(row)
  loft(rows,[23,24,25,26,25,24])
def horn():
 def limb(ps,r):
  path=[(x,y,z,r*(1-.32*i/(len(ps)-1))) for i,(x,y,z) in enumerate(ps)]
  end=V(ps[-1])+(V(ps[-1])-V(ps[-2])).normalized()*.035
  stalk(path+[(*end,.52*r)],[6]*(len(ps)-2)+[7,8],7)
 limb([(0,0,0),(.08,0,.44),(-.05,.01,.86),(.06,0,1.17),(.03,.02,1.5)],.122)
 for sign,h in [(-1,.35),(1,.24)]:
  limb([(.06,0,h),(.39*sign,.05,h+.24),(.52*sign,0,h+.56),(.72*sign,0,h+.72)],.092)
  limb([(.48*sign,.01,h+.49),(.42*sign,-.06,h+.78)],.067)
  limb([(.02,0,h+.65),(.22*sign,-.1,h+.87),(.25*sign,-.15,h+1.1)],.082)
 limb([(.04,0,.62),(-.16,-.24,.72),(-.26,-.39,.95)],.08)
def kelp(grass=False):
 for j in range(3):
  rows=[]
  for i,w in enumerate([.067,.09,.105,.102,.09,.079,.064,.042,.005]):
   q=i/8;x=(j-1)*(.21+q*.16)+.098*sin(7*q+j*1.9);z=q*[1.2,1.85,1.46][j];y=.12*cos(j*3+q*3)
   rows.append([(x+w*a,y+.032*d+.45*w*a*sin(6*q),z) for a,d in [(-1,0),(0,-1),(1,0),(0,1)]])
  loft(rows,[39]*4+[40]*4 if grass else [35,35,36,36,36,37,37,38])
def place(fun,x,y,z,s,rot=0):
 k=len(vs);fun()
 for i in range(k,len(vs)):
  a,d,h=vs[i];vs[i]=(x+s*(a*cos(rot)-d*sin(rot)),y+s*(a*sin(rot)+d*cos(rot)),z+s*h)
def reef():
 for rad,count in [(0,1),(2,10),(3.38,17)]:
  for i in range(count):
   a=i*2*pi/count; x=rad*cos(a);y=rad*.74*sin(a)
   r=2.3 if not rad else R(1,1.35) if rad==2 else R(.73,1.02)
   z=(1.63 if not rad else R(1.04,1.62) if rad==2 else R(.4,.91))
   col=20 if i%5==2 else 16+i%2
   loft([ring(x,y,h*z,r*m,r*m*.89,7,a) for h,m in [(0,1),(.85,.87),(1,.79)]],[col,col+1,col+2])
   if rad and i%3!=1:place([horn,lambda:sponge(True),lambda:kelp(True),plate,kelp][i%5],x,y,z-.07,R(.33,.59),R(-.4,.4))
 for s in (-1,1):
  place(plate,2.95*s,-1.35,.41,1.12);place(horn,3.65*s,.14,.38,.93)
  place(kelp,2.74*s,.93,.89,.94)
 place(plate,1.39,-2.59,.24,1.05);place(lambda:sponge(True),.47,-1.82,.81,.78)
def wood():
 for s in [-1,1]:
  for d in [-1,1]:
   stalk([(s*2.58,d*1.4,.46,.41),(s*2.16,d*1.3,1.44,.45),(s*1.68,d*1.05,1.92,.5),(s*.86,d*.72,2.19,.51),(s*.42,d*(.62-.24*s),2.8,.55),(-s*.06,d*(.68-.39*s),3.36+s*.19,.535),(-s*.76,d*(.68-.24*s),3.94+s*.26,.47),(-s*1.68,d*.76,4.36+s*.2,.37),(-s*2.5,d*1.04,4.65,.33),(-s*3.1,d*1.17,5.18,.26),(-s*3.4,d*1.24,5.8,.17)],2 if s*d>0 else 0,10)
   stalk([(s*1.44,d*.74,4.18,.29),(s*1.95,d*.97,4.94,.27),(s*2.1,d*1.15,5.66,.21),(s*1.86,d*1.32,6.4,.12)],2)
   stalk([(s*2.1,d*.78,4.56,.23),(s*3.35,d*.62,4.72,.22),(s*4.21,d*.54,5.53,.14)],0)
  stalk([(s*.4,.12,2.43,.54),(s*.55,.18,3.59,.5),(s*1.22,.12,4.43,.46),(s*1.48,.08,5.37,.39),(s*1.14,0,6.15,.29),(s*.41,0,6.95,.21)],0)
  stalk([(s*1.27,0,5.04,.3),(s*2.22,0,5.49,.28),(s*2.78,0,6.32,.2)],1)
  stalk([(s*.49,-.15,2.84,.35),(s*.93,-1.02,2.04,.31),(s*1.35,-1.63,1.66,.25),(s*1.74,-2.09,.65,.16)],2)
 stalk([(0,0,1,.87),(.14,0,2,.88),(-.15,0,3.25,.81),(0,0,4.8,.62),(0,0,6.8,.35)],4)
def bloom():
 for x,y,z,r in [(0,0,7.17,1.49)]+[(s*x,y,z,r) for s in (-1,1) for x,y,z,r in [(2.05,-.38,6.52,1.38),(3.96,-.28,5.53,1.11),(3.18,.96,5.99,1.09),(1.52,1.28,6.6,1.13),(1.97,-1.37,6.04,.76),(3.32,-1.29,5.68,.85)]]:
  for j in range(-1,2):
   for i in range(-2,3):
    for k in range(-2,3):
     f=(i*.42)**2+(k*.42)**2+(j*.67)**2
     if f>1.04 or (j==0 and f<.45):continue
     block(x+i*.425*r+R(-.045,.045),y+k*.425*r+R(-.045,.045),z+.405*r*j-.29*f+R(-.105,.105),r*R(.49,.59),r*R(.42,.56),rng.choice([5,6] if j<0 else [6,7,7,8] if not j else [7,8,8,9]))
def jewels():
 for s in [-1,1]:
  for x,y,z,l in [(2.3,-1.41,5.89,1.94),(3.04,-1.48,5.64,1.59),(3.58,-1.34,5.52,2.12),(4.09,-.92,5.4,1.68),(4.54,-.52,5.36,1.23),(2.62,1.36,5.94,2.15),(3.76,1.12,5.49,1.89)]:
   l*=R(.94,1.14);x*=s
   stalk([(x,y,z-l,.024),(x,y,z,.024)],13,5)
   for k in range(4):
    h=z-l+k*.347;r=.124 if k==0 else .073
    loft([ring(x,y,h+m*r,r*w,n=5) for m,w in [(-1.7,.015),(-.13,1),(1.65,.015)]],[15,14])
def heart():
 for j,(size,y,c) in enumerate([(1.22,-1.18,6),(1.08,-1.31,3),(.94,-1.45,11)]):
  rows=[]
  for k in range(32):
   a=-2*pi*k/32
   x=sin(a)**3;z=(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/16
   rows.append((x,z))
  loft([[(size*x*m,depth,5.32+size*z*m) for x,z in rows] for depth,m in [(y+.47,.73),(y+.14,1),(y,.9)]],[c,c,c])
 for j in range(-2,3):
  x=j*.33;z=5.74-abs(j)*.129
  stalk([(0,-1.52,4.49,.023),(x*.34,-1.58,4.91,.06),(x*.88,-1.60,z-.2,.124),(x,-1.59,z-.07,.105),(x,-1.58,z,.038)],12 if abs(j)<2 else 10)
def mesh(name,fn):
 reset();fn();m=b.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
 ob=b.data.objects.new(name,m);S.collection.objects.link(ob);m.materials.append(mat)
 uv=m.uv_layers.new(name='UVMap')
 for f,c in zip(m.polygons,cs):
  for j,i in enumerate(f.loop_indices):
   a=j*2*pi/len(f.vertices);uv.data[i].uv=((c%8+.5+.18*cos(a))/8,(c//8+.5+.18*sin(a))/8)
 return ob
library={'Heartbloom':[mesh(n,f) for n,f in [('Reef',reef),('Braid',wood),('Canopy',bloom),('Pendants',jewels),('Heart',heart)]]}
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
for j,ob in enumerate(list(library.values())[1:]):
 ob[0].location=(8+2.4*j,0,0)
S.world=b.data.worlds.new('Midnight');S.world.use_nodes=True
bg=S.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.31,.38,.64,1);bg.inputs[1].default_value=.83
S.render.engine='CYCLES';S.cycles.samples=48;S.cycles.max_bounces=3;S.cycles.use_denoising=False
S.render.film_transparent=True;S.use_nodes=True
nodes=S.node_tree.nodes;nodes.clear()
rl=nodes.new('CompositorNodeRLayers');mix=nodes.new('CompositorNodeAlphaOver');mix.inputs[1].default_value=(.005,.012,.045,1);out=nodes.new('CompositorNodeComposite')
S.node_tree.links.new(rl.outputs[0],mix.inputs[2]);S.node_tree.links.new(mix.outputs[0],out.inputs[0])
S.view_settings.view_transform='Khronos PBR Neutral'
def lamp(pos,w,color):
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=w;o.data.color=color;o.data.shape='DISK';o.data.size=6;o.rotation_euler=(V((0,0,4))-V(pos)).to_track_quat('-Z','Y').to_euler()
lamp((-5,-7,12),1450,(1,.83,.76));lamp((4,3,11),1900,(.82,.82,1));lamp((5,-6,6),620,(.8,.9,1))
b.ops.object.camera_add();cam=b.context.object;S.camera=cam;cam.data.type='ORTHO'
def camera(x,z,width,angle,tilt,w,h):
 off=V((sin(angle),-cos(angle),tilt))*19;cam.location=V((x,0,z))+off;cam.rotation_euler=(-off).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=width;S.render.resolution_x=w;S.render.resolution_y=h
def render(n):
 S.render.filepath=str(D/f'Previews/{n}.jpg');S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=95;b.ops.render.render(write_still=True)
camera(0,3.94,11.65,.055,.184,1320,1080)
b.ops.wm.save_as_mainfile(filepath=str(D/'Heartbloom.blend'),compress=True)
render('Heartbloom')
camera(0,3.94,12,pi+.44,.24,960,800);render('Reverse')
for group in list(library.values())[1:]:
 o=group[0];o.location.x-=11.6;o.location.y=-4
for o in library['Heartbloom']:o.hide_render=True
camera(0,.01,9.4,.015,.32,1560,510);render('Garden')
