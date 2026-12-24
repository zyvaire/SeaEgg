import os
import bpy as b,bmesh,random
from math import *
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
def begin(name,colors):
 global mat,verts,faces,cols
 verts=[];faces=[];cols=[]
 im=b.data.images.new(name,64,64,alpha=False)
 im.pixels[:]=[v for y in range(64) for x in range(64) for v in [*[int(colors[x//16+y//16*4][i:i+2],16)/255 for i in (0,2,4)],1]]
 im.filepath_raw=str(P/(name+'.png'));im.file_format='PNG';im.save();im.pack()
 mat=b.data.materials.new(name);mat.use_nodes=True
 t=mat.node_tree;tex=t.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-460,350)
 bs=t.nodes.get('Principled BSDF');t.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.35
def add(p):verts.append(p);return len(verts)-1
def face(f,c):faces.append(f);cols.append(c)
def join(r,q,cs):
 for i in range(len(r)):face((r[i-1],r[i],q[i],q[i-1]),cs[i%len(cs)])
def finish(name,loc):
 me=b.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 o=b.data.objects.new(name,me);s.collection.objects.link(o);me.materials.append(mat)
 uv=me.uv_layers.new()
 for f,c in zip(me.polygons,cols):
  for i in f.loop_indices:uv.data[i].uv=((c%4+.5)/4,(c//4+.5)/4)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
 assert all(e.is_manifold for e in bm.edges)
 bm.to_mesh(me);bm.free();me.calc_loop_triangles()
 print(name,len(me.loop_triangles),o.dimensions)
 b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
 b.ops.export_scene.gltf(filepath=str(P/(name+'.glb')),use_selection=True,export_animations=False,export_normals=True)
base='07091b 141934 252f51 3e5074 849bbb 080313 fff5cd b1c8dd 570f23 b61218 ff3904 ff8b0a ffe064 fffdda 6d3344 344266'
for skin,pal in {
 'Golden':'24100c 48200c 773009 a3540f e19c2b 080313 fff5cd ffd580 632408 b34806 ffa800 ffda28 fff171 fffdda cb6f1c 82441a',
 'Silver':'0e1428 252c46 415477 788eae b1d1ef 080313 fff5cd b1c8dd 14435f 1467a1 14b8ff 62edff c6fdff ffffff 4992b8 445c8b',
 'Diamond':'041136 08275e 104cb8 1793ff 8bfcff 080313 fff5cd b1c8dd 214086 0883bb 03ffe6 42fffc 9bffef ffffff 325eda 2668ad',
 'Abyssal':'100522 250e4d 411585 7829b5 c976ff 080313 fff5cd dba3ff 660574 a8108f fe20bc ff72ec ffc3ff ffffff 740890 411378',
 'Rainbow':'130e47 242381 5b25b7 2c9bff f8e538 080313 fff5cd 6effe8 960878 f61274 ff612f ffe43b 79ff76 ffffff f400a2 07b5d6'
}.items():begin('Riftfang'+skin,pal.split())
begin('RiftfangEgg',base.split())
N=64
for j in range(33):
 u=j/32;z0=-1.25*cos(pi*u)
 row=[];cs=[]
 for i in range(N):
  a=tau*i/N;v=i%16;d=min(v,16-v)
  r=.99*sin(pi*u)*(1+.17*cos(pi*u))
  shoulder=max(0,1-d/3)**1.3*exp(-((j-24)/2.7)**2)
  r=max(.042,r)*(1+.022*cos(8*a)+.032*cos(4*a))+shoulder*.388
  z=z0+(.077*cos(4*a)+.043*cos(8*a))*sin(pi*u)**2+.658*shoulder
  row.append(add((r*cos(a),r*sin(a),z)))
  g=(i-1)%16
  c=[2,3,2,2,1,1,2,2,1,2,2,1,1,2,3,2][g]
  if j in [5,6,7,23,24,25]:c=[1,3,2][j%3]
  if j in [8,21]:c=9 if g in (0,1,14,15) else 10
  if j in [9,22]:c=0
  if 10<=j<=20:
   f=g-round(2*cos((j-15)*pi/8))+(1 if j in [11,12,18] else 0)
   if f in [2,6,10]:c=0
   if f in [3,7,11]:c=10 if j in [10,20] else 11 if abs(j-15)>1 else 12
   if f in [4,8,12]:c=3
  if j>=24:
   if min(g,15-g)<2:c=11 if j==24 else 9 if j<26 else 10
   if j>=29:c=10 if j==29 else 11 if j<32 else 12
  if j in [13,16,18] and g in [5,6,7,8]:c=10
  if j<=4:c=0 if j%2 else 8
  cs.append(c)
 if j:join(last,row,cs)
 else:face(row,0)
 last=row
face(row,13)
finish('RiftfangEgg',(0,0,0))
b.context.preferences.filepaths.save_version=0
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':
  v=a.spaces.active;v.shading.color_type='TEXTURE';v.overlay.show_overlays=False;v.region_3d.view_distance=4
b.ops.wm.save_as_mainfile(filepath=str(P/'RiftfangEgg.blend'),compress=True)
exec((P/"heat.py").read_text())
lava(b.data.objects["RiftfangEgg"].data.materials[0])
s=b.context.scene;s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('S',4));s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_x=int(os.getenv('W',960));s.render.resolution_y=s.render.resolution_x
s.world=b.data.worlds.new('Ocean');s.world.use_nodes=True;bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.48,.73,1,1);bg.inputs[1].default_value=.83
s.view_settings.view_transform='Standard'
look=V((1,-.88,-.24)).normalized()
b.ops.object.camera_add(location=-look*40+V((0,0,0)));cam=b.context.object;cam.rotation_euler=look.to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=4.5;s.camera=cam
for ray,power,col in [((.8,-.55,-.93),2.25,(1,.91,.79)),((-.9,.4,-.3),2.9,(1,.36,.14))]:
 b.ops.object.light_add(type='SUN');o=b.context.object;o.data.energy=power;o.data.color=col;o.rotation_euler=V(ray).to_track_quat('-Z','Y').to_euler();o.data.angle=.35
b.ops.mesh.primitive_plane_add(size=1,location=look*12);o=b.context.object;o.rotation_euler=cam.rotation_euler;o.scale=(6,5,1)
m=b.data.materials.new('Sea');m.use_nodes=True;t=m.node_tree;e=t.nodes.new('ShaderNodeEmission');t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0]);o.data.materials.append(m)
tx=t.nodes.new('ShaderNodeTexCoord');d=t.nodes.new('ShaderNodeVectorMath');d.operation='DISTANCE';d.inputs[1].default_value=(.44,1,.5);t.links.new(tx.outputs['Generated'],d.inputs[0])
m=t.nodes.new('ShaderNodeMixRGB');m.inputs[1].default_value=(.014,.105,.188,1);m.inputs[2].default_value=(.003,.009,.032,1);t.links.new(d.outputs['Value'],m.inputs[0]);t.links.new(m.outputs[0],e.inputs[0]);o.visible_diffuse=False;o.visible_shadow=False;o.visible_glossy=False
s.render.filepath=str(P.parents[2]/'Riftfang-Egg.png');b.ops.render.render(write_still=True)
