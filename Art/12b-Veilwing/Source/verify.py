import sys, json, numpy as np
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import render as r
b=r.b;report={}
for name in ['VeilwingEgg','Veilwing']:
 r.setup(name)
 ob=b.data.objects[name]
 raw=(r.D/'Exports'/(name+'.glb')).read_bytes();j=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
 assert len(j['images']) and all('bufferView' in a for a in j['images'])
 O=report[name]=dict(bytes=len(raw),triangles=len(ob.data.polygons),materials=len(ob.data.materials),exportVertices=sum(j['accessors'][p['attributes']['POSITION']]['count'] for p in j['meshes'][0]['primitives']),bones=len(r.rig.pose.bones) if r.rig else 0,bounds={},clips={})
 def pos():
  g=b.context.evaluated_depsgraph_get();e=ob.evaluated_get(g);xyz=np.zeros(len(e.data.vertices)*3,dtype='f');e.data.vertices.foreach_get('co',xyz);xyz=xyz.reshape(-1,3);assert np.isfinite(xyz).all();return xyz
 def bounds(a):return np.round(np.array([a.min(0),a.max(0)]).astype(float),4).tolist()
 if not r.rig:O['bounds']=bounds(pos());continue
 assert len(j['animations'])==3
 for act in list(b.data.actions):
  r.rig.animation_data.action=act;pts=[]
  for f in range(1,int(act.frame_range[1])+1):
   r.sc.frame_set(f);pts.append(pos())
  O['clips'][act.name]=dict(frames=len(pts),endDelta=float(abs(pts[0]-pts[-1]).max()),bounds=bounds(np.concatenate(pts)))
(r.D/'Verification.json').write_text(json.dumps(report,indent=2))
r.rig.animation_data.action=next(a for a in b.data.actions if a.name.startswith('IdleSwim'));r.sc.frame_set(72);r.sc.cycles.samples=4
for skin in ['Silver','Golden','Diamond','Rainbow','Abyssal']:
 img=b.data.images.load(str(r.D/'Textures'/(skin+'.png')))
 for m in ob.data.materials:
  for n in m.node_tree.nodes:
   if n.type=='TEX_IMAGE':n.image=img
 r.snap(skin,(10,12,27),19.9,720,600,(0,0,.35))
