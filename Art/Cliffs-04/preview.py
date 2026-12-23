# blender -b -t 6 -P preview.py -- /path/to/Habitats03.blend
import bpy as b,sys
from pathlib import Path
from mathutils import Vector as V
D=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(Path(sys.argv[-1]).resolve()))
s=b.context.scene
s.cycles.samples=24
s.cycles.use_denoising=False
s.render.resolution_percentage=100
s.render.resolution_x=1536
s.render.resolution_y=366
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
cam=s.camera
cam.location=(0,-30,9.4)
cam.rotation_euler=(V((0,0,4))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=15
rocks=[]
for o in list(s.objects):
 if o.type!='MESH': continue
 o.hide_render=not o.name.startswith('Bluff')
 if o.hide_render:continue
 i=int(o.name[5])-1
 rocks.append(o)
 o.scale=(.376,)*3
 o.location=((i-1)*4.93,0,2.59)
 o.rotation_euler.z=.09
 uv=o.data.uv_layers.active.data
 print('CHECK',o.name,len(o.data.loop_triangles),sorted(set(int(u.uv.x*8)+8*int(u.uv.y*8) for u in uv)))
assert len(rocks)==3
for name in ['Slate','Terracotta','Purple']:
 im=b.data.images.load(str(D/f'Palette-{name}.png'))
 for o in rocks:
  for node in o.active_material.node_tree.nodes:
   if node.type=='TEX_IMAGE':node.image=im
 s.render.filepath=str(D/f'{name}.png')
 b.ops.render.render(write_still=True)
