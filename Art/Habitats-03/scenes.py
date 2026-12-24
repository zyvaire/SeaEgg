# Render a layout study with both collections. Place Heartbloom-01 next to Reef-02.
import bpy as b,math,random
from mathutils import Vector as V
from pathlib import Path
D=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(D/'Habitats03.blend'))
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
import sys
source=D.parent/'Reef-02/Reef02.blend'
if not source.exists():source=D.parent/'reef/Reef02.blend'
with b.data.libraries.load(str(source),link=False) as (a,c):c.objects=[n for n in a.objects if n.startswith(('Cliff','Arch1','Island','Rock','Sand'))]
for o in c.objects:lib.setdefault(o.name.split('_')[0],[]).append(o)
r=random.Random(75)
shot=sys.argv[-1]
if shot=='Ember':
 add('Caldera1',-3.6,6.7,-.22,1.11,.19)
 add('Caldera2',-9,1.12,-.27,1.1,1.12)
 add('Vent1',-4.36,.4,-.08,1.13)
 add('Vent2',4.6,.8,-.05,.95)
 add('Moon2',7.6,11,.26,1.46)
 add('Cliff5',5.8,16,-.42,3)
 add('Cliff6',13,9,-.26,2.31)
 for j in range(13):
  a=j*math.pi*2/13
  add('Rock0'+str(5+j%4),1.86*math.cos(a)-.36,1.31*math.sin(a)-.11,-.047,.48,r.random()*5)
 for x,y,k in [(-6.1,-3.11,1.25),(-3.95,-4.4,.58),(5.7,-3.1,1.04),(3.92,3.76,1.26),(-1.68,3.24,.64),(8,6,1)]:
  add('Bed2',x,y,0,k,r.uniform(-.24,.24))
 for j in range(10):
  x=r.choice([-1,1])*r.uniform(2.64,4.96);y=r.uniform(-4.55,2)
  add('Scallop' if j%2 else 'Grass',x,y,.02,.68,r.random()*6)
 for x,y in [(-4.36,.4),(4.6,.8)]:
  for j in range(7):
   b.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r.uniform(.038,.114),location=(x+r.uniform(-.25,.25),y,2+j*.31))
   hot=b.data.materials.new('Bubble');hot.use_nodes=True;e=hot.node_tree.nodes.get('Principled BSDF')
   e.inputs['Base Color'].default_value=(1,.18,.015,1);e.inputs['Emission Color'].default_value=(1,.27,.015,1);e.inputs['Emission Strength'].default_value=1.6;b.context.object.data.materials.append(hot)
elif shot=='Home':
 add('Tree',7.55,12.7,1.02,1.46,-.32)
 add('ShellGate',-6.75,10.4,-.08,.9)
 for j,x in enumerate([-25,-16,1,12,24]):add('Bluff'+str(j%3+1),x,18.2,-.24,1.24 if x in (-16,1) else 1.51)
 for j in range(3):add('Cliff'+str(j+2),4.6+j*3.47,12,-.41,.97)
 for s in [-1,1]:
  for j in range(4):add('Bluff'+str(1+j%3),s*16.6,-9+j*9,-.28,1.16,-s*1.57)
  for j in ([0,4] if s<0 else [0,2,3,4]):add('Bed1',s*(2.61+j*2.56),9.28,-.025,.67+.1*math.sin(j),.45*j)
  for j in range(7):
   for z in [6.6,-3.8]:
    if z>0 and s<0 and j in (2,3,4,5):continue
    x=s*(1.7+j*1.61);add('Post',x,z,0,.537)
    if j<6:add('Rail',x+s*.805,z,0,.537)
  add('Station',s*10,4.32,0,1.16)
  add('Clam',s*(10 if s<0 else 6.7),7.65,0,.76)
  add('Bed1',s*6.72,-6.89,0,1.27)
  add('Star',s*3.65,-6.24,0,.71)
  add('Grass',s*2.24,-3.97,0,.58)
