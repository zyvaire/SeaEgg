import bpy as b, math, os, bmesh
from math import sin,cos,pi,sqrt
from mathutils import Vector as V
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
path=os.path.dirname(os.path.abspath(__file__))
colors=['ffc012','ffdb39','f4800e','fff1c9','a7361c','091933','ffffff','ff6970','572416','c2570a','00c6ef','0073a6','ffab08','ffe489','40202d','f84853']
rgb=[tuple(int(c[i:i+2],16)/255 for i in (0,2,4)) for c in colors]
atlas=b.data.images.new('KingPalette',128,128,alpha=False)
atlas.pixels=[v for y in range(128) for x in range(128) for v in (*rgb[y//32*4+x//32],1)]
atlas.filepath_raw=path+'/KingPalette.png';atlas.file_format='PNG';atlas.save();atlas.pack();atlas.filepath='//KingPalette.png'
mat=b.data.materials.new('Saffron');mat.use_nodes=True
tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=atlas
bs=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.52
parts={};verts=[];faces=[];cols=[]
def mesh(v,f,c):
 n=len(verts);verts.extend(v);faces.extend([[i+n for i in face] for face in f]);cols.extend(c if type(c)==list else [c]*len(f))
def end(name):
 d=b.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update();d.materials.append(mat)
 uv=d.uv_layers.new()
 for f,c in zip(d.polygons,cols):
  for j in f.loop_indices:uv.data[j].uv=((c%4+.5)/4,(c//4+.5)/4)
 bm=bmesh.new();bm.from_mesh(d);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(d);bm.free()
 o=b.data.objects.new(name,d);sc.collection.objects.link(o);parts[name]=o
 verts.clear();faces.clear();cols.clear()
def ball(p,r,c,N=12,K=7,ang=0):
 v=[];f=[];cs=[]
 for j in range(K+1):
  a=pi*(j/K-.5)
  for i in range(N if j not in (0,K) else 1):
   u=2*pi*i/N;x=r[0]*sin(u)*cos(a);y=-r[1]*cos(u)*cos(a)
   v.append(V(p)+V((x*cos(ang)-y*sin(ang),x*sin(ang)+y*cos(ang),r[2]*sin(a))))
 def idx(j,i):return 0 if j==0 else 1+(j-1)*N+(i%N if j<K else 0)
 for j in range(K):
  for i in range(N):
   f.append(list(dict.fromkeys([idx(j,i),idx(j,i+1),idx(j+1,i+1),idx(j+1,i)])))
   cs.append(c(i,j) if callable(c) else c)
 mesh(v,f,cs)
def rings(a,z,levels,shades,N=8):
 a=V(a);d=V(z)-a;rot=d.to_track_quat('Z','Y');v=[];f=[];cs=[]
 for t,r in levels:
  for i in range(N):
   u=2*pi*i/N;v.append(a+d*t+rot@V((r*cos(u),r*sin(u),0)))
 for j in range(len(levels)-1):
  for i in range(N):
   x=j*N+i;y=j*N+(i+1)%N;f.append([x,y,y+N,x+N]);cs.append(shades[j])
 for j in [0,len(levels)-1]:f.append([j*N+i for i in range(N)]);cs.append(shades[-1 if j else 0])
 mesh(v,f,cs)
def bar(a,z,r,c,t=None):rings(a,z,[(0,r),(1,t if t!=None else r)],[c])
def skin(i,j):
 k=min(i,47-i)
 if j<8:return 3
 if j>=10 and k in (6,7,10,11,14,15,18,19,22,23) and (k>7 or j>=11):return 4
 return 0
ball((0,0,0),(1,1.03,.95),skin,48,20)
for s in [-1,1]:
 ball((s*.54,-.868,-.018),(.117,.049,.066),7,14,8,s*.55)
def gem(a,h,c):
 v=[(x,-1.03*sqrt(1-x*x-(z/.95)**2)-h,z) for x,z in [(0,.52+a),(-a*.82,.52),(0,.52-a),(a*.82,.52)]]
 v.append((0,-.99-h,.52));v.append((0,-.7,.52))
 mesh(v,[(i,(i+1)%4,k) for k in [4,5] for i in range(4)],[*c,*c])
gem(.197,.028,[12]*4);gem(.163,.061,[10,11,11,10])
end('Body')
for i in range(-2,3):
 x=i*.222;z=.95*sqrt(1-x*x);h=[.51,.398,.30][abs(i)]
 rings((x,0,z-.052),(x*1.5,0,z+h),[(0,.126),(.27,.105),(.78,.042),(1,.005)],[9,12,3],9)
end('Crest')
for zz,n,shift in [(.63,10,0),(.24,14,.06),(-.37,12,0),(-.70,8,0),(-.91,4,.4)]:
 for i in range(n):
  u=i*2*pi/n+shift;p=V((sin(u)*sqrt(1-zz*zz),-cos(u)*sqrt(1-zz*zz)*1.03,zz*.95))
  if p.y<-.54 and zz>-.35 or abs(p.y)<.26 and abs(zz)<.33 or (p.y>.84 and abs(p.x)<.28):continue
  rings(p*.79,p*1.20,[(0,.09),(.48,.105),(.73,.065),(1,.004)],[12,1 if zz>0 else 3,3],7)
end('Quills')
for s in [-1,1]:
 ball((s*.338,-.95,.191),(.169,.077,.221),5,18,12,s*.34)
 ball((s*.332-.04,-1.017-s*.014,.26),(.047,.023,.054),6,12,8)
 ball((s*.346+.035,-1.018+s*.013,.17),(.016,.014,.018),6,8,5)
 bar((s*.143,-.968,.294),(s*.536,-.779,.469),.038,8,.076)
end('Eyes')
def curve(cx,z,w,h,r,c):
 def point(i):
  u=i/4;x=cx+w*u;v=z+h*u*u
  return (x,-1.03*sqrt(1-x*x-(v/.95)**2)-.015,v)
 for i in range(-4,4):bar(point(i),point(i+1),r,c)
 for i in (-4,4):ball(point(i),(r,r,r),c,8,4)
curve(0,.035,.10,-.05,.022,8);end('Frown')
for s in [-1,1]:curve(.332*s,.136,.142,.067,.032,8)
end('Lids')
ball((0,-1.025,.031),(.142,.046,.152),14,16,10)
ball((0,-1.061,-.041),(.10,.019,.049),15,12,6)
end('Roar')
for s in [-1,1]:
 ball((s*1.044,-.108,-.096),(.368,.137,.255),2,16,10,s*.42)
 for k in [-1,0,1]:
  def ray(j):
   u=-.80+j*.245;v=k*(.22+.31*u);x=.368*u;y=-.137*sqrt(max(0,1-u*u-v*v))-.003
   return (s*(1.044+x*cos(.42)-y*sin(.42)),-.108+x*sin(.42)+y*cos(.42),-.096+.255*v)
  for j in range(6):bar(ray(j),ray(j+1),.012 if j==0 else .019,12,.007 if j==5 else .019)
 end('FinR' if s>0 else 'FinL')
bar((0,.86,0),(0,1.24,0),.142,2,.105)
for k in range(-2,3):
 a=k*.334;v=V((0,cos(a),sin(a)))
 p=V((0,1.048,0));bar(p,p+v*.64,.053,2,.142);ball(p+v*.636,(.137,.14,.14),2,10,6)
 for s in [-1,1]:bar(p+v*.17+V((s*.079,0,0)),p+v*.687+V((s*.13,0,0)),.013,12,.021)
end('Tail')
for n in ['Lids','Roar']:parts[n].location.y=.48
sc.view_settings.view_transform='Standard'
def export(file,anim=False):
 b.ops.export_scene.gltf(filepath=path+'/'+file+'.glb',export_format='GLB',export_animations=anim,export_animation_mode='SCENE',export_force_sampling=True,export_yup=True)
export('KingPuffer')
print('TRIANGLES',sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in parts.values()))
sc.render.fps=24;sc.frame_start=1;sc.frame_end=193
def ramp(t,a,z):
 v=max(0,min(1,(t-a)/(z-a)));return v*v*(3-2*v)
for frame in range(1,194,2):
 t=(frame-1)/24;alert=ramp(t,1.65,2.3)-ramp(t,5.9,7.35);charge=ramp(t,4.2,4.6)-ramp(t,4.6,5.4)
 size=.92+.08*alert+.015*sin(pi*t);bob=.035*sin(pi*t)
 for n,o in parts.items():
  sca=size;move=V((0,-.74*charge,bob));a=0;pin=V((0,0,0))
  if n=='Quills':sca*=.88+.20*alert
  if n=='Crest':sca*=.945+.055*alert
  if n.startswith('Fin'):
   s=1 if n=='FinR' else -1;a=s*(.24*sin(2*pi*t)+.31*alert*sin(6*pi*t));pin=V((s*.83,-.2,-.096))
  if n=='Tail':a=.18*sin(2*pi*t)+.28*alert*sin(6*pi*t);pin=V((0,.97,0))
  if (n=='Lids' and alert>.22) or (n=='Eyes' and alert<=.22) or (n=='Roar' and (t<2.05 or t>5.2)) or (n=='Frown' and 2.05<=t<=5.2):move.y+=.48*size
  o.rotation_euler=(0,0,a);o.location=move+(pin-o.rotation_euler.to_matrix()@pin)*size;o.scale=(sca,)*3
  for prop in ['location','rotation_euler','scale']:o.keyframe_insert(prop,frame=frame)
sc.frame_set(1)
for name,f in [('Sleep',1),('Wake',41),('Inflate',49),('Chase',66),('Lunge',101),('Calm',142),('Return',161)]:sc.timeline_markers.new(name,frame=f)
export('KingPufferMotion',True)
sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.render.resolution_x=760;sc.render.resolution_y=660;sc.render.resolution_percentage=100
sc.world=b.data.worlds.new('Lagoon');sc.world.use_nodes=True;bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.34,.5,.63,1);bg.inputs[1].default_value=.68
sc.render.film_transparent=True
def aim(o,pt):o.rotation_euler=(V(pt)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,energy,col in [((-3,-4,5),420,(1,.88,.71)),((3,2,3),500,(.62,.91,1)),((2,-4,0),105,(.8,.94,1))]:
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=energy;o.data.color=col;o.data.shape='DISK';o.data.size=4;aim(o,(0,0,0))
b.ops.object.camera_add(location=(-4.9,-7,1.45));cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=3.65;aim(cam,(0,0,.138))
b.ops.wm.save_as_mainfile(filepath=path+'/KingPuffer.blend',compress=True)
for frame in [1,79,111]:
 sc.frame_set(frame);sc.render.filepath=path+'/pose%d.png'%frame
 if frame==111:aim(cam,(0,-.72,.13))
 b.ops.render.render(write_still=True)

# Combine Blender's per-object tracks for viewers that only start clip 0.
import struct,json
fn=path+'/KingPufferMotion.glb'
raw=open(fn,'rb').read()
stop=20+struct.unpack_from('<I',raw,12)[0]
j=json.loads(raw[20:stop]);clip=dict(name='KingPufferCycle',samplers=[],channels=[])
for anim in j['animations']:
 for ch in anim['channels']:
  ch['sampler']+=len(clip['samplers']);clip['channels'].append(ch)
 clip['samplers'].extend(anim['samplers'])
j['animations']=[clip]
buf=json.dumps(j,separators=(',',':')).encode()
buf+=b' '*(-len(buf)%4)
out=struct.pack('<4sIII4s',b'glTF',2,20+len(buf)+len(raw)-stop,len(buf),b'JSON')+buf+raw[stop:]
open(fn,'wb').write(out)
