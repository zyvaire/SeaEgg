"""The Heartbloom Reef kit: every coral, rock and landmark piece of the starter world. Original, made from numbers.
Run:  blender -b -P build.py        writes ReefSet.glb, Palette*.png, Heartbloom.json next to this file.
One unit is one stud. Z is up here; the file turns it to Y. Every painted piece shares one small sheet of colour ramps:
u picks the ramp, v how light it is. Pieces ending in Glow carry no picture: the game gives them a neon colour."""
import bpy, os, json, math, random
from math import sin, cos, pi, tau
from mathutils import Vector as V, Matrix, noise
HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
RAMPS = [
 ('limestone', '5f7391 a88560 d9b277 f3cf8c ffe9b4'), ('cool', '2c4a72 4f6f8f 7c97a8 a9bcc0 d5dcd2'),
 ('pink', '7c2470 d23a80 f0609c ff86bd ffd3e6'), ('peach', 'a83a44 f0652f ff8a5e ffae90 ffe4cb'),
 ('lavender', '3f2a92 7243cc 9668ea b98fff ecdfff'), ('gold', '94481c d9801f f7ac38 ffca5c fff0b4'),
 ('mint', '0c4a58 137a78 2fb79a 5ce9be d8fff0'), ('turquoise', '0a4480 1787c4 28c0dc 58e8e8 dcffff'),
 ('kelp', '0c4238 1a7a4e 3fae58 86d968 dcf793'), ('trunk', '4c2a68 8c4a86 c07399 e6a0a8 fbd6c4'),
 ('pearl', 'a392c8 d6c8e6 f2e6f2 fff6f4 ffffff'), ('slate', '232a52 3c4680 5f6cac 8d98cc c3cbea'),
 ('sand', 'b98d5e d8ab74 efc98a fbdfa6 fff1cc'), ('heart', 'e8842c ffb840 ffd668 ffeb9e fffbe0'),
 ('shell', '4a3a8c 7d68c4 a996e0 d4c2f4 f6ecff'), ('mantle', '1a2a90 2f62e8 2fa8f8 62ecff e0ffff')]
COL = {n: i for i, (n, _) in enumerate(RAMPS)}
def sheet(file, swap={}):
    n = 256; img = bpy.data.images.new(file, n, n, alpha=False); px = [0] * (n * n * 4)
    for i in range(16):
        stops = [tuple(int(h[k:k+2], 16) / 255 for k in (0, 2, 4)) for h in RAMPS[COL[swap.get(RAMPS[i][0], RAMPS[i][0])]][1].split()]
        for y in range(n):
            u = y / (n - 1) * 4; a = min(3, int(u)); f = u - a
            c = [stops[a][k] * (1 - f) + stops[a + 1][k] * f for k in range(3)]
            for x in range(16):
                j = (y * n + i * 16 + x) * 4; px[j:j+4] = [*c, 1]
    img.pixels = px; img.filepath_raw = os.path.join(HERE, file + '.png'); img.file_format = 'PNG'; img.save(); return img
MAIN = sheet('Palette')
sheet('PaletteDusk', {'pink': 'lavender', 'peach': 'pink', 'gold': 'turquoise', 'lavender': 'turquoise', 'mint': 'lavender', 'limestone': 'cool', 'kelp': 'mint', 'turquoise': 'mint'})
sheet('PaletteWarm', {'pink': 'peach', 'lavender': 'pink', 'mint': 'gold', 'turquoise': 'mint', 'peach': 'gold'})
paint = bpy.data.materials.new('Reef'); paint.use_nodes = True
tx = paint.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = MAIN
bs = paint.node_tree.nodes['Principled BSDF']; paint.node_tree.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .75
glow = bpy.data.materials.new('Glow'); glow.use_nodes = True
g = glow.node_tree.nodes['Principled BSDF']; g.inputs['Base Color'].default_value = (.2, .9, 1, 1); g.inputs['Emission Color'].default_value = (.2, .9, 1, 1); g.inputs['Emission Strength'].default_value = 2
made = {}
R = random.Random(1)
def rnd(a, b): return R.uniform(a, b)
def nz(p, s=1.0): return noise.noise(V(p) * s)
def perp(d):
    a = V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0)); x = d.cross(a).normalized(); return x, d.cross(x).normalized()

