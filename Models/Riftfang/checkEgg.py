import bpy as b,glob
from mathutils.bvhtree import BVHTree
for f in glob.glob('RiftfangEgg.glb'):
 b.ops.wm.read_factory_settings(use_empty=True);b.ops.import_scene.gltf(filepath=f)
 o,=b.context.scene.objects
 m=o.data
 assert m.uv_layers and any(i.packed_file for i in b.data.images)
 vs=[v.co for v in m.vertices];fs=[tuple(p.vertices) for p in m.polygons]
 print(f,len(fs),o.dimensions)
 if 'Egg' in f:
  tr=BVHTree.FromPolygons(vs,fs)
  cross=[(i,j)for i,j in tr.overlap(tr) if i<j and not set(tuple(vs[k]) for k in fs[i])&set(tuple(vs[k])for k in fs[j])]
  print("crossings",len(cross))
