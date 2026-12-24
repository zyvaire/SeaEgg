import bpy as b,json
from pathlib import Path
D=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
lib={};material=None
for idx,f in enumerate(sorted((D/'Exports').glob('*.fbx'))):
 old=set(b.context.scene.objects)
 b.ops.import_scene.fbx(filepath=str(f),use_image_search=False)
 for o in set(b.context.scene.objects)-old:
  name=f.stem;role=o.name.split('_')[-1]
  o.name=o.data.name=name+'__'+role
  pts=[o.matrix_world@v.co for v in o.data.vertices]
  lo,hi=[[fn(p[k] for p in pts) for k in range(3)] for fn in (min,max)]
  s=[round(y-x,5) for x,y in zip(lo,hi)]
  c=[round((x+y)/2,5) for x,y in zip(lo,hi)]
  lib.setdefault(name,{})[role]=[c,s]
  if material is None:
   material=o.data.materials[0];material.name='Habitat03'
   for n in material.node_tree.nodes:
    if n.type=='TEX_IMAGE':n.interpolation='Closest'
  o.data.materials[0]=material
  o.location.x+=(idx%5)*19;o.location.y+=(idx//5)*16
b.ops.export_scene.gltf(filepath=str(D/'Habitats03.glb'),export_format='GLB',export_apply=False,export_animations=False,export_yup=True)
(D/'Bounds.json').write_text(json.dumps(lib,indent=1))
print('packed',len(lib))
