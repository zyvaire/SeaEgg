import bpy as b, math, random,json
from math import *
from mathutils import Vector as V
from pathlib import Path
D=Path(__file__).resolve().parents[1]
def reset():
 b.ops.wm.read_factory_settings(use_empty=True)
 global verts,faces,uvs,mats,weights,bones,tag
 verts=[];faces=[];uvs=[];mats=[];weights=[];bones={};tag=None
reset()
def bone(n,pos,end,parent=None):bones[n]=(pos,end,parent)
def vert(p,c):
 p=V(p);verts.append(tuple(p));x,y,z=p
 uvs.append(c if isinstance(c,tuple) else (.5-y/16,1-(548+c*72)/1024))
 if tag=='wing':
  pref='L' if x<0 else 'R';w=max(0,min(2,(abs(x)-1.4)/3.45));k=min(1,int(w));wt={pref+str(k):1-(w-k),pref+str(k+1):w-k}
 elif tag:wt={tag:1}
 else:
  a=min(5,max(0,(-y+.55)/1.52));i=min(4,int(a));wt={'Spine'+str(i):1-(a-i),'Spine'+str(i+1):a-i}
  if y>2:
   h=min(1,(y-2)/1.5);wt={'Spine0':1-h,'Head':h}
 weights.append(wt);return len(verts)-1
def face(ids,m=0):faces.append(ids);mats.append(m)
def tube(points,r,c,n=7,m=0):
 pts=list(map(V,points));prev=None
 for i,p in enumerate(pts):
  d=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
  if prev is None:prev=V((1,0,0)) if abs(d.x)<.85 else V((0,1,0))
  u=(prev-d*prev.dot(d)).normalized();prev=u;v=d.cross(u)
  a,h=r[i] if type(r[i])==tuple else (r[i],r[i])
  ring=[]
  for j in range(n):
   t=tau*j/n;pt=p+a*cos(t)*u+h*sin(t)*v
   ring.append(vert(pt,c(i,j,pt) if callable(c) else c[i] if type(c)==list else c))
  if i:
   for j in range(n):face([old[j-1],old[j],ring[j],ring[j-1]],m)
  else:face(ring[::-1],m)
  old=ring
 face(ring,m)
def gem(p,r,c,m=1,n=7):
 x,y,z=p;a,h,k=r
 tube([(x,y,z+k*t) for t in (-1,-.5,0,.5,1)],[(a*f,h*f) for f in (.06,.82,1,.82,.06)],c,n,m)
def fin(rays,s):
 grid=[]
 for i in range(len(rays)-1):
  for j in range(5+(i==len(rays)-2)):
   f=j/5;row=[];a,e=[V(rays[i][k]).lerp(V(rays[i+1][k]),f) for k in range(2)]
   for k in range(7):
    t=k/6;pt=a.lerp(e,t*(1-.21*sin(pi*f)*t));pt.z+=.22*sin(pi*t)*sin(pi*f)
    row.append(vert(pt,((i+f)/(len(rays)-1)*.99+.005,.995-.49*t)))
   if grid:
    for k in range(6):
     ids=[grid[-1][k],grid[-1][k+1],row[k+1],row[k]]
     face(ids if s>0 else ids[::-1],2)
   grid.append(row)
 for a,e in rays:
  tube([a,V(a).lerp(V(e),.54),V(a).lerp(V(e),.9),e],[.112,.072,.039,.006],[1,3,5,6],6)
 tube([verts[row[-1]] for row in grid],[.023]*len(grid),5,4,1)
bone('Spine0',(0,0,0),(0,2,0))
bone('Head',(0,2,0),(0,4,0),'Spine0')
bone('Jaw',(0,4,-.21),(0,5.6,-.32),'Head')
for i in range(1,6):bone('Spine'+str(i),(0,.55-i*1.52,0),(0,.55-(i+1)*1.52,0),'Spine'+str(i-1))
for s,pref in [(-1,'L'),(1,'R')]:
 for i,x in enumerate([.55,3.1,6.5]):bone(pref+str(i),(s*x,1-i*.4,0),(s*(x+2),.6-i*.4,0),'Spine0' if not i else pref+str(i-1))
