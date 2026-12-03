# Firearms and their skins for the Open Cloud import (2026-11-18): art/weapon-models-01 (five new guns), their three
# skin sets and art/weapon-case-01..03 (skins for the guns the game already had).
#   python prep_guns.py            (plain Python 3; Blender's bundled one will do)
# Writes art/roblox-import-v1/guns/<Asset>.glb and guns.json.
#  * The geometry and textures are copied byte for byte. Only COLOR_0 changes: Roblox shows vertex colours raw, the
#    files hold linear values (the dark hardware came out near black), so they are rewritten as sRGB in place.
#  * guns.json: per asset the middle of its bounds in glTF space ("c", for the Studio-side normalize script, which
#    puts the model's pivot on the glTF origin) and its parts.
# Asset names: Gun<Weapon> for a new gun, Skin_<Weapon>_<Skin> for a skin (WeaponSkins.lua).
import json, os, struct, sys

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ART, 'roblox-import-v1', 'guns')
SOURCES = ['weapon-models-01', 'weapon-models-01-skins', 'weapon-models-01-skins-02', 'weapon-models-01-skins-03',
           'weapon-case-01', 'weapon-case-02', 'weapon-case-03']
FMT = {5126: ('f', 4), 5123: ('H', 2), 5121: ('B', 1)}
COUNT = {'VEC3': 3, 'VEC4': 4}


def srgb(c):
    c = max(0.0, min(1.0, c))
    return c * 12.92 if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055


def convert(src, dst):
    with open(src, 'rb') as f:
        head = f.read(12)
        clen, ctype = struct.unpack('<II', f.read(8))
        raw = f.read(clen)
        j = json.loads(raw)
        blen, btype = struct.unpack('<II', f.read(8))
        b = bytearray(f.read(blen))
        rest = f.read()
    assert not rest, 'unexpected extra chunk'
    done = set()
    for me in j['meshes']:
        for p in me['primitives']:
            ai = p['attributes'].get('COLOR_0')
            if ai is None or ai in done:
                continue
            done.add(ai)
            a = j['accessors'][ai]
            bv = j['bufferViews'][a['bufferView']]
            fmt, size = FMT[a['componentType']]
            n = COUNT[a['type']]
            scale = {'f': 1.0, 'H': 65535.0, 'B': 255.0}[fmt]
            off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
            stride = bv.get('byteStride') or size * n
            for i in range(a['count']):
                at = off + i * stride
                v = list(struct.unpack_from('<' + fmt * n, b, at))
                for k in range(3):
                    s = srgb(v[k] / scale) * scale
                    v[k] = s if fmt == 'f' else int(round(s))
                struct.pack_into('<' + fmt * n, b, at, *v)
    with open(dst, 'wb') as f:
        f.write(head)
        f.write(struct.pack('<II', clen, ctype))
        f.write(raw)
        f.write(struct.pack('<II', blen, btype))
        f.write(b)
    # bounds: every mesh node, translations only (the files have no rotations or scales)
    parent = {}
    for i, n in enumerate(j['nodes']):
        assert 'rotation' not in n and 'scale' not in n and 'matrix' not in n, (src, n.get('name'))
        for c in n.get('children', []):
            parent[c] = i

    def world(i):
        t = [0.0, 0.0, 0.0]
        while i is not None:
            for k, v in enumerate(j['nodes'][i].get('translation', [0, 0, 0])):
                t[k] += v
            i = parent.get(i)
        return t

    lo, hi, parts, tris = [1e9] * 3, [-1e9] * 3, [], 0
    for i, n in enumerate(j['nodes']):
        if 'mesh' not in n:
            continue
        t = world(i)
        prims = j['meshes'][n['mesh']]['primitives']
        plo, phi = [1e9] * 3, [-1e9] * 3
        for p in prims:
            a = j['accessors'][p['attributes']['POSITION']]
            tris += j['accessors'][p['indices']]['count'] // 3
            for k in range(3):
                plo[k] = min(plo[k], a['min'][k] + t[k])
                phi[k] = max(phi[k], a['max'][k] + t[k])
        for k in range(3):
            lo[k] = min(lo[k], plo[k])
            hi[k] = max(hi[k], phi[k])
        parts.append({'name': n['name'], 'prims': len(prims), 'c': [round((plo[k] + phi[k]) / 2, 4) for k in range(3)],
                      'size': [round(phi[k] - plo[k], 4) for k in range(3)]})
    return {'c': [round((lo[k] + hi[k]) / 2, 4) for k in range(3)], 'size': [round(hi[k] - lo[k], 4) for k in range(3)],
            'triangles': tris, 'parts': parts, 'recoloured': len(done)}


def main():
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    for folder in SOURCES:
        d = os.path.join(ART, folder, 'models')
        for name in sorted(os.listdir(d)):
            if not name.endswith('.glb'):
                continue
            base = name[:-4]
            asset = ('Skin_' + base) if '_' in base else ('Gun' + base)
            meta[asset] = convert(os.path.join(d, name), os.path.join(OUT, asset + '.glb'))
            meta[asset]['source'] = folder + '/models/' + name
            print(asset, meta[asset]['size'], meta[asset]['triangles'], 'tris,', meta[asset]['recoloured'], 'colour sets')
    with open(os.path.join(OUT, 'guns.json'), 'w', encoding='utf-8') as f:
        json.dump(meta, f, indent=1)
    print(len(meta), 'assets')


main()
