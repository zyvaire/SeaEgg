"""The Heartbloom Reef kit: every cliff, coral and landmark piece of the starter world, drawn to the owner's three pictures
in Docs/ArtDirection/References. Original, made from numbers. These are stand-ins: a piece by the same name can take the place of any.
Run:  blender -b -P build.py        writes ReefSet.glb, Palette*.png, Heartbloom.json next to this file.
One unit is one stud. Z is up here; the file turns it to Y. Every painted piece shares one small sheet of colour ramps: u picks the
ramp, v how light it is. Another sheet gives the same piece another country: Blue for the deep water, Ember for the fire garden.
Pieces ending in Glow are lit by the game."""
import bpy, os, json, math, random
from math import sin, cos, pi, tau
from mathutils import Vector as V, Matrix, noise
HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
RAMPS = [
 ('rock', '1c2f7c 2f50a8 4672cc 6b98e6 a3c6fa'), ('violet', '34287c 5a48b0 7e68d2 a18ee8 cdbffb'),
 ('terra', '7c2f5c c4566a ea7f6a ffa27c ffd0a8'), ('cap', 'b57f4c dcab6c f6d08c ffe4a8 fff3cc'),
 ('stone', '77607c a88a84 cfae94 ead0ae fbeacb'), ('shade', '54528c 7a78b0 9a99c8 bbbade dcdcf2'),
 ('boulder', '1f2352 353c80 5058a4 7079c4 9ea6e2'), ('pink', 'c2307e f0559e ff7fbb ffa6d2 ffd2e8'),
 ('rose', '8c0f56 d01f6c f23c80 ff6699 ffa3bd'), ('coral', '9c1840 e23a5a ff6070 ff8686 ffb8ac'),
 ('cream', 'd89a78 f4c49a ffe0b8 fff0d4 fffaec'), ('purple', '3f1a90 6c34cc 9355ec b67efc dcb8ff'),
 ('orange', '9c3208 e25c10 ff8420 ffa744 ffd08a'), ('gold', '9c5a08 e09410 ffbe26 ffd95c fff2ae'),
 ('teal', '04505c 0a8a80 1ebc9a 52e2b4 aaf8d8'), ('green', '185c1c 3a9820 70c82a a4e84a dcfa94'),
 ('trunk', '641848 9c2c62 cc4c7c ee7c98 ffb4b8'), ('bark', '4a1444 7a2258 a83a6e d06088 f290a4'),
 ('ice', '4a86d8 86bcf4 b8e2ff defaff ffffff'), ('cyan', '0a70b8 18b0e0 40e0f4 8cf6fc dcffff'),
 ('pearl', 'c8a8d4 e8d0ea f8eaf6 fff8fc ffffff'), ('shell', 'e46a98 fc96b6 ffbccc ffdcdc fff4ec'),
 ('sunshell', 'b4480c ee7a1a ffa030 ffc25c ffe6a8'), ('wood', '4c2018 7c3a22 a65630 c8784a e8a878'),
 ('rocktop', '3c64c0 5c8ce0 7cb0f4 a2d2ff d0ecff'), ('basalt', '17101e 2a2032 40344a 5c4c64 86738a'),
 ('crimson', '58081c 9c1020 d82828 f44c3c ff8a6c'), ('lava', 'd83c04 ff7808 ffa818 ffd444 fff4b0'),
 ('lavender', '6a48b4 9474dc b89cf2 d6c2fe f2e8ff'), ('mantle', '1a2a90 2f62e8 2fa8f8 62ecff e0ffff'),
 ('hole', '18082c 26103e 3a1a54 4e2868 6a3c84'), ('nest', '2c2234 4a3a50 6c586e 8c768c b8a4b4')]
COL = {n: i for i, (n, _) in enumerate(RAMPS)}; N_ = len(RAMPS)
def sheet(file, swap={}):
    w, n = 512, 128; img = bpy.data.images.new(file, w, n, alpha=False); row = []
    for i in range(N_): row.append([tuple(int(h[k:k+2], 16) / 255 for k in (0, 2, 4)) for h in RAMPS[COL[swap.get(RAMPS[i][0], RAMPS[i][0])]][1].split()])
    px = []
    for y in range(n):
        u = y / (n - 1) * 4; a = min(3, int(u)); f = u - a
        for i in range(N_): px += [*[row[i][a][k] * (1 - f) + row[i][a + 1][k] * f for k in range(3)], 1] * (w // N_)
    img.pixels = px; img.filepath_raw = os.path.join(HERE, file + '.png'); img.file_format = 'PNG'; img.save(); return img
MAIN = sheet('Palette')
sheet('PaletteBlue', {'violet': 'rock', 'terra': 'rock', 'cap': 'rocktop', 'rose': 'purple', 'coral': 'lavender', 'pink': 'lavender', 'orange': 'rose', 'stone': 'shade'})
sheet('PaletteEmber', {'rock': 'basalt', 'violet': 'basalt', 'terra': 'crimson', 'cap': 'basalt', 'boulder': 'nest', 'rose': 'crimson', 'pink': 'crimson', 'purple': 'orange', 'stone': 'basalt', 'shade': 'basalt', 'teal': 'orange', 'rocktop': 'basalt'})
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
            for li, vi in zip(poly.loop_indices, ids): uv.data[li].uv = ((c + .5) / N_, min(.985, max(.015, s.t[vi])))
        me.materials.append(mat or paint); me.validate(); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
        made[name] = sum(len(p.vertices) - 2 for p in me.polygons); return ob

def curve(a, d, long, steps, rise=.0, wander=.0, seed=0):
    p, d, out = V(a), V(d).normalized(), [V(a)]
    for i in range(steps):
        d = (d + V((nz((seed, i * .6, 1)), nz((seed, i * .6, 5)), nz((seed, i * .6, 9)))) * wander + V((0, 0, rise))).normalized(); p = p + d * long / steps; out.append(p.copy())
    return out

# ------------------------------------------------------------------ blocks: flat faces, each painted by which way it looks
SUN = V((-.35, -.45, .82)).normalized()
def lit(n, base=.46): return base + .3 * n.dot(SUN)
def flat(m, pts, col, t): m.face(tuple(m.add(p, t) for p in pts), col)
def slab(m, poly, z0, z1, col, base=.46, cham=.35, top=None, at=None, jit=.05, foot=False):
    """An upright block on a polygon, with a light worn edge round its top. `at` turns and moves it."""
    at = at or Matrix(); c = sum((V(p) for p in poly), V((0, 0))) / len(poly); n = len(poly); r3 = at.to_3x3()
    ins = [c + (V(p) - c) * (1 - cham / max(.01, (V(p) - c).length) * 1.25) for p in poly]
    P = lambda q, z: at @ V((q[0], q[1], z)); j = rnd(-jit, jit)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]; e = V(b) - V(a); w = r3 @ V((e.y, -e.x, 0)).normalized(); t = lit(w, base) + j
        flat(m, (P(a, z0), P(b, z0), P(b, z1 - cham), P(a, z1 - cham)), col, t)
        flat(m, (P(a, z1 - cham), P(b, z1 - cham), P(ins[(i + 1) % n], z1), P(ins[i], z1)), top or col, min(.97, t + .24))
    flat(m, [P(q, z1) for q in ins], top or col, lit(r3 @ V((0, 0, 1)), base) + j)
    if foot: flat(m, [P(q, z0) for q in reversed(poly)], col, lit(r3 @ V((0, 0, -1)), base))