def height(y):return .34*sin(y*1.05)+.11*cos(y*1.8)
ys=[-7.4,-6.8,-6,-5,-4,-3,-2,-1,0,1,1.6,2.3,3,3.7,4.2,4.7,5.2,5.75,6.1]
rs=[.03,.12,.18,.23,.31,.42,.55,.79,1,1.07,.95,.7,.61,.76,.87,.8,.64,.42,.07]
def radius(y):
 for i in range(1,len(ys)):
  if y<=ys[i]:return rs[i-1]+(y-ys[i-1])/(ys[i]-ys[i-1])*(rs[i]-rs[i-1])
 return .01
def pt(s,x,y,z):return (s*x,y,height(y)+z)
tube([(0,y,height(y)) for y in ys],[(r,r*(.53 if y>4.6 else .84)) for r,y in zip(rs,ys)],lambda i,j,p: (4 if 2<=j<=6 else 3 if j in [1,7] else 2 if j in [0,8,10,14] else 1),16)
for s in [-1,1]:
 tag='wing'
 rays=[((s*x,y,z),(s*u,v,w)) for x,y,z,u,v,w in [(.66,1.38,.48,2.3,-3.4,-.35),(1.65,1.94,.92,3.85,-4.65,-.22),(2.85,2.32,1.42,5.8,-4.12,.26),(4,2.12,1.68,7.35,-3.25,.59),(5.1,1.75,1.81,8.65,-1.86,1.44),(6.22,1.22,1.94,9.12,.29,2.66)]]
 fin(rays,s)
 lead=[a for a,e in rays]+[rays[-1][1]]
 tube(lead,[.48,.43,.37,.29,.21,.125,.009],[1,2,2,3,3,4,6],9)
 tube([(x,y+.18*(1-i/6),z+.32*(1-i/6)) for i,(x,y,z) in enumerate(lead)],[.084,.077,.065,.05,.035,.02,.005],5,5,1)
 for i,(x,y,z) in enumerate(lead[1:5]):
  tube([(x,y,z),(x+s*.36,y+.22,z+.34),(x+s*(1.25-.14*i),y+.25,z+.8)],[.24,.17,.005],[2,4,5],5)
 tag=None
 for i in range(13):
  y=2.5-i*.64;r=radius(y)
  tube([pt(s,r*.61,y+.4,r*.21),pt(s,r*.83,y,r*.31),pt(s,r*1.12,y-.86,r*.43)],[r*.16,r*.24,.009],[1,3 if i%2 else 2,4],6)
  gem(pt(s,r*1.02,y,r*.24),(.05,.114,.061),5)
 for i in range(2):
  y=-2-i*2.23;r=radius(y)
  fin([((s*r,y+.4,height(y)),(s*(.7+r),y-2.3,height(y)-.41)),((s*(r+.35),y+.11,height(y)+.15),(s*(1.2+r),y-2.52,height(y))),((s*(r+.58),y-.12,height(y)+.2),(s*(2.1+r-i*.4),y-1.9,height(y)+.42))],s)
 tag='Head'
 for i in range(3):
  tube([pt(s,.46,4.32,.31-i*.24),pt(s,.9,3.61,.72-i*.42),pt(s,1.26,3.15,1.16-i*.65),pt(s,1.64,2.24+i*.24,1.98-i*.98),pt(s,1.7,1.64+i*.5,2.47-i*1.12)],[.27,.32,.21,.12,.004],[1,2,3,5,6],6)
 for i in range(3):
  tube([pt(s,.55,4.7-i*.34,-.1),pt(s,1.02,4.02-i*.37,.04),pt(s,1.85-i*.14,3.42-i*.64,.4-i*.35)],[.12,.24,.008],[2,4,5],5)
 tube([pt(s,.29,5.52,.15),pt(s,.66,4.85,.34),pt(s,.88,4.39,.47),pt(s,1.02,3.5,.81)],[.065,.22,.2,.003],[2,3,4,5])
 for d,cc,m in [(0,0,0),(.055,5,1),(.076,6,1)]:
  tube([pt(s,.58+d,5.36,.03),pt(s,.85+d,4.97,.075),pt(s,.94+d,4.56,.20)],[.016,.202-d*1.48,.006],cc,8,m)
 tube([pt(s,.22,5.9,0),pt(s,.39,5.71,.09),pt(s,.45,5.57,.12)],[.02,.064,.006],0)
 tube([pt(s,.64,4.48,-.21),pt(s,1.35,4.08,-.51),pt(s,1.99,3.36,-.74),pt(s,2.55,2.2,-.53),pt(s,3.07,.78,-.75)],[.076,.055,.036,.025,.005],5,5,1)
 for j in range(4):
  y=5.12+j*.18;x=radius(y)*.93
  tube([pt(s,x,y,-.16),pt(s,x,y,-.33)],[.062,.002],6,5)
 tag='Jaw'
 tube([pt(s,.68,4.64,-.16),pt(s,.52,5.24,-.25),pt(s,.32,5.74,-.23),pt(s,.02,6,-.11)],[.16,.146,.11,.04],[1,3,4,5])
 tag=None
