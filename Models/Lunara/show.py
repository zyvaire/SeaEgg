# Blender showcase of the actual animated mesh plus concept orbit curves.
import bpy as b, math, os
from mathutils import Vector as V
from math import pi,cos,sin
from pathlib import Path
P=Path(__file__).resolve().parent
s=b.context.scene;cam=s.camera
cam.location=(6,-46,11);cam.rotation_euler=(V((0,0,1.6))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=40
b.data.objects['Backdrop'].data.materials[0].diffuse_color=(.009,.018,.068,1)
def glow(color,light):
 m=b.data.materials.new('Light');m.use_nodes=True;nt=m.node_tree
 e=nt.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*color,1);e.inputs[1].default_value=light;nt.links.new(e.outputs[0],nt.nodes['Material Output'].inputs[0]);return m
violet=glow((.55,.06,1),3);cyan=glow((.09,.85,1),3);pink=glow((.85,.22,1),3)
def reveal(key):
 o=b.data.objects[key];o.hide_render=False;o.hide_set(False);return o
h=reveal('MoonHalo');h.location=(-2.5,8,2.72);h.rotation_euler.y=-.55;h.scale=(1.08,)*3;h.data.materials[0]=violet
def track(t,n=0):
 return (18.1*cos(t),9*sin(t),1.89+3.94*sin(t)+1.45*cos(t)+n*.48*sin(4*t))
for j in [-1,0,1]:
 data=b.data.curves.new('Current','CURVE');data.dimensions='3D';data.bevel_depth=.088 if j==0 else .036;data.bevel_resolution=1
 path=data.splines.new('POLY');path.points.add(191)
 for i,p in enumerate(path.points):
  t=2*pi*i/192;p.co=(*track(t,j),1);p.radius=.95+.61*sin(5*t+j)
 path.use_cyclic_u=True
 o=b.data.objects.new('Current',data);s.collection.objects.link(o);o.data.materials.append([cyan,violet,pink][j+1])
sat=reveal('Satellite')
sat.data.materials[0]=pink;
for poly in sat.data.polygons:poly.material_index=0
sat.data.materials.append(b.data.materials['Lunara'])
for poly in sat.data.polygons[:20]:poly.material_index=1
for i in range(6):
 o=sat if not i else sat.copy()
 if i:s.collection.objects.link(o);o.animation_data_clear()
 for f in range(1,98,4):
  t=2*pi*(i/6+(f-1)/576)+.34
  o.location=track(t);o.rotation_euler.z=6*t;o.keyframe_insert(data_path='location',frame=f);o.keyframe_insert(data_path='rotation_euler',frame=f)
for x in [-12,12,0]:
 b.ops.object.light_add(type='POINT',location=(x,0,-2.5));o=b.context.object;o.data.energy=450;o.data.color=(.42,.09,1);o.data.shadow_soft_size=2
s.use_nodes=True;tree=s.node_tree;tree.nodes.clear()
src=tree.nodes.new('CompositorNodeRLayers');g=tree.nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.quality='HIGH';g.threshold=1.4;g.size=7
tree.links.new(src.outputs['Image'],g.inputs[0]);tree.links.new(g.outputs[0],tree.nodes.new('CompositorNodeComposite').inputs[0])
s.frame_set(9)
s.cycles.samples=int(os.getenv('SAMPLES',5))
s.render.filepath=str(P/'Orbit.png')
if not os.getenv("MOVIE"):b.ops.render.render(write_still=True)
if os.getenv('MOVIE'):
 s.render.resolution_x=800;s.render.resolution_y=426;s.cycles.samples=4;s.frame_step=2
 s.render.filepath=str(P.parents[2]/'lunarframes'/'');s.render.filepath+='/'
 b.ops.render.render(animation=True)
