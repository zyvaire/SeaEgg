"""SeaEgg 09C | Tidegarden. Run with Python 3, numpy and Pillow. Stud units."""
import math,struct,json,io,random
from math import sin,cos,pi,sqrt
from pathlib import Path
import numpy as np
from PIL import Image
P=Path(__file__).parent
T=2*pi
V=lambda *a:np.array(a,float)
unit=lambda v:v/np.linalg.norm(v)
def rgb(h):return np.array(list(bytes.fromhex(h)),float)
def blend(a,b,t):return a+(b-a)*np.clip(t,0,1)[...,None]
def texture(name,colors):
 global pixels
 y,x=np.indices((512,512))/511
 pixels=np.zeros((512,512,3))
 for i,s in enumerate(colors.split()):
  a,b=s.split('/')
  pixels[256+i*16:272+i*16]=blend(rgb(a),rgb(b),x[:16])
 if name not in fishes:return
 x=x[:256];z=.5-y[:256]*2
 def ink(mask,col):surface[mask]=rgb(col)
 if name in ['BlueWhale','ReefShark']:
  whale=name=='BlueWhale'
  surface=blend(rgb('4e9cbd' if whale else '6bb3c6'),rgb('142e56' if whale else '21426a'),.33+1.8*z)
  boundary=-.154+.084*np.cos(7*x)-.033*np.sin(x*17)
  ink(z<boundary,'9edada')
  ink(z<boundary-.037,'d9f4ed')
  if whale:
   ink((z<boundary-.026)&(x<.448)&(np.sin(117*(x-.36*z+.88*z*z))>.79),'76b3c6')
   ink((x<.255)&(abs(z+.07-.27*x+.05*np.sin(x*15))<.009),'0c2346')
   for i in range(145):
    a,b=gen.uniform(.025,.83),gen.uniform(.044,.426)
    ink(((x-a)*3.6)**2+(z-b)**2<gen.uniform(.003,.018)**2,'80cdd8')
   a,b=.213,-.035
  else:
   for i in range(5):ink((z>-.21)&(z<.085)&(abs(x-.249-i*.016-.134*z*z)<.0036),'172e51')
   ink((x<.15)&(x>.036)&(abs(z+.12+.046*np.sin(x*22))<.012),'102446')
   a,b=.14,.016
 elif name=='ReefTang':
  surface=blend(rgb('0f56db'),rgb('27eeff'),.45+z)
  ink((z>.22-.18*x)|(z<-.29+.21*x),'121544')
  ink(((x-.51)**2*3+(z-.075)**2<.095)&((x-.532)**2*4+(z-.145)**2>.022),'101e48')
  ink((x>.59+.54*abs(z)),'ffcb25')
  a,b=.193,.073
 elif name=='SunAngel':
  surface=blend(rgb('ff6727'),rgb('ffe45b'),.5+1.4*z)
  u=x-.23*z
  for c in [.215,.514,.744]:
   ink(abs(u-c)<.082,'fcf9d5');ink(abs(u-c)<.053,'1f1b43')
  a,b=.194,.074
 else:
  surface=blend(rgb('0f568d'),rgb('20e9b7'),.53+z)
  ink(z<-.086,'ff6974');ink(abs(z-.09*np.sin(6*x))<.07,'d5ffdf');ink(x>.63,'ffaf20')
  a,b=.16,.085
 for r,c in [(.079,'fbd16c'),(.06,'04192c'),(.021,'ffffff')]:
  if name=='BlueWhale':r*=.43
  ink(((x-a+(.006 if c=='ffffff' else 0))*ratio)**2+(z-b-(.012 if c=='ffffff' else 0))**2<r*r,c)
 pixels[:256]=surface
def uv(c,u=0.55):return (.016+.968*min(1,max(u,0)),(264+16*c)/512)
class Shape:
 def __init__(self,name):
  self.name=name;self.v=[];self.f=[];self.t=[];objects.append(self)
 def vertex(self,p,t):
  self.v.append(p);self.t.append(t);return len(self.v)-1
 def loop(self,rings):
  n=len(rings[0])
  for a,b in zip(rings,rings[1:]):
   for j in range(n):
    k=(j+1)%n;self.f.extend([(a[j],a[k],b[k]),(a[j],b[k],b[j])])
  for a in [rings[0][::-1],rings[-1]]:
   for j in range(1,n-1):self.f.append((a[0],a[j],a[j+1]))
def build(name):
 global objects,gen
 gen=random.Random(702+len(name));objects=[]
 return Shape(name)