def ring(n, r, wob=.12, sq=1, turn=None):
    s = rnd(0, tau) if turn is None else turn; return [V((cos(s + i / n * tau) * r * (1 + rnd(-wob, wob)), sin(s + i / n * tau) * r * sq * (1 + rnd(-wob, wob)))) for i in range(n)]
def quad(w, d, j=.12): return [V((x * w / 2 * (1 + rnd(-j, j)), y * d / 2 * (1 + rnd(-j, j)))) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
def block(m, c, size, rot, col, base=.46, cham=.5, j=.1, top=None):
    at = Matrix.Translation(V(c)) @ (rot if isinstance(rot, Matrix) else Matrix.Rotation(rot, 4, 'Z')); slab(m, quad(size[0], size[1], j), -size[2] / 2, size[2] / 2, col, base, cham, top, at, foot=True)

def cliff(name, w, d, cell, seed, high, capped=.46, bands=5.0):
    """Stepped ground: columns on a crooked grid, tallest at the back. +Y is the back, -Y faces the water. A wall is drawn only
    where a column stands above its neighbour. Colour goes by height, so the beds run on from one column to the next."""
    R.seed(seed); m = M(); nx, ny = round(w / cell), round(d / cell); j = cell * .2
    P = [[V(((i - nx / 2) * cell + (rnd(-j, j) if 0 < i < nx else 0), (k - ny / 2) * cell + (rnd(-j, j) if 0 < k < ny else 0))) for k in range(ny + 1)] for i in range(nx + 1)]
    G, H = [[0] * ny for _ in range(nx)], [[0] * ny for _ in range(nx)]; CAP = [[False] * ny for _ in range(nx)]; g = 0
    for k in range(ny):   # columns stand together in slabs of one to three, some of them two deep
        i = 0
        while i < nx:
            n = min(nx - i, R.choice((1, 2, 2, 3))); g += 1; h = max(1.8, high((i + n / 2) / nx, k / max(1, ny - 1)) * (1 + rnd(-.1, .1)) + rnd(-1.5, 1.5)); c = R.random() < capped; up = k and R.random() < .3
            for q in range(i, i + n):
                if up: G[q][k], H[q][k], CAP[q][k] = G[q][k - 1], H[q][k - 1], CAP[q][k - 1]
                else: G[q][k], H[q][k], CAP[q][k] = g, h, c
            i += n
    BED = ['rock', 'rock', 'violet', 'terra', 'rock', 'violet', 'rock', 'terra', 'violet', 'rock', 'rock', 'violet', 'terra', 'rock', 'violet', 'rock', 'terra']
    lean = lambda i: sin(i * .9 + seed) * 1.6
    def wall(a, b, z0, z1, i, k, side):
        e = b - a; n = V((e.y, -e.x, 0)).normalized(); z = z0; h = H[i][k]; cap = 2.6 if CAP[i][k] else 0
        while z < z1 - .02:
            L_ = math.floor((z + lean(i) + .01) / bands); top = min(z1, (L_ + 1) * bands - lean(i))
            col = BED[(L_ + (seed % 3)) % len(BED)] if (G[i][k] * 5 + L_ * 3 + seed) % 5 else 'rock'
            if cap and z < h - cap < top: top = h - cap
            if cap and z >= h - cap - .02: col = 'cap'; top = z1
            t = lit(n, .43) + (((G[i][k] * 13 + L_ * 11 + side * 5) % 9) - 4) * .022
            out = n * (.45 if col == 'cap' else (.0 if L_ % 2 else -.0))
            flat(m, (V((a.x, a.y, z)) + out, V((b.x, b.y, z)) + out, V((b.x, b.y, top)) + out * .6, V((a.x, a.y, top)) + out * .6), col, t); z = top
    ch = .55
    for i in range(nx):
        for k in range(ny):
            q = [P[i][k], P[i + 1][k], P[i + 1][k + 1], P[i][k + 1]]; h = H[i][k]; c = sum(q, V((0, 0))) / 4; col = 'cap' if CAP[i][k] else ('rock' if G[i][k] % 3 else 'violet')
            near = [(i, k - 1), (i + 1, k), (i, k + 1), (i - 1, k)]; one = [0 <= a < nx and 0 <= b < ny and G[a][b] == G[i][k] for a, b in near]; ins = []
            for s in range(4):
                p = q[s].copy()
                for e_, on in ((q[(s + 1) % 4] - q[s], not one[s]), (q[s] - q[s - 1], not one[s - 1])):
                    if on: p -= V((e_.y, -e_.x)).normalized() * ch
                ins.append(p)
            t = lit(V((0, 0, 1)), .5) + ((G[i][k] * 7) % 5 - 2) * .025
            flat(m, [V((p.x, p.y, h)) for p in ins], col, t)
            for s in range(4):
                if one[s]: continue
                a, b = q[s], q[(s + 1) % 4]; e = b - a; n = V((e.y, -e.x, 0)).normalized()
                flat(m, (V((a.x, a.y, h - ch)), V((b.x, b.y, h - ch)), V((ins[(s + 1) % 4].x, ins[(s + 1) % 4].y, h)), V((ins[s].x, ins[s].y, h))), col, min(.97, lit(n, .43) + .3))
                ii, kk = i + (0, 1, 0, -1)[s], k + (-1, 0, 1, 0)[s]; edge = not (0 <= ii < nx and 0 <= kk < ny)
                if s == 2 and edge: continue   # nobody sees the back
                low = -3 if edge else H[ii][kk] - ch
                if low < h - ch - .01: wall(a, b, low, h - ch, i, k, s)
    steps[name] = [[round((i + .5 - nx / 2) * cell, 1), round(H[i][k], 1), round(-(k + .5 - ny / 2) * cell, 1)] for i in range(nx) for k in range(ny) if k == 0 or H[i][k] > H[i][k - 1] + 3]
    m.done(name)
steps = {}
def terr(x, n): return (math.floor(x * n) + min(1, (x * n % 1) * 6)) / n
cliff('CliffA', 72, 40, 8, 1, lambda x, y: 6 + 40 * terr(y, 3) * (.75 + .35 * sin(x * 5 + 1)))
cliff('CliffB', 72, 40, 8, 5, lambda x, y: 5 + 56 * terr(y, 4) * (.45 + .6 * math.exp(-((x - .62) / .3) ** 2)))
cliff('CliffC', 56, 40, 8, 9, lambda x, y: 8 + 26 * terr(y, 3) * (1.1 - .5 * x))
cliff('CliffD', 40, 32, 8, 14, lambda x, y: 6 + 68 * terr(y, 3) * math.exp(-((x - .45) / .42) ** 2))
cliff('LedgeA', 40, 24, 6, 22, lambda x, y: 2.5 + 11 * terr(y, 3) * (.6 + .5 * sin(x * 3)))
cliff('LedgeB', 24, 18, 6, 27, lambda x, y: 2 + 7 * terr(y, 3))
cliff('FarCliff', 120, 48, 16, 33, lambda x, y: 14 + 70 * terr(y, 3) * (.55 + .45 * sin(x * 7 + 2)), .3, 9)

def boulder(name, items, seed, col='boulder'):
    R.seed(seed); m = M()
    for x, y, r, h in items:
        n = R.choice((6, 7)); a = ring(n, r, .14, .85); lo = [V((x + p.x, y + p.y, -.12 * r)) for p in a]; mid = [V((x + p.x * 1.02 + rnd(-.1, .1) * r, y + p.y * 1.02, h * rnd(.42, .6))) for p in a]; up = [V((x + p.x * .6 + rnd(-.08, .08) * r, y + p.y * .6, h * rnd(.92, 1.05))) for p in a]
        for A, B in ((lo, mid), (mid, up)):
            for i in range(n):
                p, q, s, t_ = A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]; w = (q - p).cross(t_ - p).normalized(); flat(m, (p, q, s, t_), col, lit(w, .42) + rnd(-.04, .04))
        flat(m, up, col, lit(V((0, 0, 1)), .46))
    m.done(name)