else:
 add('Arch1',-.63,0,-.09,1)
 add('ShellGate',-.79,16,-.04,.93)
 for s in [-1,1]:
  for j in range(4):
   add('Bluff'+str(1+j%3),s*10.34,-6.4+j*8.6,-.28,1.1,-s*1.55)
   add('Bed1',s*(4.92+.57*math.sin(j)),-4.54+j*4.31,0,1.01,.5*j)
  add('Blossom',s*6.49,11.83,0,2.14)
  add('Bluff2',s*12.5,21.78,-.04,1.34)
  add('Island2',s*9.67,14.81,9.8,1)
  add('Scallop',s*2.9,-6.36,0,.72)
  add('Star',s*1.96,-2.4,0,.65,.48)
  add('PlateCoral',s*5.1,-6.5,0,1.91)
  add('Grass',s*3.08,-4.6,0,.71)
 add('TubeSponge',4.28,-3.65,0,2.62)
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
ramp.color_ramp.elements[0].color=(1,.87,.47,1);ramp.color_ramp.elements[1].color=(.78,.47,.213,1);ramp.color_ramp.elements[1].position=.055
link(ramp,0,nt.nodes.get('Principled BSDF'),'Base Color')
def light(pos,focus,power,tint,size):
 b.ops.object.light_add(type='AREA',location=pos);l=b.context.object;l.data.color=tint;l.data.energy=power;l.data.size=size
 l.rotation_euler=(V(focus)-V(pos)).to_track_quat('-Z','Y').to_euler()
light((-6,-4,14),(0,0,0),1870,(1,.85,.65),6)
light((5,6,12),(0,1,1),3500,(.47,.99,1),7)
light((0,10,13),(0,15,3),2400,(1,.78,.78),5)
light((2,-9,7),(0,-2,0),760,(.73,.9,1),6)
bg=S.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.23,.39,.76,1);bg.inputs[1].default_value=.87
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
e=node('Emission');link(ramp,0,e,0);e.inputs[1].default_value=.53
link(e,0,nt.nodes.get('Material Output'),0)
m=b.data.materials.new('Plankton');m.use_nodes=True;nt=m.node_tree;e=node('Emission');e.inputs[0].default_value=(.72,1,.95,1);e.inputs[1].default_value=4;link(e,0,nt.nodes.get('Material Output'),0)
for j in range(155):
 b.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=r.uniform(.007,.026),location=(r.uniform(-10,10),r.uniform(-4,17),r.uniform(1,10)));b.context.object.data.materials.append(m)
mist=S.world.mist_settings;mist.start=6;mist.depth=93;mist.falloff='LINEAR'
nt=S.node_tree;nt.nodes.clear();rl=nt.nodes.new('CompositorNodeRLayers');mix=nt.nodes.new('CompositorNodeMixRGB')
nt.links.new(rl.outputs['Mist'],mix.inputs[0]);nt.links.new(rl.outputs['Image'],mix.inputs[1]);mix.inputs[2].default_value=(.018,.62,.88,1)
out=nt.nodes.new('CompositorNodeComposite');nt.links.new(mix.outputs[0],out.inputs[0])
if shot=='Ember':
 cam.location=(1.65,-9.81,3.84);focus=(-.61,1,1.66)
 light((-2,-.3,5),(0,0,0),634,(1,.135,.025),4)
 light((4,-1,3),(3,1,0),242,(1,.24,.054),3)
elif shot=='Home':
 cam.location=(.12,-15.24,4.7);focus=(0,5,3.58)
else:
 cam.location=(1.8,-12.68,3.3);focus=(.13,1,3.48)
cam.rotation_euler=(V(focus)-cam.location).to_track_quat('-Z','Y').to_euler()
S.cycles.samples=39;S.render.resolution_x=1260;S.render.resolution_y=710;S.render.filepath=str(D/f'Previews/{shot}.jpg');S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=94
b.ops.render.render(write_still=True)
