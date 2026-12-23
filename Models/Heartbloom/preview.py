"""blender -b ReefSet.blend -P preview.py     renders the kit, and the Heartbloom among its cliffs, for review."""
import bpy, os, json, math
from mathutils import Vector as V
H = os.path.dirname(os.path.abspath(__file__)); sc = bpy.context.scene; obs = {o.name: o for o in sc.objects if o.type == 'MESH' and not o.name.startswith('Swatch')}
def look(o, p, t): o.location = p; o.rotation_euler = (V(t) - V(p)).to_track_quat('-Z', 'Y').to_euler()
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; b = w.node_tree.nodes['Background']; b.inputs[0].default_value = (.1, .5, .75, 1); b.inputs[1].default_value = 1
s = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); s.data.energy = 3; s.data.color = (1, .95, .85); sc.collection.objects.link(s); s.rotation_euler = (.65, -.35, 0)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); cam.data.clip_end = 4000; sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1900, 1200
bpy.ops.mesh.primitive_plane_add(size=4000); fl = bpy.context.object; m = bpy.data.materials.new('f'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.8, .58, .3, 1); fl.data.materials.append(m)
names = [n for n in obs if n not in ('HeartTrunk',)]
for n, o in obs.items(): o.hide_render = n not in names
C = 9
for i, n in enumerate(names):
    o = obs[n]; d = max(o.dimensions); k = 8 / d; o.scale = (k,) * 3; z = min(v.co.z for v in o.data.vertices); o.location = ((i % C - (C - 1) / 2) * 10, -(i // C) * 11, -max(z, -1) * k if z > -1.5 else -z * k)
look(cam, (0, -(len(names) // C) * 5.5 - 100, 92), (0, -(len(names) // C) * 5.5 - 2, 2)); cam.data.lens = 40; sc.render.filepath = os.path.join(H, 'Kit.png'); bpy.ops.render.render(write_still=True)
for o in obs.values(): o.hide_render = True
def put(n, p, k=1, r=0):
    o = bpy.data.objects.new(n, obs[n].data); sc.collection.objects.link(o); o.location = p; o.scale = (k,) * 3; o.rotation_euler = (0, 0, r)
put('HeartTrunk', (0, 0, 12))
for t in json.load(open(os.path.join(H, 'Heartbloom.json')))['tree']: put(t['n'], V((t['p'][0], -t['p'][2], t['p'][1] + 12)), t['s'], t['r'])
for n, x, y, r in (('CliffC', -62, 5, 0), ('CliffA', 70, 20, 0), ('CliffB', -120, 40, 0), ('CliffD', 0, 45, 0), ('LedgeA', 8, -14, 0), ('LedgeA', -20, -16, .1), ('LedgeB', 34, -22, 0), ('CliffB', 135, 45, 0)): put(n, (x, y, 0), 1, r)
for n, x, y, k in (('TableA', 20, -38, 1.4), ('AntlerB', -28, -36, 1.6), ('PipesA', 40, -40, 1.4), ('WeedA1', 52, -36, 1), ('WeedA2', 52, -36, 1), ('WeedA3', 52, -36, 1), ('BoulderB', -48, -44, 1.4), ('TableBig', -70, -40, 1.2), ('PipesBig', 85, -38, 1.2), ('AntlerC', 66, -50, 2), ('TuftB', 30, -50, 1.4)): put(n, (x, y, 0), k)
put('Sapling', (-85, 10, 27)); put('PuffC', (-85, 10, 38), 1.2)
sc.render.resolution_x, sc.render.resolution_y = 1700, 1100
look(cam, (-20, -205, 40), (3, 0, 50)); cam.data.lens = 32; sc.render.filepath = os.path.join(H, 'Heartbloom.png'); bpy.ops.render.render(write_still=True)
for o in list(sc.objects):
    if o.type == 'MESH' and o is not fl: o.hide_render = True
put('Arch', (0, 0, 0)); put('Moss', (-22, -6, 31), 1.3); put('VineA', (8, -6, 41), 1.2); put('TableA', (-33, -10, 6)); put('CliffB', (70, 40, 0)); put('CliffA', (-75, 40, 0)); put('IslandA', (45, 60, 66)); put('BoulderB', (44, -10, 0)); put('PipesBig', (58, -6, 0)); put('Vent', (-60, -22, 0)); put('VentGlow', (-60, -22, 0)); put('TreeCoral', (-48, 2, 0), 1.2); put('CrystalsA', (82, -16, 0))
look(cam, (6, -105, 22), (0, 0, 24)); cam.data.lens = 26; sc.render.filepath = os.path.join(H, 'Arch.png'); bpy.ops.render.render(write_still=True)
