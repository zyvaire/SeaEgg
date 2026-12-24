import bpy as b,json,sys
from pathlib import Path
D=Path(sys.argv[-1])
b.ops.wm.read_factory_settings(use_empty=True)
out={};img={}
files=[('HB',f) for f in sorted((D/'v1/Exports').glob('*.fbx'))]+[('R2',f) for f in sorted((D/'v2/Exports').glob('*.fbx'))]
for i,(set_,f) in enumerate(files):
 old=set(b.context.scene.objects)
 b.ops.import_scene.fbx(filepath=str(f),use_image_search=False)
 name=f.stem;rec={}
 for o in [o for o in b.context.scene.objects if o not in old]:
  child=o.name.split('.')[0]
  child=child.split('_')[-1] if '_' in child else child
  pts=[o.matrix_world@v.co for v in o.data.vertices]
  lo=[min(p[k] for p in pts) for k in range(3)];hi=[max(p[k] for p in pts) for k in range(3)]
  # edges used once = open surface that Roblox would show as a hole from behind
  use={}
  for p in o.data.polygons:
   for e in p.edge_keys:use[e]=use.get(e,0)+1
  rec[child]={'c':[round((l+h)/2,4) for l,h in zip(lo,hi)],'s':[round(h-l,4) for l,h in zip(lo,hi)],'t':sum(len(p.vertices)-2 for p in o.data.polygons),'open':sum(1 for n in use.values() if n==1),'mats':len(o.data.materials)}
  o.name=f'{name}__{child}';o.data.name=o.name
  for n in o.data.materials[0].node_tree.nodes:
   if n.type=='TEX_IMAGE':
    if set_ not in img:img[set_]=n.image;n.image.name='Palette'+set_
    n.image=img[set_];n.interpolation='Closest'
  if set_ not in out:out[set_]={}
  if ('m'+set_) not in img:img['m'+set_]=o.data.materials[0];o.data.materials[0].name='Reef'+set_
  o.data.materials[0]=img['m'+set_]
  o.location.x+=(i%8)*18;o.location.y+=(i//8)*16
 out[set_][name]=rec
b.ops.export_scene.gltf(filepath=str(D/'SeaEggReefArt.glb'),export_format='GLB',export_apply=False,export_animations=False,export_yup=True)
(D/'parts.json').write_text(json.dumps(out))
print('parts',sum(len(r) for s in out.values() for r in s.values()),'tris',sum(p['t'] for s in out.values() for r in s.values() for p in r.values()))
for s in out.values():
 for n,r in s.items():
  for c,p in r.items():
   if p['open'] or p['mats']!=1 or n in('Heartbloom','Arch1','PlateCoral','Kelp','Staghorn','TubeSponge'):print(n,c,p)
