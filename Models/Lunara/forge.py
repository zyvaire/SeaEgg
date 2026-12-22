# Run with Blender 4.3 in background. Local +Y is aft, local Z is up.
import bpy as b, bmesh, os, json
from pathlib import Path
from math import *
from mathutils import Vector as V
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.fps=24;s.frame_start=1;s.frame_end=96
colors='110d32 21134c 352075 4c2ba4 6336ce 854afa ac70ff d6b6ff 373d9d 575ddb 878bff b2c9ff 1077ae 1de4f5 97ffff edfeff fff4e2 e6d3ec b38160 e17914 ffb715 ffea70 130c26 8e1f54 ff6582 0e173c 10226d 209eff 6d18a1 eb62fb ffd8ff ffffff'.split()
def rgba(c):return [int(c[i:i+2],16)/255 for i in (0,2,4)]+[1.]
im=b.data.images.new('LunaraAtlas',width=256,height=128,alpha=False)
im.pixels[:]=[v for y in range(128) for x in range(256) for v in rgba(colors[x//32+y//32*8])]
im.filepath_raw=str(P/'LunaraAtlas.png');im.file_format='PNG';im.save();im.pack()
mat=b.data.materials.new('Lunara');mat.use_nodes=True
nt=mat.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-480,240)
bs=nt.nodes.get('Principled BSDF');nt.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.55
obs={};spec={};TAU=2*pi
def start(key,p):
 global verts,faces,cols,name,pivot
 name=key;pivot=V(p);verts=[];faces=[];cols=[]
def face(ids,c):
 faces.append(ids);cols.append(c)
def mesh(parent=None):
 me=b.data.meshes.new(name);me.from_pydata([V(x)-pivot for x in verts],[],faces);me.update()
 uv=me.uv_layers.new()
 for p,c in zip(me.polygons,cols):
  for j in p.loop_indices:uv.data[j].uv=((c%8+.5)/8,(c//8+.5)/4)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free();me.update()
 me.materials.append(mat);o=b.data.objects.new(name,me);s.collection.objects.link(o);o.location=pivot
 if parent:o.parent=obs[parent];o.location-=V(spec[parent]['blender'])
 obs[name]=o
 spec[name]=dict(parent=parent,blender=list(pivot),hingeXYZ=[pivot.x,pivot.z,-pivot.y],triangles=sum(len(p.vertices)-2 for p in me.polygons))
 return o
def loft(rows,n,c):
 # rings of elliptical sections (centre, two radius vectors)
 base=len(verts)
 for i,(p,u,v) in enumerate(rows):
  for j in range(n):
   a=TAU*j/n;verts.append(V(p)+V(u)*cos(a)+V(v)*sin(a))
  if i:
   for j in range(n):
    a=base+(i-1)*n+j;d=base+(i-1)*n+(j+1)%n
    face([a,d,d+n,a+n],c(i-1,j) if callable(c) else c)
 for k in [0,len(rows)-1]:
  face([base+k*n+j for j in range(n)],c(max(0,k-1),0) if callable(c) else c)
def oval(p,r,c,n=10,rot=0):
 x,y,z=p;a,h,d=r
 loft([((x,y+h*sin(t),z),(a*cos(t)*cos(rot),0,a*cos(t)*sin(rot)),(-d*cos(t)*sin(rot),0,d*cos(t)*cos(rot))) for t in [-1.46,-.76,0,.76,1.46]],n,c)
def tube(path,widths,c,n=8,flat=1,ref=(0,1,0)):
 rows=[]
 for i,(p,w) in enumerate(zip(path,widths)):
  ax=(V(path[min(i+1,len(path)-1)])-V(path[max(i-1,0)])).normalized()
  u=ax.cross(V(ref)).normalized();v=ax.cross(u)
  rows.append((p,u*w,v*w*flat))
 loft(rows,n,c)
def blade(p,q,w,h,c,side=(0,1,0)):
 axis=V(q)-V(p);norm=axis.cross(V(side)).normalized()
 if norm.z<0:norm=-norm
 cross=norm.cross(axis.normalized())
 loft([(V(p)+axis*t+norm*(h*f*.32),cross*(w*f),norm*(h*f)) for t,f in [(0,.55),(.3,1),(.65,.72),(1,.025)]],6,lambda i,j:c[min(i,len(c)-1)] if isinstance(c,list) else c)
start('Body',(0,0,0))
loft([((0,y,z),(x,0,0),(0,0,h))for y,x,h,z in [(-4.1,1.6,.55,-.18),(-3.75,3,1.4,0),(-2.65,4.1,2.05,.05),(-.6,4.9,2.35,.08),(1.55,4.3,2.05,.08),(3.8,2.9,1.4,.02),(5.3,1.48,.88,0),(6,1,.65,0)]],20,lambda i,j: (16 if j>=11 and j<=18 else 17 if j>=10 else [3,4,4,5,5,5,5,4,4,3][j]))
# smile recessed in ivory muzzle
def smile(z,h,y,c,width):
 loft([((width*t,y+.41*t*t,z+.51*t*t),(0,.115*(1.02-t*t),0),(0,0,h*(1.02-t*t))) for t in [i/5 for i in range(-5,6)]],8,c)
smile(-.39,.68,-4.07,16,1.9);smile(-.36,.43,-4.20,22,1.58);smile(-.58,.135,-4.29,24,.88)
for k in [-1,1]:
 for x,y,z,w,h,d,c in [(2.03,-3.84,.29,1.14,.3,.79,0),(2.03,-4.07,.29,.81,.18,.59,12),(2.03,-4.17,.29,.69,.14,.5,13),(1.89,-4.29,.32,.24,.07,.4,25),(1.77,-4.36,.5,.13,.04,.13,31)]:
  oval((k*x,y,z),(w,h,d),c,12,.35*k)
 for i in range(3):
  blade((k*(.23+i*.48),-4.49+i*.12,.51+i*.29),(k*(3.73+i*.29),-4.04+i*.46,1.68+i*.42),.55,.45,[3+i,4+i,6+i],(0,1,0))
 for i in range(3):
  blade((k*2.36,-3.38+i*.26,-.56+i*.31),(k*(4.17+i*.29),-3.32+i*.35,-.59+i*.40),.64,.37, [9,10,11])
 # curling cephalic fins, cuffs
 path=[(k*x,y,z) for x,y,z in [(2.7,-2.4,-.62),(3.35,-3.35,-.98),(3.87,-4,-1.51),(4,-4.51,-2.19),(3.85,-4.9,-2.93),(3.45,-5.13,-3.48),(2.87,-5.18,-3.83)]]
 tube(path,[.94,.97,.88,.76,.56,.42,.034],lambda i,j:16 if j in ([0,1,7] if k==1 else [3,4,5]) else 4 if i<4 else 6,12)
 for t,r in [(2,.95),(3,.8)]:
  v=V(path[t]);a=(V(path[t+1])-V(path[t-1])).normalized()
  tube([v+a*d for d in [-.22,-.14,.14,.22]],[r,r+.1,r+.1,r],lambda i,j:[19,20,21][i],12)
  oval(v+V((0,-r-.07,0)),(.15,.08,.15),21,6)
 for i in range(5):
  y=-2.2+i*1.4;w=1-i*.11
  for j in range(3):
   x=(.3+j*1.22)*w
   z=(1.83-.22*j*j)*w+.32
   blade((k*x,y,z),(k*(x+1.2*w),y+2.5*w,z+1.25*w),1.02*w,.5*w,[3+j,5+j%2,6],(1,0,0))
# crescent diadem & faceted gem
tube([(1.54*sin(a),-4.52+.61*(1-cos(a)),1.02+1.3*(1-cos(a)))for a in [i*.17 for i in range(-13,14)]],[.36*(1-abs(i/13)**2)+.024 for i in range(-13,14)],lambda i,j:21 if j in (4,5) else 19 if j in (0,1) else 20,8)
loft([((0,y,1.99),(r,0,0),(0,0,r*1.15)) for y,r in [(-3.41,.48),(-4.19,.86),(-4.69,.47),(-4.78,.13)]],6,lambda i,j:[12,13,14,13,27,12][(i+j)%6])
mesh()
# wing plates, hinged at shoulder and wrist
for k,side in [(-1,'L'),(1,'R')]:
 def wing(t):
  return (k*(3+12*t),.05+2*t+1.3*t*t,-.05+.95*t+4.3*t**5,4.38*(1-t)**.66+.06,1.3*(1-t)**.7+.025)
 def plate(t,q,z):
  x,y,a,w,h=wing(t);return (x,y+q*w,a+h*(max(0,1-q*q)**.5)*z)
 for idx,(lo,hi) in enumerate([(0,.565),(.49,1)]):
  key=side+['Wing','Tip'][idx]
  start(key,wing(lo)[:3])
  loft([((x,y,z),(0,w,0),(0,0,h)) for x,y,z,w,h in [wing(lo+(hi-lo)*i/9)for i in range(10)]],12,lambda i,j:14 if idx and i>=7 else (13 if j in [5,6] else 11 if j>6 else 2))
  for j,q in enumerate([-.82,-.46,-.04,.39,.76]):
   for i in range(3):
    t=lo+i*.144+.026*(j%2)
    end=min(.998,t+.26+.035*j)
    if idx and i==2:end=.993-j*.019
    w=wing(t)[3]
    p=plate(t,q,.93);v=V(plate(end,q+.09,1.06));v.z+=.93+.22*j
    if j==0:v.y-=.46
    c=[[8,10,14],[2,3,5],[3,5,6],[2,4,5],[8,9,11]][j]
    blade(p,v,w*.32+.16,.52*(1-.46*t),c)
    if j in [1,2,3] and t<.78:
     a=V(p).lerp(v,.34);a.z+=.65*(1-.46*t)
     tube([a,a+V((0,0,.099))],[.174,.15],c[1],8,1,(1,0,0))
  mesh('Body' if not idx else side+'Wing')
# independent tail links
for i in range(3):
 def tail(t):return (0,5.05+12*t,1.65*t*t)
 start('Tail'+str(i+1),tail(i/3))
 ts=[i/3+j/12 for j in range(5)]
 tube([tail(t) for t in ts],[.86*(1-t)**2+.135 for t in ts],3,9,1,(1,0,0))
 for t in ts[:-1]:
  x,y,z=tail(t);r=1-t
  blade((0,y,z+.5*r*r),(0,y+1.55,z+.29+1.13*r),.49*r+.09,.31*r+.06,[4,6,11],(1,0,0))
 if i==2:
  for k in (-1,1):blade((0,15.63,1.19),(k*1.24,18.6,2.35),.51,.26,[12,13,14],(1,0,0))
 mesh('Body' if not i else 'Tail'+str(i))
def export(key,objs):
 b.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 b.ops.export_scene.gltf(filepath=str(P/(key+'.glb')),use_selection=True,export_format='GLB',export_animations=False,export_yup=True,export_image_format='AUTO')
export('Lunara',list(obs.values()))
start('MoonHalo',(0,0,0))
tube([(sin(a)*5,0,-cos(a)*5)for a in [i*.1 for i in range(-24,25)]],[.03+.68*(1-abs(i/24)**2)for i in range(-24,25)],lambda i,j:[6,7,30,7,5,29,6,7][j],8)
halo=mesh();export('MoonHalo',[halo]);halo.hide_render=True;halo.hide_set(True)
start('Satellite',(0,0,0))
loft([((0,0,z),(r,0,0),(0,r,0)) for z,r in [(-1,.01),(-.2,.49),(.18,.55),(1,.01)]],6,lambda i,j:[6,29,7,5,29,30][(i+j)%6])
tube([(.8*cos(a),.8*sin(a),.18*sin(a)) for a in [j*pi/12 for j in range(25)]],[.031]*25,30,4,1,(0,0,1))
sat=mesh();export('Satellite',[sat]);sat.hide_render=True;sat.hide_set(True)
(P/'rig.json').write_text(json.dumps(spec,indent=2))
for key,o in obs.items():
 if key in ['Satellite','MoonHalo']:continue
 for f in range(1,98,4):
  a=(f-1)*TAU/96
  if key=='Body':o.location.z=.29*sin(a)
  elif key[0] in 'LR':o.rotation_euler.y=(1 if key[0]=='L' else -1)*(.14*sin(a) if key.endswith('Wing') else .20*sin(a-.82))
  else:o.rotation_euler.z=.145*sin(a-1.1*int(key[-1]))
  o.keyframe_insert(data_path='location' if key=='Body' else 'rotation_euler',frame=f)
s.frame_set(1)
s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('SAMPLES',5));s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_x=int(os.getenv('WIDTH',1000));s.render.resolution_y=int(s.render.resolution_x*.532);s.render.resolution_percentage=100
s.world=b.data.worlds.new('Twilight');s.world.use_nodes=True
bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.35,.52,.85,1);bg.inputs[1].default_value=.82
s.view_settings.view_transform='Standard'
for ray,power,col in [((.3,1,-.75),2.35,(1,.91,.76)),((-.6,-.9,-.26),3,(.39,.91,1))]:
 b.ops.object.light_add(type='SUN');o=b.context.object;o.data.energy=power;o.data.color=col;o.rotation_euler=V(ray).to_track_quat('-Z','Y').to_euler();o.data.angle=.25
b.ops.object.camera_add(location=(7,-43,14));cam=b.context.object;cam.rotation_euler=(V((0,0,1.3))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=34;s.camera=cam
b.ops.mesh.primitive_plane_add(size=400,location=(0,0,-6))
floor=b.context.object;floor.name='Backdrop'
m=b.data.materials.new('Deep sea');m.diffuse_color=(.009,.105,.165,1);floor.data.materials.append(m)
b.ops.object.select_all(action='DESELECT');b.context.view_layer.objects.active=obs['Body'];obs['Body'].select_set(True)
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':
  a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.shading.color_type='TEXTURE';a.spaces.active.overlay.show_overlays=False
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(P/'Lunara.blend'),compress=True)
s.render.filepath=str(P/'Lunara.png');b.ops.render.render(write_still=True)
