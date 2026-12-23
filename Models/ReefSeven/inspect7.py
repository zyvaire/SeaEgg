import bpy as b,bmesh,json,sys,os
from mathutils.bvhtree import BVHTree
from pathlib import Path
from mathutils import Vector as V
P=Path(__file__).parent
for key,info in json.loads((P/'rig.json').read_text()).items():
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=str(P/(key+'.glb')))
 s=b.context.scene
 assert len(s.objects)==len(info['nodes']) and any(im.packed_file for im in b.data.images)
 groups=[]
 for o in s.objects:
  t=info['nodes'][o.name]
  assert len(o.data.polygons)==t['triangles'] and len(o.data.uv_layers)
  assert (o.parent.name if o.parent else None)==t['parent']
  bm=bmesh.new();bm.from_mesh(o.data)
  bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-6)
  bm.verts.index_update()
  for f in bm.faces:
   if f.tag:continue
   q=[f];f.tag=True;fs=[]
   while q:
    a=q.pop();fs.append([v.index for v in a.verts])
    for e in a.edges:
     for g in e.link_faces:
      if not g.tag:g.tag=True;q.append(g)
   vs={v for f in fs for v in f};ix={i:j for j,i in enumerate(vs)};bm.verts.ensure_lookup_table()
   groups.append((o,[bm.verts[i].co.copy() for i in vs],[[ix[v]for v in f]for f in fs]))
  bm.free()
 print('CHECK',key,info['triangles'])
 for fr in range(96):
  for o in s.objects:
   stroke=info['nodes'][o.name].get('stroke')
   if stroke:
    a,amp,n,p=stroke
    import math
    o.rotation_euler['XZY'.index(a)]=(-1 if a=='Z' else 1)*amp*math.sin(fr/96*math.tau*n+p)
  b.context.view_layer.update()
  vss=[[o.matrix_world@v for v in vs]for o,vs,fs in groups]
  trees=[BVHTree.FromPolygons(vs,g[2],epsilon=.001)for vs,g in zip(vss,groups)]
  ids=set(range(len(groups)));seps=[]
  while ids:
   q=[ids.pop()];agg=[]
   while q:
    i=q.pop();agg.append(i)
    for j in list(ids):
     if trees[i].overlap(trees[j]):ids.remove(j);q.append(j)
   seps.append(agg)
  if fr==0 or len(seps)>1:
   arr=sorted(seps,key=lambda v:-len(v))
   def desc(k):
    vs=vss[k];p=sum(vs,V())/len(vs);return (groups[k][0].name,*(round(u,4) for u in (-p.x,-p.y,p.z)))
   print('PIECES',fr,[len(a) for a in arr][:12],[desc(a[0])for a in arr[1:] ][:15] if fr==0 else '')
