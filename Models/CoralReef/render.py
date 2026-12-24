import bpy as b,math,os
from mathutils import Vector as V
from math import pi
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.max_bounces=1;s.cycles.use_denoising=False
s.render.resolution_percentage=100;s.render.resolution_x=1680;s.render.resolution_y=1880;s.render.image_settings.file_format='PNG'
s.world=b.data.worlds.new('Reef');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.76,.98,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.73
s.view_settings.view_transform='Standard'
b.ops.object.camera_add(location=(0,-40,0));s.camera=b.context.object;s.camera.rotation_euler.x=pi/2;s.camera.data.type='ORTHO';s.camera.data.ortho_scale=18.8
for a,p,c in [((.55,-.5,-1),2.65,(1,.94,.88)),((-.8,.56,-.4),3.4,(.41,.92,1))]:
 b.ops.object.light_add(type='SUN');l=b.context.object;l.rotation_euler=V(a).to_track_quat('-Z','Y').to_euler();l.data.energy=p;l.data.color=c;l.data.angle=.38
def color(o,h):
 m=b.data.materials.new(h);m.use_nodes=True;t=m.node_tree;e=t.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*[(int(h[i:i+2],16)/255)**2.2 for i in [0,2,4]],1);t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0]);o.data.materials.append(m)
def panel(x,z,w,h,c,y=5):
 b.ops.mesh.primitive_plane_add(size=1,location=(x,y,z));o=b.context.object;o.rotation_euler.x=pi/2;o.scale=(w,h,1);color(o,c)
def label(x,z,size,msg,c='efffff'):
 b.ops.object.text_add(location=(x,-6,z));o=b.context.object;o.rotation_euler.x=pi/2;o.data.body=msg;o.data.size=size;o.data.font=font;color(o,c)
font=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
panel(0,0,17,19,'061c2c',7)
label(-7.95,8.79,.32,'S E A   E G G    /    0 9                                           M O D E L    S T U D I E S','62e7d1')
label(-8,7.74,1.21,'Coral Reef')
label(3.22,7.87,.31,'06  PAIRS     /     02  GUARDIANS','9bcad6')
def model(name,x,z,span,tilt=.31,turn=-.35):
 b.ops.import_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),name+".glb"))
 obs=list(b.context.selected_objects)
 b.ops.object.empty_add();p=b.context.object
 for o in obs:
  o.parent=p
  if o.name.startswith("Lids"):o.hide_render=True
  for mat in o.data.materials:
   bs=mat.node_tree.nodes.get("Principled BSDF");bs.inputs["Roughness"].default_value=.57;bs.inputs['Specular IOR Level'].default_value=.22
 p.rotation_euler=(tilt,0,turn);b.context.view_layer.update()
 pts=[o.matrix_world@v.co for o in obs for v in o.data.vertices]
 bounds=[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)]
 size=max(bounds[i][1]-bounds[i][0] for i in [0,2])
 f=span/size;p.scale=[f]*3;p.location=V((x,0,z))-V([sum(a)*.5 for a in bounds])*f
 print('CHECK9',name, [o.name for o in obs],sum(len(o.data.polygons)for o in obs))
names=['Anemone','Coral','Shell','Sting','Crown','Prism']
pets=['Clownfish','Butterflyfish','SeaTurtle','Stingray','RoyalPuffer','CrystalPuffer']
for i,(e,p) in enumerate(zip(names,pets)):
 x=-5.35+(i%3)*5.35;z=5.24-(i//3)*4.64
 panel(x,z,5.18,4.47,'10344a' if i%2==0 else '103045')
 label(x-2.32,z+1.75,.269,['COMMON   /   25%','UNCOMMON   /   15%','RARE   /   10%','EPIC   /   6%','LEGENDARY   /   3%','MYTHICAL   /   1%'][i],['ffc098','7af6ab','80d6ff','d3aaff','ffd761','ffa2dc'][i])
 model(e+'Egg',x-1.54,z-.04,1.91,.14,.18)
 model(p,x+.81,z+.09,[2.73,2.8,3.06,3.17,2.94,2.97][i],[.29,.23,.66,.61,.23,.23][i],[-.68,-.86,-.41,-.37,-.3,-.3][i])
 label(x-2.32,z-1.85,.32,e+' Egg','89bdcb')
 label(x-.62,z-1.85,.347,['Clownfish','Butterflyfish','Sea Turtle','Stingray','Royal Puffer','Crystal Puffer'][i])
for i,(name,x) in enumerate([('EmberLion',-4),('MoonManta',4)]):
 panel(x,-5.03,7.84,6.44,['2a263c','102745'][i])
 model(name,x,-4.81,6.53,[.21,.46][i],[.24,-.23][i])
 label(x-3.58,-2.39,.28,['GUARDIAN   /   EMBER GARDEN','GUARDIAN   /   MOON BASIN'][i],['ffa37c','7fdbff'][i])
 label(x-3.58,-7.92,.55,['Ember Lion','Moon Manta'][i])
label(-7.86,-8.92,.28,'WILD EGG ODDS    /    The existing Sunstripe Egg accounts for the remaining 40%.','98cad6')
s.render.filepath=os.path.abspath('Coral-Reef-09.png');b.ops.render.render(write_still=True)