class M:
    """A mesh under construction: points with a lightness, faces with a ramp."""
    def __init__(s): s.p, s.t, s.f = [], [], []
    def add(s, p, t): s.p.append(V(p)); s.t.append(t); return len(s.p) - 1
    def face(s, ids, col, smooth=False): s.f.append((ids, COL[col], smooth))
    def tube(s, pts, rad, n, col, t0=0, t1=1, tip=True, lump=0, flat=1, smooth=False, twist=0, belly=0):
        pts = [V(p) for p in pts]; rings = []; ax = None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if ax is None: ax, _ = perp(d)
            ax = (ax - d * ax.dot(d)).normalized(); by = d.cross(ax)
            u = i / (len(pts) - 1); r = rad(u) if callable(rad) else rad[i]; ring = []
            for k in range(n):
                a = k / n * tau + twist * u; w = ax * cos(a) + by * sin(a) * flat
                q = p + w * r * (1 + lump * nz(p * .37 + w * 1.7))
                ring.append(s.add(q, t0 + (t1 - t0) * u + .09 * w.z + belly * (w.z - .3) + .05 * nz(q, .6)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for k in range(n): s.face((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]), col, smooth)
        if tip:
            d = (pts[-1] - pts[-2]).normalized(); r = rad(1) if callable(rad) else rad[-1]
            e = s.add(pts[-1] + d * r * .75, t1 + .06)
            for k in range(n): s.face((rings[-1][k], rings[-1][(k + 1) % n], e), col, smooth)
        return rings
    def ball(s, c, r, col, t0=.2, t1=.9, n=8, m=5, lump=0, seed=0, low=-1.0, smooth=True, bump=None):
        c = V(c); r = V(r) if hasattr(r, '__len__') else V((r, r, r)); rows = []
        for j in range(m + 1):
            z = low + (1 - low) * (1 - cos(pi * j / m)) / 2 if low == -1 else low + (1 - low) * sin(pi / 2 * j / m)
            w = math.sqrt(max(0, 1 - z * z)); row = []
            for k in range(1 if w < .02 else n):
                a = (k + .5 * (j % 2)) / n * tau; q = V((cos(a) * w, sin(a) * w, z)); f = 1 + lump * nz(q * 1.6 + V((seed, seed * .7, 0)))
                if bump: f *= bump(q)
                row.append(s.add(c + V((q.x * r.x, q.y * r.y, q.z * r.z)) * f, t0 + (t1 - t0) * (z * .5 + .5) + (.0 if not bump else (bump(q) - 1) * 1.6)))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for k in range(n):
                q = [a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]; q = list(dict.fromkeys(q))
                if len(q) > 2: s.face(tuple(q), col, smooth)
    def petal(s, o, out, up, long, wide, col, t0=.25, t1=.95, curl=.5, cup=.25, nu=3, nv=4, frill=0, point=.0, seed=0):
        """A leaf from `o` going `out`, bending toward `up` by `curl` radians along its length."""
        o, out, up = V(o), V(out).normalized(), V(up); up = (up - out * up.dot(out)).normalized(); side = out.cross(up); g = []
        for j in range(nv + 1):
            v = j / nv; a = curl * v; c = o + (out * (sin(a) / curl if abs(curl) > .01 else v) + up * ((1 - cos(a)) / curl if abs(curl) > .01 else 0)) * long
            n = (up * cos(a) - out * sin(a)); w = wide * (sin(pi * min(1, .16 + v * (.84 if point else .72))) ** .8) * .5; row = []
            for i in range(nu + 1):
                x = i / nu * 2 - 1; e = v * frill * sin(x * 7 + v * 3 + seed)
                row.append(s.add(c + side * x * w + n * (cup * w * x * x + e * wide), t0 + (t1 - t0) * v ** .8 + .07 * abs(x) * v))
            g.append(row)
        for a, b in zip(g, g[1:]):
            for i in range(nu): s.face((a[i], a[i + 1], b[i + 1], b[i]), col, True)
    def rock(s, layers, n, col, seed=0, rough=.16, ledge=.12, t0=.12, t1=.82, bend=None, oval=1):
        """Beds of limestone: each layer is (height of its foot, radius). A bed juts out over the softer seam below it."""
        rows = []; H = layers[-1][0]
        def ring(z, r, k, t, jut):
            row = []; off = bend(z) if bend else V((0, 0, 0)); spin = seed * 1.3 + k * .11
            for i in range(n):
                a = i / n * tau + spin * .15; d = V((cos(a), sin(a) * oval, 0))
                f = 1 + rough * 1.5 * nz((cos(a) * 1.5 + seed, sin(a) * 1.5, z / max(1, H) * 2.2)) + rough * .7 * nz((cos(a) * 4, sin(a) * 4 + seed, k * .9)) + jut
                row.append(s.add(off + d * r * f + V((0, 0, z + r * .05 * nz((a * 2, k, seed)))), t))
            return row
        for k, ((z, r), (z2, r2)) in enumerate(zip(layers, layers[1:])):
            u = z / H; lo = t0 + (t1 - t0) * u; h = z2 - z
            rows.append(ring(z + h * .06, r * .93, k, lo - .1, -ledge * .5)); rows.append(ring(z + h * .28, r, k, lo + .02, ledge * .4))
            rows.append(ring(z + h * .82, r * .5 + r2 * .5, k, lo + .1, ledge * .3)); rows.append(ring(z + h * .97, r2 * .97, k, lo + .2, -ledge * .15))
        for a, b in zip(rows, rows[1:]):
            for i in range(n): s.face((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]), col)
        for row, up, t in ((rows[0], -1, t0 - .08), (rows[-1], 1, t1 + .12)):
            c = sum((s.p[i] for i in row), V()) / n; e = s.add(c + V((0, 0, up * .05 * layers[-1][1])), t)
            for i in range(n): s.face((row[i], row[(i + 1) % n], e) if up > 0 else (row[(i + 1) % n], row[i], e), col)
    def done(s, name, mat=None):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in s.p], [], [f[0] for f in s.f])
        uv = me.uv_layers.new(name='UV')
        for poly, (ids, c, sm) in zip(me.polygons, s.f):
            poly.use_smooth = sm
            for li, vi in zip(poly.loop_indices, ids): uv.data[li].uv = ((c + .5) / 16, min(.985, max(.015, s.t[vi])))
        me.materials.append(mat or paint); me.validate(); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
        made[name] = sum(len(p.vertices) - 2 for p in me.polygons); return ob

def curve(a, d, long, steps, rise=.0, wander=.0, seed=0):
    p, d, out = V(a), V(d).normalized(), [V(a)]
    for i in range(steps):
        d = (d + V((nz((seed, i * .6, 1)), nz((seed, i * .6, 5)), nz((seed, i * .6, 9)))) * wander + V((0, 0, rise))).normalized(); p = p + d * long / steps; out.append(p.copy())
    return out

# ------------------------------------------------------------------ corals
def staghorn(name, col, arms, tall, seed, thick=.42):
    R.seed(seed); m = M()
    def grow(p, d, long, r, depth):
        pts = curve(p, d, long, 3, .1, .22, rnd(0, 99)); z0 = min(1, p[2] / tall)
        m.tube(pts, lambda u: r * (1 - .32 * u), 6 if depth > 0 else 5, col, .12 + .62 * z0, .3 + .68 * min(1, pts[-1].z / tall), lump=.25)
        if depth:
            for k in range(2 if depth > 1 else R.choice((1, 2, 2))):
                a = rnd(0, tau); q = pts[R.choice((2, 3))]; w = (pts[-1] - pts[-2]).normalized(); x, y = perp(w)
                grow(q, w + (x * cos(a) + y * sin(a)) * rnd(.5, .85), long * rnd(.6, .82), r * .72, depth - 1)
    for i in range(arms):
        a = i / arms * tau + rnd(-.3, .3); grow((cos(a) * .4, sin(a) * .4, -.3), (cos(a) * rnd(.35, .8), sin(a) * rnd(.35, .8), 1), tall * rnd(.38, .5), thick, 2)
    m.ball((0, 0, 0), (1.3, 1.3, .6), col, .05, .3, 8, 4, .3, seed); m.done(name)
staghorn('StaghornA', 'pink', 5, 6, 3); staghorn('StaghornB', 'lavender', 4, 8, 11, .5); staghorn('StaghornC', 'gold', 7, 4.2, 23, .36)

