"""Makes upload copies of the ten Tidegarden GLBs. No vertex is reshaped, added or removed.
  1. turn     half a turn about Y. The Studio importer turns every glTF half a turn, so this makes them arrive nose to -Z.
  2. winding  EmberKelp is inside out in the source: faces and normals reversed.
  3. texture  colour strips 16 px tall become 64 px, and unused black becomes the nearest strip, so distant mipmaps keep their colour.
  4. culling  doubleSided off. All twelve meshes are closed and face outwards once the kelp is fixed.
usage: blender -b --factory-startup --python prepare.py -- sourceFolder outFolder turn|keep"""
import sys, os, json, struct, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glbraw
src, out, mode = sys.argv[sys.argv.index('--') + 1:][:3]
os.makedirs(out, exist_ok=True)
FISH = {'BlueWhale': [2, 1, 0, 0], 'ReefShark': [1, 1, 0, 0], 'ReefTang': [3, 4, 4, 3], 'SunAngel': [5, 5, 4, 4], 'FlashDart': [5, 2, 6, 6]}
SPIN = np.array([-1., 1., -1.]) if mode == 'turn' else np.ones(3)

def write_png(im):
    h, w, _ = im.shape; up = im.astype(np.int16).copy(); up[1:] -= im[:-1].astype(np.int16)
    raw = b''.join(b'\x02' + (row & 255).astype(np.uint8).tobytes() for row in up)
    chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')

def repaint(name, im, uvs):
    """New picture plus the matching UVs."""
    strip = lambda c: im[256 + 16 * c + 8]
    if name in FISH:                                            # painted body stays in the top half, fin colours below it
        order = FISH[name]; new = im.copy()
        for k, c in enumerate(order): new[256 + 64 * k:320 + 64 * k] = strip(c)
        row = {c: 256 + 64 * (order.index(c) + (order.count(c) if order.index(c) + 1 < 4 and order[(order.index(c) + 1) % 4] == c else 1) / 2) for c in set(order)}
        done = []
        for uv in uvs:
            uv = uv.copy(); fin = uv[:, 1] > .5; c = (uv[fin, 1] * 512 - 264) / 16; assert np.allclose(c, c.round(), atol=1e-3), name
            uv[fin, 1] = [row[int(q)] / 512 for q in c.round()]; done.append(uv)
        return new, done
    new = np.zeros_like(im); last = max(c for c in range(8) if strip(c).any())
    for k in range(8): new[64 * k:64 * k + 64] = strip(k if k <= last else 0 if k == 7 else last)
    return new, [np.stack([uv[:, 0], (uv[:, 1] - .5) * 4], 1) for uv in uvs]

for name in json.load(open(src + '/manifest.json')):
    g = glbraw.load(f'{src}/{name}.glb'); im, uvs = repaint(name, glbraw.png(g['png']), [p['uv'] for p in g['parts']])
    data = bytearray(); doc = dict(asset=dict(version='2.0', generator='SeaEgg Tidegarden, upload copy'), scene=0, scenes=[dict(nodes=list(range(len(g['parts']))))], nodes=[], meshes=[], accessors=[], bufferViews=[],
        images=[], textures=[dict(source=0)], materials=[dict(name=name + 'Matte', pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.89, baseColorTexture=dict(index=0)))])
    def store(b):
        data.extend(bytes(-len(data) % 4)); doc['bufferViews'].append(dict(buffer=0, byteOffset=len(data), byteLength=len(b))); data.extend(b); return len(doc['bufferViews']) - 1
    def acc(v, index=False):
        v = np.array(v, '<u2' if index else '<f4'); a = dict(bufferView=store(v.tobytes()), componentType=5123 if index else 5126, count=len(v), type='SCALAR' if index else f'VEC{v.shape[1]}')
        if not index: a.update(min=v.min(0).tolist(), max=v.max(0).tolist())
        doc['accessors'].append(a); return len(doc['accessors']) - 1
    doc['images'].append(dict(mimeType='image/png', name=name, bufferView=store(write_png(im))))
    for p, uv in zip(g['parts'], uvs):
        tri, nor = p['tri'], p['nor']
        if name == 'EmberKelp': tri, nor = tri[:, ::-1], -nor
        assert 0 <= uv.min() and uv.max() <= 1, name
        doc['nodes'].append(dict(mesh=len(doc['meshes']), name=p['name'], translation=(p['shift'] * SPIN).tolist()))
        doc['meshes'].append(dict(name=p['name'], primitives=[dict(attributes=dict(POSITION=acc(p['pos'] * SPIN), NORMAL=acc(nor * SPIN), TEXCOORD_0=acc(uv)), indices=acc(tri.reshape(-1), True), material=0)]))
    data.extend(bytes(-len(data) % 4)); doc['buffers'] = [dict(byteLength=len(data))]
    h = json.dumps(doc, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    blob = struct.pack('<4s4I', b'glTF', 2, 28 + len(h) + len(data), len(h), 0x4e4f534a) + h + struct.pack('<I4s', len(data), b'BIN\0') + bytes(data)
    open(f'{out}/{name}.glb', 'wb').write(blob); print(name, len(blob), 'bytes', mode)
