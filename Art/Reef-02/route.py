# Render a layout study with both collections. Place Heartbloom-01 next to Reef-02.
import bpy as b,math,random
from mathutils import Vector as V
from pathlib import Path
D=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(D/'Reef02.blend'))
S=b.context.scene
lib={}
for o in list(S.objects):
 if o.type=='MESH':
  lib.setdefault(o.name.split('_')[0],[]).append(o)
  o.hide_render=True;o.hide_viewport=True
 elif o.type=='LIGHT':b.data.objects.remove(o,do_unlink=True)
source=D.parent/'Heartbloom-01/Heartbloom.blend'
if not source.exists():source=D.parent/'kit/Heartbloom.blend'
with b.data.libraries.load(str(source),link=False) as (a,c):
 c.objects=['Canopy','Pendants','Braid','Heart','Reef','PlateCoral','Kelp','TubeSponge','Staghorn']
for o in c.objects:lib.setdefault('Tree' if o.name in ['Canopy','Pendants','Braid','Heart','Reef'] else o.name,[]).append(o)
def add(n,x,y,z,k=1,turn=0):
 for o in lib[n]:
  v=o.copy();S.collection.objects.link(v);v.hide_render=False;v.hide_viewport=False;v.location=(x,y,z);v.scale=(k,)*3;v.rotation_euler.z=turn
add('Arch1',0,0,-.085,1.04)
add('Tree',-1.48,15.4,.02,.90)
add('Sand5',0,15,-.15,1.44)
add('Island2',-8,10,9,1.07,.55)
add('Island1',8,15,8.9,.79,-.45)
r=random.Random(91)
for s in [-1,1]:
 for i in range(7):
  x=s*(8.66+r.random()*2);y=-5+i*4.3
  add('Cliff'+str((i+(s+1)*2)%8+1),x,y,-.25,r.uniform(1.37,2.32),r.uniform(-.38,.38))
  add('Sand'+str(i%6+1),s*r.uniform(5.3,6.4),y+1,-.19,r.uniform(.92,1.34),r.uniform(-1,1))
  for j,n in enumerate(['Staghorn','Kelp','PlateCoral','TubeSponge','Rock02','Rock05']):
   add(n,s*r.uniform(3.3,4.95),y+2.6*r.random(),-.04,r.uniform(.55,1.42),r.uniform(-.4,.4))
 for j in range(5):
  add('Cliff'+str(j+1),s*(2+j*4),23+r.uniform(-1,2),-.1,r.uniform(1.5,2.54),.28)
 for j in range(16):
  add('Rock%02d'%r.randint(1,12),s*r.uniform(2.26,3.76),r.uniform(-7,7),-.03,r.uniform(.1,.48),r.random()*6)
add('PlateCoral',-3.7,-6,.02,1.44)
add('Kelp',-4.9,-5.41,.02,1.75)
add('TubeSponge',3.83,-5.46,.02,1.36)
add('Staghorn',3.49,-6.1,.02,1.01)
add('Rock01',-2.9,-6.38,-.04,.7)
add('Rock04',3.04,-6.41,-.06,.81)
b.ops.mesh.primitive_plane_add(size=150,location=(0,0,0))
m=b.data.materials.new('Sand');m.use_nodes=True;b.context.object.data.materials.append(m)
nt=m.node_tree
def node(t):return nt.nodes.new('ShaderNode'+t)
def link(a,x,c,y):nt.links.new(a.outputs[x],c.inputs[y])
coord=node('TexCoord');tex=node('TexVoronoi');tex.feature='DISTANCE_TO_EDGE';tex.inputs['Scale'].default_value=1.13
noise=node('TexNoise');noise.inputs['Scale'].default_value=.93
vec=node('VectorMath');vec.operation='ADD'
link(coord,'Object',noise,0);link(coord,'Object',vec,0);link(noise,'Color',vec,1);link(vec,0,tex,0)
ramp=node('ValToRGB');link(tex,0,ramp,0)
ramp.color_ramp.elements[0].color=(1,.87,.47,1);ramp.color_ramp.elements[1].color=(.76,.455,.234,1);ramp.color_ramp.elements[1].position=.055
link(ramp,0,nt.nodes.get('Principled BSDF'),'Base Color')
def light(pos,focus,power,tint,size):
 b.ops.object.light_add(type='AREA',location=pos);l=b.context.object;l.data.color=tint;l.data.energy=power;l.data.size=size
 l.rotation_euler=(V(focus)-V(pos)).to_track_quat('-Z','Y').to_euler()
light((-6,-4,14),(0,0,0),1870,(1,.85,.65),6)
light((5,6,12),(0,1,1),3500,(.47,.99,1),7)
light((0,10,13),(0,15,3),2400,(1,.78,.78),5)
light((2,-9,7),(0,-2,0),760,(.73,.9,1),6)
bg=S.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.34,.55,.93,1);bg.inputs[1].default_value=.87
cam=S.camera;cam.data.type='PERSP';cam.data.lens=24
cam.location=(.17,-13.3,3.48);cam.rotation_euler=(V((0,1,4.34))-cam.location).to_track_quat('-Z','Y').to_euler()
S.view_layers[0].use_pass_mist=True
# Refracted surface bands and distant specks in the Blender lighting study.
b.ops.mesh.primitive_plane_add(size=140,location=(0,0,13.8))
m=b.data.materials.new('Surface');m.use_nodes=True;b.context.object.data.materials.append(m);b.context.object.visible_shadow=False
nt=m.node_tree
coord=node('TexCoord');tex=node('TexVoronoi');tex.feature='DISTANCE_TO_EDGE';tex.inputs['Scale'].default_value=.28
noise=node('TexNoise');noise.inputs['Scale'].default_value=.38
vec=node('VectorMath');vec.operation='ADD';link(coord,'Object',noise,0);link(coord,'Object',vec,0);link(noise,'Color',vec,1);link(vec,0,tex,0)
ramp=node('ValToRGB');link(tex,0,ramp,0)
ramp.color_ramp.elements[0].color=(.49,1,.98,1);ramp.color_ramp.elements[1].color=(.015,.67,.85,1);ramp.color_ramp.elements[1].position=.033
e=node('Emission');link(ramp,0,e,0);e.inputs[1].default_value=2
link(e,0,nt.nodes.get('Material Output'),0)
m=b.data.materials.new('Plankton');m.use_nodes=True;nt=m.node_tree;e=node('Emission');e.inputs[0].default_value=(.72,1,.95,1);e.inputs[1].default_value=4;link(e,0,nt.nodes.get('Material Output'),0)
for j in range(155):
 b.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=r.uniform(.007,.026),location=(r.uniform(-10,10),r.uniform(-4,17),r.uniform(1,10)));b.context.object.data.materials.append(m)
mist=S.world.mist_settings;mist.start=6;mist.depth=55;mist.falloff='LINEAR'
nt=S.node_tree;nt.nodes.clear();rl=nt.nodes.new('CompositorNodeRLayers');mix=nt.nodes.new('CompositorNodeMixRGB')
nt.links.new(rl.outputs['Mist'],mix.inputs[0]);nt.links.new(rl.outputs['Image'],mix.inputs[1]);mix.inputs[2].default_value=(.018,.62,.88,1)
out=nt.nodes.new('CompositorNodeComposite');nt.links.new(mix.outputs[0],out.inputs[0])
S.cycles.samples=60;S.render.resolution_x=1500;S.render.resolution_y=850;S.render.filepath=str(D/'Previews/Route.jpg');S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=94
b.ops.render.render(write_still=True)
