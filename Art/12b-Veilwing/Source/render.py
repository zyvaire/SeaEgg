import bpy as b,sys,math,os
from mathutils import Vector as V
from pathlib import Path
D=Path(__file__).resolve().parents[1];scene=b.context.scene
def look(ob,pos,target):
 ob.location=pos;ob.rotation_euler=(V(target)-V(pos)).to_track_quat('-Z','Y').to_euler()
def setup(name):
 global sc,cam,rig
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=str(D/'Exports'/(name+'.glb')))
 sc=b.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=14;sc.cycles.use_denoising=False;sc.cycles.max_bounces=2;sc.render.resolution_percentage=100
 rig=next((o for o in sc.objects if o.type=='ARMATURE'),None)
 print('VERIFY',name,[(o.name,len(o.data.vertices),len(o.data.polygons)) for o in sc.objects if o.type=='MESH'],[(a.name,tuple(a.frame_range)) for a in b.data.actions])
 if rig:
  rig.animation_data.action=next(a for a in b.data.actions if a.name.startswith('IdleSwim'));sc.frame_set(72)
 world=b.data.worlds.new('Midnight');sc.world=world;world.use_nodes=True;world.node_tree.nodes.get('Background').inputs[0].default_value=(.008,.022,.058,1)
 for p,c,pow in [((4,6,10),(.77,.86,1),1550),((-8,1,4),(.18,.67,1),1050),((2,-7,6),(.57,.22,1),1800),((0,4,-6),(.12,.57,1),450)]:
  b.ops.object.light_add(type='AREA');o=b.context.object;look(o,p,(0,0,0));o.data.energy=pow*.57;o.data.color=c;o.data.size=6
 b.ops.object.camera_add();cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO'
 sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
 sc.use_nodes=True;tree=sc.node_tree;tree.nodes.clear()
 a=tree.nodes.new('CompositorNodeRLayers');g=tree.nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.threshold=1.3;g.size=7;g.quality='HIGH';out=tree.nodes.new('CompositorNodeComposite');tree.links.new(a.outputs[0],g.inputs[0]);tree.links.new(g.outputs[0],out.inputs[0])
def snap(label,pos,scale,w=1080,h=810,target=(0,0,0)):
 look(cam,pos,target);cam.data.ortho_scale=scale;sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.filepath=str(D/'Previews'/(label+'.png'));b.ops.render.render(write_still=True)
if __name__=='__main__':
 setup('Veilwing');snap('Hero',(10,12,27),19.9,1440,1200,(0,0,.35));snap('Head',(8,16,5),7.7,900,720,(0,4.4,.28))
 setup('VeilwingEgg');snap('Egg',(.24,10,2),4.1,800,800,(0,0,.1))