for i in range(15):
 y=3.78-i*.67;r=radius(y)
 tube([(0,y,height(y)+r*.56),(0,y-.19,height(y)+r*.99),(0,y-.92,height(y)+r*1.64)],[r*.25,r*.19,.007],[2,3,5],6)
tag='Head'
for i in range(3):
 y=4.66-i*.42
 tube([(0,y,height(y)+.36),(0,y-.19,height(y)+.8),(0,y-.77,height(y)+1.28+.38*i)],[.21,.137,.004],[2,4,6],6)
gem((0,4.72,height(4.72)+.56),(.21,.26,.31),5)
tag='Spine5'
for i in range(8):
 t=i*pi/4;h=.87 if i%2==0 else .47
 tube([(0,-7.21,height(-7.21)),(cos(t)*h,-7.21+sin(t)*h,height(-7.21))],[.21,.005],[4,6],5,1)
gem((0,-7.21,height(-7.21)),(.29,.29,.27),6)
def make(name):
 mesh=b.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
 ob=b.data.objects.new(name,mesh);b.context.collection.objects.link(ob)
 img=b.data.images.load(str(D/'Textures/Veilwing.png'));img.pack()
 for i,lab in enumerate(['Scales','Stars','Veil']):
  mat=b.data.materials.new(lab);mat.use_nodes=True;nodes=mat.node_tree.nodes;link=mat.node_tree.links.new;bs=nodes.get('Principled BSDF')
  tex=nodes.new('ShaderNodeTexImage');tex.image=img;tex.location=(-460,250)
  link(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.39;bs.inputs['Metallic'].default_value=.16
  if i:
   link(tex.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=1.55 if i==1 else .17
  if i==2:bs.inputs['Alpha'].default_value=.93
  mesh.materials.append(mat)
 uv=mesh.uv_layers.new()
 for poly,idx in zip(mesh.polygons,mats):
  poly.material_index=idx
  for l in poly.loop_indices:uv.data[l].uv=uvs[mesh.loops[l].vertex_index]
 if bones:
  arm=b.data.armatures.new('Skeleton');rig=b.data.objects.new('VeilwingRig',arm);b.context.collection.objects.link(rig);b.context.view_layer.objects.active=rig;b.ops.object.mode_set(mode='EDIT')
  for n,(a,e,parent) in bones.items():
   bn=arm.edit_bones.new(n);bn.head=a;bn.tail=e
   if parent:bn.parent=arm.edit_bones[parent]
  b.ops.object.mode_set(mode='OBJECT');ob.parent=rig;ob.modifiers.new('Rig','ARMATURE').object=rig
  for n in bones:
   g=ob.vertex_groups.new(name=n)
   for i,w in enumerate(weights):
    if w.get(n,0)>0:g.add([i],w[n],'REPLACE')
  rig.animation_data_create()
  for act,frames,power in [('ForwardSwim',96,1.22),('HatchReveal',120,1),('IdleSwim',144,.77)]:
   ac=b.data.actions.new(act);ac.use_fake_user=True;rig.animation_data.action=ac
   for f in range(0,frames+1,4):
    t=tau*f/frames;reveal=act=='HatchReveal'
    for bn in rig.pose.bones:
     n=bn.name;bn.rotation_mode='XYZ';x=y=z=0
     if n[0] in 'LR':
      k=int(n[1]);s=1 if n[0]=='R' else -1
      x=.125*power*sin(t-.69*k)
      if reveal:x+= (.77-.13*k)*(1-min(1,max(0,(f-12)/48)))**2
      z=s*.048*cos(t-k)
     if n.startswith('Spine'):
      k=int(n[-1]);z=(.047 if not k else .113)*power*sin(t-.77*k);x=.038*cos(t-.71*k)
     if n=='Head':x=.063*sin(t)+(.38*sin(t/2)**4 if reveal else 0);z=-.042*sin(t)
     if n=='Jaw':x=-.48*sin(t/2)**8 if reveal else -.035*(1+sin(t))
     bn.rotation_euler=(x,y,z);bn.keyframe_insert('rotation_euler',frame=f+1)
  b.context.scene.frame_end=145;b.context.scene.frame_set(1)
 else:b.context.view_layer.objects.active=ob
 ob.select_set(True)
 sc=b.context.scene;sc.render.fps=24
 b.ops.wm.save_as_mainfile(filepath=str(D/'Source'/(name+'.blend')))
 b.ops.export_scene.gltf(filepath=str(D/'Exports'/(name+'.glb')),export_animation_mode='ACTIONS',export_force_sampling=True,export_yup=True)
make('Veilwing')
reset()
def shell(a,z,r):return (cos(a)*r,sin(a)*r,z)
def rad(z):return sqrt(max(.001,1-(z/1.46)**2))*(1-.19*z)
zs=[-1.45+i*2.9/12 for i in range(13)]
tube([(0,0,z) for z in zs],[rad(z) for z in zs],lambda i,j,p:(.006+.98*j/32,.99-.47*i/12),32,2)
for j in range(8):
 a=j*tau/8
 for side in [-1,1]:
  path=[shell(a+side*.34*sin((z+1.4)*pi/1.41),z,rad(z)+.03) for z in zs]
  tube(path,[.036]*13,4 if side==1 else 5,4,side==1)
 for z in [-.83,0,.78]:
  x,y,_=shell(a,z,rad(z)+.03)
  gem((x,y,z),(.117,.117,.21),[2,3,5,4,6],0,6)
 tube([shell(a,z,r) for z,r in [(.39,.84),(.79,.81),(1.08,.8),(1.51,.86)]],[.094,.136,.082,.006],[1,3,4,6],6)
 tube([shell(a,z,r) for z,r in [(-1.44,.13),(-1.19,.71),(-.87,1),(-.62,1.16)]],[.14,.184,.11,.006],[2,3,4,5],6)
for s in [-1,1]:
 for j in range(8):
  t=j*pi/4;h=.64 if j%2==0 else .35
  tube([(0,s*1.07,0),(h*cos(t),s*1.08,h*sin(t))],[.143,.005],[5,6],5,1)
 gem((0,s*1.12,0),(.21,.16,.26),[3,4,5,5,6],0)
gem((0,0,1.41),(.22,.22,.4),[2,3,4,5,6],0)
make('VeilwingEgg')
