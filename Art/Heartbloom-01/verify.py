import bpy as b,json
from pathlib import Path
D=Path(__file__).resolve().parent
for name,expected in json.loads((D/'Triangles.json').read_text()).items():
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.fbx(filepath=str(D/f'Exports/{name}.fbx'),use_image_search=False)
 actual={}
 for o in b.context.scene.objects:
  m=o.data
  assert not m.validate() and m.uv_layers.active and m.materials
  assert any(n.type=='TEX_IMAGE' and n.image and n.image.size[0]==256 for n in m.materials[0].node_tree.nodes)
  actual[o.name]=sum(len(p.vertices)-2 for p in m.polygons)
  print(name,o.name,tuple(round(v,3) for v in o.dimensions))
 assert actual==expected,(actual,expected)
print('All five FBX round trips passed')
