import bpy as b,os
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(P/'Riftfang.blend'))
exec((P/"heat.py").read_text())
lava(b.data.objects["Riftfang"].data.materials[0])
s=b.context.scene;s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('S',4));s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_x=int(os.getenv('W',960));s.render.resolution_y=round(s.render.resolution_x*9/32)*2
s.world=b.data.worlds.new('Ocean');s.world.use_nodes=True;bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.48,.73,1,1);bg.inputs[1].default_value=.83
s.view_settings.view_transform='Standard'
look=V((1,-.88,-.24)).normalized()
b.ops.object.camera_add(location=-look*40+V((0,0,.72)));cam=b.context.object;cam.rotation_euler=look.to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=21.3;s.camera=cam
for ray,power,col in [((.8,-.55,-.93),2.25,(1,.91,.79)),((-.9,.4,-.3),2.1,(1,.47,.23))]:
 b.ops.object.light_add(type='SUN');o=b.context.object;o.data.energy=power;o.data.color=col;o.rotation_euler=V(ray).to_track_quat('-Z','Y').to_euler();o.data.angle=.35
b.ops.mesh.primitive_plane_add(size=1,location=look*12);o=b.context.object;o.rotation_euler=cam.rotation_euler;o.scale=(23,14,1)
m=b.data.materials.new('Sea');m.use_nodes=True;t=m.node_tree;e=t.nodes.new('ShaderNodeEmission');t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0]);o.data.materials.append(m)
tx=t.nodes.new('ShaderNodeTexCoord');d=t.nodes.new('ShaderNodeVectorMath');d.operation='DISTANCE';d.inputs[1].default_value=(.44,1,.5);t.links.new(tx.outputs['Generated'],d.inputs[0])
m=t.nodes.new('ShaderNodeMixRGB');m.inputs[1].default_value=(.014,.105,.188,1);m.inputs[2].default_value=(.003,.009,.032,1);t.links.new(d.outputs['Value'],m.inputs[0]);t.links.new(m.outputs[0],e.inputs[0]);o.visible_diffuse=False;o.visible_shadow=False;o.visible_glossy=False
if os.getenv('MOV'):
 s.frame_step=1;s.render.filepath=str(P.parents[2]/'finalR')+'/';b.ops.render.render(animation=True)
else:
 s.frame_set(int(os.getenv('F',49)));s.render.filepath=str(P.parents[2]/'Riftfang.png');b.ops.render.render(write_still=True)
