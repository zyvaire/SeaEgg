import bpy as b,bmesh,random
from math import *
from mathutils import Vector as V
from pathlib import Path
P=Path(__file__).resolve().parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
def begin(name,colors):
 global mat,verts,faces,cols
 verts=[];faces=[];cols=[]
 im=b.data.images.new(name,64,64,alpha=False)
 im.pixels[:]=[v for y in range(64) for x in range(64) for v in [*[int(colors[x//16+y//16*4][i:i+2],16)/255 for i in (0,2,4)],1]]
 im.filepath_raw=str(P/(name+'.png'));im.file_format='PNG';im.save();im.pack()
 mat=b.data.materials.new(name);mat.use_nodes=True
 t=mat.node_tree;tex=t.nodes.new('ShaderNodeTexImage');tex.image=im;tex.location=(-460,350)
 bs=t.nodes.get('Principled BSDF');t.links.new(tex.outputs[0],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.35
def add(p):verts.append(p);return len(verts)-1
def face(f,c):faces.append(f);cols.append(c)
def join(r,q,cs):
 for i in range(len(r)):face((r[i-1],r[i],q[i],q[i-1]),cs[i%len(cs)])
def finish(name,loc):
 me=b.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 o=b.data.objects.new(name,me);s.collection.objects.link(o);me.materials.append(mat)
 uv=me.uv_layers.new()
 for f,c in zip(me.polygons,cols):
  for i in f.loop_indices:uv.data[i].uv=((c%4+.5)/4,(c//4+.5)/4)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
 assert all(e.is_manifold for e in bm.edges)
 bm.to_mesh(me);bm.free();me.calc_loop_triangles()
 print(name,len(me.loop_triangles),o.dimensions)
 b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
 b.ops.export_scene.gltf(filepath=str(P/(name+'.glb')),use_selection=True,export_animations=False,export_normals=True)
 o.location=loc
for d in [True,False]:
 name='TidecrownEgg' if d else 'LunaraEgg'
 begin(name,('061833 093878 0756b3 018de3 0dcedd 16ffe6 fffbc3 ffbd32 b77013 055080 13e6ff 123170 305cef 77fcff ffffff 12234a' if d else '110a33 2c1264 5424ac 8144de a268ef db8cff fffccf ffd26a a658e9 322772 39eeff 7372ff ff7de3 d2fdff ffffff 281b58').split())
 N=48
 for j in range(25):
  u=j/24;h=pi*u;r=(.945 if d else 1.015)*sin(h)*(1+.17*cos(h))
  row=[];cs=[]
  for i in range(N):
   t=i*tau/N
   l=cos(t*(6 if d else 4))
   crest=max(0,l)**3 if d else (1-cos(t*2))*.5
   R=max(.06,r)*(1+(.063*l if d else .031*cos(t*8)))
   z=-1.16*cos(h)
   if d:
    z+=.11*l*sin(h)**2+.42*crest*exp(-((j-20)/2.0)**2)
    R+=.35*crest*exp(-((j-20)/1.82)**2)
    z+=.038*cos(12*t+pi*(j//3))*sin(h)**2
   else:
    z+=.135*cos(2*t)*sin(h)**2
    R+=.32*(1-crest)**3*exp(-((j-12)/1.4)**2)
   row.append(add((R*cos(t),R*sin(t),z)))
   k=(i-1)%8
   if d:
    c=([1,2,3,2,2,3,2,1][k] if j%3 else [2,3,4,3,3,4,3,2][k])
    if j in [5,17,21,23]:c=7
    if j in [6,18,22]:c=6 if k in [0,7] else 8
    if j in [9,10,11,12,13,14,15] and abs(j-12)+min(k,7-k)<4:c=([14,5,4,0])[abs(j-12)+min(k,7-k)]
    if j>=19 and k in [0,7]:c=6 if j%2 else 7
   else:
    c=1+(i//3+j//4)%2
    if j in [4,10,15,21]:c=7
    if j in [5,20]:c=5
    if j in [11,12,13,14]:c=[4,13,10,3][j-11]
    if (i*17+13*j)%47==1:c=14
    if j in range(6,10) or j in range(16,20):
     a=abs((i-1)%12-5.5);b1=abs((j-6)%10-1.5)
     if a+b1<=2:c=14 if a+b1<=1 else 12
   cs.append(c)
  if j:join(last,row,cs)
  else:face(row,0)
  last=row
 face(row,6);finish(name,(-3.69 if d else 3.69,0,1.18))
begin('ReefGarden','173456 244464 396a85 579a9c 009c98 44d6b5 88f8bb e6fff8 ff5e64 ff9286 ffd397 914963 6631ac ac67dc ef8cdc ffecc1'.split())
def tube(points,rs,cs,n=6):
 for j,((x,y,z),r) in enumerate(zip(points,rs)):
  row=[add((x+r*cos(tau*i/n),y+r*sin(tau*i/n),z)) for i in range(n)]
  if j:join(last,row,cs if j==1 else cs[::-1])
  else:face(row,cs[0])
  last=row
 face(row,cs[-1])
random.seed(42)
for x,y,r in [(0,0,1.46),(-1.45,-.19,.86),(1.5,.13,.72),(.2,-.91,.63)]:
 tube([(x,y,0),(x,y,.37*r),(x+.13,y,.74*r)],[r*.89,r,r*.65],[0,1,2,3],8)
for k in (-1,1):
 for i in range(5):
  a=i*.6+.1;x=k*1.16;y=.21+i*.12;h=random.uniform(1.45,2.65)
  tube([(x,y,.28),(x+.39*k,y,h*.55),(x+k*.85*sin(a),y+.12,h)],[.11,.225,.016],[4,5,6],5)
for x,y,z,dx in [(0,0,.73,.09),(.06,0,1.46,-.78),(.09,0,1.69,.91),(-.37,0,1.94,-.61),(.55,0,2.16,.68),(.09,0,2.39,.41)]:
 h=2.75 if z<1 else 1.18
 tube([(x,y,z),(x+dx*.52,y,z+h*.41),(x+dx,y,z+h*.68),(x+dx,y,z+h)],[.215,.174,.144,.09],[8,9,8,9,10],6)
for i in range(8):
 x=(i-3.5)*.43;y=-1.1+random.uniform(-.2,.2);z=random.uniform(.73,1.35)
 tube([(x,y,.16),(x,y,z*.8),(x*1.12,y,z),(x*1.12,y,z+.06)],[.19,.15,.21,.105],[12,13,14,12],6)
finish('ReefGarden',(0,.18,0))
b.context.preferences.filepaths.save_version=0
for ar in b.context.screen.areas:
 if ar.type=='VIEW_3D':
  v=ar.spaces.active;v.shading.color_type='TEXTURE';v.overlay.show_overlays=False;v.region_3d.view_distance=10;v.region_3d.view_rotation=V((0,1,-.28)).to_track_quat('-Z','Y')
b.ops.wm.save_as_mainfile(filepath=str(P/'ReefPolish.blend'),compress=True)
s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_x=1400;s.render.resolution_y=650
s.world=b.data.worlds.new('Sea');s.world.use_nodes=True;bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.43,.71,1,1)
s.view_settings.view_transform='Standard'
for ray,power,col in [((.55,.8,-.93),2.15,(1,.91,.79)),((-.4,-.9,-.3),3.8,(.29,.95,1))]:
 b.ops.object.light_add(type='SUN');o=b.context.object;o.data.energy=power;o.data.color=col;o.rotation_euler=V(ray).to_track_quat('-Z','Y').to_euler();o.data.angle=.35
b.ops.mesh.primitive_plane_add(size=180);m=b.data.materials.new('floor');m.diffuse_color=(.008,.041,.079,1);b.context.object.data.materials.append(m)
b.ops.object.camera_add(location=(0,-16,6.4));cam=b.context.object;cam.rotation_euler=V((0,16,-5)).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=10.95;s.camera=cam
s.render.filepath=str(P/'Preview.jpg');s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=95;b.ops.render.render(write_still=True)