boulder('BoulderA', [(0, 0, 4, 5)], 2); boulder('BoulderB', [(0, 0, 5.5, 5), (5.6, 2, 3.2, 3)], 6); boulder('BoulderC', [(0, 0, 3, 3), (-3.6, 1.4, 2, 1.9), (2.8, -1.8, 1.7, 1.4)], 11); boulder('BoulderD', [(0, 0, 2.2, 2.6)], 15)

# ------------------------------------------------------------------ corals, thick and simple
def limb(m, pts, r0, r1, n, col, t0, t1, cap=True):
    k = m.tube(pts, lambda u: r0 + (r1 - r0) * u, n, col, t0, t1, False)
    if cap:
        d = (V(pts[-1]) - V(pts[-2])).normalized(); up = [m.add(V(pts[-1]) + (m.p[q] - V(pts[-1])) * .66 + d * r1 * .35, min(.97, t1 + .2)) for q in k[-1]]
        for i in range(n): m.face((k[-1][i], k[-1][(i + 1) % n], up[(i + 1) % n], up[i]), col)
        m.face(tuple(up), col)
def antler(name, col, arms, tall, seed, thick, depth=2, planar=False, spread=.6):
    R.seed(seed); m = M()
    def grow(p, d, long, r, k):
        z = max(0, p[2] / tall); mid = V(p) + V(d) * long * .5 + V((rnd(-.1, .1), rnd(-.1, .1) * (0 if planar else 1), .03)) * long; end = mid + (V(d) + V((0, 0, .25))).normalized() * long * .55
        limb(m, [V(p), mid, end], r, r * .86, 6, col, .2 + .45 * z, .28 + .5 * min(1, end.z / tall), True)
        if k:
            a = rnd(0, tau)
            for s in (-1, 1) if k > 1 or R.random() < .75 else (R.choice((-1, 1)),):
                e = V((s, rnd(-.15, .15), 0)) if planar else V((cos(a) * s, sin(a) * s, 0)); q = end if s > 0 else mid
                grow(q - V(d) * r * .4, (V(d) + e * rnd(.7, 1) + V((0, 0, .35))).normalized(), long * rnd(.62, .8), r * .84, k - 1)
    for i in range(arms):
        a = i / arms * tau + rnd(-.25, .25); s = (i - (arms - 1) / 2) / max(1, arms - 1) * 2
        d = V((s * spread * 1.3, 0, 1)) if planar else V((cos(a) * spread, sin(a) * spread, 1)); o = V((s * thick, 0, -.5)) if planar else V((cos(a), sin(a), -.5)) * thick * .8; grow(V((o.x, o.y, -.5)), d.normalized(), tall * .42, thick, depth)
    m.done(name)
antler('AntlerA', 'rose', 5, 6, 3, .55); antler('AntlerB', 'rose', 3, 9, 12, .75); antler('AntlerC', 'purple', 4, 7, 21, .6); antler('AntlerD', 'rose', 6, 3.2, 31, .42, 1, False, .9)
antler('TreeCoral', 'rose', 3, 19, 8, 1.35, 3, True, .55)

