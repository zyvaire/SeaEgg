# Staged catalog and animation. Link local animated sources into a new scene.
import bpy as b,json,os
from pathlib import Path
from math import *
from mathutils import Vector as V
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('SAMPLES',4));s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_x=int(os.getenv('WIDTH',1200));s.render.resolution_y=round(s.render.resolution_x*.72/2)*2
s.world=b.data.worlds.new('Ocean');s.world.use_nodes=True;bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.62,.84,1,1);bg.inputs[1].default_value=.91
s.view_settings.view_transform='Standard'
b.ops.object.camera_add(location=(0,-60,0));cam=b.context.object;cam.rotation_euler.x=pi/2;cam.data.type='ORTHO';cam.data.ortho_scale=30;s.camera=cam
for ray,power,col in [((.36,.8,-.93),2.15,(1,.91,.83)),((-.65,-.85,-.41),3.25,(.34,.85,1))]:
 b.ops.object.light_add(type='SUN');o=b.context.object;o.data.energy=power;o.data.color=col;o.rotation_euler=V(ray).to_track_quat('-Z','Y').to_euler();o.data.angle=.42
def rgb(c):return [((int(c[i:i+2],16)/255)**2.2)for i in [0,2,4]]+[1]
def shader(o,c,grad=None):
 m=b.data.materials.new(c);m.use_nodes=True;t=m.node_tree;e=t.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=rgb(c);t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0]);o.data.materials.append(m)
 if grad:
  tx=t.nodes.new('ShaderNodeTexCoord');d=t.nodes.new('ShaderNodeVectorMath');d.operation='DISTANCE';d.inputs[1].default_value=(.5,.6,.5);t.links.new(tx.outputs['Generated'],d.inputs[0])
  m=t.nodes.new('ShaderNodeMixRGB');m.inputs[1].default_value=rgb(grad);m.inputs[2].default_value=rgb(c);t.links.new(d.outputs['Value'],m.inputs[0]);t.links.new(m.outputs[0],e.inputs[0])
 o.visible_diffuse=False;o.visible_shadow=False;o.visible_glossy=False
def panel(x,z,w,h,c,y=7,g=None):
 b.ops.mesh.primitive_plane_add(size=1,location=(x,y,z));o=b.context.object;o.rotation_euler.x=pi/2;o.scale=(w,h,1);shader(o,c,g)
font=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
def label(x,z,size,t,c='f3f8fc',align='LEFT'):
 b.ops.object.text_add(location=(x,-9,z));o=b.context.object;o.rotation_euler.x=pi/2;o.data.body=t;o.data.size=size;o.data.font=font;o.data.align_x=align;shader(o,c)
panel(0,0,32,23,'061723',10)
label(-14.45,9.22,1.1,'Reef Seven')
label(14.45,9.45,.41,'S E A E G G     /     C R E A T U R E S      +      M O T I O N','83ddda','RIGHT')
names=['SunnyPuff','Clownfish','Butterflyfish','Sea Turtle','Stingray','Royal Puffer','Crystal Puffer']
for i,(key,info) in enumerate(json.loads((P/'rig.json').read_text()).items()):
 w=7.1 if i<4 else 9.5;x=(i-1.5)*7.27 if i<4 else (i-5)*9.69
 z=4.35 if i<4 else -5.34
 panel(x,z,w,9.52,'0b2336',7,['1a5661','175476','30335c','164d53','1b4276','304264','412c67'][i])
 label(x-w/2+.31,z-4.23,.578,names[i])
 label(x-w/2+.31,z-3.52,.28,['COMMON','COMMON','UNCOMMON','RARE','EPIC','LEGENDARY','MYTHICAL'][i],['90d4d1','90d4d1','93efbb','53d4ff','c7adff','ffda75','f597eb'][i])
 with b.data.libraries.load(str(P/(key+'.blend')))as (a,d):d.objects=a.objects
 objs=d.objects
 for o in objs:s.collection.objects.link(o)
 b.ops.object.empty_add();p=b.context.object
 for o in objs:
  if o.parent is None:o.parent=p
 ang=[.44,-.86,.21,-.59,.32,-.4,.36][i]
 p.rotation_euler=(-[.18,.18,.17,.43,.52,.2,.21][i],0,pi+ang)
 s.frame_set(1);b.context.view_layer.update()
 pts=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
 bounds=[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)]
 f=min((w-.62)/(bounds[0][1]-bounds[0][0]),7.12/(bounds[2][1]-bounds[2][0]))
 p.scale=[f]*3;p.location=V((x,0,z+.5))-V([sum(a)*.5 for a in bounds])*f
 for j in range(1,98,4):
  p.rotation_euler.z=pi+ang+.205*sin(2*pi*(j-1)/96)
  p.keyframe_insert(data_path='rotation_euler',frame=j)
label(-14.45,-10.49,.30,'BLENDER    /    ARTICULATED MODELS     •     INDIVIDUALLY SCALED','7abbbb')
s.frame_set(1)
if os.getenv('MOVIE'):
 s.frame_start=1;s.frame_end=96;s.frame_step=2;s.render.filepath=str(P.parents[2]/'reef7frames')+'/';b.ops.render.render(animation=True)
else:
 s.render.filepath=str(P.parents[2]/'Reef-Seven.png');b.ops.render.render(write_still=True)
