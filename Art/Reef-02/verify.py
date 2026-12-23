"""Run from Blender on the extracted Exports folder. Checks an isolated copy."""
import bpy as b, json, tempfile, shutil, math
from pathlib import Path
D=Path(__file__).resolve().parent
manifest=json.loads((D/'Catalogue.json').read_text())
assert len(manifest)==42
with tempfile.TemporaryDirectory() as td:
 for n,data in manifest.items():
  b.ops.wm.read_factory_settings(use_empty=True)
  path=Path(td)/f'{n}.fbx'
  shutil.copyfile(D/'Exports'/path.name,path)
  b.ops.import_scene.fbx(filepath=str(path),use_image_search=False)
  obs=list(b.context.scene.objects);actual={}
  for o in obs:
   m=o.data;assert not m.validate() and m.uv_layers.active and m.materials,n
   assert any(node.type=='TEX_IMAGE' and node.image and node.image.size[0]==256 for node in m.materials[0].node_tree.nodes),n
   assert all(math.isfinite(c) for v in m.vertices for c in v.co),n
   actual[o.name]=sum(len(f.vertices)-2 for f in m.polygons)
   assert 0<actual[o.name]<20000,n
  assert actual==data['triangles'],(n,actual)
  pts=[o.matrix_world@v.co for o in obs for v in o.data.vertices]
  for axis,dim in enumerate(data['dimensions']):
   assert abs(max(v[axis] for v in pts)-min(v[axis] for v in pts)-dim)<.001,n
  print('PASS',n,sum(actual.values()))
print('Verified 42 assets')