def plate(m, c, r, seed, tilt=(0, 0), col='coral', half=False):
    """A table of coral: a scalloped disc with a thick pale lip, folds that run out from the middle, and a stalk under it."""
    n = 18 if not half else 13; at = Matrix.Translation(V(c)) @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y'); an = [(i / n * tau) if not half else (i / (n - 1) - .5) * pi * 1.12 - pi / 2 for i in range(n)]
    e = [r * (1 + .1 * cos(i * pi) * .5 + .13 * nz((cos(a) * 1.4, sin(a) * 1.4, seed))) for i, a in enumerate(an)]; th = .3 + r * .045
    R_ = lambda f, z, fold=0: [at @ V((cos(a) * e[i] * f, sin(a) * e[i] * f, z + fold * (i % 2) * r)) for i, a in enumerate(an)]
    rows = [(R_(.1, -r * .42), 'coral', .1), (R_(.55, -r * .17), 'coral', .22), (R_(.95, -th * .4), 'coral', .3), (R_(1.02, 0), 'cream', .42), (R_(1, th), 'cream', .72), (R_(.88, th * 1.05), 'cream', .9), (R_(.86, th * .75, .012), 'coral', .7), (R_(.4, th * .35, .02), 'coral', .5), (R_(.05, th * .2), 'coral', .34)]
    for (A, _, ta), (B, cb, tb) in zip(rows, rows[1:]):
        for i in range(n if not half else n - 1):
            k = (i + 1) % n; j = .045 * (1 if i % 2 else -1) if cb == 'coral' else 0; c_ = col if cb == 'coral' else cb; q = [m.add(A[i], ta + j), m.add(A[k], ta + j), m.add(B[k], tb + j), m.add(B[i], tb + j)]; m.face(tuple(q), c_)
    if not half: m.tube([at @ V((0, 0, -r * .85)), at @ V((0, 0, -r * .36))], [r * .16, r * .13], 6, col, .06, .2, False)
def tables(name, items, seed, stalk=True, half=False):
    R.seed(seed); m = M()
    for i, (x, y, z, r) in enumerate(items): plate(m, (x, y, z), r, seed + i, (rnd(-.07, .07), rnd(-.07, .07)), half=half)
    if stalk: m.tube([V((0, 0, -.6)), V((items[0][0] * .5, items[0][1] * .5, items[0][2] * .5)), V((items[-1][0] * .5, items[-1][1] * .5, items[-1][2] - .5))], [1.1, .8, .7], 6, 'coral', .1, .25, False)
    m.done(name)
tables('TableA', [(0, 0, 2.6, 5.4), (1.4, .8, 5.2, 4.2), (-.6, 0, 7.4, 2.8)], 3); tables('TableB', [(-2, 0, 2.4, 3.6), (2.6, .8, 3.3, 3.2), (.2, 1.6, 5, 2.7)], 9); tables('TableC', [(0, 0, 1.7, 2.6), (.9, .5, 3, 1.8)], 13)
tables('TableBig', [(0, 0, 3.6, 9), (3.5, 1, 7.4, 6.4), (-2.6, 1.6, 10.6, 5), (1, 0, 13.4, 3.4)], 17)
tables('WallTable', [(0, .6, 0, 5), (2, .6, 2.8, 3.8), (-1, .6, 5.2, 2.8)], 23, False, True)

def pipes(name, col, count, tall, r, seed, gap=1.75):
    R.seed(seed); m = M()
    for i in range(count):
        a = i * 2.4 + seed; d = gap * r * math.sqrt(i) * .95; h = tall * (1 - .5 * i / count) * rnd(.85, 1.05); w = r * rnd(.85, 1.1); lean = V((cos(a) * .12 * (i > 0), sin(a) * .12 * (i > 0), 1)); o = V((cos(a) * d, sin(a) * d, -.5)); turn = rnd(0, 1)
        at = lambda u, f: [o + lean * h * u + V((cos(turn + k / 6 * tau), sin(turn + k / 6 * tau), 0)) * w * f for k in range(6)]
        rows = [(at(0, .92), .2), (at(.88, 1), .55), (at(.92, 1.16), .66), (at(1, 1.16), .82), (at(1.0, .78), .97)]
        for (A, ta), (B, tb) in zip(rows, rows[1:]):
            for k in range(6):
                j = .07 * V((cos(turn + (k + .5) / 6 * tau), sin(turn + (k + .5) / 6 * tau), 0)).dot(SUN) / .57; q = (k + 1) % 6; m.face((m.add(A[k], ta + j), m.add(A[q], ta + j), m.add(B[q], tb + j), m.add(B[k], tb + j)), col)
        lip, deep = rows[-1][0], at(.72, .6)
        for k in range(6): q = (k + 1) % 6; m.face((m.add(lip[k], .25), m.add(lip[q], .25), m.add(deep[q], .02), m.add(deep[k], .02)), col)
        m.face(tuple(m.add(p, .1) for p in deep), 'hole')
    m.done(name)
pipes('PipesA', 'purple', 5, 5, .85, 2); pipes('PipesB', 'purple', 8, 3.2, .62, 7); pipes('PipesC', 'orange', 6, 6, 1.1, 11); pipes('PipesBig', 'orange', 7, 15, 2.6, 19)

def sail(name, col, r, n, seed, lip='cream'):
    """A ribbed fan, like half a scallop, standing on its hinge."""
    m = M(); rows = []
    for f, t in ((.08, .15), (.5, .42), (.9, .66), (1, .92)):
        rows.append([V((sin((i / n - .5) * 2.5) * r * f, (.09 * r if i % 2 else -.03 * r) * f ** .7, cos((i / n - .5) * 2.5) * r * f * (1 + (.0 if i % 2 else .06) * (f == 1)) - .2)) for i in range(n + 1)])
    T = (.12, .4, .66, .95)
    for k, (A, B) in enumerate(zip(rows, rows[1:])):
        for i in range(n): j = .07 if i % 2 else -.06; m.face((m.add(A[i], T[k] + j), m.add(A[i + 1], T[k] + j), m.add(B[i + 1], T[k + 1] + j), m.add(B[i], T[k + 1] + j)), col if k < 2 or lip is None else lip)
    m.done(name)
sail('SailA', 'orange', 5, 14, 1, None); sail('SailB', 'sunshell', 3.4, 12, 2, None)

