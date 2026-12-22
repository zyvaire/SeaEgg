import bpy as b,json
from pathlib import Path
P=Path(__file__).parent
d=json.loads((P/'rig.json').read_text())
for key in ['Lunara','MoonHalo','Satellite']:
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=str(P/(key+'.glb')))
 obs=[o for o in b.context.scene.objects if o.type=='MESH']
 assert len(obs)==(8 if key=='Lunara' else 1)
 for o in obs:
  assert d[o.name]['triangles']==len(o.data.polygons)
  assert len(o.data.uv_layers)>0 and o.data.materials[0]
  assert (o.parent.name if o.parent else None)==d[o.name]['parent']
  assert all(abs(a-z)<.001 for a,z in zip(o.matrix_world.translation,d[o.name]['blender']))
 assert any(i.packed_file for i in b.data.images)
 pts=[o.matrix_world@v.co for o in obs for v in o.data.vertices]
 print(key,'verified',sum(len(o.data.polygons)for o in obs),[round(max(p[i] for p in pts)-min(p[i] for p in pts),2)for i in (0,2,1)])
