import bpy as b,bmesh,os,random
from math import *
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.render.fps=24;s.frame_end=96
colors='061737 102965 164bab 1379d7 52bcff 020c21 ffffee 98d4e2 995012 ffad1e ffe98c 006987 00b4ba 21efdd 93ffff 862543'.split()
im=b.data.images.new('Tidecrown',128,128,alpha=False)
im.pixels[:]=[v for y in range(128) for x in range(128) for v in ([int(colors[x//32+y//32*4][i:i+2],16)/255 for i in (0,2,4)]+[1])]
im.filepath_raw=str(P/'Tidecrown.png');im.file_format='PNG';im.save();im.pack()
mat=b.data.materials.new('Tide enamel');mat.use_nodes=True
nt=mat.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-480,240)
bs=nt.nodes.get('Principled BSDF');nt.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.38
verts=[];faces=[];cols=[];wg=[]
joint='Skull'
def pt(v):
 verts.append(V(v));wg.append(joint if isinstance(joint,str) else dict(joint));return len(verts)-1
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
gold=[9,10,10,9,9,8,9];blue=[2,3,4,3,2,1,1];sea=[11,12,13,14,13,12,11]
def blade(a,d,w,cs=sea,bend=.3,ax=(0,1,0)):
 a=V(a);d=V(d);sweep([a,a+d*.28+V((0,0,bend*.65)),a+d*.64+V((0,0,bend)),a+d],[(w*.48,w*.65),(w*.42,w),(w*.24,w*.65),(.009,.012)],cs,7,ax)
def fang(a,d,w=.09):
 a=V(a);d=V(d);sweep([a,a+d*.55,a+d+V((.055,0,0))],[w,w*.64,.008],[7,6,6,6,6],5)
# skull, palate, lower jaw
def skull(ps,cs,n=10):
 sweep([(x,0,z)for x,z,y,h in ps],[(y,h)for x,z,y,h in ps],cs,n)
skull([(-8.4,1.09,.33,.14),(-8.23,1.2,.58,.33),(-7.6,1.28,.57,.34),(-6.92,1.53,.85,.64),(-6.32,1.46,.94,.88),(-5.48,1.2,.72,.65)],[1,2,3,4,3,2,1,7,6,7])
skull([(-8.34,1.04,.3,.07),(-7.6,1,.53,.13),(-6.55,.99,.74,.52)],[5,5,15,15],8)
joint='Jaw'
skull([(-8.02,-.06,.23,.06),(-7.81,.03,.44,.19),(-7.16,.32,.59,.24),(-6.21,.95,.69,.38)],[7,6,15,15,6,7,2,3],8)
for k in [-1,1]:
 for i in range(5):fang((-7.83+i*.245,k*(.32+i*.053),.12+i*.122),(-.06,0,.31 if i==0 else .19),.079)
joint='Skull'
for k in [-1,1]:
 def p(x,y,z):return V((x,y*k,z))
 for i in range(7):fang(p(-8.21+i*.238,.38+.045*i,.999-.023*i),(-.08,0,-(.48 if i in [1,5] else .26)),.104)
 def line(points,widths,c,n=7,axis=(0,1,0)):sweep([p(*q) for q in points],widths,c,n,axis)
 line([(-8.39,.32,1.33),(-8.12,.51,1.39),(-7.89,.52,1.42)],[.018,.103,.018],0)
 line([(-7.64,.54,1.41),(-7.08,.84,1.54),(-6.55,.94,1.75),(-6.15,.91,2.04)],[.025,.24,.231,.01],5)
 line([(-7.41,.743,1.469),(-7.02,1.04,1.57),(-6.67,1.112,1.74),(-6.48,1.084,1.89)],[.01,.118,.093,.008],13)
 line([(-7.22,.965,1.532),(-7.025,1.14,1.58),(-6.86,1.15,1.652)],[.01,.069,.012],14)
 line([(-7.74,.47,1.49),(-7.08,.941,1.81),(-6.42,1.023,2.16),(-5.68,1.21,2.65)],[.046,.17,.239,.008],blue)
 line([(-7.51,.57,1.2),(-6.84,.98,1.31),(-6.21,1.12,1.46),(-5.46,1.27,1.87)],[.018,.138,.22,.01],blue)
 for i in range(3):blade(p(-6.87,.72,1.15-i*.22),p(1.44,.68,.18-.27*i),.22,[7,7,6,6,6,7,7],-.08)
 # reef antlers
 def ant(points,widths,c,n=7):
  line([(x+(z-2)*(.31 if k<0 else -.22),y*1.12,z+(.3 if k>0 else -.14)*(z-2))for x,y,z in points],widths,c,n)
 ant([(-6.65,.55,1.89),(-6.24,.81,2.57),(-5.56,1.04,2.95),(-5.07,1.22,3.54),(-4.29,1.32,3.77),(-3.81,1.51,4.33)],[.33,.252,.193,.165,.094,.008],gold)
 for x,y,z,dx in [(-6.24,.81,2.53,.25),(-5.57,1.04,2.93,.41),(-5.08,1.22,3.52,.3),(-4.32,1.32,3.77,1.12)]:
  ant([(x,y,z),(x+dx*.44,y+.13,z+.45),(x+dx,y+.28,z+.94 if dx<1 else z+.38)],[.14,.089,.007],gold,6)
 ant([(-5.6,1.05,2.96),(-4.92,1.5,3.03),(-4.42,1.85,3.35)],[.14,.081,.009],gold,6)
 for i in range(6):
  blade(p(-6.19,.57,2.08-i*.31),p(2.59+.84*sin(i),1.18+.3*sin(i),1.26-i*.46),.41,sea,.47-.18*i)
 line([(-8.11,.45,1.15),(-8.57,.97,.85),(-8.92,1.41,.02),(-8.73,1.89,-.82),(-7.97,2.32,-1.02),(-7.1,2.45,-.65),(-6.01,2.52,.08),(-4.94,2.63,.21),(-4.02,2.8,-.05)],[.078,.064,.057,.047,.043,.037,.029,.02,.003], [12,14,14,13],5,(0,0,1))
blade((-7.59,0,1.45),(2.3,0,1.43),.235,gold,.26)
for i in range(4):blade((-6.04+i*.37,0,1.89-i*.21),(1.92,0,1.34-i*.32),.49,sea,.38)
# body centerline and rounded cross sections
path=[(-6.16,0,1.41,.82),(-5.28,.12,1.13,.85),(-4.63,.21,.32,.86),(-4.16,.24,-.7,.95),(-3.39,.22,-1.61,1.08),(-2.32,.09,-2.16,1.12),(-1,-.18,-2.36,1.01),(.26,-.44,-2.19,.91),(1.48,-.66,-1.58,.8),(2.46,-.81,-.5,.73),(3.39,-.77,.69,.66),(4.35,-.45,1.51,.57),(5.38,.07,1.76,.49),(6.36,.49,1.51,.4),(7.03,.72,.74,.32),(7.2,.8,-.26,.26)]
N=len(path)-1
def point(t):
 i=min(N-1,max(0,int(t)));f=t-i
 a,b,c,d=[V(path[max(0,min(N,i+j))]) for j in (-1,0,1,2)]
 return b+.5*f*((c-a)+f*((2*a-5*b+4*c-d)+f*(-a+3*b-3*c+d)))
def frame(t):
 q=point(t);a=(point(t+.025)-point(t-.025)).xyz.normalized();z=a.cross(V((0,1,0))).normalized()
 return q.xyz,a,z.cross(a),z,q.w
def bone(i):return 'Skull' if i==0 else 'Spine%02d'%i
def weight(t):
 t=max(0,min(N,t));i=int(t);return {bone(i):1-(t-i),bone(i+1):t-i} if i<N else {bone(N):1}
for j in range(61):
 t=j*.25;joint=weight(t);o,a,y,z,r=frame(t)
 ring=[pt(o+r*(y*cos(i*pi/7)*.9+z*sin(i*pi/7)))for i in range(14)]
 if j:strip(prev,ring,[1,2,2,3,2,2,2,1,1,7,6,6,6,7])
 else:face(ring,1)
 prev=ring
face(ring,1)
# individual shingled scutes
for j in range(24):
 t=1.15+j*.56;joint=weight(t);o,a,y,z,r=frame(t)
 for k in [-1,1]:
  for h in range(3):
   angle=.04+h*.63
   u=y*k*cos(angle)+z*sin(angle);v=-y*k*sin(angle)+z*cos(angle)
   g=o+u*r*(.82+.04*h)+a*(.14*h)
   rim=[pt(g+a*x+v*w*r+u*e*r)for x,w,e in [(-.41,0,-.14),(-.21,.39,0),(.19,.36,.04),(.58,.14,.15),(.23,-.31,.035),(-.19,-.38,0)]]
   core=pt(g+u*r*.264+a*.1)
   for m in range(6):face((rim[m-1],rim[m],core),([1,2,3,4,2,1] if h!=1 else [2,3,4,3,2,2])[m])
   face(rim,1)
  if j%3==1:
   sweep([o+y*k*r*.66-z*r*.51,o+y*k*r*.98-z*r*.25+a*.26,o+y*k*r*1.18+a*.81+z*r*.08],[.12*r,.124*r,.008],gold,5,z)
 g=o-z*r*.77
 sweep([g-a*.33,g,g+a*.38],[(r*.62,r*.16),(r*.79,r*.31),(r*.59,r*.18)],[7,7,7,7,6,6,6,6],8,y)
 if j>2:
  blade(o+z*r*.82,a*(.89*r+.51)+z*r*(.62+.3*sin(t*1.83)),.32*r,sea,.18,y)
extras={'Jaw':('Skull',(-6.45,0,.92))}
for k in [-1,1]:
 def p(x,y,z):return V((x,y*k,z))
 joint='Claw'+('L' if k<0 else 'R');extras[joint]=(bone(4),p(-3.41,.59,-1.35))
 line([(-3.4,.53,-1.36),(-3.56,1.38,-1.41),(-3.54,1.96,-2.2),(-4.28,2.23,-2.52),(-4.83,2.36,-2.91)],[.49,.59,.345,.42,.31],blue,9)
 for i in range(3):
  y=2.36+(i-1)*.32
  line([(-4.6,2.36,-2.71),(-4.99,y,-2.94),(-5.14,y+(i-1)*.13,-3.23)],[.21,.189,.13],blue)
  fang(p(-5.11,y+(i-1)*.13,-3.13),p(-.22,.04,-.47),.15)
 blade(p(-3.86,1.52,-1.49),p(1.77,.65,.33),.48,gold,.38)
 blade(p(-3.87,1.65,-1.48),p(1.71,.74,.15),.414,blue,.36)
 for i in range(3):blade(p(-4.15+i*.24,2.23,-2.53+i*.17),p(1.38,.31,.02+i*.29),.226,sea,-.09)
 joint=bone(7)
 for i in range(3):blade(p(.03,.24,-2.37),p(1.74+i*.31,1.28+.31*i,-1.11+i*.44),.29,sea,-.18)
joint=bone(15)
for k in [-1,1]:
 for i in range(4):
  x=k*(2.81-.57*i)
  sweep([(7.21,.8,.17),(7.2+x*.29,.81,-.89),(7.22+x*.75,.72,-1.44-.29*i),(7.18+x,.6,-2.67-.46*i)],[(.13,.17),(.17,.44),(.11,.47),(.009,.009)],sea)
 sweep([(7.18,.8,.49),(7.18+.77*k,.74,-.62),(7.2+2*k,.53,-1.28),(7.18+2.79*k,.6,-2.67)],[.19,.148,.085,.005],gold)
# rig
me=b.data.meshes.new('Tidecrown');me.from_pydata(verts,[],faces);me.update()
obj=b.data.objects.new('Tidecrown',me);s.collection.objects.link(obj);me.materials.append(mat)
uv=me.uv_layers.new()
for f,c in zip(me.polygons,cols):
 for i in f.loop_indices:uv.data[i].uv=((c%4+.5)/4,(c//4+.5)/4)
bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
arm=b.data.armatures.new('Reef rig');rig=b.data.objects.new('TideRig',arm);s.collection.objects.link(rig)
b.context.view_layer.objects.active=rig;rig.select_set(True);b.ops.object.mode_set(mode='EDIT')
def add(n,parent,p):
 a=arm.edit_bones.new(n);a.head=V(p);a.tail=a.head+V((0,.35,0))
 if parent:a.parent=arm.edit_bones[parent]
for i in range(N+1):add(bone(i),bone(i-1) if i else None,path[i][:3])
for n,(par,p) in extras.items():add(n,par,p)
b.ops.object.mode_set(mode='OBJECT');obj.parent=rig;obj.modifiers.new('Swim','ARMATURE').object=rig
for a in arm.bones:obj.vertex_groups.new(name=a.name)
for i,ws in enumerate(wg):
 for nm,w in ({ws:1} if type(ws)==str else ws).items():
  if w>0:obj.vertex_groups[nm].add([i],w,'REPLACE')
for f in range(1,98,2):
 t=tau*(f-1)/96
 for i,pb in enumerate(rig.pose.bones):
  pb.rotation_mode='XYZ'
  if i==0:pb.location=(0,.17*sin(t),.22*sin(t));pb.keyframe_insert(data_path='location',frame=f);rot=(0,.044*sin(t),.055*cos(t))
  elif i<=15:
   def e(j):return V((.066*sin(2*t-j*.6),.093*sin(t-j*.55),(.16+.017*j)*sin(t-.62*j))) if j else V((0,0,0))
   rot=e(i)-e(i-1)
  elif i==16:rot=(0,-.124*(1-cos(t))-.087,0)
  else:rot=((1 if i==17 else -1)*.21*sin(t),.24*cos(t),0)
  pb.rotation_euler=rot;pb.keyframe_insert(data_path='rotation_euler',frame=f)
rig.animation_data.action.name='Tidecrown_Swim'
s.frame_set(1);me.calc_loop_triangles();print('TRIS',len(me.loop_triangles))
b.ops.export_scene.gltf(filepath=str(P/'Tidecrown.glb'),export_normals=True,export_animation_mode='ACTIONS',export_frame_range=False)
rig.hide_set(True);b.context.view_layer.objects.active=obj;obj.select_set(True)
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':
  v=a.spaces.active;v.shading.color_type='TEXTURE';v.overlay.show_overlays=False;v.region_3d.view_distance=18;v.region_3d.view_rotation=V((.36,1,-.15)).to_track_quat('-Z','Y')
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(P/'Tidecrown.blend'),compress=True)
