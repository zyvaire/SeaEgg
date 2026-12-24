import bpy as b,bmesh,os,random
from math import *
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.render.fps=24;s.frame_end=96
colors="07091b 141934 252f51 3e5074 849bbb 080313 fff5cd b1c8dd 570f23 b61218 ff3904 ff8b0a ffe064 fffdda 6d3344 344266".split()
im=b.data.images.new('Riftfang',128,128,alpha=False)
im.pixels[:]=[v for y in range(128) for x in range(128) for v in ([int(colors[x//32+y//32*4][i:i+2],16)/255 for i in (0,2,4)]+[1])]
im.filepath_raw=str(P/'Riftfang.png');im.file_format='PNG';im.save();im.pack()
mat=b.data.materials.new('Caldera');mat.use_nodes=True
nt=mat.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-480,240)
bs=nt.nodes.get('Principled BSDF');nt.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.38
verts=[];faces=[];cols=[];wg=[]
joint='Skull'
def pt(v):
 verts.append(V(v));wg.append(spine(v[0]) if joint=="spine" else joint if isinstance(joint,str) else dict(joint));return len(verts)-1
def face(f,c):faces.append(f);cols.append(c)
def strip(r,t,cs):
 if type(cs)==int:cs=[cs]
 for i in range(len(r)):face((r[i-1],r[i],t[i],t[i-1]),cs[i%len(cs)])
def sweep(ps,rs,cs,n=7,ax=(0,1,0)):
 ps=list(map(V,ps))
 if len(ps)==9:
  cells=[V((*p,r)) for p,r in zip(ps,rs)]
  out=[]
  for j in range(8):
   a,b,c,d=[cells[min(8,max(0,j+i))]for i in (-1,0,1,2)]
   for m in range(5):
    f=m/5
    out.append(b+.5*f*((c-a)+f*((2*a-5*b+4*c-d)+f*(-a+3*b-3*c+d))))
  out.append(cells[-1]);ps=[v.xyz for v in out];rs=[v.w for v in out]
 for j,(p,w) in enumerate(zip(ps,rs)):
  a=(ps[min(j+1,len(ps)-1)]-ps[max(0,j-1)]).normalized()
  u=V(ax);v=a.cross(u).normalized();u=v.cross(a)
  if type(w)==tuple:l,h=w
  else:l=h=w
  r=[pt(p+u*l*cos(t*tau/n)+v*h*sin(t*tau/n)) for t in range(n)]
  if j:strip(last,r,cs)
  else:face(r,cs if type(cs)==int else cs[0])
  last=r
 face(r,cs if type(cs)==int else cs[-1])
def spine(x):
 t=max(0,min(6,(x+.5)/1.14));i=int(t)
 return {chain[i]:1-t+i,chain[min(i+1,6)]:t-i} if i<6 else {chain[6]:1}
chain=['Skull']+['Peduncle%02d'%i for i in range(1,6)]+['Scythe']
def hull(seq,c,n=14):
 sweep([(x,0,z) for x,z,w,h in seq],[(w,h)for x,z,w,h in seq],c,n)
armor=[1,2,3,2,1,0,1];heat=[9,10,11,12,11,10,9]
# keel and articulated caudal stalk
joint='spine'
body=[(-5.3,.1,1.22,.82),(-4.55,.08,1.75,1.74),(-3.52,.05,1.99,2.02),(-2,.03,2.07,2.19),(-.8,.0,1.96,2.06),(.4,-.04,1.8,1.85),(1.65,-.13,1.51,1.52),(2.78,-.16,1.17,1.18),(3.9,-.14,.85,.88),(4.95,-.08,.55,.65),(5.85,.02,.435,.48),(6.58,.15,.32,.32)]
hull(body,[1,2,2,3,2,3,2,1,1,15,7,7,15,2])
# tapered wedge skull with a concave bite
joint='Skull'
hull([(-8.26,.66,.14,.08),(-7.85,.69,.87,.38),(-7.27,.844,1.33,.625),(-6.54,.99,1.62,.83),(-5.66,1,1.81,1.05),(-4.84,.76,1.94,1.25),(-3.73,.5,1.87,1.53)],[1,2,2,3,2,3,2,1,15,7,8,8,7,15])
hull([(-6.22,-.42,1.18,.14),(-5.75,-.47,1.58,.67),(-5.09,-.48,1.74,1.14),(-4.31,-.32,1.69,1.29)],[5,8,8,5,5,5,5,8],8)
joint='Jaw'
hull([(-7.84,-1.03,.54,.186),(-7.45,-1.095,1.058,.368),(-6.91,-1.17,1.28,.46),(-6.19,-1.24,1.51,.55),(-5.41,-1.07,1.66,.63),(-4.37,-.88,1.61,.59)],[3,7,8,8,9,8,7,3,15,7,7,7,7,15])
def tooth(p,v,w):
 p=V(p);v=V(v);sweep([p+V((0,-p.y*.154,-copysign(.38 if v.z<0 else .145,v.z))),p,p+v*.39,p+v*.79+V((.036,0,0)),p+v+V((.102,0,0))],[w*.84,w,w*.76,w*.329,.006],[7,6,6,6,6,7],6)
for k in [-1,1]:
 def p(x,y,z):return V((x,k*y,z))
 def edge(ps,rs,c=armor,n=7):sweep([p(*u) for u in ps],rs,c,n)
 for jaw in [0,1]:
  joint='Jaw' if jaw else 'Skull'
  for i in range(8):
   x=-7.65+.294*i+.125*jaw;y=.65+.99*(1-exp(-.32*i))-.18*jaw
   z=(-.99+.043*i) if jaw else .423-i*.053
   v=(1 if jaw else -1)*(.52+.15*cos(i*pi)+(.24 if i in [1,5] else 0))
   tooth(p(x,y,z),p(-.08,.022,v),.158)
   tooth(p(x+.04,y-.292,z),p(-.09,-.041,v*.68),.109)
  for i in range(2):tooth(p(-7.64+.12*jaw,.13+.26*i,-.94 if jaw else .41),p(-.05,0,.52 if jaw else -.65),.148)
 joint='Jaw'
 edge([(-7.51,.66,-1.14),(-6.6,1.47,-1.23),(-5.32,1.86,-.84),(-4.22,1.91,-.66)],[.09,.207,.343,.012],[15,7,4,3,2,1,2])
 joint='Skull'
 edge([(-7.96,.51,.64),(-7.24,1.22,.63),(-6.55,1.56,.54),(-5.42,1.91,.13),(-4.39,2.03,-.23)],[.126,.23,.209,.24,.036],[2,3,15,3,2,7,7])
 # temple, brow, pupil, nostril
 edge([(-7.04,1.29,.92),(-6.3,1.712,1.044),(-5.41,1.902,1.24),(-4.48,1.94,1.71)],[.09,.29,.394,.015],5)
 edge([(-6.69,1.678,.935),(-6.07,2.019,1.045),(-5.62,2.21,1.221),(-5.14,2.177,1.434)],[.02,.148,.117,.008],heat)
 edge([(-6.24,1.99,1.023),(-5.956,2.155,1.09),(-5.59,2.294,1.245)],[.016,.072,.004],13)
 edge([(-7.58,.82,.98),(-6.37,1.746,1.328),(-5.41,2.02,1.666),(-4.09,2.19,2.16)],[.085,.275,.365,.015],[0,1,2,4,2,1,0])
 edge([(-7.98,.36,.76),(-7.64,.89,.88),(-7.35,1.12,.99)],[.014,.084,.007],0)
 # two broken lines of bronze sensory pits along the snout
 for i in range(4):
  x=-7.69+.205*i;y=.878+.18*i;z=.786+.044*i
  edge([(x,y-.224,z),(x+.01,y+.045,z),(x+.04,y+.076,z+.017)],[.073,.072,.043],[0,8,10,11,9],5)
 # flared jaw-hinge scutes
 for i in range(3):
  x=-6.56+.518*i
  edge([(x,1.341+.106*i,.649),(x+.23,1.678+.143*i,.583),(x+.726,1.826+.125*i,.321)],[.154,.202,.011],[2,3,15,1,1,0,1])
 # three dimensional hot gill crescents
 for i in range(3):
  x=-4.81+i*.781
  def gill(dx,dy):
   return [(x+dx,1.28+dy,1.57),(x+.42+dx,1.99+dy,.848),(x+.63+dx,2.14+dy,.07),(x+.36+dx,2.01+dy,-.84),(x-.03+dx,1.48+dy,-1.47)]
  edge(gill(0,0),[.101,.294,.36,.296,.048],armor)
  edge(gill(.076,.227),[.011,.126,.145,.117,.01],heat)
  edge(gill(.105,.32),[.004,.034,.052,.03,.003],12,5)
 # cephalic blade forks
 for i in range(2):
  edge([(-4.84,1.51,-.23-i*.6),(-4.33,2.03,-.47-i*.52),(-3.71,2.52,-.79-i*.54)],[.31,.216,.009],[1,2,3,2,1,10,8])
 # paired swept fins, angular leading blades, volcanic vents
 joint='FinL' if k<0 else 'FinR'
 def wing(data,cs):
  sweep([p(x,y,z)for x,y,z,a,b in data],[(a,b)for x,y,z,a,b in data],cs,8,(1,0,0))
 wing([(-1.93,1.1,-.81,1.32,.61),(-1.58,2.34,-1.11,1.46,.512),(-.82,3.33,-1.53,1.23,.41),(.44,4.68,-2.07,.88,.284),(1.82,5.75,-2.31,.39,.171),(2.97,6.31,-2.16,.02,.009)],[2,1,2,3,1,2,1,0])
 wing([(-1.99,1.39,-.95,.58,.38),(-1.54,2.61,-1.13,.49,.57),(-.54,3.62,-1.64,.36,.469),(.41,4.66,-2.09,.252,.319),(1.68,5.65,-2.31,.096,.17)],[8,10,12,10,9,10,11,9])
 wing([(-.94,1.52,-1.13,.63,.38),(.12,2.88,-1.52,.614,.33),(1.14,3.56,-1.77,.03,.01)],[1,2,2,3,2,10,3,1])
 wing([(-2.55,1.64,-.73,.49,.44),(-2.53,2.52,-1.11,.52,.408),(-1.67,3.59,-1.65,.26,.25),(-.47,4.48,-2.00,.015,.016)],[2,3,4,2,1,15,3,2])
 # serrated aft edges
 for i in range(3):
  wing([(-1.02+.77*i,2.29+.679*i,-1.27-.31*i,.535,.267),(-.06+.76*i,2.87+.608*i,-1.562-.25*i,.446,.224),(.99+.65*i,3.22+.671*i,-1.634-.224*i,.012,.012)],[2,3,2,1,0,8,10,1])
# tessellated lateral shield scales
joint='spine'
for i,(x,_,r,h) in enumerate(body[4:10]):
 z=body[i+4][1]
 for k in [-1,1]:
  for j in [-1,0,1]:
   a=j*.744;u=V((0,k*cos(a),sin(a)));v=V((0,-k*sin(a),cos(a)))
   mid=V((x-.312*abs(j),0,z))+u*r*.926
   def loc(s,t,w):return mid+V((s,0,0))+v*t*r+u*w*r
   ring=[pt(loc(*w))for w in [(-.81,.08,-.12),(-.46,.385,.012),(.29,.32,.044),(.99,-.01,-.044),(.22,-.34,.028),(-.45,-.38,.024)]]
   core=pt(loc(.018,.04,.225))
   for l in range(6):face((ring[l-1],ring[l],core),[1,3,2,1,2,1][l])
   face(ring,0)
   if (i+j)%2==0:
    sweep([loc(-.42,-.052,.062),loc(-.353,.069,.149),loc(-.19,.192,.169),loc(-.2,.31,.073)],[.008,.037,.034,.012],heat,5,(1,0,0))
    sweep([loc(-.51,.27,.056),loc(-.133,.1,.221),loc(.02,.04,.213),loc(.57,-.12,.084)],[.011,.047,.075,.006],heat,5,(1,0,0))
  if i in [2,4]:
   edge([(x-.44,.55*r,-.61*h),(x+.05,1.06*r,-h),(x+1.24,1.54*r,-1.36*h)],[.356,.288,.013],[3,2,1,1,8,10,2])
# volcanic fins with stepped fissures and a serrated trailing edge
def sail(rows,fire=True):
 for j,(x,z,w,r) in enumerate(rows):
  row=[]
  for k in [-1,1]:
   side=[]
   for i in range(11):
    u=i/10
    side.append(pt((x+w*(2*u-1+.078*sin(3*i+5*j)*sin(pi*u)),k*r*(.2+.8*sin(pi*u)),z+.127*sin(i*3+j*7)*sin(pi*u)*sin(j*pi/(len(rows)-1)))))
   if j:
    for i in range(10):
     c=[15,3,2,2,1,1,1,2,1,0][i]
     if fire:
      if i==[2,3,4,3,4,5,4,3,4][j%9] or i==9:c=10
      if (j in [2,5,7] and i in [5,6,7,8]) or (i==7 and j in [3,4]):c=10
      if j>=len(rows)-2:c=[2,1,8,10,12,11,10,9,11,12][i]
     a,b1,c1,d=side[i],side[i+1],old[k][i+1],old[k][i]
     face((a,b1,d),c)
     face((b1,c1,d),11 if c==10 and i%2 else 9 if c==10 else c)
   row.append(side)
  now={-1:row[0],1:row[1]}
  if j:
   for i in [0,-1]:face((old[-1][i],old[1][i],row[1][i],row[0][i]),3 if i==0 else 10)
  if j==0 or j==len(rows)-1:
   for i in range(10):face((row[0][i],row[0][i+1],row[1][i+1],row[1][i]),1 if j==0 else 11)
  old=now
sail([(-.31,1.48,2.28,.68),(-.12,2.08,1.68,.56),(-.08,2.49,1.24,.47),(.03,2.98,.908,.417),(.28,3.58,.68,.368),(.58,4.02,.58,.24),(1.04,4.48,.48,.16),(1.56,4.841,.349,.102),(2.29,5.14,.018,.014)])
for x,z,w,h in [(-5.35,1.69,.6,.79),(-4.18,1.77,.61,.99),(-2.94,1.805,.71,1.19),(1.86,1.015,.77,1.28),(3.11,.654,.56,.93),(4.22,.486,.45,.71)]:
 sweep([(x,0,z),(x+.11,0,z+.31*h),(x+.961,0,z+h)],[(w*.73,w),(w*.59,w*.64),(.013,.015)],[2,1,3,1,2,9,10,1],8,(0,1,0))
for k in [-1,1]:
 for i in range(4):
  x=.48+i*1.207
  edge([(x,1.418-.293*i,.373),(x+.58,1.901-.39*i,.458),(x+1.751,1.95-.39*i,.79)],[.278,.247,.009],[2,1,3,2,1,9,10])
joint='Scythe' 
for k in [1,-1]:
 def caud(x,z,w,r):return (x-(.38*z/4 if k<0 else 0),z*(1 if k>0 else -.825),w,r)
 sail([caud(*s)for s in [(6.48,-.12,.731,.345),(6.58,.55,.782,.39),(6.74,1.12,.85,.34),(6.99,1.68,.928,.306),(7.36,2.16,.907,.284),(7.789,2.68,.824,.196),(8.16,3.08,.645,.152),(8.67,3.45,.438,.086),(9.48,3.92,.015,.013)]])
for k in [-1,1]:
 edge([(5.98,.18,.08),(6.77,.428,.15),(7.89,.21,.35)],[.24,.34,.01],[2,2,1,9,10,1,3])
# face Roblox forward (-Z) on export
def turn(p):return V((p[1],-p[0],p[2]))
verts=[turn(p) for p in verts]
# rig
me=b.data.meshes.new('Riftfang');me.from_pydata(verts,[],faces);me.update()
obj=b.data.objects.new('Riftfang',me);s.collection.objects.link(obj);me.materials.append(mat)
uv=me.uv_layers.new()
for f,c in zip(me.polygons,cols):
 for i in f.loop_indices:uv.data[i].uv=((c%4+.5)/4,(c//4+.5)/4)
bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
arm=b.data.armatures.new('Caldera');rig=b.data.objects.new('RiftRig',arm);s.collection.objects.link(rig)
b.context.view_layer.objects.active=rig;rig.select_set(True);b.ops.object.mode_set(mode='EDIT')
def add(n,parent,p):
 a=arm.edit_bones.new(n);a.head=turn(p);a.tail=a.head+V((0,.35,0))
 if parent:a.parent=arm.edit_bones[parent]
for i,n in enumerate(chain):add(n,chain[i-1] if i else None,(-.5+i*1.14,0,0))
add('Jaw','Skull',(-4.46,0,-.27))
add('FinL','Skull',(-1.75,-1.34,-.816))
add('FinR','Skull',(-1.75,1.34,-.816))
b.ops.object.mode_set(mode='OBJECT');obj.parent=rig;obj.modifiers.new('Swim','ARMATURE').object=rig
for a in arm.bones:obj.vertex_groups.new(name=a.name)
for i,ws in enumerate(wg):
 for nm,w in ({ws:1} if type(ws)==str else ws).items():
  if w>0:obj.vertex_groups[nm].add([i],w,'REPLACE')
for f in range(1,98,2):
 t=tau*(f-1)/96
 for pb in rig.pose.bones:
  pb.rotation_mode='XYZ'
  n=pb.name
  if n=='Skull':
   pb.location=(.18*sin(2*t),0,.175*sin(t));pb.keyframe_insert(data_path='location',frame=f)
   rot=(.045*sin(t),.072*sin(t*2+.6),.061*sin(2*t+.21))
  elif n=='Jaw':rot=(-.031-.26*(.5-.5*cos(t))**4+.035*sin(2*t),0,0)
  elif n.startswith('Fin'):rot=(.045*sin(2*t),(.147*sin(2*t-.4)+.038)*(1 if n=='FinL' else -1),.078*sin(2*t))
  else:
   i=chain.index(n)
   rot=(.024*sin(t-.43*i),0,(.051+.024*i)*sin(t*2-.62*i))
  pb.rotation_euler=rot;pb.keyframe_insert(data_path='rotation_euler',frame=f)
rig.animation_data.action.name='Riftfang_Swim'
s.frame_set(1);me.calc_loop_triangles();print('TRIS',len(me.loop_triangles))
b.ops.export_scene.gltf(filepath=str(P/'Riftfang.glb'),export_normals=True,export_animation_mode='ACTIONS',export_frame_range=False)
rig.hide_set(True);b.context.view_layer.objects.active=obj;obj.select_set(True)
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':
  v=a.spaces.active;v.shading.color_type='TEXTURE';v.overlay.show_overlays=False;v.region_3d.view_distance=18;v.region_3d.view_rotation=V((1,-.58,-.18)).to_track_quat('-Z','Y')
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(P/'Riftfang.blend'),compress=True)