def weed(name, blades, tall, col, seed, wide=2.2):
    """Broad ribbons that wave. Drawn in three lengths that share one origin, so the game can bend them at the joints."""
    for part in range(3):
        R.seed(seed); m = M()
        for b in range(blades):
            a = b * 2.4; o = V((cos(a) * 1.5 * (b > 0), sin(a) * 1.5 * (b > 0), -.4)); h = tall * (1 - .2 * b) * rnd(.92, 1); ph = rnd(0, 6); face = rnd(0, pi); side = V((cos(face), sin(face), 0)); nrm = V((-side.y, side.x, 0)); rows = []
            for i in range(5):
                u = (part + i / 4) / 3; z = h * u; w = wide * (1 - .15 * b) * (.45 + 1.1 * sin(pi * min(1, u * .82 + .1))) * .5 * (1 if u < .93 else .1); c = o + side * sin(z * .34 + ph) * 1.3 + nrm * cos(z * .27 + ph) * .8 + V((0, 0, z)); tw = .5 * sin(z * .2 + ph); s = side * cos(tw) + nrm * sin(tw)
                rows.append((c - s * w, c + nrm * .28, c + s * w, .16 + .74 * u))
            for (a0, b0, c0, t0), (a1, b1, c1, t1) in zip(rows, rows[1:]):
                m.face((m.add(a0, t0 - .08), m.add(b0, t0 - .08), m.add(b1, t1 - .08), m.add(a1, t1 - .08)), col); m.face((m.add(b0, t0 + .1), m.add(c0, t0 + .1), m.add(c1, t1 + .1), m.add(b1, t1 + .1)), col)
        m.done(f'{name}{part + 1}')
weed('WeedA', 3, 17, 'teal', 5); weed('WeedB', 2, 27, 'green', 9, 2.8); weed('WeedC', 4, 9, 'green', 14, 1.6)
def tuft(name, count, tall, seed, col):
    R.seed(seed); m = M()
    for i in range(count):
        a, d = i * 2.4, math.sqrt(i / count) * tall * .42; h = tall * rnd(.6, 1); o = V((cos(a) * d, sin(a) * d, -.2)); s = V((-sin(a), cos(a), 0)) * tall * .09; out = V((cos(a), sin(a), 0)); mid = o + V((0, 0, h * .55)) + out * h * .14; tip = o + V((0, 0, h)) + out * h * .4
        flat(m, (o - s, o + s, mid + s, mid - s), col, .3 + .1 * (i % 3)); flat(m, (mid - s, mid + s, tip), col, .62 + .1 * (i % 3))
    m.done(name)
tuft('TuftA', 14, 2.6, 2, 'green'); tuft('TuftB', 18, 4, 4, 'green'); tuft('TuftC', 14, 3, 6, 'teal')
R.seed(3); m = M()
for i in range(26): a, d = i * 2.4, 1.15 * math.sqrt(i); s = rnd(1.2, 2); block(m, (cos(a) * d * 1.25, sin(a) * d * .8, rnd(0, .8) - d * .1), (s, s, s), rnd(0, 1), 'green', .5, .22)
m.done('Moss')
def vine(name, count, tall, seed):
    R.seed(seed); m = M()
    for b in range(count):
        x = (b - (count - 1) / 2) * 1.5; h = tall * rnd(.55, 1); ph = rnd(0, 6)
        for i in range(int(h / 1.15)):
            z = -i * 1.15; c = V((x + sin(z * .4 + ph) * .5, cos(z * .5 + ph) * .3 - .15, z)); a = ph + i * 1.9; s = V((cos(a), sin(a), 0)); k = .85 * (1 - .4 * i * 1.15 / h); flat(m, (c, c + s * k - V((0, 0, .5)), c - V((0, 0, 1.9 * k + .3)), c - s * k * .5 - V((0, 0, .7))), 'green', .8 - .5 * i * 1.15 / h + .08 * (i % 2))
    m.done(name)
vine('VineA', 5, 11, 4); vine('VineB', 3, 18, 8)
def brain(name, col, r, seed):
    m = M(); m.ball((0, 0, -.15 * r), (r, r * .92, r * .78), col, .22, .72, 26, 10, .1, seed, low=-.12, bump=lambda q: 1 + .05 * (1 if sin(9 * q.x + 5 * nz(q * 2.2 + V((seed, 0, 0))) * 2 + 4 * q.z) > 0 else -1)); m.done(name)
brain('Brain', 'coral', 3, 6)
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

R.seed(8); m = M(); m.tube([(0, 0, -.3), (0, 0, .7), (0, 0, 1.4)], [1.1, .9, 1.3], 8, 'purple', .1, .45, True)
for i in range(18):
    a, d = i * 2.4, math.sqrt(i / 18) * 1.2; q = V((cos(a) * d * 2.1, sin(a) * d * 2.1, 3.4 - d * .6)); limb(m, [V((cos(a) * d, sin(a) * d, 1.3)), V((cos(a) * d * 1.6, sin(a) * d * 1.6, 2.4)), q], .22, .26, 5, 'rose', .35, .8)
m.done('Anemone')
def crystals(name, count, tall, seed):
    R.seed(seed); m = M()
    for i in range(count):
        a, d = i * 2.4, tall * .13 * math.sqrt(i); h = tall * (1 - .62 * i / count) * rnd(.85, 1.05); w = h * .12 + .25; q = V((cos(a) * .3 * (i > 0), sin(a) * .3 * (i > 0), 1)).normalized(); rot = V((0, 0, 1)).rotation_difference(q).to_matrix().to_4x4(); at = Matrix.Translation(V((cos(a) * d, sin(a) * d, -.5))) @ rot; p = ring(6, w, .08, 1)
        for k in range(6):
            A, B = p[k], p[(k + 1) % 6]; n = (rot.to_3x3() @ V(((A + B) / 2).to_3d())).normalized(); t = lit(n, .5) + .1 * (k % 2); flat(m, [at @ V((*A, 0)), at @ V((*B, 0)), at @ V((*B * 1.08, h * .72)), at @ V((*A * 1.08, h * .72))], 'ice', t); flat(m, [at @ V((*A * 1.08, h * .72)), at @ V((*B * 1.08, h * .72)), at @ V((0, 0, h))], 'ice', min(.98, t + .22))
    m.done(name)
crystals('CrystalsA', 8, 12, 2); crystals('CrystalsB', 5, 6, 7)

