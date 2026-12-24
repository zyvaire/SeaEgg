"""Raw GLB reader. No importer in between, so what it reports is what is in the file."""
import json, struct, zlib
import numpy as np

COMP = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def png(data):
    """8-bit RGB/RGBA/grey PNG to a (h, w, c) uint8 array."""
    at, idat, head = 8, b'', None
    while at < len(data):
        n, kind = struct.unpack('>I4s', data[at:at + 8])
        body = data[at + 8:at + 8 + n]
        if kind == b'IHDR':
            head = struct.unpack('>IIBBBBB', body)
        elif kind == b'IDAT':
            idat += body
        at += 12 + n
    w, h, depth, kind, _, _, lace = head
    assert depth == 8 and lace == 0, head
    c = {0: 1, 2: 3, 6: 4}[kind]
    raw = np.frombuffer(zlib.decompress(idat), np.uint8).reshape(h, 1 + w * c)
    out = np.zeros((h, w * c), np.uint8)
    prev = np.zeros(w * c, np.int32)
    for y in range(h):
        f, line = raw[y, 0], raw[y, 1:].astype(np.int32)
        if f == 0:
            cur = line
        elif f == 2:
            cur = (line + prev) & 255
        else:
            cur = line.copy()
            for x in range(w * c):
                a = cur[x - c] if x >= c else 0
                b = prev[x]
                if f == 1:
                    p = a
                elif f == 3:
                    p = (a + b) // 2
                else:
                    q = prev[x - c] if x >= c else 0
                    e = a + b - q
                    pa, pb, pc = abs(e - a), abs(e - b), abs(e - q)
                    p = a if pa <= pb and pa <= pc else b if pb <= pc else q
                cur[x] = (cur[x] + p) & 255
        out[y] = cur
        prev = cur
    return out.reshape(h, w, c)


def load(path):
    d = open(path, 'rb').read()
    n = struct.unpack_from('<I', d, 12)[0]
    j = json.loads(d[20:20 + n])
    b = d[28 + n:]

    def get(i):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        at = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        w = WIDTH[a['type']]
        return np.frombuffer(b, COMP[a['componentType']], a['count'] * w, at).reshape(-1, w)

    parts = []
    for node in j['nodes']:
        p = j['meshes'][node['mesh']]['primitives'][0]
        parts.append(dict(name=node['name'], shift=np.array(node.get('translation', [0, 0, 0]), float),
                          pos=get(p['attributes']['POSITION']).astype(float), nor=get(p['attributes']['NORMAL']).astype(float),
                          uv=get(p['attributes']['TEXCOORD_0']).astype(float), tri=get(p['indices']).reshape(-1, 3).astype(int)))
    v = j['bufferViews'][j['images'][0]['bufferView']]
    image = b[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
    return dict(json=j, parts=parts, png=image)
