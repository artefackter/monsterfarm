"""uv_float.py - texture coordinates of a GLB as plain floats, for Roblox's importer. (2026-11-29)

An "optimized" GLB may keep TEXCOORD_0 as normalized unsigned shorts or bytes (allowed by glTF, half the size).
Roblox's model upload reads such a mesh without its coordinates: every face then takes one and the same texel of
the picture - a house painted from a palette picture came out one flat colour. This rewrites those accessors as
FLOAT in a copy of the file; positions, normals, indices, materials and pictures stay byte for byte.

    python uv_float.py <in.glb or folder> <out folder>
"""
import json
import os
import struct
import sys

import numpy as np

TYPES = {5120: ('b', 1, 127.0), 5121: ('B', 1, 255.0), 5122: ('h', 2, 32767.0), 5123: ('H', 2, 65535.0)}


def convert(src, dst):
    data = open(src, 'rb').read()
    n = struct.unpack('<I', data[12:16])[0]
    js = json.loads(data[20:20 + n])
    start = 20 + n + 8
    binary = bytearray(data[start:start + struct.unpack('<I', data[20 + n:24 + n])[0]])
    todo = set()
    for mesh in js.get('meshes', []):
        for prim in mesh['primitives']:
            for key, index in prim['attributes'].items():
                if key.startswith('TEXCOORD_') and js['accessors'][index]['componentType'] != 5126:
                    todo.add(index)
    for index in sorted(todo):
        a = js['accessors'][index]
        fmt, size, top = TYPES[a['componentType']]
        view = js['bufferViews'][a['bufferView']]
        comps = {'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'SCALAR': 1}[a['type']]
        offset = view.get('byteOffset', 0) + a.get('byteOffset', 0)
        stride = view.get('byteStride', size * comps)
        values = np.zeros((a['count'], comps), dtype=np.float32)
        for k in range(a['count']):
            values[k] = struct.unpack_from('<' + fmt * comps, binary, offset + k * stride)
        if a.get('normalized'):
            values = np.maximum(values / top, -1.0 if fmt in 'bh' else 0.0)
        while len(binary) % 4:
            binary.append(0)
        js['bufferViews'].append({'buffer': 0, 'byteOffset': len(binary), 'byteLength': values.nbytes, 'target': 34962})
        binary += values.astype('<f4').tobytes()
        a['bufferView'] = len(js['bufferViews']) - 1
        a['byteOffset'] = 0
        a['componentType'] = 5126
        a.pop('normalized', None)
        a.pop('min', None)
        a.pop('max', None)
    while len(binary) % 4:
        binary.append(0)
    js['buffers'][0]['byteLength'] = len(binary)
    text = json.dumps(js, separators=(',', ':')).encode('utf-8')
    while len(text) % 4:
        text += b' '
    out = struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(text) + 8 + len(binary))
    out += struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(binary), b'BIN\x00') + bytes(binary)
    open(dst, 'wb').write(out)
    return len(todo)


if __name__ == '__main__':
    source, folder = sys.argv[1], sys.argv[2]
    os.makedirs(folder, exist_ok=True)
    files = [os.path.join(source, f) for f in sorted(os.listdir(source)) if f.lower().endswith('.glb')] if os.path.isdir(source) else [source]
    for f in files:
        changed = convert(f, os.path.join(folder, os.path.basename(f)))
        print('%-22s %d coordinate sets rewritten as floats' % (os.path.basename(f), changed))