# ------------------------------------------------------------------ small things on the sand
m = M()
for i in range(5):
    a = i / 5 * tau; d = V((cos(a), sin(a), 0)); s = V((-sin(a), cos(a), 0))
    for k in (-1, 1): m.face((m.add((0, 0, .5), .9), m.add(d * .45 + s * k * .42, .5 if k > 0 else .4), m.add(d * 1.35, .6 if k > 0 else .48)) if k < 0 else (m.add((0, 0, .5), .9), m.add(d * 1.35, .72), m.add(d * .45 + s * .42, .6)), 'rose')
m.done('Starfish')
def conch(name, a_, b_, seed):
    m = M(); rows = []; n = 9
    for i in range(9):
        u = i / 8; r = .95 * sin(pi * (.12 + .8 * u)) ** .8 * (1 - .55 * u); rows.append([V((-1.3 + 2.8 * u, cos(k / n * tau) * r, sin(k / n * tau) * r + .62)) for k in range(n)])
    for i, (A, B) in enumerate(zip(rows, rows[1:])):
        for k in range(n): t = .5 + .3 * sin((k + .5) / n * tau); m.face((m.add(A[k], t), m.add(A[(k + 1) % n], t), m.add(B[(k + 1) % n], t + .08), m.add(B[k], t + .08)), a_ if i % 2 else b_)
    m.done(name)
conch('ConchA', 'shell', 'cream', 1); conch('ConchB', 'orange', 'cream', 2)
def scallop(name, col, lip):
    m = M(); n = 14; rows = [[V((sin((i / n - .5) * 2.6) * 1.5 * f, cos((i / n - .5) * 2.6) * 1.5 * f - .6, z + (.09 if i % 2 else 0) * f)) for i in range(n + 1)] for f, z in ((.06, .12), (.55, .68), (.88, .58), (1.0, .08))]
    for k, (A, B) in enumerate(zip(rows, rows[1:])):
        for i in range(n): m.face(tuple(m.add(p, .5 + .13 * k + (.1 if i % 2 else -.06)) for p in (A[i], A[i + 1], B[i + 1], B[i])), col if i % 2 or k == 0 else lip)
    m.done(name)
scallop('ScallopA', 'shell', 'cream'); scallop('ScallopB', 'sunshell', 'gold'); scallop('ScallopC', 'lavender', 'pearl')
m = M(); [m.ball((cos(i * 2.4) * .5 * math.sqrt(i), sin(i * 2.4) * .5 * math.sqrt(i), .2 + .22 * (i == 0)), .2 + .24 * ((i * .618) % 1), 'pearl', .45, 1, 8, 5) for i in range(5)]; m.done('Pearls')
boulder('Pebbles', [(cos(i * 2.4) * .95 * math.sqrt(i), sin(i * 2.4) * .95 * math.sqrt(i), .4 + .45 * ((i * .618) % 1), .22 + .22 * ((i * .37) % 1)) for i in range(8)], 3)

# ------------------------------------------------------------------ stone gateways and hanging reef
def arch():
    """Great blocks laid up two piers and over: warm limestone in the light, lavender where it turns away."""
    R.seed(6); m = M()
    for s in (-1, 1):
        x = s * 27
        for z, w, d in ((0, 21, 17), (6, 18, 15), (12, 15, 13), (18, 13, 12), (24, 12, 11)):
            for i in range(2):
                for k in range(2): block(m, (x + (i - .5) * w * .5 - s * z * .11, (k - .5) * d * .5, z + 2.6), (w * .54 * rnd(.92, 1.1), d * .54 * rnd(.92, 1.12), 6.3), rnd(-.09, .09), ('stone', 'stone', 'shade', 'cap')[R.randrange(4)] if z else 'stone', .5, .55)
        for q in range(4): block(m, (x + s * rnd(6, 13), rnd(-9, 9), rnd(1, 4)), (rnd(6, 9), rnd(6, 9), rnd(5, 9)), rnd(0, 1), 'stone' if q % 2 else 'cap', .5, .55)
    n = 13
    for i in range(n):
        a = pi * (i + .5) / n; c = V((-cos(a) * 25, 0, 28 + sin(a) * 17))
        for k in range(2):
            rot = Matrix.Rotation(-(a - pi / 2), 4, 'Y') @ Matrix.Rotation(rnd(-.08, .08), 4, 'X'); block(m, c + V((0, (k - .5) * 5.6, rnd(-.7, .7))), (6.7, 6.3 * rnd(.95, 1.2), 8.4 * rnd(.9, 1.25)), rot, R.choice(('stone', 'stone', 'shade')), .48, .6)
        if i % 3 == 1: block(m, c + V((-cos(a) * 5, rnd(-2, 2), sin(a) * 5.4)), (6, 7, 4), rnd(-.3, .3), 'cap', .5, .5)
    m.done('Arch')
arch()
def island(name, r, seed):
    """A piece of reef that hangs in open water: stepped like the cliffs above, and stepped away to nothing below."""
    R.seed(seed); m = M(); c = r / 3.2; n = 4
    for i in range(-n, n + 1):
        for k in range(-n, n + 1):
            d = math.hypot(i, k * 1.3) / 3.6
            if d > 1 + .12 * nz((i, k, seed)): continue
            up = (1 - d) * r * .34 * rnd(.4, 1.2) + 1; dn = -((1 - d) ** .8) * r * rnd(.8, 1.15) - r * .1
            z = dn; j = 0
            while z < up - .1:
                t = min(up, z + r * .22 * rnd(.8, 1.3)); last = t >= up - .1; slab(m, [V((i * c + p.x, k * c + p.y)) for p in quad(c * 1.08, c * 1.08, .07)], z, t, 'cap' if last and (i + k) % 3 else ('rock', 'violet', 'terra')[(j + i * i) % 3 if j % 2 else 0], .44, .4, foot=j == 0); z = t; j += 1
    m.done(name)
island('IslandA', 18, 3); island('IslandB', 10, 9)

