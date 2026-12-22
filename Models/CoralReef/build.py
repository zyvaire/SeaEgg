"""Blender 4.3 background generator. Use in a clean session. Writes GLBs next to this file."""
import bpy as b,os,math,random
from math import sin,cos,pi,atan2
from mathutils import Vector as V
b.ops.wm.read_factory_settings(use_empty=True)
folder=os.path.dirname(os.path.abspath(__file__))
tau=2*pi
mats=[]
for i in range(16):
 m=b.data.materials.new('chip'+str(i));mats.append(m)
def palette(name,col):
 global mat
 # From bottom left. Slots 5 and 6 are ink and catchlights for the existing mutation maps.
 colours=col.split()+['10132b','ffffff','ff7691','412951','ffb737','21e9cf','086080','ffc846','fff2a3','213250','ff307c']
 pix=[tuple(int(x[j:j+2],16)/255 for j in [0,2,4]) for x in colours]
 atlas=b.data.images.new(name,64,64,alpha=False)
 atlas.pixels=[v for y in range(64) for x in range(64) for v in (*pix[y//16*4+x//16],1)]
 atlas.pack()
 mat=b.data.materials.new(name);mat.use_nodes=True
 tx=mat.node_tree.nodes.new('ShaderNodeTexImage');tx.image=atlas
 mat.node_tree.links.new(tx.outputs[0],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
parts=[];groups=[]
def add(c):
 o=b.context.object;o.data.materials.append(mats[c]);parts.append(o);return o
def ball(p,s,c,n=12):
 b.ops.mesh.primitive_uv_sphere_add(segments=n,ring_count=max(n//2,4),location=p)
 o=add(c);o.scale=s;return o
def bar(a,z,r,c,r2=None,n=8):
 d=V(z)-V(a);b.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2==None else r2,depth=d.length,location=V(a)+d/2)
 o=add(c);o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def group(name):
 b.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 b.context.view_layer.objects.active=parts[0];b.ops.object.join();o=b.context.object
 b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 o.name=o.data.name=name;d=o.data
 uv=d.uv_layers.active or d.uv_layers.new()
 for f in d.polygons:
  i=int(d.materials[f.material_index].name[4:])
  for j in f.loop_indices:uv.data[j].uv=((i%4+.5)/4,(i//4+.5)/4)
 d.materials.clear();d.materials.append(mat)
 for f in d.polygons:f.material_index=0
 groups.append(o);parts.clear()
def save(name):
 if parts:group(name)
 b.ops.object.select_all(action='DESELECT')
 for o in groups:o.select_set(True)
 b.ops.export_scene.gltf(filepath=os.path.join(folder,name+'.glb'),export_format='GLB',use_selection=True,export_normals=False)
 for o in groups:b.data.objects.remove(o,do_unlink=True)
 groups.clear()
def paint(o,func):
 for m in mats:o.data.materials.append(m)
 for f in o.data.polygons:f.material_index=1+func(*f.center)
def face(y,x,z,r=.22,boss=False):
 for s in [-1,1]:
  ball((x*s,y,z),(r,r*.71,r*1.23),5,16)
  ball((x*s-.23*r,y-.66*r,z+r*.41),(r*.31,r*.16,r*.34),6,10)
  ball((x*s+.24*r,y-.68*r,z-r*.28),(r*.13,r*.12,r*.15),6,8)
  if boss:bar((s*(x-.25),y-.12,z+.12),(s*(x+.39),y-.04,z+.46),.126,4,.065)
  else:ball((x*s*1.34,y+.117,z-.29),(r*.68,.06,.067),7,10)
 for i in range(6):
  def p(k):
   u=(k-3)/3;return (.209*u,y-.15+.03*u*u,z-.31+.078*u*u)
  bar(p(i),p(i+1),.028,5,n=6)
def fin(a,z,w,c):
 v=V(z)-V(a)
 o=ball(V(a)+v*.5,(w,.121,v.length*.63),c,12);o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
def diamond(p,r,c):
 x,y,z=p
 bar((x,y,z-r),(x,y,z),.001,c,r*.62,5);bar((x,y,z),(x,y,z+r),r*.62,c,.001,5)
def polar(i,n,r,z):return V((r*cos(tau*i/n),r*sin(tau*i/n),z))
names=['Anemone','Coral','Shell','Sting','Crown','Prism']
pets=['Clownfish','Butterflyfish','SeaTurtle','Stingray','RoyalPuffer','CrystalPuffer']
hues=['ff6717 ffad2d dc3429 fff4df 281436','ffcc23 fff184 ff8329 fffedb 213157','1db590 a6ea64 12887c fff1ac 124c51','7052de c998ff 383297 cdefff 231646','2746c5 66d9ff 142777 fff1bc 142344','9957ec fc99ea 5a2cba efffff 452589']
for j,name in enumerate(names):
 palette(name,hues[j])
 o=ball((0,0,1.5),(1.13,1.13,1.5),0,48)
 for v in o.data.vertices:
  x,y,z=v.co;v.co.x*=1-z*.19;v.co.y*=1-z*.19
  if j==5:v.co.x*=1+.045*cos(8*atan2(y,x));v.co.y*=1+.045*cos(8*atan2(y,x))
 def pattern(x,y,z):
  a=atan2(y,x);w=cos(8*a)
  if j==0:
   return 3 if .31<abs(z)<.52 else 4 if .18<abs(z)<.59 else 0 if z<.71 else 1
  if j==1:return 4 if abs(z-.32*sin(4*a))<.125 else 3 if abs(z-.32*sin(4*a))<.23 else 2 if z<-.52 else 0
  if j==2:return 1 if z<-.67 or z>.68 else 4 if abs(z-.056*w)<.09 or abs(z+.056*w)>.51 or cos(6*a+int(z<0)*pi)>.85 else 0
  if j==3:return 10 if abs(z)<.1 else 2 if z<-.28 else 0 if z<.62 else 1
  if j==4:return 12 if abs(z+.43)<.09 or abs(z-.55)<.09 or (.02<z<.23+.2*w) else 3 if z>.68 else 0
  return [1,10,3,0,2,1,0,1][(int(8*a/pi+8)+int(6*z+7)*3)%8]
 paint(o,pattern)
 for v in o.data.vertices:
  x,y,z=v.co;a=atan2(y,x)
  v.co.z+=([.056*cos(6*a),.32*sin(4*a),0,.27*cos(6*a),0,0][j])*(1-z*z)

 save(name+'Egg')
 if j<2:
  o=ball((0,0,0),(.94 if not j else .81,1.41, .97 if not j else 1.23),0,32)
  def stripes(x,y,z):
   if not j:
    d=min(abs(y+.44+.1*z*z),abs(y-.3+.09*z))
    return 3 if d<.12 else 4 if d<.19 else 0
   return 4 if abs(y-.39*z)<.12 or y>.62 else 3 if abs(y-.39*z)<.24 else 0 if z<.65 else 1
  paint(o,stripes)
  face(-1.226,.395,.06,.203)
  for s in [-1,1]:
   fin((.72*s,-.19,-.12),(1.37*s,.31,-.34),.32,4)
   fin((.74*s,-.23,-.10),(1.30*s,.18,-.29),.25,1)
   fin((0,1.06,0),(0,1.94,.54*s),.34,4)
   fin((0,1.08,0),(0,1.84,.51*s),.295,0)
  ball((0,.18,.88+j*.17),(.13,.76,.42),4)
  ball((0,.1,.92+j*.17),(.15,.65,.31),1)
  if j:bar((0,.08,1.13),(0,1.45,1.96),.14,3,.014)
 elif j==2:
  ball((0,.16,0),(1.16,1.35,.57),3,20)
  ball((0,.16,.16),(1.13,1.31,.69),4,20)
  for k in range(7):
   p=polar(k,6,.683 if k<6 else 0,.64 if k<6 else .838);p.y*=1.15;p.y+=.16
   o=ball(p,(.445,.5,.136),2 if k==6 else 0,12);o.rotation_euler=V((p.x,p.y-.16,1.09)).to_track_quat('Z','Y').to_euler()
  ball((0,-1.25,.05),(.76,.74,.66),1,18)
  face(-1.86,.32,.122,.159)
  for s in [-1,1]:
   for y,r in [(-.64,1.7),(.86,1.24)]:
    o=ball((r*.78*s,y,-.15),(.87 if y<0 else .54,.343,.195),0);o.rotation_euler.z=s*(.43 if y<0 else .72)
    for k in range(3):ball(((r*.78+.16*k)*s,y+.074*k,.028-.025*k),(.067,.079,.04),1,8)
 elif j==3:
  ball((0,0,0),(1.11,1.46,.48),0,20)
  ball((0,-.12,-.165),(1.03,1.37,.37),3,18)
  for s in [-1,1]:
   o=ball((s*1.03,.055,.08),(1.31,1.18,.25),0,16)
   for v in o.data.vertices:
    x,y,z=v.co;v.co.y=y*(.68-.54*x*s)+.24*x*s;v.co.z+=1.5*x*x
   for k in range(4):ball((s*(.66+.336*k),.03+.08*k,.407-.084*k+.027*k*k),(.082,.11,.07),10,8)
  bar((0,1,0),(0,3.57,.45),.18,2,.012);diamond((0,3.43,.44),.17,10)
  face(-1.262,.413,.08,.155)
 else:
  o=ball((0,0,0),(1.36,1.32,1.26),0,24);paint(o,lambda x,y,z:3 if z<-.24 else 2 if z>.46 else 0)
  face(-1.20,.5,.116,.247)
  for s in [-1,1]:
   fin((s*1.08,-.2,0),(s*1.89,.05,.24),.31,12 if j==4 else 10)
   fin((0,1,0),(0,1.88,s*.43),.29,1)
  for k in range(13):
   p=polar(k,13,1.29,.17)
   if p.y<-.72:continue
   bar(p,p*1.28,.18,12 if j==4 else 1,.005,5)
  if j==4:
   bar((0,0,1.03),(0,0,1.48),.59,12,.693,12)
   for i in range(7):
    p=polar(i+.25,7,.51,1.44);bar(p,p+V((p.x*.5,p.y*.5,.52)),.24,12,.033,5)
    ball(p+V((p.x*.5,p.y*.5,.52)),(.093,)*3,13,8)
   diamond((0,-.645,1.36),.28,15)
  else:
   for k in range(9):
    p=polar(k,9,.85,.78);q=p*1.46
    bar(p,q,.29,10,.25,5);bar(q,q*1.33,.25,1,.002,5)
   diamond((0,0,1.45),.72,10);diamond((0,-1.05,.72),.25,1)
 save(pets[j])
for j,name in enumerate(['EmberLion','MoonManta']):
 palette(name,['f34322 ff8a1c ad163e fff3ce 460f36','2043a7 7a64ff 07194c b2f5ff 110f43'][j])
 o=ball((0,0,0),(1.43,1.92,1.42-.65*j),0,26)
 def body(x,y,z):
  if z<-.36:return 3
  if y<-.61:return 0
  if j:return 10 if abs(z-.4-.29*cos(7*y))<.08 else 2 if z<.32 else 0
  return [2,0,3,4,0,3][int((y+.36*z+2)*6)%6]
 paint(o,body)
 for s in [-1,1]:
  if j:
   bar((s*.72,-1.1,0),(s*1.11,-2.4,.54),.31,0,.053)
   bar((s*1.11,-2.4,.54),(s*.93,-2.52,.84),.079,10,.015)
   for k in range(6):
    ball((s*.56,-.7+.346*k,.69-.039*abs(k-2)),(.14,.14,.083),10,8)
  else:
   for i in range(3):bar((s*.91,-.93,.21-i*.32),(s*1.91,-1.6,.48-i*.51),.21,1,.003)
   for k in range(7):
    y=-.84+k*.365
    p=(s*.24,y,1.01-.18*y*y);q=(s*.33,y+.43,2.4-.32*y*y)
    bar(p,q,.226,2,.08);bar(q,V(q)+V((0,.27,.36)),.105,13,.002)
 group('Body')
 for s in [-1,1]:
  if j:
   o=ball((1.92*s,0,0),(1.86,1.74,.41),0,24)
   for v in o.data.vertices:
    x,y,z=v.co;v.co.y=y*(.71-.55*x*s)+.46*x*s;v.co.z+=1.42*x*x-.22*x*s
   paint(o,lambda x,y,z:10 if abs(y-.52*x*s)<.092 else 1 if x*s>.45 else 0 if z>-.1 else 3)
   for k in range(6):
    x=.2*k-.36;ball((s*(1.92+1.86*x),.84*x-.45,.41+.34*x*x-.108*x),(.083,.12,.052),3,8)
  else:
   for k in range(9):
    v=V((s*1.04,-.3+k*.2,-.33+k*.077));d=V((s*(2.2-.043*(k-4)**2),.75+.15*k,-1.4+.355*k))
    for t,c in enumerate([2,1,3,4,0,13]):
     bar(v+d*(t/6),v+d*((t+1)/6),.26-.041*t,c,.26-.041*(t+1),7)
  group('WingR' if s>0 else 'WingL')
 if j:
  bar((0,1,0),(0,4.95,.45),.29,2,.077);diamond((0,4.92,.51),.32,10)
 else:
  for k in range(7):
   a=V((0,1.33,0));z=V((0,3.25-.1*abs(k-3),.38*(k-3)))
   bar(a,z,.265,2,.14);bar(z,z+V((0,.25,.05*(k-3))),.15,3,.01)
 group('Tail')
 for s in [-1,1]:
  x=s*.537
  ball((x,-1.72,.159),(.342,.178,.33),4,16)
  ball((x,-1.85,.16),(.256,.119,.25),10 if j else 12,16)
  ball((x,-1.946,.16),(.082,.057,.185),5,12)
  ball((x-.06,-1.983,.24),(.054,.034,.055),6,8)
  bar((s*.21,-1.956,.26),(s*.98,-1.74,.56),.12,2,.088)
 group('Eyes')
 for s in [-1,1]:
  bar((s*.24,-1.92,.12),(s*.81,-1.769,.16),.056,5,.028)
 group('Lids')
 ball((0,-1.78,-.245),(.46,.21,.237),5)
 for k in range(-2,3):bar((k*.154,-1.974,-.156),(k*.154,-1.982,-.29),.069,3,.006)
 group('Bite')
 save(name)
palette('Garden','ff504c ff9473 cf1665 fff4b7 382349')
for j in range(2):
 for i in range(7):
  p=polar(i,7,.23,0);d=polar(i,7,.54,.91+.29*sin(i*61))
  if j:
   o=ball(p+d,(.22,.089,1.21),10 if i%2 else 11);o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
   for v in o.data.vertices:v.co.y+=.66*sin(v.co.z*4)
  else:
   bar(p,p+d,.12,i%3,.067);ball(p+d,(.09,)*3,3,8)
   for k in [-1,1]:
    end=p+d*.85+polar(i+k*1.4,7,.28,.15)
    bar(p+d*.54,end,.082,i%3,.04);ball(end,(.065,)*3,1,8)
 save(['FanCoral','RibbonKelp'][j])
ball((0,0,0),(.14,.45,.23),12,10)
for i in [-1,1]:bar((0,.28,0),(0,.61,.14*i),.047,9,.102,5)
save('SunDart')
# Low shoulders flanking the two nest sites. Keep the sea floor open in front.
for cool,name in enumerate(['EmberShelf','MoonShelf']):
 palette(name,['5c3851 af6061 824556 ff966e ffd493','172f56 4574a9 34507b 6fdcff b5fbff'][cool])
 for i in range(5):
  a=2.4*i;h=1.85-.28*i
  x=cos(a)*.41*i;y=sin(a)*.34*i
  bar((x,y,-.48),(x,y,h),1.36-.11*i,0,.79-.06*i,7)
  bar((x,y,h*.66),(x,y,h),.96-.058*i,2,.84-.053*i,7)
  if cool:
   bar((x,y,h),(x,y,h+.27),.84-.053*i,1,.72-.053*i,7)
   for j in range(3):
    p=V((x+.33*cos(j*2),y+.33*sin(j*2),h+.12))
    q=p+V((.24*cos(j*2),.24*sin(j*2),.36+.34*j))
    bar(p,q,.16,3,.19,5);bar(q,q+V((0,0,.25)),.19,4,.001,5)
  else:
   for j in range(3):
    p=V((x+.46*cos(j*2),y+.46*sin(j*2),h-.17+j*.14))
    bar(p,p+V((0,0,.125)),.47,1,.63,10)
    bar(p+V((0,0,.125)),p+V((0,0,.168)),.63,4,.61,10)
    bar(p+V((0,0,.168)),p+V((0,0,.2)),.61,3,.38,10)
 save(name)
