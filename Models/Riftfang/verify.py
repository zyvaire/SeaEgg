import bpy as b,json,struct,math,bmesh
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent
file=P/'Riftfang.glb'
data=file.read_bytes()
doc=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
print('clip',[x['name'] for x in doc['animations']])
b.ops.wm.read_factory_settings(use_empty=True);s=b.context.scene;s.render.fps=24
b.ops.import_scene.gltf(filepath=str(file));o=next(x for x in s.objects if x.type=='MESH')
assert len(o.vertex_groups)==10 and len(o.data.uv_layers) and all(v.groups for v in o.data.vertices)
print('mesh',len(o.data.polygons),len(o.vertex_groups),b.data.actions[0].frame_range)
bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table()
groups=[]
for v in bm.verts:v.tag=False
orig={tuple(v.co):v.index for v in bm.verts}
bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
bm.verts.ensure_lookup_table();bm.verts.index_update()
for f in bm.faces:
 if f.tag:continue
 q=[f];f.tag=True;fs=[]
 while q:
  a=q.pop();fs.append([v.index for v in a.verts])
  for e in a.edges:
   for g in e.link_faces:
    if not g.tag:g.tag=True;q.append(g)
 vs={v for f in fs for v in f};ix={i:j for j,i in enumerate(vs)}
 groups.append(([orig[tuple(bm.verts[i].co)] for i in vs],[[ix[v]for v in f]for f in fs]))
bm.free()
bounds=V((0,0,0));radius=0
for fr in range(1,98):
 s.frame_set(fr);dg=b.context.evaluated_depsgraph_get();evalo=o.evaluated_get(dg)
 coords=[evalo.matrix_world@v.co for v in evalo.data.vertices]
 for p in coords:
  radius=max(radius,math.hypot(p.x,p.y))
  for k in range(3):bounds[k]=max(bounds[k],abs(p[k]))
 if fr==1:first=coords
 vs=[[coords[i]for i in v] for v,f in groups]
 trees=[BVHTree.FromPolygons(p,g[1],epsilon=.001)for p,g in zip(vs,groups)]
 ids=set(range(len(groups)));arr=[]
 while ids:
  q=[ids.pop()];agg=[]
  while q:
   i=q.pop();agg.append(i)
   for j in list(ids):
    if trees[i].overlap(trees[j]):ids.remove(j);q.append(j)
  arr.append(agg)
 arr.sort(key=len,reverse=True)
 print(fr,len(arr),round(max((a-c).length for a,c in zip(first,coords)),4),[tuple(round(x,2)for x in sum(vs[g[0]],V())/len(vs[g[0]]))for g in arr[1:]])
 assert len(arr)==1
 if fr==97:assert max((a-c).length for a,c in zip(first,coords))<.001
print("MAX_ABS",bounds,"SWEEP_RADIUS",radius)