# ------------------------------------------------------------------ the fire garden
def vent():
    R.seed(4); m = M(); g_ = M()
    for z, r, h in ((-1, 7.4, 4), (3, 5.9, 3.2), (6.2, 4.6, 3)):
        p = ring(8, r, .07, 1, .2); slab(m, p, z, z + h, 'basalt', .42, .5); q = ring(8, r * .985, .03, 1, .2)
        for i in range(8):
            if z == 6.2 or i % 3 != 1:
                a, b = p[i], p[(i + 1) % 8]; o = 1.02
                for u, v in (((*a * o, z + h - .75), (*b * o, z + h - .15)),): g_.face(tuple(g_.add(x, .7) for x in ((*a * o, z + h - .8), (*b * o, z + h - .8), (*b * .97, z + h + .06), (*a * .97, z + h + .06))), 'lava')
                g_.face(tuple(g_.add(x, .85) for x in ((*a * .97, z + h + .06), (*b * .97, z + h + .06), (*b * .8, z + h + .08), (*a * .8, z + h + .08))), 'lava')
    top = ring(8, 3.5, .03, 1, .2); g_.face(tuple(g_.add((*q, 9.05), .5) for q in top), 'lava'); m.done('Vent'); g_.done('VentGlow')
vent()
def lavafall(name, tall, seed):
    """Molten stone that finds its way down a stair of rock. Its back is flat, to lie against a cliff that steps back as it rises."""
    R.seed(seed); g_ = M(); x = 0; y = 0; z = 0; w = 1.5
    while z < tall:
        h = rnd(5, 8); x2 = x + rnd(-2.6, 2.6); w2 = rnd(1, 1.8); a, b, c, d = V((x - w, y, z)), V((x + w, y, z)), V((x2 + w2, y, z + h)), V((x2 - w2, y, z + h)); flat(g_, (a, b, c, d), 'lava', .62); y2 = y + rnd(2.5, 5); flat(g_, (d, c, c + V((0, y2 - y, .1)), d + V((0, y2 - y, .1))), 'lava', .82); x, y, z, w = x2, y2, z + h, w2
    g_.done(name)
lavafall('LavaA', 30, 5)

# ------------------------------------------------------------------ the Heartbloom
def puff(name, blobs, g, seed, col='pink'):
    """Blossom built of blocks: a cloud of balls, filled with cubes, of which only the faces that show are kept."""
    R.seed(seed); m = M(); cells = set(); rng = range(-14, 15)
    for i in rng:
        for j in rng:
            for k in rng:
                p = V((i, j, k)) * g
                if any(((p.x - b[0]) / b[3]) ** 2 + ((p.y - b[1]) / b[3]) ** 2 + ((p.z - b[2]) / b[4]) ** 2 < 1 + .22 * nz((i * .8, j * .8, k * .8 + seed)) for b in blobs): cells.add((i, j, k))
    D = [((1, 0, 0), ((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1))), ((-1, 0, 0), ((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1))), ((0, 1, 0), ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1))), ((0, -1, 0), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))), ((0, 0, 1), ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1))), ((0, 0, -1), ((-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)))]
    lo, hi = min(c[2] for c in cells), max(c[2] for c in cells)
    for c in cells:
        out = [d for d in D if tuple(a + b for a, b in zip(c, d[0])) not in cells]
        if not out: continue
        o = V(c) * g; j = rnd(-.09, .09); big = g * .5 * (1 if R.random() < .72 else rnd(1.12, 1.34)); full = D if big > g * .505 else out; h = (c[2] - lo) / max(1, hi - lo)
        for d, q in full: flat(m, [o + V(p) * big for p in q], col, min(.96, max(.05, .32 + .28 * h + .24 * V(d).dot(SUN) + j)))
    m.done(name)
puff('PuffA', [(0, 0, 0, 14, 7), (8, 4, -3, 9, 5), (-8, -4, -2, 9, 5), (1, -5, 4, 8, 5)], 2.9, 2); puff('PuffB', [(0, 0, 0, 11, 6), (6, -3, -2, 7, 4)], 2.7, 5); puff('PuffC', [(0, 0, 0, 7.5, 4.6), (-4, 2, -1, 5, 3)], 2.3, 9)
def cord(m, pts, rad, seed, col=('trunk', 'bark')):
    """A limb of living coral laid down in rings, each a little turned and of its own shade."""
    pts = [V(p) for p in pts]; ax = None; prev = None; n = 6
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if ax is None: ax, _ = perp(d)
        ax = (ax - d * ax.dot(d)).normalized(); by = d.cross(ax); r = rad(i / (len(pts) - 1)); cur = [(p + (ax * cos(k / n * tau) + by * sin(k / n * tau)) * r * (1 + rnd(-.07, .07)), (ax * cos(k / n * tau) + by * sin(k / n * tau))) for k in range(n)]
        if prev:
            cc = col[1 if i % 4 == 0 else 0]; j = (.07 if i % 2 else -.05)
            for k in range(n): q = (k + 1) % n; w = (prev[k][1] + prev[q][1]).normalized(); flat(m, (prev[k][0], prev[q][0], cur[q][0], cur[k][0]), cc, max(.05, lit(w, .42) + j))
        prev = cur
    flat(m, [p for p, _ in prev], col[0], .6)
