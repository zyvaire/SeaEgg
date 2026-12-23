"""blender -b ReefSet.blend -P preview.py     renders the whole kit, and the Heartbloom put together, for review."""
import bpy, os, json, math
from mathutils import Vector as V, Matrix, Quaternion
H = os.path.dirname(os.path.abspath(__file__)); sc = bpy.context.scene; obs = {o.name: o for o in sc.objects if o.type == 'MESH'}
def look(o, p, t): o.location = p; o.rotation_euler = (V(t) - V(p)).to_track_quat('-Z', 'Y').to_euler()
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .45, .6, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
s = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); s.data.energy = 3.2; s.data.color = (1, .95, .85); sc.collection.objects.link(s); s.rotation_euler = (.75, -.3, .3)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); cam.data.clip_end = 2000; sc.collection.objects.link(cam); sc.camera = cam
for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
    try: sc.render.engine = e; break
    except TypeError: pass
sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1800, 1100
bpy.ops.mesh.primitive_plane_add(size=3000); fl = bpy.context.object; m = bpy.data.materials.new('f'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.78, .6, .36, 1); fl.data.materials.append(m)
big = {'HeartTrunk', 'HeartRoots', 'HeartVeinGlow'}; names = [n for n in obs if n not in big]
def show(ns, file, cols, cell):
    for n, o in obs.items(): o.hide_render = n not in ns
    for i, n in enumerate(ns):
        o = obs[n]; d = max(o.dimensions.x, o.dimensions.y, o.dimensions.z); k = cell * .8 / d; o.scale = (k,) * 3; z0 = min(v.co.z for v in o.data.vertices); o.location = ((i % cols - (cols - 1) / 2) * cell, -(i // cols) * cell * 1.05, -z0 * k)
    rows = math.ceil(len(ns) / cols); c = V((0, -(rows - 1) * cell * .52, cell * .3)); look(cam, c + V((0, -cell * rows * 1.35 - 12, cell * rows * 1.05 + 8)), c); cam.data.lens = 34; sc.render.filepath = os.path.join(H, file); bpy.ops.render.render(write_still=True)
show(names[:24], 'KitA.png', 8, 10); show(names[24:], 'KitB.png', 9, 10)
for n in list(obs):
    obs[n].hide_render = n not in big; obs[n].location = (0, 0, 0); obs[n].scale = (1, 1, 1)
def put(n, p, d, k, spin=0):
    o = bpy.data.objects.new(n, obs[n].data); sc.collection.objects.link(o); o.location = p; o.scale = (k,) * 3; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = V((0, 0, 1)).rotation_difference(V(d)) @ Quaternion((0, 0, 1), spin)
for t in json.load(open(os.path.join(H, 'Heartbloom.json'))): put(t['n'], V((t['p'][0], -t['p'][2], t['p'][1])), V((t['d'][0], -t['d'][2], t['d'][1])), t['s'], t['r'])
sc.render.resolution_x, sc.render.resolution_y = 1500, 1300
for f, a in (('HeartbloomFront.png', -1.57), ('HeartbloomSide.png', .2)):
    look(cam, (math.cos(a) * 150, math.sin(a) * 150, 30), (0, 0, 42)); cam.data.lens = 40; sc.render.filepath = os.path.join(H, f); bpy.ops.render.render(write_still=True)
