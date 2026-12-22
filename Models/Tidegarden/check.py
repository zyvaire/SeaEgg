import struct,json,numpy as np,pathlib
p=pathlib.Path(__file__).parent
d=json.loads((p/'manifest.json').read_text())
for k,v in d.items():
 data=(p/(k+'.glb')).read_bytes()
 magic,version,length,n,t=struct.unpack_from('<4s4I',data)
 assert magic==b'glTF' and version==2 and length==len(data)
 j=json.loads(data[20:20+n]);b=data[n+28:]
 assert all('uri' not in x for x in j['images']+j['buffers'])
 def get(i):
  a=j['accessors'][i];w=j['bufferViews'][a['bufferView']]
  return np.frombuffer(b,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=w.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*{'SCALAR':1,'VEC3':3,'VEC2':2}[a['type']]).reshape(a['count'],-1)
 points=[];tris=0
 for o in j['nodes']:
  m=j['meshes'][o['mesh']]['primitives'][0];pos=get(m['attributes']['POSITION'])+o['translation'];uv=get(m['attributes']['TEXCOORD_0']);ix=get(m['indices']).reshape(-1,3);tris+=len(ix)
  assert np.isfinite(pos).all() and ix.max()<len(pos) and 0<=uv.min()<=uv.max()<=1
  points.extend(pos)
  if o['name']=='Body':print(k,'body midpoint',(pos.max(0)+pos.min(0))/2)
 assert np.allclose(np.ptp(points,axis=0),v['xyz'],atol=.002) and tris==v['triangles']<=v['cap']
print(sum(v['triangles']for v in d.values()))