def heartbloom():
    R.seed(12); wood = M(); tips = []
    arms = [(0.1, 44, 64), (.6, 33, 77), (2.6, 35, 71), (3.14, 45, 60), (3.66, 33, 75), (5.76, 35, 71)]
    for i, (way, out, high) in enumerate(arms):
        base = way + 1.5; pts = []; N = 24
        for k in range(N + 1):
            u = k / N
            if u < .5: z = u / .5 * 40; a = base + z * .042; w = 4.2 + 10 * max(0, 1 - z / 14) ** 2; pts.append(V((cos(a) * w, sin(a) * w, z - 3)))
            else: f = (k - 11) / 13; s0 = pts[11]; q = s0.lerp(V((cos(way) * out, sin(way) * out, high)), f); q += V((0, 0, 1)) * sin(f * pi) * (3 - high * .06 + 2) + V((-sin(way), cos(way), 0)) * sin(f * 5 + i) * 2.4 * f; pts.append(q)
        cord(wood, pts, lambda u: 5 * (1.3 - .42 * min(1, u * 2)) * (1 if u < .5 else 1 - 1.15 * (u - .5)), i); tips.append((pts[-1], 1.0))
        for f, side, long in ((.66, 1, 17), (.8, -1, 14)):
            k = int(f * N); d = (pts[k + 1] - pts[k - 1]).normalized(); x = d.cross(V((0, 0, 1))).normalized(); q = curve(pts[k], d * .5 + x * side + V((0, 0, .45)), long, 6, .06, .1, i * 7 + f * 10); r0 = 2.5 if f < .7 else 1.9; cord(wood, q, lambda u: r0 * (1 - .5 * u), i); tips.append((q[-1], .7 if f < .7 else .5))
        for s_ in (-.4, .35):
            a = base + s_; p0 = V((cos(base) * 11, sin(base) * 11, 1.5)); L_ = rnd(15, 21); cord(wood, [V((cos(base) * 7, sin(base) * 7, 6))] + [p0 + V((cos(a + s_ * u) * L_ * u, sin(a + s_ * u) * L_ * u, 2.6 * sin(u * 3) - 5.4 * u * u)) for u in (.05, .25, .45, .65, .85, 1)], lambda u: 3.6 * (1 - .72 * u), i)
    wood.done('HeartTrunk')
    out = []
    def put(n, p, s, r=0.0): out.append({'n': n, 'p': [round(p.x, 2), round(p.z, 2), round(-p.y, 2)], 's': round(s, 3), 'r': round(r, 2)})
    for i, (p, s) in enumerate(tips):
        if s < 1 and abs(p.x) < 15 and abs(p.y) > 12: continue
        r = i * 1.9; put(('PuffA' if s == 1 else 'PuffB' if s == .7 else 'PuffC'), p + V((0, 0, 3 * s)), 1.12 if s == 1 else 1, r)
        if s >= .7: put('Drops', p + V((cos(r) * 5, sin(r) * 5, -4 * s)), 1 if s == 1 else .8, r)
    for a, d, z, s in ((0, 0, 86, 1.1), (2.9, 15, 79, 1), (0.1, 16, 80, 1), (3.1, 25, 70, .8), (.05, 26, 72, .8)): put('PuffA', V((cos(a) * d, sin(a) * d, z)), s, a * 2)
    put('Heart', V((0, -29, 66)), 1.35, 0); put('HeartGlow', V((0, -29, 66)), 1.35, 0); put('Heart', V((0, 29, 66)), 1.35, pi); put('HeartGlow', V((0, 29, 66)), 1.35, pi)
    json.dump({'tree': out, 'steps': steps}, open(os.path.join(HERE, 'Heartbloom.json'), 'w'))
heartbloom()
def heart():
    """The mark of the reef: a heart of rose blocks round a golden shell that glows. It looks toward -Y."""
    P = lambda a, s: V((.62 * 16 * sin(a) ** 3 * s, 0, .62 * (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) * s)); n = 30; m = M(); g_ = M()
    for (s0, y0, t0), (s1, y1, t1), c in (((1.18, 2.5, 0), (1.18, -1.4, 0), 'rose'), ((1.18, -1.4, 0), (1, -2, 0), 'pink'), ((1, -2, 0), (.84, -.9, 0), 'pearl'), ((.84, -.9, 0), (.8, .6, 0), 'rose')):
        for i in range(n):
            a, b = i / n * tau, (i + 1) / n * tau; q = [P(a, s0) + V((0, y0, 0)), P(b, s0) + V((0, y0, 0)), P(b, s1) + V((0, y1, 0)), P(a, s1) + V((0, y1, 0))]; flat(m, q, c, .5 + .2 * cos(a) + (.06 if i % 2 else -.06))
    b0 = V((0, .2, -8))
    for i in range(n):
        a, b = i / n * tau, (i + 1) / n * tau; p, q = P(a, .82), P(b, .82); r = 1 if i % 2 else -1; f = lambda u, v, y: b0.lerp(P(u, .82), v) + V((0, y, 0)); flat(g_, (b0, f(a, .55, -.5), f(b, .55, -.9)), 'gold', .62 + .1 * r); flat(g_, (f(a, .55, -.5), f(a, 1, 0), f(b, 1, 0), f(b, .55, -.9)), 'gold', .84 + .09 * r)
    m.done('Heart'); g_.done('HeartGlow')
heart()
R.seed(8); m = M()
for i in range(6):
    a = i * 2.4; x, y = cos(a) * 1.9 * math.sqrt(i), sin(a) * 1.9 * math.sqrt(i); h = rnd(9, 19); z = 0
    while z < h:
        k = rnd(.45, .8) * (1.5 if z + 2.4 > h else 1); q = [V((x + cos(b) * k, y + sin(b) * k, -z - k * 1.4)) for b in (0, pi / 2, pi, 3 * pi / 2)]; up, dn = V((x, y, -z)), V((x, y, -z - k * 3.4))
        for b in range(4): flat(m, (q[b], q[(b + 1) % 4], up), 'cyan', .7 + .1 * (b % 2)); flat(m, (q[(b + 1) % 4], q[b], dn), 'cyan', .5 + .14 * (b % 2))
        z += k * 3.4 + rnd(.2, .8)
m.done('Drops')
R.seed(31); m = M()
cord(m, [V((0, 0, -1)), V((.4, 0, 2)), V((-.4, .2, 5)), V((.3, 0, 8)), V((.2, 0, 10))], lambda u: 1.6 - .8 * u, 1)
for a, l in ((.3, 7), (2.4, 6), (4.3, 6.5)): cord(m, [V((-.2, 0, 5)), V((cos(a) * l * .4, sin(a) * l * .4, 7.4)), V((cos(a) * l * .8, sin(a) * l * .8, 9)), V((cos(a) * l, sin(a) * l, 10.6))], lambda u: .9 - .4 * u, 2)
for a in (0, 1.6, 3.1, 4.7): cord(m, [V((cos(a) * .8, sin(a) * .8, 1)), V((cos(a) * 2.2, sin(a) * 2.2, .5)), V((cos(a) * 3.4, sin(a) * 3.4, -.6))], lambda u: .8 - .5 * u, 3)
m.done('Sapling')
for file in ('PaletteBlue', 'PaletteEmber'):   # two small squares carry the other two sheets, so that one import brings all three
    m = M(); m.face(tuple(m.add(p, .5) for p in ((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0))), 'pink'); k = paint.copy(); k.name = file
    next(n for n in k.node_tree.nodes if n.type == 'TEX_IMAGE').image = bpy.data.images[file]; m.done('Swatch' + file[7:], k)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, 'ReefSet.glb'), export_format='GLB', use_selection=True, export_normals=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'ReefSet.blend'))
print('MADE', len(made), 'pieces', sum(made.values()), 'triangles'); print(' '.join(f'{k}:{v}' for k, v in made.items()))