def blossom(m, o, up, r, cols, layers=3, count=7, open_=1.0, seed=0, nv=4, heart=True):
    """A flower of living coral: rings of cupped petals round a heart of small pearls."""
    up = V(up).normalized(); x, y = perp(up); o = V(o)
    for L in range(layers):
        k = L / max(1, layers - 1); long = r * (1 - .3 * k); lift = (.12 + .75 * k) * (2 - open_)
        for i in range(count - (L // 2)):
            a = (i + .5 * L) / (count - (L // 2)) * tau + rnd(-.1, .1); d = x * cos(a) + y * sin(a)
            m.petal(o + up * r * .07 * L + d * r * .08, d + up * lift, up, long * rnd(.92, 1.06), long * .92, cols[L % len(cols)], .12 + .16 * k, .86 + .1 * k, .55 + .3 * k, .28, 3, nv, .035, seed=i + seed)
    if heart:
        m.ball(o + up * r * .16, r * .2, 'heart', .3, .95, 7, 4)
        for i in range(7): a = i / 7 * tau; m.ball(o + up * r * .3 + (x * cos(a) + y * sin(a)) * r * .16, r * .07, 'pearl', .5, 1, 5, 3)
def flower(name, cols, stems, tall, seed):
    R.seed(seed); m = M()
    for i in range(stems):
        a = i / stems * tau + rnd(-.4, .4); h = tall * rnd(.55, 1); pts = curve((cos(a) * .5, sin(a) * .5, -.3), (cos(a) * .55, sin(a) * .55, 1), h, 4, .12, .15, seed + i)
        m.tube(pts, lambda u: .36 - .12 * u, 6, 'trunk', .1, .6, lump=.2, tip=False); blossom(m, pts[-1], (pts[-1] - pts[-2]) + V((0, 0, .4)), rnd(1.5, 2.3), cols, 3, 6, rnd(.8, 1.1), i, 3)
    m.ball((0, 0, 0), (1.5, 1.4, .6), 'limestone', .1, .6, 8, 4, .3, seed); m.done(name)
flower('FlowerA', ('pink', 'pink', 'peach'), 5, 5, 7); flower('FlowerB', ('peach', 'gold', 'pink'), 3, 3.4, 9); flower('FlowerC', ('lavender', 'lavender', 'pink'), 6, 6.5, 13)

def fan(name, col, wide, tall, seed):
    R.seed(seed); m = M(); m.tube([(0, 0, -.4), (0, 0, .5), (.1, .05, tall * .22)], [.5, .34, .26], 6, col, .05, .25, False)
    def rib(p, ang, long, r, depth):
        pts = [V(p)]; a = ang
        for i in range(4): a += rnd(-.1, .1) - ang * .03; q = pts[-1] + V((sin(a), .1 * sin(q_seed + i), cos(a))) * long / 4; pts.append(q)
        m.tube(pts, lambda u: r * (1 - .4 * u), 4, col, .2 + .5 * p[2] / tall, .35 + .6 * pts[-1].z / tall, flat=.7)
        if depth:
            for s_ in (-1, 1): rib(pts[R.choice((2, 3))], ang + s_ * rnd(.3, .5), long * rnd(.6, .74), r * .72, depth - 1)
        return pts
    q_seed = seed; tips = []
    for i in range(5): ang = (i - 2) * .42 * wide / tall; tips.append(rib((0, 0, tall * .15), ang, tall * .52, .22, 2))
    # The web between the ribs: a scalloped sheet with a wave in it.
    n = 14; rows = []
    for j in range(5):
        v = j / 4; row = []
        for i in range(n + 1):
            a = (i / n - .5) * 2.05 * wide / tall; e = tall * (.2 + .78 * v * (1 - .07 * (i % 2) * v - .1 * abs(i / n - .5))); row.append(m.add((sin(a) * e, .28 * sin(a * 5 + v * 2), cos(a) * e), .28 + .6 * v + .08 * (i % 2)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(n): m.face((a[i], a[i + 1], b[i + 1], b[i]), col, True)
    m.done(name)
fan('FanA', 'lavender', 7, 7, 4); fan('FanB', 'pink', 11, 9, 8); fan('FanC', 'gold', 5, 6, 15)

def table(name, col, plates, seed):
    R.seed(seed); m = M(); z = 0; at = V((0, 0, 0)); m.ball((0, 0, 0), (1.6, 1.6, .8), 'limestone', .1, .6, 8, 4, .3, seed)
    for i, r in enumerate(plates):
        nxt = at + V((rnd(-1, 1) * r * .28, rnd(-1, 1) * r * .28, 1.3 + r * .22)); m.tube([at, (at + nxt) / 2 + V((rnd(-.2, .2), 0, 0)), nxt], [.75 + r * .05, .5, .9], 6, col, .05, .3, False, .2); at = nxt; n = 15
        edge = [r * (1 + .16 * nz((cos(k / n * tau) * 1.6, sin(k / n * tau) * 1.6, seed + i)) + .05 * (k % 2)) for k in range(n)]; rows = []
        for f, dz, t in ((.12, -.35, .08), (.6, -.12, .2), (1, .28, .45), (1.02, .46, .98), (.72, .2, .74), (.3, .05, .5)):
            rows.append([m.add(at + V((cos(k / n * tau) * edge[k] * f, sin(k / n * tau) * edge[k] * f, dz + .13 * r * .3 * sin(k * 1.3 + i) * f)), t) for k in range(n)])
        for a, b in zip(rows, rows[1:]):
            for k in range(n): m.face((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]), col)
        e = m.add(at + V((0, 0, .02)), .45)
        for k in range(n): m.face((rows[-1][k], rows[-1][(k + 1) % n], e), col)
    m.done(name)
table('TableA', 'peach', (4.2, 3), 5); table('TableB', 'pink', (5.6, 4.4, 2.6), 12); table('TableC', 'turquoise', (3.2,), 19)

def tubes(name, col, count, tall, seed):
    R.seed(seed); m = M()
    for i in range(count):
        a = i * 2.4; d = .95 * math.sqrt(i) * .85; h = tall * (1 - .07 * i) * rnd(.75, 1.05); r = rnd(.5, .78); lean = V((cos(a) * .14, sin(a) * .14, 1)); o = V((cos(a) * d, sin(a) * d, -.3))
        pts = [o + lean * h * u for u in (0, .3, .7, 1)]; rings = m.tube(pts, [r * .8, r, r * .94, r * 1.16], 8, col, .08, .8, False, .16)
        rim = [m.add(o + lean * h * 1.03 + (m.p[q] - pts[-1]) * .82, 1) for q in rings[-1]]; dn = [m.add(o + lean * h * .72 + (m.p[q] - pts[-1]) * .5, .0) for q in rings[-1]]
        for x, y in ((rings[-1], rim), (rim, dn)):
            for k in range(8): m.face((x[k], x[(k + 1) % 8], y[(k + 1) % 8], y[k]), col)
        m.face(tuple(dn), col)
    m.done(name)
tubes('TubesA', 'gold', 7, 5.5, 6); tubes('TubesB', 'lavender', 5, 7.5, 16)

def brain(name, col, r, seed):
    m = M(); m.ball((0, 0, -.15 * r), (r, r * .92, r * .78), col, .22, .72, 30, 12, .1, seed, low=-.12, bump=lambda q: 1 + .05 * (1 if sin(9 * q.x + 5 * nz(q * 2.2 + V((seed, 0, 0))) * 2 + 4 * q.z) > 0 else -1)); m.done(name)
brain('BrainA', 'mint', 2.2, 2); brain('BrainB', 'peach', 3.2, 6)

def clam():
    """A giant clam in three pieces with one origin at its hinge, so the lid can open."""
    def half(m, up, n=22, bed=0):
        rows = []
        for j, (f, h) in enumerate(((.1, .05), (.45, .62), (.8, .86), (1, .62))):
            row = []
            for i in range(n + 1):
                a = (i / n) * pi; wave = 1 + .1 * f * abs(sin(i / n * pi * 5.5)); row.append(m.add((cos(a) * 4.4 * f * wave, -sin(a) * 4 * f * wave - .15, up * (h * 1.75 + .28 * f * abs(sin(i / n * pi * 5.5))) if j < 3 else up * (.12 + .7 * abs(sin(i / n * pi * 5.5)))), .15 + .7 * f))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(n): m.face((a[i], a[i + 1], b[i + 1], b[i]), 'shell')
        inner = [m.add(m.p[q] * .86 + V((0, -.15, 0)), .9) for q in rows[-1]]; deep = [m.add((m.p[q].x * .5, m.p[q].y * .5 - .3, up * .75), .5) for q in rows[-1]]
        for x, y in ((rows[-1], inner), (inner, deep)):
            for i in range(n): m.face((x[i], x[i + 1], y[i + 1], y[i]), 'pearl')
        m.face(tuple(deep), 'pearl')
    m = M(); half(m, -1)
    for i in range(12): a = .3 + i / 11 * (pi - .6); m.petal((cos(a) * 2.2, -sin(a) * 2.1 - .2, -.3), (cos(a), -sin(a), .25), (0, 0, 1), 1.9, 1.5, 'mantle', .2, .95, .5, .2, 3, 3, .1, seed=i)
    m.ball((0, -1.9, .1), .85, 'pearl', .5, 1, 10, 6); m.done('ClamBase')
    m = M(); half(m, 1); m.done('ClamLid')
clam()

def anemone(name, col, tip, r, seed):
    R.seed(seed); m = M(); m.tube([(0, 0, -.3), (0, 0, .7), (0, 0, 1.4)], [r * .75, r * .62, r * .86], 10, col, .05, .4, True)
    for i in range(26):
        a, d = i * 2.4, math.sqrt(i / 26) * r * .85; pts = curve((cos(a) * d, sin(a) * d, 1.35), (cos(a) * d / r * 1.1, sin(a) * d / r * 1.1, .8), rnd(1.6, 2.4), 3, -.05, .3, i + seed)
        m.tube(pts, lambda u: .2 - .06 * u, 5, tip, .25, .85, False); m.ball(pts[-1], .24, tip, .8, 1, 5, 3)
    m.done(name)
anemone('AnemoneA', 'peach', 'pink', 1.7, 3); anemone('AnemoneB', 'lavender', 'mint', 1.4, 8)

def kelp(name, blades, tall, seed):
    """Drawn in three lengths that share one origin, so the game can bend it at the joints."""
    for part in range(3):
        R.seed(seed); m = M()
        for b in range(blades):
            a = b * 2.4; o = V((cos(a) * .9 * (b > 0), sin(a) * .9 * (b > 0), -.4)); h = tall * (1 - .16 * b) * rnd(.9, 1); lean = rnd(-.05, .05); ph = rnd(0, 6)
            def at(z): return o + V((sin(z * .3 + ph) * .9 + lean * z, cos(z * .23 + ph) * .7, z))
            zs = [h * (part + i / 3) / 3 for i in range(4)]; m.tube([at(z) for z in zs], lambda u: .3 * (1 - .22 * (part + u)), 5, 'kelp', .1 + .28 * part, .38 + .28 * part, part == 2)
            for z in [h * (part + k) / 3 for k in (.12, .37, .62, .87)]:
                for side in (0, 1):
                    q = ph + z * 1.1 + side * pi; m.petal(at(z), (cos(q), sin(q), .5), (0, 0, 1), rnd(2, 3) * (1 - .1 * part), 1, 'kelp', .2 + .24 * part, .5 + .24 * part, .9, .2, 2, 4, .12, 1, seed=z)
        m.done(f'{name}{part + 1}')
kelp('KelpA', 3, 24, 5); kelp('KelpB', 2, 38, 9)

def grass(name, count, tall, seed, col='mint'):
    R.seed(seed); m = M()
    for i in range(count):
        a, d = i * 2.4, math.sqrt(i / count) * 1.9; h = tall * rnd(.55, 1); m.petal((cos(a) * d, sin(a) * d, -.2), (cos(a) * .3, sin(a) * .3, 1), (cos(a + .8), sin(a + .8), .01), h, .42, col, .08, .85, .8, .1, 1, 3, 0, 1)
    m.done(name)
grass('GrassA', 22, 2.8, 2); grass('GrassB', 16, 4.2, 4, 'kelp')

# ------------------------------------------------------------------ stone
def L(*a): return list(a)
m = M(); m.rock(L((-2, 9), (2.6, 9.6), (5.4, 8), (9, 7.4), (11.5, 5.2), (13.4, 4)), 13, 'limestone', 1, oval=.8); m.done('RockA')
m = M(); m.rock(L((-2, 7), (3, 7.6), (7, 5.6), (12, 5.9), (16, 4.2), (21, 4.4), (25, 2.6), (28, 1.6)), 11, 'limestone', 5, .2, .16, bend=lambda z: V((.004 * z * z, .1 * z, 0))); m.done('RockB')
m = M(); m.rock(L((-1.5, 14), (1.6, 14.6), (3.6, 12), (5.4, 11)), 16, 'limestone', 9, .2, .1, oval=.72); m.done('ShelfA')
m = M(); m.rock(L((-1, 4), (1.6, 4.3), (3.2, 3)), 9, 'limestone', 14, .24); m.rock(L((-1, 2.4), (1.1, 2.6), (2, 1.8)), 8, 'limestone', 17, .24, bend=lambda z: V((4.6, 2.2, 0))); m.rock(L((-1, 1.4), (.8, 1.5), (1.3, 1)), 7, 'limestone', 19, .24, bend=lambda z: V((-4, 3, 0))); m.done('StonesA')
def overhang():
    m = M(); m.rock(L((-2, 10), (3, 9), (7, 6.4), (12, 6.2), (15, 9.5), (17.5, 14), (19.4, 12.5)), 15, 'limestone', 21, .18, .14, bend=lambda z: V((max(0, z - 6) * .42, 0, 0)), oval=.8); m.done('Overhang')
overhang()
def arch():
    R.seed(4); m = M(); n = 15; pts, rad = [], []
    for i in range(n + 1): u = i / n; a = pi * u; pts.append(V((-cos(a) * 21 + 2 * sin(a * 2), 2.5 * sin(a * 1.5), sin(a) ** .8 * 25 - 2))); rad.append(5.6 - 2.3 * sin(a) + .9 * (i % 2))
    m.tube(pts, rad, 10, 'limestone', .28, .28, True, .4, belly=.24)
    for f in m.p: pass
    for i in range(len(m.t)): m.t[i] += .34 * max(0, m.p[i].z) / 25
    m.done('ArchA')
arch()
def suspended(name, r, tall, seed, plates):
    """A piece of reef hanging in open water: beds above, a ragged root below, plates that jut out of it."""
    R.seed(seed); m = M(); lay = [(0, r * .12), (tall * .16, r * .3), (tall * .34, r * .46), (tall * .52, r * .74), (tall * .68, r * .9), (tall * .84, r), (tall, r * .82)]
    m.rock(lay, 14, 'limestone', seed, .22, .16, .0, .8, bend=lambda z: V((.1 * r * sin(z / tall * 3 + seed), .08 * r * cos(z / tall * 4), 0)), oval=.8)
    for i in range(plates):
        a = i * 2.4 + seed; z = tall * rnd(.45, .8); q = V((cos(a) * r * .72, sin(a) * r * .58, z)); k = r * rnd(.32, .5); m.rock([(0, k * .5), (k * .12, k * .92), (k * .26, k), (k * .36, k * .86)], 10, 'limestone', seed + i, .2, .06, .3, .85, bend=lambda zz, q=q: q)
    for i in range(6):
        a = i * 2.4; d = r * rnd(.12, .5); o = V((cos(a) * d, sin(a) * d * .8, tall * (.1 + .55 * d / r))); h = tall * rnd(.1, .24); m.tube([o + V((0, 0, h * .4)), o, o - V((0, 0, h))], [h * .2, h * .16, h * .05], 6, 'limestone', .3, .05)
    m.done(name)
suspended('HangingA', 15, 24, 3, 3); suspended('HangingB', 9, 17, 8, 2); suspended('HangingC', 5, 8, 14, 1)
def crystals(name, count, tall, seed):
    R.seed(seed); m = M()
    for i in range(count):
        a, d = i * 2.4, .7 * math.sqrt(i); h = tall * rnd(.45, 1) * (1 - .05 * i); w = h * rnd(.11, .16); lean = V((cos(a) * .42 * d / 1.6, sin(a) * .42 * d / 1.6, 1)).normalized(); o = V((cos(a) * d, sin(a) * d, -.4))
        m.tube([o, o + lean * h * .72, o + lean * h], [w, w * 1.12, .02], 6, 'turquoise', .1, .9, False)
    m.done(name)
crystals('CrystalsA', 9, 5, 2); crystals('CrystalsB', 5, 8, 7)

# ------------------------------------------------------------------ small things on the sand
m = M()
for i in range(5):
    a = i / 5 * tau; m.tube([(0, 0, .16), (cos(a) * .6, sin(a) * .6, .17), (cos(a) * 1.15, sin(a) * 1.15, .1)], [.4, .3, .1], 5, 'peach', .5, .8, True, flat=.5)
m.ball((0, 0, .2), (.4, .4, .2), 'peach', .5, .95, 7, 3); m.done('Starfish')
m = M(); spin = [V((cos(i * .75) * .62 * (1 - i / 15), sin(i * .75) * .62 * (1 - i / 15), .3 + i * .1)) for i in range(15)]
m.tube(spin, lambda u: .36 * (1 - .9 * u), 7, 'shell', .35, .95, lump=.05); m.done('Spiral')
m = M()
for i in range(9): a = (i - 4) * .27; m.petal((0, 0, .1), (sin(a), cos(a), .3), (0, 0, 1), 1.3, .38, 'pink', .35, .95, -.5, -.3, 2, 3, 0)
m.done('Scallop')
m = M(); m.ball((0, 0, 0), (.85, .85, .22), 'pearl', .2, .75, 12, 4, 0, 0, 0)
for i in range(5): a = i / 5 * tau; m.petal((0, 0, .235), (cos(a), sin(a), -.06), (0, 0, 1), .5, .24, 'shell', .3, .55, .05, 0, 1, 2)
m.done('SandDollar')
m = M(); [m.ball((cos(i * 2.4) * .5 * math.sqrt(i), sin(i * 2.4) * .5 * math.sqrt(i), .2 + .22 * (i == 0)), .2 + .24 * ((i * .618) % 1), 'pearl', .45, 1, 8, 5) for i in range(7)]; m.done('Pearls')
R.seed(3); m = M()
for i in range(11): a = i * 2.4; d = .8 * math.sqrt(i); r = rnd(.25, .65); m.ball((cos(a) * d, sin(a) * d, r * .3), (r, r * .8, r * .6), R.choice(('limestone', 'sand', 'cool')), .3, .85, 6, 3, .35, i, smooth=False)
m.done('Pebbles')
R.seed(6); m = M()
for i in range(7):
    a, d = i * 2.4, .55 * math.sqrt(i); h = rnd(.8, 2.1); o = V((cos(a) * d, sin(a) * d, -.2)); m.tube([o, o + V((.1, .05, h * .6)), o + V((cos(a) * .2, sin(a) * .2, h))], [.17, .12, .1], 5, 'pearl', .2, .7, False); m.ball(o + V((cos(a) * .2, sin(a) * .2, h)), (h * .34 + .16, h * .34 + .16, h * .26), 'turquoise', .3, .95, 8, 4, 0, 0, 0)
m.done('Mushrooms')
m = M(); sp = [V((cos(i * .55) * (1.5 - i * .055), sin(i * .55) * (1.5 - i * .055), .25)) for i in range(26)]; m.tube(sp, lambda u: .5 * (1 - .85 * u), 6, 'limestone', .75, .3, True, flat=.7); m.done('Ammonite')
R.seed(9); m = M()
for i in range(16):
    a, d = i * 2.4, .62 * math.sqrt(i); k = i % 4
    if k == 0: m.ball((cos(a) * d, sin(a) * d, .1), (.38, .34, .3), 'pink', .3, .9, 7, 4, .2, i)
    elif k == 1: m.petal((cos(a) * d, sin(a) * d, .02), (cos(a), sin(a), .25), (0, 0, 1), .7, .62, 'pearl', .3, .95, .5, .4)
    elif k == 2: m.tube([(cos(a) * d, sin(a) * d, -.1), (cos(a) * d + .1, sin(a) * d, .9)], [.13, .1], 5, 'gold', .2, .9)
    else: m.ball((cos(a) * d, sin(a) * d, .05), (.3, .4, .2), 'limestone', .4, .9, 6, 3, .3, i, smooth=False)
m.done('ShellBed')

# ------------------------------------------------------------------ the Heartbloom
def heartbloom():
    """Five living cords rise from the rock, wind about one another into a trunk and part into arms. Where an arm ends, it
    blooms. The trunk, the light in its bark and the places where it blooms are written out; the blooms are used again."""
    R.seed(12); wood, vein, rootw = M(), M(), M(); tips = []
    arms = [ # way it leans, how far out, how high, how thick
        (.35, 33, 74, 4.6), (1.75, 25, 84, 4.2), (2.75, 40, 60, 4.8), (4.1, 30, 78, 4.4), (5.35, 37, 52, 4.0)]
    for i, (way, out, high, thick) in enumerate(arms):
        base = i / 5 * tau; pts = []; N = 26
        for k in range(N + 1):
            u = k / N
            if u < .5:
                z = u / .5 * 40; a = base + z * .05; w = 4.4 + 9 * max(0, 1 - z / 13) ** 2 + .035 * max(0, z - 26) ** 1.6; pts.append(V((cos(a) * w, sin(a) * w, z - 3)))
            else:
                f = (k - N // 2 + 1) / (N // 2 + 1); s0 = pts[N // 2 - 1]; d = V((cos(way), sin(way), 0)); q = s0.lerp(d * out + V((0, 0, high)), f); q += V((0, 0, 1)) * (sin(f * pi) * (4 if high > 60 else 9)) + V((-d.y, d.x, 0)) * sin(f * 5 + i) * 3.2 * f; pts.append(q)
        d0 = V((cos(way), sin(way), 0))
        for k in range(20, N + 1): f = (k - 19) / 7; pts[k] += d0 * 5 * f * f - V((0, 0, 1)) * (9 * f ** 2.6) + V((-d0.y, d0.x, 0)) * 4 * f * f * (1 if i % 2 else -1)
        wood.tube(pts, lambda u: thick * (1.35 - .5 * min(1, u * 2.2)) * (1 if u < .5 else 1 - .72 * (u - .5) / .5) + .7 * sin(u * 34 + i) * (1 - u), 8, 'trunk', .02, .9, True, .3, belly=.12)
        # light in the bark: a thin line that winds up the outer side
        line = []
        for k in range(3, N + 1):
            c = pts[k]; o = V((c.x, c.y, 0)); o = o.normalized() if o.length > .1 else V((1, 0, 0)); u = k / N; r = thick * (1.35 - .5 * min(1, u * 2.2)) * (1 if u < .5 else 1 - .72 * (u - .5) / .5) + .7 * sin(u * 34 + i) * (1 - u); s_ = V((-o.y, o.x, 0)) * sin(k * .5 + i) * .55
            line.append(c + (o + s_).normalized() * r * 1.04)
        cut = N // 2 - 4; vein.tube(line[:cut], lambda u: .34 * (1 - .6 * u), 4, "turquoise", .5, .9); vein.tube(line[cut + 5:], lambda u: .24 * (1 - .6 * u), 4, "turquoise", .5, .9)
        # roots: two from each cord, over and into the rock
        for s_ in (-.42, .5):
            a = base + s_; p0 = pts[2]; rootw.tube([p0, p0 + V((cos(a) * 6, sin(a) * 6, -1)), p0 + V((cos(a) * 12, sin(a) * 12, -3 - rnd(0, 1))), p0 + V((cos(a + s_) * rnd(17, 23), sin(a + s_) * rnd(17, 23), -6.5))], [thick * .8, thick * .62, thick * .42, thick * .16], 7, 'trunk', .3, .1, True, .3, belly=.1)
        tips.append((pts[-1], (pts[-1] - pts[-2]).normalized(), 1.0))
        # second branches, on both sides and at different heights
        for f, side, long in ((.62, 1, 19), (.74, -1, 17), (.86, 1, 12)):
            k = int(f * N); p = pts[k]; d = (pts[k + 1] - pts[k - 1]).normalized(); x = d.cross(V((0, 0, 1))).normalized(); q = curve(p, d * .55 + x * side * .95 + V((0, 0, .35)), long * rnd(.85, 1.15), 5, .07, .16, i * 7 + f * 10); r0 = thick * (1 - .72 * (f - .5) / .5) * .62
            wood.tube(q, lambda u: r0 * (1 - .68 * u), 6, 'trunk', .5, .95, True, .25, belly=.1); tips.append((q[-1], (q[-1] - q[-2]).normalized(), .72)); e = q[3]; s2 = curve(e, (q[4] - q[2]).normalized() + x * -side * .8 + V((0, 0, .2)), long * .5, 3, .08, .15, i + 40); wood.tube(s2, lambda u: r0 * .5 * (1 - .6 * u), 5, 'trunk', .6, .98, True, .2); tips.append((s2[-1], (s2[-1] - s2[-2]).normalized(), .5))
    wood.done('HeartTrunk'); rootw.done('HeartRoots'); vein.done('HeartVeinGlow', glow)
    json.dump([{'p': [round(c, 2) for c in (p.x, p.z, -p.y)], 'd': [round(c, 3) for c in (d.x, d.z, -d.y)], 's': s} for p, d, s in tips], open(os.path.join(HERE, 'Heartbloom.json'), 'w'))
heartbloom()
def gills(m, c, r, col, n=22):
    """The under side of a cap: folds that run out from the stem, light on their edges."""
    c = V(c); rows = []
    for f, z, t in ((.1, -.34, .3), (.45, -.24, .42), (.85, -.1, .6), (1, .02, .86), (.8, .1, .5)):
        rows.append([m.add(c + V((cos(i / n * tau) * r * f, sin(i / n * tau) * r * f, r * (z - (.07 * f if i % 2 else 0)))), t - (0 if i % 2 else .16)) for i in range(n)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n): m.face((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]), col, True)
def crown(name, cols, r, seed, rows=4):
    """A cushion of overlapping petals, the mass of the canopy."""
    R.seed(seed); m = M(); gills(m, (0, 0, -r * .02), r * .86, cols[0])
    for j in range(rows):
        th = .1 + j / (rows - .4) * 1.35; count = max(3, round(9 * sin(th) + 2))
        for i in range(count):
            a = (i + .5 * (j % 2)) / count * tau + rnd(-.12, .12); n = V((cos(a) * sin(th), sin(a) * sin(th), cos(th) * .55)); o = V((n.x * r * .66, n.y * r * .66, n.z * r * .72 - r * .08)); out = V((cos(a), sin(a), .55 - th * .62))
            m.petal(o, out, n + V((0, 0, .5)), r * rnd(.46, .6), r * rnd(.55, .68), cols[(i + j) % len(cols)], .2 + .24 * (1 - th / 1.5), .8 + .18 * (1 - th / 1.6), .75, .3, 3, 3, .05, seed=i + j)
    for i in range(6): a = i * 2.4; d = .36 * r * math.sqrt(i / 6); m.ball((cos(a) * d, sin(a) * d, r * .38 - d * .25), r * .055, 'pearl', .6, 1, 5, 3)
    m.done(name)
crown('CrownA', ('pink', 'pink', 'peach'), 9, 2); crown('CrownB', ('pink', 'lavender'), 7.5, 5); crown('CrownC', ('peach', 'pink'), 6, 9, 3)
# The great blooms at the ends of the arms: half flower, half anemone.
R.seed(41); m = M(); r = 13
for L_ in range(3):
    c_ = 10 - L_ * 2
    for i in range(c_):
        a = (i + .5 * L_) / c_ * tau; d = V((cos(a), sin(a), 0)); m.petal(V((0, 0, .8 * L_)) + d * 1.2, d + V((0, 0, .05 + .62 * L_)), (0, 0, 1), r * (1 - .24 * L_) * rnd(.93, 1.07), r * .6 * (1 - .12 * L_), ('pink', 'pink', 'peach')[L_], .2 + .1 * L_, .97, .5 + .3 * L_, .3, 4, 5, .05, seed=i + L_ * 3)
gills(m, (0, 0, .4), 5.4, 'lavender', 20); m.ball((0, 0, 1.6), (2.6, 2.6, 1.6), 'heart', .25, .9, 12, 6)
for i in range(16): a = i * 2.4; d = 2.3 * math.sqrt(i / 16); pts = curve((cos(a) * d, sin(a) * d, 2.6), (cos(a) * .5, sin(a) * .5, 1), rnd(2, 3.4), 3, 0, .2, i); m.tube(pts, lambda u: .2 - .06 * u, 5, 'gold', .5, .9, False); m.ball(pts[-1], .42, 'pearl', .6, 1, 6, 4)
m.done('HeartBloom')
m = M(); g2 = M()   # the long arms that hang below it
for i in range(14):
    a = i / 14 * tau; h = rnd(9, 19); pts = [V((cos(a + z * .05) * (4.4 + 2.2 * sin(z * .16)), sin(a + z * .05) * (4.4 + 2.2 * sin(z * .16)), .3 - z)) for z in [h * k / 7 for k in range(8)]]
    m.tube(pts, lambda u: .42 * (1 - .75 * u), 5, 'lavender', .45, .98, False)
    g2.ball(pts[-1], (.42, .42, .6), 'turquoise', .6, 1, 6, 4)
    for k in (3, 5): g2.ball(pts[k] + V((cos(a), sin(a), 0)) * .3, .22, 'turquoise', .6, 1, 5, 3)
m.done('HeartArms'); g2.done('HeartArmsGlow', glow)
# A shelf of coral that grows out of the side of the trunk: +X points out of the bark.
R.seed(17); m = M()
for z, r in ((0, 9), (3.2, 6.4), (5.6, 3.8)):
    n = 13; rows = []
    for f, dz, t in ((.05, -1.3, .1), (.55, -.5, .28), (1, .1, .5), (1.02, .42, .98), (.7, .2, .75), (.05, -.1, .5)):
        rows.append([m.add((cos((k / (n - 1) - .5) * pi * 1.15) * r * f * (1 + .13 * nz((k * .9, z, 2)) + .05 * (k % 2)) - 1.2, sin((k / (n - 1) - .5) * pi * 1.15) * r * f * 1.1, z + dz + .3 * sin(k * 1.1 + z) * f), t) for k in range(n)])
    for a, b in zip(rows, rows[1:]):
        for k in range(n - 1): m.face((a[k], a[k + 1], b[k + 1], b[k]), 'peach' if z != 3.2 else 'pink')
m.done('HeartShelf')
# How it all goes together. The preview and the game both read this, so they show the same thing.
def together():
    R.seed(77); tips = json.load(open(os.path.join(HERE, 'Heartbloom.json'))); out = []
    def put(n, p, d, k, spin=0.0): out.append({'n': n, 'p': [round(c, 2) for c in p], 'd': [round(c, 3) for c in V(d).normalized()], 's': round(k, 3), 'r': round(spin, 2)})
    for i, t in enumerate(tips):
        p, d = V(t['p']), V(t['d']); flat = V((p.x, 0, p.z)).normalized(); up = V((0, 1, 0))
        if t['s'] == 1.0:
            w = up + flat * .55; k = 1.12 if i % 2 == 0 else .94; put('HeartBloom', p + up * 1, w, k, i); put('HeartArms', p, up + flat * .12, k, i); put('HeartArmsGlow', p, up + flat * .12, k, i)
        elif t['s'] > .6:
            j = i % 4; w = up + flat * .35 + d * .3
            if j == 0: put('CrownA', p, w, .85, i)
            elif j == 1: put('BloomA', p + up * .6, w, 1.2, i); put('Tendrils', p, up, .8, i); put('TendrilsGlow', p, up, .8, i)
            elif j == 2: put('CrownB', p, w, .95, i); put('Tendrils', p, up, 1, i); put('TendrilsGlow', p, up, 1, i)
            else: put('BloomA', p + up * .5, w + flat * .4, .95, i); put('BloomB', p + up * 2.5 - flat * 4, up, .8, i)
        else:
            j = i % 3; w = d + up * .5
            if j == 0: put('StaghornA', p - d * .6, w, 1.25, i)
            elif j == 1: put('BloomB', p, up + flat * .5, 1.1, i)
            else: put('StaghornB', p - d * .6, w, 1.05, i)
    for a, z, k in ((.3, 13, 1.15), (2.3, 20, .95), (4.2, 11, 1.25), (5.4, 26, .8), (1.3, 30, .7)): put('HeartShelf', V((cos(a) * 7.4, z, -sin(a) * 7.4)), (0, 1, 0), k, a)
    for a, r, n, k in ((.9, 12, 'TubesA', 1.5), (3.1, 13, 'TubesB', 1.6), (4.9, 13, 'FanB', 1.2), (2.1, 14, 'FlowerA', 1.3), (5.9, 14, 'FlowerC', 1.2), (3.9, 15, 'AnemoneA', 1.8), (.1, 17, 'BrainB', 1.3), (1.5, 18, 'StaghornC', 1.6)): put(n, V((cos(a) * r, 0, -sin(a) * r)), (cos(a) * .15, 1, -sin(a) * .15), k, a)
    for a, z in ((.8, 36), (2.9, 34), (4.6, 38)): put('PearlCluster', V((cos(a) * 5.5, z, -sin(a) * 5.5)), (cos(a), .6, -sin(a)), 1.5, a)
    json.dump(out, open(os.path.join(HERE, 'Heartbloom.json'), 'w'))
together()
R.seed(5); m = M(); blossom(m, (0, 0, 0), (0, 0, 1), 6, ('pink', 'pink', 'peach'), 4, 8, .95, 2); m.done('BloomA')
R.seed(8); m = M(); blossom(m, (0, 0, 0), (0, 0, 1), 4.4, ('lavender', 'pink'), 3, 7, .8, 5); m.done('BloomB')
R.seed(8); m = M(); g2 = M()
for i in range(9):
    a = i * 2.4; o = V((cos(a) * .9 * math.sqrt(i), sin(a) * .9 * math.sqrt(i), 0)); h = rnd(9, 20); pts = [o + V((sin(z * .28 + i) * .5, cos(z * .24 + i) * .5, -z)) for z in [h * k / 6 for k in range(7)]]; m.tube(pts, lambda u: .16 * (1 - .5 * u), 4, 'pink', .85, .5, False)
    for k in (2, 3, 4, 5, 6): g2.ball(pts[k], .2 + .14 * (k == 6) * 2, 'turquoise', .6, 1, 5, 3)
m.done('Tendrils'); g2.done('TendrilsGlow', glow)
m = M(); R.seed(2)
for i in range(9): a = i * 2.4; d = .8 * math.sqrt(i); m.ball((cos(a) * d, sin(a) * d, .2 * R.random()), .5 + .55 * ((i * .618) % 1), 'pearl', .4, 1, 9, 6)
m.done('PearlCluster')
R.seed(31); m = M()   # a small relative of the Heartbloom, for the region round it
for i in range(4):
    a = i / 4 * tau + .4; pts = curve((cos(a) * .9, sin(a) * .9, -.5), (cos(a) * .35, sin(a) * .35, 1), rnd(9, 14), 6, .02, .26, i + 3); m.tube(pts, lambda u: 1 - .62 * u, 7, 'trunk', .08, .85, True, .3)
    q = pts[-1]; blossom(m, q, (pts[-1] - pts[-2]) + V((0, 0, .5)), rnd(2.6, 3.6), ('pink', 'pink', 'peach'), 3, 7, .9, i, 3); e = curve(pts[3], (cos(a + 1.2), sin(a + 1.2), .7), 4.5, 3, .1, .2, i); m.tube(e, lambda u: .5 - .25 * u, 6, 'trunk', .4, .9); blossom(m, e[-1], (cos(a + 1.2) * .5, sin(a + 1.2) * .5, 1), 2, ('lavender', 'pink'), 2, 6, .9, i, 3)
m.done('HeartSapling')

# ------------------------------------------------------------------ the fence of a personal reef, 12 studs a piece
m = M(); m.rock(L((-.6, 1.05), (.5, 1.1), (1, .85)), 9, 'limestone', 3, .12); m.tube([(0, 0, .8), (.05, 0, 2.4), (0, .04, 4)], [.62, .5, .56], 7, 'trunk', .25, .85, False, .16)
m.tube([(0, 0, 3.9), (0, 0, 4.25)], [.78, .74], 8, 'gold', .5, .85, True); m.ball((0, 0, 4.75), .62, 'pearl', .5, 1, 10, 6)
for i in range(5): a = i / 5 * tau; m.petal((cos(a) * .45, sin(a) * .45, 4.15), (cos(a), sin(a), .75), (0, 0, 1), .8, .6, 'pink', .35, .95, .7, .2, 2, 3)
m.done('FencePost')
m = M()
for z, sag, ph in ((1.35, .22, 0), (2.7, .32, 2)):
    pts = [V((x, .22 * sin(x * .8 + ph), z - sag * (1 - (x / 6) ** 2) + .08 * sin(x * 1.7 + ph))) for x in [-6 + i for i in range(13)]]; m.tube(pts, lambda u: .24 + .05 * sin(u * 30 + ph), 5, 'trunk', .55, .55, False, .2, belly=.1)
for i, x in enumerate((-4.2, -1.6, 1.4, 4)): m.tube([(x, .2 * sin(x), 1.2), (x + .5 * (-1) ** i, .1, 2), (x + .1, .2 * sin(x), 2.6)], [.16, .13, .15], 5, 'trunk', .45, .75, False)
for x, c in ((-3, 'pink'), (2.6, 'peach')): blossom(m, (x, -.1, 2.55), (0, -.5, 1), .85, (c, c), 2, 5, .9, 1, 2, False)
m.done('FenceRail')

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, 'ReefSet.glb'), export_format='GLB', use_selection=True, export_normals=True, export_apply=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'ReefSet.blend'))
print('MADE', len(made), 'pieces', sum(made.values()), 'triangles'); print(' '.join(f'{k}:{v}' for k, v in made.items()))
