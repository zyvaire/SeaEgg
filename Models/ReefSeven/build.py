# SeaEgg: Reef Seven. Blender 4.3+ background build, one independent scene per species.
import bpy as b, bmesh, math, os, json, random
from math import *
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
TAU=2*pi
birds=['SunnyPuff','Clownfish','Butterflyfish','SeaTurtle','Stingray','RoyalPuffer','CrystalPuffer']
radii=[2.9,2.6,2.6,3.4,3.6,3.1,3.1]
palettes=[
'ffb213 ffe241 f57a09 fff3bb 9d3821',
'f65312 ff9928 aa201c fff4d8 221b37',
'ffcb15 fff07c ff8023 fff8e1 1a1747',
'099988 93db63 076055 edffc2 153f49',
'4241cc 8471ff 222065 bdfbff 100f45',
'3034bf 6f70ff 29156c fff2da 140f41',
'8241ed c286ff 4522a1 d6faff 201152']
# 5 ink, 6 white remain protected by existing mutation palette
def new(idx):
 global s,mat,obs,spec,actions,marks,nameID,random
 b.ops.wm.read_factory_settings(use_empty=True)
 s=b.context.scene;s.render.fps=24;s.frame_start=1;s.frame_end=96
 obs={};spec={};actions={};marks={};nameID=birds[idx];random.seed(74)
 colors=(palettes[idx]+' 0c112a ffffff fe6c81 b65a0f ffb614 fff293 126ead 19e5ee a4fff7 e62562 7b1349').split()
 im=b.data.images.new(nameID+'Palette',128,128,alpha=False)
 im.pixels[:]=[v for y in range(128) for x in range(128) for v in ([int(colors[x//32+y//32*4][i:i+2],16)/255 for i in (0,2,4)]+[1])]
 im.filepath_raw=str(P/(nameID+'.png'));im.file_format='PNG';im.save();im.pack()
 mat=b.data.materials.new(nameID);mat.use_nodes=True
 nt=mat.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-480,240)
 bs=nt.nodes.get('Principled BSDF');nt.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.46
 start('Body',(0,0,0))
def start(key,p):
 global verts,faces,cols,name,pivot
 name=key;pivot=V(p);verts=[];faces=[];cols=[]
def face(ids,c):
 faces.append(ids);cols.append(c)
def mesh(parent=None,anim=()):
 actions[name]=anim
 me=b.data.meshes.new(name);me.from_pydata([V(x)-pivot for x in verts],[],faces);me.update()
 uv=me.uv_layers.new()
 for p,c in zip(me.polygons,cols):
  for j in p.loop_indices:uv.data[j].uv=((c%4+.5)/4,(c//4+.5)/4)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free();me.update()
 me.materials.append(mat);o=b.data.objects.new(name,me);s.collection.objects.link(o);o.location=pivot
 if parent:o.parent=obs[parent];o.location-=V(spec[parent]['blender'])
 obs[name]=o
 spec[name]=dict(parent=parent,blender=list(pivot),hingeXYZ=[pivot.x,pivot.z,-pivot.y],triangles=sum(len(p.vertices)-2 for p in me.polygons))
 return o
def loft(rows,n,c):
 # rings of elliptical sections (centre, two radius vectors)
 base=len(verts)
 for i,(p,u,v) in enumerate(rows):
  for j in range(n):
   a=TAU*j/n;verts.append(V(p)+V(u)*cos(a)+V(v)*sin(a))
  if i:
   for j in range(n):
    a=base+(i-1)*n+j;d=base+(i-1)*n+(j+1)%n
    face([a,d,d+n,a+n],c(i-1,j) if callable(c) else c)
 for k in [0,len(rows)-1]:
  face([base+k*n+j for j in range(n)],c(max(0,k-1),0) if callable(c) else c)
def oval(p,r,c,n=10,rot=0):
 x,y,z=p;a,h,d=r
 loft([((x,y+h*sin(t),z),(a*cos(t)*cos(rot),0,a*cos(t)*sin(rot)),(-d*cos(t)*sin(rot),0,d*cos(t)*cos(rot))) for t in [-1.46,-.76,0,.76,1.46]],n,c)
def tube(path,widths,c,n=8,flat=1,ref=(0,1,0)):
 rows=[]
 for i,(p,w) in enumerate(zip(path,widths)):
  ax=(V(path[min(i+1,len(path)-1)])-V(path[max(i-1,0)])).normalized()
  u=ax.cross(V(ref)).normalized();v=ax.cross(u)
  rows.append((p,u*w,v*w*flat))
 loft(rows,n,c)
def blade(p,q,w,h,c,side=(0,1,0)):
 axis=V(q)-V(p);norm=axis.cross(V(side)).normalized()
 if norm.z<0:norm=-norm
 cross=norm.cross(axis.normalized())
 loft([(V(p)+axis*t+norm*(h*f*.32),cross*(w*f),norm*(h*f)) for t,f in [(0,.55),(.3,1),(.65,.72),(1,.025)]],6,lambda i,j:c[min(i,len(c)-1)] if isinstance(c,list) else c)
def fish(rows,c,n=20):
 loft([((0,y,z),(w,0,0),(0,0,h))for y,w,h,z in rows],n,c)
def point(p,q,r,c,n=6):
 a=V(q)-V(p);u=a.normalized().orthogonal().normalized();v=a.normalized().cross(u)
 loft([(V(p)+t*a,u*r*f,v*r*f)for t,f in [(0,.67),(.22,1),(.67,.65),(1,.015)]],n,lambda i,j:c[i] if isinstance(c,list) else c)
def jewel(p,r,h,c,angle=0,n=6):
 # right-facing gem seen from the front
 x,y,z=p
 loft([((x,y-h*t,z),(r*f*cos(angle),0,r*f*sin(angle)),(-r*f*sin(angle)*1.13,0,r*f*cos(angle)*1.13))for t,f in [(0,.93),(.2,1),(.76,.63),(1,.15)]],n,lambda i,j:c[(j+i)%len(c)])
def eyes(x,y,z,r,iris=11,tilt=0,blush=True):
 for k in (-1,1):
  a=tilt*k
  for xx,dy,zz,w,d,h,c in [(0,0,0,1.1,.59,1.21,4),(0,-.19,0,1,.55,1.12,5),(0,-.57,-.16,.82,.248,.84,iris),(-.045,-.68,.046,.665,.22,.832,5),(-.17,-.875,.39,.305,.098,.32,6),(.33,-.86,-.31,.12,.06,.129,6)]:
   oval((k*(x+xx*r),y+dy*r,z+zz*r),(r*w,r*d,r*h),c,10 if c!=6 else 7,a)
  if blush:oval((k*(x+r*.54),y+r*.12,z-1.15*r),(.48*r,.226*r,.212*r),7,7)
def grin(y,z,w,open=False):
 if open:
  oval((0,y,z),(w,w*.23,w*.52),5,12)
  oval((0,y-w*.19,z-w*.23),(w*.59,w*.08,w*.211),7,8)
 else:
  tube([(w*t,y+.1*t*t,z+.394*w*t*t)for t in (-1,-.68,-.34,0,.34,.68,1)],[w*v for v in (.032,.095,.098,.11,.098,.095,.032)],5,6)
def ring(z,r,depth,c,ctr=(0,0),squash=1,n=16):
 loft([((ctr[0],ctr[1],z+depth*t),(r*f,0,0),(0,r*f*squash,0)) for t,f in [(-.5,.91),(-.27,1),(.28,1),(.5,.89)]],n,lambda i,j:c[i])
def leaf(p,q,w,h,c,side=(0,0,1)):
 blade(p,q,w,h,c,side)
def paddle(k,pos,d,cols,anim,w=.61):
 x,y,z=pos;start('Port' if k==-1 else 'Starboard',(x*k,y,z))
 for j in range(3):
  blade((k*x,y+j*.13,z),(k*(x+d[0]-j*.18),y+d[1]+j*w,z+d[2]+(.5-j)*w*.45),w*.82,w*.27,cols)
 mesh('Body',anim)
def fan(y,w,c,amp=.44):
 start('Tail',(0,y,0))
 for j in range(-2,3):
  leaf((0,y-.15,0),(0,y+w*(1.43+.15*abs(j)),w*j*.665),w*.59,.16,c)
 mesh('Body',('Y',amp,2,.45))
def puff(cols):
 fish([(-2.27,.85,.74,-.14),(-2.08,1.59,1.37,-.05),(-1.57,2.17,1.83,0),(-.79,2.54,2.28,0),(.23,2.61,2.39,0),(1.3,2.27,2.09,0),(2.03,1.72,1.46,0),(2.54,.82,.76,0),(2.77,.3,.34,0)],lambda i,j:3 if j>=10 else cols[min(i,len(cols)-1)] if j not in [0,9] else cols[0])
def sunny():
 puff([1,1,0,0,0,2,0])
 # Solar mane with ember tips, little cheek freckles
 for i in range(16):
  a=i*TAU/16;dx,dz=cos(a),sin(a)
  if abs(dz)<.16:continue
  r=3.14+.38*(i%2)
  point((2.07*dx,-.24,1.94*dz),(dx*r,.1,dz*r*.96),.495,[2,0,1])
 for k in (-1,1):
  for j in range(3):oval((k*(1.57+j*.22),-1.91+j*.229,.67+.16*(j%2)),(.118,.115,.12),3,6)
 for i in [-1,0,1]:
  blade((i*.6,-1.96,1.07),(i*.96,-1.63,2.07+.29*(i==0)),.36,.19,[2,0,10],(1,0,0))
 for k in [-1,1]:
  for j in range(3):
   x=.46+j*.36;z=-1.66+.15*j
   oval((x*k,-1.71+.052*j,z),(.104,.134,.108),2,7)
 eyes(.97,-2.235,.08,.596,8)
 grin(-2.32,-.45,.41,True)
 mesh()
 for k in [-1,1]:paddle(k,(2.15,-.41,-.31),(1.36,.05,.13),[2,0,1],('Z',k*.45,4,0),.51)
 fan(2.36,.88,[2,0,1])
def clown():
 rows=[(-2.44,.59,.54,-.12),(-2.26,1.23,1.14,0),(-1.78,1.72,1.61,0),(-1.31,1.9,1.8,.02),(-1.18,1.95,1.85,.03),(-.64,2.08,1.96,.03),(-.51,2.09,1.97,.03),(.54,1.96,1.86,.04),(.68,1.91,1.79,.05),(1.22,1.59,1.51,.05),(1.35,1.5,1.4,.05),(2.01,.87,.87,0),(2.12,.78,.76,0),(2.47,.54,.56,0),(2.61,.44,.42,0)]
 fish(rows,lambda i,j: [1,0,0,4,3,4,1 if j>=10 else 0,4,3,4,0,4,3,4][i])
 for j in range(6):
  y=-1.21+.403*j
  leaf((0,y,1.42),(0,y+.86,2.84-.117*j+.38*sin(j*1.2)),.36,.19,[2,0,4],(0,1,0))
 for k in [-1,1]:
  for i in range(3):oval((k*(1.53+.082*i),-1.926+.111*i,.16-.24*i),(.115,.09,.099),3,6)
 for k in [-1,1]:
  for j in range(4):
   oval((1.921*k,-.39+j*.234,.75-.055*j),(.115,.109,.101),3,6)
  blade((k*.22,-2.04,.88),(k*1.21,-1.76,1.38),.22,.127,[2,0,1])
 eyes(.84,-2.31,.08,.53,11)
 grin(-2.49,-.36,.33)
 mesh()
 for k in [-1,1]:paddle(k,(1.71,-.83,-.22),(1.12,.94,-.08),[0,1,4],('Y',k*.54,5,.36),.585)
 start('Tail',(0,2.27,0))
 fish([(2.23,.38,.44,0),(2.77,.24,.55,0),(3.36,.34,1.18,0),(3.76,.38,1.47,0),(3.95,.28,1.37,0),(4.08,.13,1.2,0)],lambda i,j:[4,0,1,3,4][i],12)
 mesh('Body',('Y',.61,4,.3))
def butterfly():
 fish([(-2.14,.53,.48,-.2),(-1.87,1.03,.99,-.03),(-1.39,1.34,1.41,0),(-.41,1.45,1.62,.03),(.65,1.22,1.39,0),(1.7,.52,.8,0),(2,.24,.46,0)],lambda i,j:3 if j>=10 else [0,0,4,0,1,4][i])
 eyes(.68,-1.978,.017,.49,11,.12)
 grin(-2.174,-.33,.304)
 for k in [-1,1]:
  tube([(k*.27,-1.12,1),(k*.52,-1.19,1.8),(k*.92,-1.34,2.23),(k*1.29,-1.36,2.38)],[.1,.083,.047,.04],4,7)
  oval((k*1.29,-1.36,2.38),(.17,.16,.18),12,7)
 jewel((0,-1.77,.87),.226,.19,[12,11,13])
 mesh()
 for k in [-1,1]:
  start('Port' if k<0 else 'Starboard',(k*.98,-.4,.04))
  for z,dx in [(1,3.6),(-1,3.04)]:
   for j in range(4):
    p=(k*.77,-.4+.31*j,.04);q=(k*(dx+.44*j-.19*j*j),-.36+.7*j,z*((3.35 if z>0 else 2.32)-.67*j))
    leaf(p,q,.69,.266,[1,0,4],(k*.45,.33,-z))
   for r,y,c in [(.7,-.587,4),(.54,-.66,3),(.42,-.735,11),(.282,-.795,12),(.141,-.855,13)]:
    oval((k*(2.68 if z>0 else 2.43),y,z*(1.76 if z>0 else 1.12)),(r,r*.21,r*.96),c,10)
   for j in range(3):
    t=.76
    x=.77+(dx+.44*j-.19*j*j-.77)*t
    y=-.4+.31*j+( .04+.39*j)*t
    h=z*((3.35 if z>0 else 2.32)-.67*j)*t+.01
    oval((k*x,y,h+.12*z),(.187,.175,.18),3,6)
  blade((k*2,.14,-.84),(k*2.85,2.5,-2.39),.23,.13,[4,4,12])
  mesh('Body',('Y',k*.44,2,.32))
 fan(1.72,.69,[0,1,4])
def turtle():
 # tiled carapace and reef growing along the spine
 oval((0,.2,.16),(2.52,2.77,1.45),2,16)
 oval((0,.19,-.41),(2.34,2.68,1.08),3,16)
 ring(-.13,2.63,.38,[8,9,10],(0,.19),1.09)
 for j in range(9):
  a=j*TAU/9
  x=1.69*sin(a);y=.18+1.79*cos(a)
  ring(.88,.84,.32,[2,0,1],(x,y),1.08,6)
  ring(1.09,.572,.22,[0,0,1],(x,y),1.08,6)
  ring(1.22,.31,.061,[2,0,9],(x,y),1.08,6)
 for k in (-1,1):
  for i in range(3):
   p=(k*(.33+i*.34),.46+.27*i,1.19);q=(k*(.7+i*.51),.79+.5*i,3.15-i*.47)
   tube([p, V(p).lerp(V(q),.57),q],[.226,.175,.099],14,7)
   for j in (-1,1):
    v=V(p).lerp(V(q),.68);u=v+V((j*.34,.04,.38))
    tube([v,u,u+V((0,0,.22))],[.122,.112,.072],7,6)
  for i in range(4):
   blade((.29*k,-.12,1.4),((.43+i*.49)*k,-1.4+.29*i,2.47-.29*i),.36,.17,[2,0,12])
 oval((0,-.7,1.91),(.46,.42,.46),3,10)
 for k in [-1,1]:
  leaf((k*1.34,1.53,-.39),(k*2.62,3.3,-1.01),.67,.284,[1,0,2])
 mesh()
 start('Head',(0,-1.65,-.24))
 oval((0,-2.72,-.37),(1.48,1.46,1.29),1,14)
 oval((0,-3.21,-.87),(1.24,1.036,.76),3,12)
 eyes(.83,-3.9,-.248,.418,2,.05)
 grin(-4.244,-.796,.505)
 for j in range(3):
  x=(j-1)*.47;oval((x,-3.72+.12*abs(j-1),.475),(.17,.111,.152),0,7)
 mesh('Body',('X',.125,1,.38))
 for k in (-1,1):
  start('Port' if k<0 else 'Starboard',(k*1.58,-1,-.58))
  loft([((x*k,y,z),(0,r,0),(0,0,h)) for x,y,z,r,h in [(1.31,-1,-.61,.55,.34),(2.2,-1.4,-.71,1.01,.462),(3.1,-1.53,-.93,1.1,.384),(4.16,-1.26,-1.26,.71,.242),(4.94,-.66,-1.41,.033,.026)]],10,lambda i,j:3 if j>=5 else [2,1,0,2][i])
  for j in range(3):
   oval((k*(2.44+j*.57),-1.8+j*.12,-.35-j*.208),(.27,.344,.096),2,6)
  mesh('Body',('Z',k*.49,1,0))
def ray():
 fish([(-2.62,.85,.34,0),(-2.25,1.89,.79,.04),(-1.42,2.4,1.25,.08),(.05,2.61,1.37,.08),(1.76,1.78,.95,.06),(2.55,.65,.53,.07)],lambda i,j:3 if j>=10 else [0,0,1,0,2][i])
 eyes(1.05,-2.29,.22,.46,12,.28,False)
 grin(-2.666,-.082,.422)
 for j in range(3):
  jewel((0,-2.4+j*.49,.62+j*.32),.19+.079*j,.216,[11,12,13])
 for k in [-1,1]:
  blade((k*.34,-2.54,.56),(k*2.21,-1.63,1.38),.32,.253,[2,0,12])
 mesh()
 for k in (-1,1):
  start('Port' if k<0 else 'Starboard',(1.53*k,0,.12))
  loft([((x*k,y,z),(0,w,0),(0,0,h))for x,y,z,w,h in [(1.31,0,0,2.07,1),(2.59,.18,.07,1.81,.76),(4.11,.41,.14,1.32,.48),(5.34,.9,.49,.73,.225),(6.24,2,1.57,.028,.023)]],12,lambda i,j:12 if j in (5,6) else 11 if j>6 else [0,0,2,4][i])
  for j in range(4):
   blade((k*1.74,-1.02+j*.76,.26),(k*(5.45-.51*j),1+j*.67,1.39-.24*j),.59,.28,[0,1,2])
  tube([(k*x,y,z) for x,y,z in [(1.76,-1.44,.42),(3.56,-.66,.62),(3.39,-.13,.81),(4.91,.54,.96),(5.88,1.55,1.46)]],[.05,.157,.143,.119,.036],12,6)
  for i in range(4):
   oval((k*(2.35+.46*i),-.25+.379*i,.909+.018*i),(.121,.18,.12),13,6)
  mesh('Body',('Z',k*.414,2,.1))
 for j in range(2):
  start('Whip' if j else 'Tail',(0,2+j*2.36,.12+j*.28))
  tube([(0,2+j*2.36,.12+j*.28),(0,3.22+j*2.36,.24+j*.54),(0,4.38+j*2.36,.4+j*.92)],[.42 if not j else .217,.26 if not j else .168,.226 if not j else .14],2,9,1,(1,0,0))
  if j:
   tube([(0,6.4,1.17),(0,7.13,2.14),(0,7.12,1.42),(0,8.1,2.93)],[.13,.26,.22,.018],12,6,1,(1,0,0))
  mesh('Body' if not j else 'Tail',('Y',.348,2,-j*1.25))
def royal():
 puff([0,0,1,0,0,2,0])
 ring(1.99,1.69,.44,[8,9,10])
 ring(2.35,1.58,.42,[15,14,15])
 ring(2.615,1.696,.24,[8,9,10])
 oval((0,0,2.47),(1.32,1.3,.84),15,12)
 for j in range(8):
  a=TAU*j/8;x=sin(a);y=-cos(a)
  q=(1.95*x,1.95*y,4.23-.54*(j%2))
  point((1.28*x,1.28*y,2.54),q,.633,[8,9,10],5)
  oval(q,(.193,.193,.193),10,7)
  oval((1.548*x,1.548*y,2.338),(.18,.18,.18),12,7)
 jewel((0,-1.88,3.14),.353,.192,[14,7,15])
 for k in [-1,1]:
  for i in range(5):
   a=i*.483
   oval((k*(1.95+.36*sin(a)-.15*max(0,i-2)),.99-i*.667,.39-.27*i),(.51,.502,.455),3,8)
  blade((k*.416,-2.19,.8),(k*1.88,-1.81,1.12),.264,.186,[8,9,10])
  tube([(k*1.86,.2,.52),(k*1.85,-1.21,-.49),(k*1.18,-2.05,-1.18),(0,-2.22,-1.33)],[.15,.15,.127,.117],9)
 eyes(1.05,-2.22,.113,.539,9,.13,False);grin(-2.34,-.452,.406)
 jewel((0,-2.24,-1.28),.535,.24,[9,10,8])
 jewel((0,-2.448,-1.28),.32,.182,[11,12,13])
 mesh()
 for k in [-1,1]:paddle(k,(2.12,-.48,-.01),(1.78,.46,.72),[8,9,10],('Z',k*.285,2,.4))
 start('Train',(0,1.03,.65))
 for j in range(-2,3):
  blade((j*.81,.65,.78),(j*1.33,4.15-.22*abs(j),-1.64+.287*abs(j)),.98,.33,[15,14,9],(1,0,0))
 mesh('Body',('X',.19,1,0))
def crystal():
 puff([1,0,0,2,2,0,1])
 for j in range(11):
  a=TAU*j/11;x=sin(a);y=-cos(a)
  if j==0:continue
  point((1.68*x,1.58*y,1.18),(3.3*x,3.26*y,3.07+.63*(j%2)),.617,[11,12,13] if j%2 else [2,1,7])
 for j in range(-2,3):
  point((j*.56,.025,1.97),(j*1.12,.24,5.06-abs(j)*.65),.774 if j==0 else .524,[11,12,13]if j%2==0 else [2,1,3],5)
 for k in [-1,1]:
  for j in range(3):
   blade((k*.29,-2.23,.4+j*.324),(k*(1.92+.26*j),-1.95+j*.34,1.22+j*.36),.315,.268,[2,0,1])
  for i in range(3):
   jewel((k*(1.634+i*.22),-1.989+.238*i,-.359+.294*i),.14,.114,[12,13])
 eyes(.985,-2.218,-.039,.544,12,.269,False)
 grin(-2.297,-.56,.34,True)
 for j in range(-3,4):
  t=j*.41
  x=2.46*sin(t);y=-2.12*cos(t)
  point((x*.73,y*.76,-.75),(x,y,-2.3+.58*abs(t)),.412,[11,12,13] if j%2 else [2,0,1],5)
 jewel((0,-2.181,1.449),.537,.351,[11,12,13,12])
 mesh()
 for k in [-1,1]:paddle(k,(2.12,-.32,-.15),(1.69,.43,.54),[2,12,13],('Z',k*.456,2,-.34),.63)
 fan(2.38,1.04,[2,1,13],.37)
def gltf(pt):return [-pt[0],pt[2],pt[1]]
def finish(idx):
 b.context.view_layer.update()
 # Turn all local axes half a turn around Z so glTF front is -Z.
 copies={o.name:[o.matrix_world@v.co for v in o.data.vertices] for o in obs.values()}
 radius=max(hypot(v.x,v.y)for lst in copies.values() for v in lst)
 factor=radii[idx]*.955/1.3/radius
 for nm,o in obs.items():
  p=o.location
  o.location=V((-p.x,-p.y,p.z))*factor
  for v in o.data.vertices:v.co=V((-v.co.x,-v.co.y,v.co.z))*factor
  o.data.update()
  info=spec[nm];info['hinge']=[round(x*factor,6)for x in gltf(info.pop('blender'))];info.pop('hingeXYZ')
  pts=copies[nm];mid=V([(max(v[i]for v in pts)+min(v[i]for v in pts))*.5 for i in range(3)])
  info['box']=[round(x*factor,6)for x in gltf(mid)]
  if actions[nm]:
   axis,amp,n,phase=actions[nm];info['stroke']=[axis,amp,n,phase]
 root=obs['Body']
 b.context.view_layer.update()
 b.ops.export_scene.gltf(filepath=str(P/(nameID+'.glb')),export_animations=False,export_image_format='AUTO',export_normals=False)
 for nm,o in obs.items():
  if not actions[nm]:continue
  axis,amp,n,phase=actions[nm]
  for f in range(1,98,2):
   a=TAU*(f-1)/96*n+phase
   o.rotation_euler['XZY'.index(axis)]=(-1 if axis=='Z' else 1)*amp*sin(a)
   o.keyframe_insert(data_path='rotation_euler',frame=f)
 for f in range(1,98,2):
  a=TAU*(f-1)/96
  root.location.z=.063*factor*sin(a)
  root.keyframe_insert(data_path='location',frame=f)
 s.frame_set(1)
 b.ops.object.select_all(action='DESELECT');root.select_set(True);b.context.view_layer.objects.active=root
 for a in b.context.screen.areas:
  if a.type=='VIEW_3D':
   a.spaces.active.shading.color_type='TEXTURE';a.spaces.active.overlay.show_overlays=False
   a.spaces.active.region_3d.view_distance=6;a.spaces.active.region_3d.view_rotation=V((-.42,-1,-.22)).to_track_quat('-Z','Y')
 b.context.preferences.filepaths.save_version=0
 b.ops.wm.save_as_mainfile(filepath=str(P/(nameID+'.blend')),compress=True)
 return {'nodes':spec,'normalRadius':radii[idx],'triangles':sum(e['triangles']for e in spec.values())}
data={}
for i,fn in enumerate([sunny,clown,butterfly,turtle,ray,royal,crystal]):
 new(i);fn();data[nameID]=finish(i)
(P/'rig.json').write_text(json.dumps(data,indent=2))