def fishbody(profile,n,limit):
 loops=[]
 for x,w,h,mid in profile:
  ring=[]
  for j in range(n):
   a=j*T/n;z=mid+h*sin(a)
   ring.append(m.vertex(V(x,w*cos(a),z),(.009+.98*x,(.5-z/limit)*.49+.005)))
  loops.append(ring)
 m.loop(loops)
def blade(path,norm,c,thick=.014,origin=None):
 # Ridged fin, outline wound towards the positive normal
 path=[V(*p) for p in path];norm=unit(V(*norm))
 if np.dot(sum(np.cross(p,q) for p,q in zip(path,path[1:]+path[:1])),norm)<0:path.reverse()
 center=np.mean(path,axis=0) if origin==None else V(*origin)
 ids=[m.vertex(p,uv(c,.9 if j%3 else .65)) for j,p in enumerate(path)]
 for sign in [1,-1]:
  k=m.vertex(center+norm*thick*sign,uv(c,.04))
  for i in range(len(ids)):
   tri=(ids[i-1],ids[i],k)
   m.f.append(tri if sign==1 else tri[::-1])
def export(name,dims=None,length=None,limit=0,hinge=None):
 global report
 vs=np.vstack([o.v for o in objects]);mn,mx=vs.min(0),vs.max(0)
 scale=np.array(dims)/(mx-mn) if dims else np.ones(3)*length/(mx[0]-mn[0])
 center=(mn+mx)/2
 if dims:center[2]=mn[2]
 else:center[0]=(np.max(np.array(objects[0].v)[:,0])+mn[0])*.5;center[2]=0
 data=bytearray()
 doc={'asset':{'version':'2.0','generator':'SeaEgg Tidegarden'},'scene':0,'scenes':[{'nodes':list(range(len(objects)))}],'nodes':[],'meshes':[],'accessors':[],'bufferViews':[],'images':[],'textures':[{'source':0}],'materials':[{'name':name+'Matte','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.89,'baseColorTexture':{'index':0}},'doubleSided':True}]}
 def store(v):
  data.extend(bytes(-len(data)%4));doc['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(v)});data.extend(v);return len(doc['bufferViews'])-1
 def acc(v,index=False):
  v=np.array(v,dtype='<u2' if index else '<f4')
  a={'bufferView':store(v.tobytes()),'componentType':5123 if index else 5126,'count':len(v),'type':'SCALAR' if index else 'VEC'+str(v.shape[1])}
  if not index:a.update(min=v.min(0).tolist(),max=v.max(0).tolist())
  doc['accessors'].append(a);return len(doc['accessors'])-1
 im=io.BytesIO();Image.fromarray(np.uint8(np.clip(pixels,0,255))).save(im,format='PNG',optimize=True)
 doc['images'].append({'mimeType':'image/png','bufferView':store(im.getvalue())})
 for o in objects:
  pos=((np.array(o.v)-center)*scale)[:,[1,2,0]]
  pivot=[0,0,0] if not (o.name=='Tail') else ((np.array(hinge)-center)*scale)[[1,2,0]].tolist()
  pos-=pivot
  normal=np.zeros_like(pos)
  for a,b,c in o.f:
   v=np.cross(pos[b]-pos[a],pos[c]-pos[a]);assert np.linalg.norm(v)>1e-11,(name,a,b,c)
   normal[[a,b,c]]+=unit(v)
  normal/=np.linalg.norm(normal,axis=1)[:,None]
  assert np.isfinite(normal).all()
  doc['nodes'].append({'mesh':len(doc['meshes']),'name':o.name,'translation':pivot})
  doc['meshes'].append({'name':o.name,'primitives':[{'attributes':{'POSITION':acc(pos),'NORMAL':acc(normal),'TEXCOORD_0':acc(o.t)},'indices':acc(np.array(o.f).flatten(),True),'material':0}]})
 data.extend(bytes(-len(data)%4));doc['buffers']=[{'byteLength':len(data)}]
 h=json.dumps(doc,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
 blob=struct.pack('<4s4I',b'glTF',2,28+len(h)+len(data),len(h),0x4e4f534a)+h+struct.pack('<I4s',len(data),b'BIN\0')+data
 count=sum(len(o.f) for o in objects);assert count<=limit,(name,count)
 (P/(name+'.glb')).write_bytes(blob)
 report[name]=dict(triangles=count,cap=limit,xyz=((mx-mn)*scale)[[1,2,0]].round(3).tolist(),nodes=doc['nodes'])
 print(name,count,limit)
fishes=['BlueWhale','ReefShark','ReefTang','SunAngel','FlashDart']
report={}
for j,name in enumerate(fishes):
 m=build(name if j>1 else 'Body')
 height=[.288,.24,.66,.78,.32][j];ratio=1/height
 texture(name,'102349/3989a8 1b4670/60bdcf 175e96/a8fff1 142249/2858c5 f39000/ffed5c e12f31/ffb653 4a358c/14e6db 0d2045/214159')
 def vert(out,c,w=.012):blade([(x,0,z) for x,z in out],(0,1,0),c,w)
 if j==0:
  fishbody([(0,.031,.024,-.016),(.013,.069,.054,-.014),(.05,.105,.09,-.008),(.118,.124,.113,-.012),(.205,.132,.128,-.006),(.29,.132,.132,0),(.377,.115,.125,.006),(.47,.098,.109,.01),(.56,.081,.092,.013),(.65,.063,.071,.014),(.74,.044,.049,.013),(.827,.031,.032,.016),(.88,.027,.026,.025)],24,height)
  for s in [-1,1]:
   blade([(.236,.094*s,0),(.27,.167*s,-.019),(.325,.226*s,-.068),(.466,.314*s,-.117),(.553,.333*s,-.131),(.53,.299*s,-.129),(.476,.249*s,-.099),(.449,.241*s,-.099),(.42,.208*s,-.071),(.387,.197*s,-.065),(.34,.104*s,-.03)],(0,0,1),2,.018)
  vert([(.506,.088),(.59,.126),(.636,.142),(.62,.113),(.62,.089),(.69,.065),(.625,.048)],0,.022)
  m=Shape('Tail')
  for s in [-1,1]:
   blade([(.825,0,.009),(.864,.05*s,.016),(.887,.112*s,.052),(.93,.161*s,.078),(.983,.193*s,.102),(1,.20*s,.115),(.989,.149*s,.086),(.965,.097*s,.062),(.965,.055*s,.05),(.946,0,.031)],(0,0,1),1,.018)
  export(name,length=60,limit=1500,hinge=(.842,0,.018))
 elif j==1:
  fishbody([(0,.005,.006,.003),(.061,.051,.042,.007),(.142,.072,.074,.006),(.275,.091,.099,0),(.37,.094,.105,0),(.475,.082,.09,0),(.603,.054,.058,0),(.725,.033,.038,.003),(.796,.019,.024,.008),(.84,.018,.022,.012)],16,height)
  vert([(.314,.069),(.358,.15),(.424,.237),(.448,.249),(.441,.181),(.444,.131),(.479,.086),(.507,.067)],0,.019)
  vert([(.65,.033),(.705,.089),(.709,.049),(.738,.026)],0,.01)
  for s in [-1,1]:
   for x,h,z in [(.246,.253,-.115),(.553,.111,-.082)]:
    blade([(x,.038*s,-.015),(x+.05,h*.58*s,z*.59),(x+.224,h*s,z),(x+.154,h*.59*s,z*.71),(x+.113,.038*s,-.05)],(0,0,1),1,.016)
  m=Shape('Tail')
  vert([(.795,.006),(.858,.102),(.97,.203),(1,.206),(.936,.098),(.927,.068),(.94,.064),(.88,.002),(.9,-.088),(.929,-.123),(.863,-.094),(.824,-.031)],0,.025)
  export(name,length=24,limit=800,hinge=(.81,0,0))
 else:
  h=[.28,.315,.13][j-2];w=[.101,.1,.075][j-2]
  fishbody([(x,w*y,h*z,0) for x,y,z in [(.0,.09,.061),(.136,.68,.67),(.30,1,.997),(.49,.98,.97),(.64,.67,.61),(.772,.27,.185),(.81,.21,.14)]],8,height)
  vert([(.739,0),(.989,h*.71),(.946,0),(1,-h*.69)],4 if j!=4 else 5,.018)
  for s in (-1,1):
   blade([(.25,.067*s,.016),(.5,.169*s,-.076),(.296,.07*s,-.067)],(0,0,1),[4,5,2][j-2],.01)
  if j==3:
   for sign in [1,-1]:vert([(.216,sign*.242),(.55,sign*.526),(.811,sign*.6),(.616,sign*.34),(.577,sign*.202)],4,.015)
  elif j==2:
   for sign in [1,-1]:vert([(.18,sign*.18),(.32,sign*.305),(.548,sign*.288),(.71,sign*.14),(.57,sign*.16)],3,.014)
  else:vert([(.28,.085),(.586,.215),(.548,.134),(.59,.062)],6)
  export(name,length=[1.66,1.8,1.33][j-2],limit=150)
def tube(points,c,n=6,phase=0):
 rings=[];side=None
 for j,(x,y,z,r,t) in enumerate(points):
  d=unit(V(*points[min(j+1,len(points)-1)][:3])-V(*points[max(j-1,0)][:3]))
  if side is None:side=V(0,1,0) if abs(d[1])<.9 else V(1,0,0)
  u=unit(np.cross(side,d));side=np.cross(d,u)
  rings.append([m.vertex(V(x,y,z)+r*(cos(a*T/n+phase)*u+sin(a*T/n+phase)*side),uv(c,t)) for a in range(n)])
 m.loop(rings)
def ledge(x,y,z,r,thick,seed,n,band,lobes=6):
 rings=[]
 phase=seed*.74
 for s,h,c,t in band:
  ring=[]
  for j in range(n):
   a=T*j/n
   rr=r*s*(1+.131*sin(a*3+phase)+.135*sin(lobes*a-phase)+.061*cos(2*a+seed))
   dz=thick*h+s*r*(.107*sin(3*a+phase)+.064*cos(a*5+seed)+.093*cos(a))
   ring.append(m.vertex(V(x+rr*cos(a),y+rr*.86*sin(a),z+dz),uv(c,t+.033*sin(4*a))))
  rings.append(ring)
 m.loop(rings)
def rock(x,y,z,r,h,c,n=7):
 phase=gen.uniform(0,T);rings=[]
 for v,w,t in [(0,1,.02),(.81,.95,.61),(1,.71,.97)]:
  ring=[]
  for k in range(n):
   a=k*T/n+phase
   ring.append(m.vertex(V(x+r*w*cos(a),y+r*w*sin(a),z+h*(v+.064*sin(3*a)*v)),uv(c,t+.035*cos(a))))
  rings.append(ring)
 m.loop(rings)
m=build('EmberShelf')
texture(m.name,'17182d/613440 2c1624/924037 671f29/f14c19 ff581c/ffcc50 271330/da311a')
for i,(x,y,r,h) in enumerate([(0,.2,2.4,4.1),(-2,.17,1.42,2.48),(2,-.25,1.51,2.02),(-.81,2,1.74,2.6),(.34,-1.82,1.24,1.36),(2,1.65,1.33,1.7)]):
 rock(x,y,-.24,r,h,0)
for i,(x,y,z,r) in enumerate([(1.26,-.5,1.64,2.04),(-2,-.41,2.16,1.65),(.04,.81,3.91,2.56),(-.96,-1.61,1.27,1.49),(1.64,.21,2.97,1.53)]):
 ledge(x,y,z,r,.39,i+1,16,[(.42,-.96,0,.1),(.91,-.24,2,.16),(1,.15,3,.97),(.96,.42,3,.14),(.67,.43,2,.14),(.21,.32,1,.26)],5)
export(m.name,(6,9,7),limit=1200)
m=build('EmberKelp')
texture(m.name,'59102e/ff8531 9b2029/ffca3e 6f1536/f8550b 941325/ffac24')
for i in range(9):
 a=2.4*i;h=11.9-i*.82;reach=.23+i*.16
 ribs=[]
 for k in range(8):
  t=k/7;ang=a+.63*sin(6*t+i)
  center=V(cos(a),sin(a),0)*(.03+reach*t)+V(.36*sin(7*t+i)*t,.25*sin(8*t)*t,h*t)
  w=(.15+.37*sin(t*pi)**.72)*(.067 if k==7 else 1)
  span=V(-sin(ang),cos(ang),.14*sin(7*t))*w;fold=V(cos(ang),sin(ang),0)*w*.24
  ribs.append([m.vertex(center+v,uv(c,.05+.94*t)) for v,c in [(span,i%3),(fold,3),(-span,i%3),(-fold*.33,i%3)]])
 m.loop(ribs)
export(m.name,(3,3,12),limit=600)
m=build('MoonCrystal')
texture(m.name,'252b65/86a7ed 474395/6cdcfb 7283e6/befeff 4c78c1/abedff 513c99/99b7ff 9389ec/e6ffff 264077/78e5ef 2b224e/517b9a')
for i in range(6):
 a=i*T/6;rock(2.13*cos(a),2.13*sin(a),0,1.32,.87+gen.random()*.74,7)
def prism(p,tip,r,n,phase):
 axis=unit(tip-p);u=unit(np.cross(V(0,1,0),axis));v=np.cross(axis,u)
 rings=[]
 for z,w in [(0,.81),(.11,1),(.77,.89),(.81,.83),(.986,.099)]:
  ring=[]
  for k in range(n):
   a=k*T/n+phase;d=(.055*cos(a+.84) if .7<z<.9 else 0)
   ring.append(p+(z+d)*(tip-p)+(u*cos(a)+v*sin(a))*(r*w))
  rings.append(ring)
 for k in range(n):
  col=[1,2,3,4,2,6][k%6]
  for i in range(4):
   c=col if i<2 else 5 if (k%2 or i==2) else 2
   lo,hi=[(.02,.28),(.28,.97),(.85,1),(.53,1)][i]
   a,b,d,e=[m.vertex(rings[l][j%n],uv(c,t))for l,j,t in [(i,k,lo),(i,k+1,lo),(i+1,k+1,hi),(i+1,k,hi)]]
   m.f.extend([(a,b,d),(a,d,e)])
 for ring in [rings[0][::-1],rings[-1]]:
  ids=[m.vertex(p,uv(5,.94)) for p in ring]
  for i in range(1,n-1):m.f.append((ids[0],ids[i],ids[i+1]))
prism(V(0,.24,.46),V(.62,.81,12),1.34,6,.45)
for i in range(11):
 a=i*2.4;d=V(cos(a),sin(a),0);h=[7.5,8.9,5.4,6.1,4.7,4.1,3.2,2.7,2.9,2.5,2.1][i]
 prism(d*(1.08+i*.136)+V(0,0,.35),d*(3.05+.67*sin(i*7))+V(0,0,h),.89-.046*i,6,a)
export(m.name,(8,8,12),limit=900)
m=build('GoldenCrown')
texture(m.name,'ac3518/ffae20 f0780d/fff3ab d04618/ffdf37 f4720a/ffe88a a3330c/ffbe23 ffc42c/fff7b3 6e2832/b85810')
# Split antler fans. Each branch tapers and curves toward the light.
for i in range(9):
 a=2.4*i;d=V(cos(a),sin(a),0);cross=V(-sin(a),cos(a),0);h=16.8-i*.92;w=1.16+i*1.09
 def stem(t):return d*(1.6+w*(1-(1-t)**1.68))+cross*(.72*sin(8*t+i)*t)+V(0,0,.12+h*t)
 tube([(*stem(t),r,c)for t,r,c in [(0,1.43,.01),(.2,1.13,.26),(.43,.86,.57),(.62,.66,.8),(.84,.49,.93),(.98,.32,1),(1,.14,1)]],i%2*2,6)
 for j in range(4):
  t=.29+.147*j
  b=stem(t);side=cross*(-1)**j
  delta=side*(2.6-.23*j)+d*(1.6+.7*sin(i+j))
  def horn(x):return b+delta*(1-(1-x)**2)+V(0,0,x*(3.42+.59*sin(i+j*4)))
  tube([(*horn(a),r,l)for a,r,l in [(0,.66,.06),(.32,.56,.48),(.95,.3,1),(1,.132,1)]],1+2*((i+j)%2),5)
  if j==1:
   e=horn(.35);q=e+side*.98+d*.68+V(0,0,1.35)
   tube([(*e,.384,.15),(*q,.294,.7),(*(q+V(0,0,1.4)),.15,1)],3,5)
for i in range(8):
 a=i*T/8;rock(3.3*cos(a),3.3*sin(a),0,2.12,1.73+.54*cos(3*a),6,5)
export(m.name,(14,22,18),limit=2500)
m=build('TableCoral')
texture(m.name,'562246/e2574d 9f2444/fc744c d44247/ffb55e fc8763/ffedaa bc2146/ff785d 71304c/b74753')
tube([(0,0,0,2.5,.01),(.22,-.21,1.4,1.62,.36),(.1,.12,3.6,1.07,.5),(.66,0,6.42,.83,.97)],0,9)
for i,(x,y,z,r) in enumerate([(1,.81,6.65,6.7),(-3.63,-2,4.46,4.36),(4.9,-1.38,3.22,4.23),(-.66,4.32,3.92,4.64)]):
 tube([(0,0,.45,1.51,.02),(x*.59,y*.59,z*.62,1.14,.45),(x,y,z,.89,.95)],0,7)
 ledge(x,y,z,r,.89,i+17,29 if i==0 else 21,[(.12,-.92,0,.16),(.74,-.32,1,.67),(.96,-.069,2,.78),(1,.11,3,.94),(.93,.24,3,.32),(.71,.25,4,.97),(.26,.22,4,.28)],7)
export(m.name,(18,18,9),limit=1500)
(P/'manifest.json').write_text(json.dumps(report,indent=2))
