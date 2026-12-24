import bpy as b,math,os,random,json
from pathlib import Path
from mathutils import Vector as V
from math import pi
b.ops.wm.read_factory_settings(use_empty=True)
base=Path(__file__).parent
manifest=json.loads((base/'manifest.json').read_text())
s=b.context.scene;s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('SAMPLES',8));s.cycles.max_bounces=2;s.cycles.use_denoising=False
s.render.resolution_percentage=int(os.getenv('RES',100));s.render.resolution_x=1800;s.render.resolution_y=2000;s.render.image_settings.file_format='PNG'
s.world=b.data.worlds.new('Lagoon');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.83,1,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.85
s.view_settings.view_transform='Standard'
b.ops.object.camera_add(location=(0,-40,0));s.camera=b.context.object;s.camera.rotation_euler.x=pi/2;s.camera.data.type='ORTHO';s.camera.data.ortho_scale=20
for a,p,c in [((.47,.78,-1),2.45,(1,.94,.86)),((-.35,-.94,-.34),4.1,(.37,.83,1))]:
 b.ops.object.light_add(type='SUN');l=b.context.object;l.rotation_euler=V(a).to_track_quat('-Z','Y').to_euler();l.data.energy=p;l.data.color=c;l.data.angle=.42
def rgb(h):return (*[(int(h[i:i+2],16)/255)**2.2 for i in [0,2,4]],1)
def color(o,h,g=None):
 m=b.data.materials.new(h);m.use_nodes=True;t=m.node_tree;e=t.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=rgb(h);t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0]);o.data.materials.append(m)
 if g:
  tx=t.nodes.new('ShaderNodeTexCoord');vec=t.nodes.new('ShaderNodeVectorMath');vec.operation='DISTANCE';vec.inputs[1].default_value=(.51,.75,.5);t.links.new(tx.outputs['Generated'],vec.inputs[0])
  mix=t.nodes.new('ShaderNodeMixRGB');mix.inputs[1].default_value=rgb(g);mix.inputs[2].default_value=rgb(h);t.links.new(vec.outputs['Value'],mix.inputs[0]);t.links.new(mix.outputs[0],e.inputs[0])
 o.visible_diffuse=False;o.visible_shadow=False;o.visible_glossy=False
def panel(x,z,w,h,c,y=7,g=None):
 b.ops.mesh.primitive_plane_add(size=1,location=(x,y,z));o=b.context.object;o.rotation_euler.x=pi/2;o.scale=(w,h,1);color(o,c,g)
bold=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
normal=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf')
def label(x,z,size,msg,c='f4f8ee',font=None,align='LEFT'):
 b.ops.object.text_add(location=(x,-9,z));o=b.context.object;o.rotation_euler.x=pi/2;o.data.body=msg;o.data.size=size;o.data.align_x=align;o.data.font=font or bold;color(o,c)
panel(0,0,19,21,'071925',9)
label(-8.41,9.4,.29,'S E A   E G G      /      C O R A L   R E E F','71e4cf')
label(-8.48,8.32,1.24,'Tidegarden')
label(8.39,9.4,.285,'09C     /     ENVIRONMENT ART','79e5d3',align='RIGHT')
label(8.39,8.44,.39,'Open water  •  Schools  •  Reef landmarks','b9d6dc',normal,'RIGHT')
def model(name,x,z,W,H,tilt,yaw,bank=0):
 b.ops.import_scene.gltf(filepath=str(base/(name+'.glb')))
 obs=list(b.context.selected_objects);assert sum(len(o.data.polygons)for o in obs)==manifest[name]['triangles']
 b.ops.object.empty_add();p=b.context.object
 for o in obs:o.parent=p
 p.rotation_euler=(tilt,bank,math.pi/2+yaw) if name in ("BlueWhale","ReefShark","ReefTang","SunAngel","FlashDart") else (0,-tilt,math.pi/2+yaw*.55);b.context.view_layer.update()
 pts=[o.matrix_world@v.co for o in obs for v in o.data.vertices]
 bounds=[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)]
 f=min(W/(bounds[0][1]-bounds[0][0]),H/(bounds[2][1]-bounds[2][0]))
 p.scale=[f]*3;p.location=V((x,0,z))-V([sum(a)*.5 for a in bounds])*f
def cell(key,title,num,left,right,top,bottom,tilt,yaw,roll=0,back='154150'):
 w=right-left;h=top-bottom;x=(right+left)/2
 panel(x,(top+bottom)/2,w,h,'0b2433',7,back)
 label(left+.23,top-.4,.246,'%02d'%num,'8cdcd1')
 model(key,x,(top+bottom)/2+.19,w-.58,h-1.12,tilt,yaw,roll)
 label(left+.23,bottom+.25,.357,title)
 label(right-.23,bottom+.265,.249,str(manifest[key]['triangles'])+' tris','a8c9d4',normal,'RIGHT')
cell('BlueWhale','Blue whale',1,-8.4,1.23,7.92,3.95,.12,.21,-.057,'1e5363')
cell('ReefShark','Reef shark',2,1.35,8.4,7.92,3.95,.25,.23,.055,'214961')
for i,(key,title) in enumerate([('ReefTang','Reef tang'),('SunAngel','Sun angelfish'),('FlashDart','Flash dart'),('GoldenCrown','Golden crown'),('MoonCrystal','Moon crystals'),('TableCoral','Table coral')]):
 x=-8.4+i%3*5.64; deco=i>=3
 cell(key,title,i+3,x,x+5.52,-.24 if deco else 3.83,-5.27 if deco else -.12,[.17,.08,.14,.31,.33,.46][i],[.26,.16,.32,.36,-.33,.21][i],0,['124452','163a51','194355','2d4543','213760','343450'][i])
cell('EmberShelf','Ember shelf',9,-8.4,1.23,-5.39,-9.36,.45,-.12,0,'483041')
cell('EmberKelp','Ember kelp',10,1.35,8.4,-5.39,-9.36,.15,.38,0,'423045')
label(-8.4,-9.78,.26,'GLB MODEL PREVIEW     /     INDIVIDUALLY SCALED','89b5c6')
label(8.4,-9.78,.26,'10 MODELS     •     12 MESHES','89b5c6',align='RIGHT')
s.render.filepath=os.path.abspath('Tidegarden.png');b.ops.render.render(write_still=True)
