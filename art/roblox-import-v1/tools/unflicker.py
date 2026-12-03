"""unflicker.py - takes the flicker out of a model (2026-11-28: the Dredge's tail scales).

Two faces of different pieces that lie in ONE plane, face the same way and overlap are drawn at the same depth: the
graphics card shows now one, now the other - the surface flickers as the camera moves. This finds such pairs and
moves the face of the smaller piece off the plane by a hair (DELTA studs, more for a third piece on the same spot),
moving the piece's own corner with it so that no crack opens. Away from the plane on the side it already was: a
face that lay a little under the other one goes further under (what was hidden stays hidden), one that lay on it or
over it goes up. Nothing else in the file is touched: the GLB is patched
in place - positions only - so colours, normals, names and materials stay byte for byte.

Run (any Python with numpy; Blender's own will do):
    python unflicker.py <file.glb> [more.glb ...] [--delta 0.02] [--dry] [--eps 0.004]
Prints, for every mesh, how many faces flickered before and after.
"""
import json
import struct
import sys

import numpy as np

EPS = 0.004      # how close to one plane counts as the same plane
SAME = 0.995     # how parallel (and the same way round)


def load(path):
    data = open(path, 'rb').read()
    magic, version, length = struct.unpack('<III', data[:12])
    assert magic == 0x46546C67, 'not a GLB'
    clen, ctype = struct.unpack('<II', data[12:20])
    js = json.loads(data[20:20 + clen])
    rest = data[20 + clen:]
    blen, btype = struct.unpack('<II', rest[:8])
    return js, bytearray(rest[8:8 + blen])


def save(path, js, binary):
    text = json.dumps(js, separators=(',', ':')).encode('utf-8')
    text += b' ' * ((4 - len(text) % 4) % 4)
    binary = bytes(binary) + b'\0' * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(text) + 8 + len(binary)
    import time
    for attempt in range(6):  # (Windows now and then refuses to open a file that was just read: wait and try again)
        try:
            f = open(path, 'wb')
            break
        except OSError:
            if attempt == 5:
                raise
            time.sleep(1.5)
    with f:
        f.write(struct.pack('<III', 0x46546C67, 2, total))
        f.write(struct.pack('<II', len(text), 0x4E4F534A))
        f.write(text)
        f.write(struct.pack('<II', len(binary), 0x004E4942))
        f.write(binary)


def view(js, binary, index):
    a = js['accessors'][index]
    v = js['bufferViews'][a['bufferView']]
    comp = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
    width = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    start = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    stride = v.get('byteStride') or np.dtype(comp).itemsize * width
    assert stride == np.dtype(comp).itemsize * width, 'interleaved buffers are not handled'
    arr = np.frombuffer(binary, dtype=comp, count=a['count'] * width, offset=start).reshape(a['count'], width)
    return arr, start, a


def conflicts(P, T, piece):
    """for every triangle: the triangles of other pieces it lies on in one plane, the same way round"""
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    N = np.cross(B - A, C - A)
    area = np.linalg.norm(N, axis=1) / 2
    N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    centre = (A + B + C) / 3
    out = {}
    ok = area > 1e-6
    for f in np.nonzero(ok)[0]:
        c = centre[f]
        near = ok & (piece != piece[f]) & (N @ N[f] > SAME) & (np.abs(((c - A) * N).sum(axis=1)) < EPS)
        idx = np.nonzero(near)[0]
        if len(idx) == 0:
            continue
        # is the centre inside those triangles (in their plane)?
        a, b, cc, n = A[idx], B[idx], C[idx], N[idx]
        inside = np.ones(len(idx), dtype=bool)
        for p0, p1 in ((a, b), (b, cc), (cc, a)):
            inside &= (np.cross(p1 - p0, c - p0) * n).sum(axis=1) > -1e-5
        hit = idx[inside]
        if len(hit):
            # (with each: how far over that triangle's plane this one's middle is - under it when negative)
            out[int(f)] = [(int(g), float(((c - A[g]) * N[g]).sum())) for g in hit]
    return out, N, area


def fix_mesh(js, binary, mesh, delta, dry):
    prims = []
    for prim in mesh['primitives']:
        pos, start, acc = view(js, binary, prim['attributes']['POSITION'])
        if 'indices' in prim:
            tri = view(js, binary, prim['indices'])[0].reshape(-1, 3).astype(np.int64)
        else:
            tri = np.arange(len(pos), dtype=np.int64).reshape(-1, 3)
        prims.append((pos, start, acc, tri))
    P = np.concatenate([p[0] for p in prims]).astype(np.float64)
    T, base = [], 0
    for pos, _, _, tri in prims:
        T.append(tri + base)
        base += len(pos)
    T = np.concatenate(T)
    # pieces: triangles joined through vertices at the same place
    key = np.round(P / 0.0005).astype(np.int64)
    _, welded = np.unique(key, axis=0, return_inverse=True)
    welded = welded.reshape(-1)
    parent = np.arange(welded.max() + 1)

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for t in T:
        a, b, c = find(welded[t[0]]), find(welded[t[1]]), find(welded[t[2]])
        parent[b] = a
        parent[c] = a
    piece = np.array([find(welded[t[0]]) for t in T])
    found, N, area = conflicts(P, T, piece)
    before = len(set(found) | {g for gs in found.values() for g, _ in gs})
    if dry or not found:
        return before, before
    size = {}
    for f, p in enumerate(piece):
        size[p] = size.get(p, 0.0) + area[f]
    # the bigger piece keeps its place; whatever lies on it goes one hair up, what lies on that - two
    both, over = {}, {}
    for f, gs in found.items():
        for g, d in gs:
            both.setdefault(f, set()).add(g)
            both.setdefault(g, set()).add(f)
            over[(f, g)] = d
            over.setdefault((g, f), -d)
    order = sorted(both, key=lambda f: (-size[piece[f]], piece[f], f))
    level = {}
    for f in order:
        used = {level[g] for g in both[f] if g in level and piece[g] != piece[f]}
        k = 0
        while k in used:
            k += 1
        level[f] = k
    # one lift per corner of a piece and per direction (two triangles of one flat face lift it once)
    lift = {}
    for f, k in level.items():
        if k == 0:
            continue
        # which way: by where it lay against the biggest piece it meets
        biggest = max((g for g in both[f] if piece[g] != piece[f]), key=lambda g: (size[piece[g]], -g))
        n = N[f] if over.get((f, biggest), 0.0) >= -0.0005 else -N[f]
        nk = tuple(np.round(n, 2))
        for v in T[f]:
            slot = lift.setdefault((int(piece[f]), int(welded[v])), {})
            if nk not in slot or slot[nk][0] < k:
                slot[nk] = (k, n)
    vert_piece = np.zeros(len(P), dtype=np.int64)
    for f, t in enumerate(T):
        vert_piece[t] = piece[f]
    moved = P.copy()
    for v in range(len(P)):
        slot = lift.get((int(vert_piece[v]), int(welded[v])))
        if slot:
            for k, n in slot.values():
                moved[v] += n * (k * delta)
    after_found, _, _ = conflicts(moved, T, piece)
    after = len(set(after_found) | {g for gs in after_found.values() for g, _ in gs})
    base = 0
    for pos, start, acc, tri in prims:
        new = moved[base:base + len(pos)].astype('<f4')
        base += len(pos)
        binary[start:start + new.nbytes] = new.tobytes()
        acc['min'] = [float(x) for x in new.min(axis=0)]
        acc['max'] = [float(x) for x in new.max(axis=0)]
    return before, after


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    delta = 0.02
    if '--delta' in sys.argv:
        delta = float(sys.argv[sys.argv.index('--delta') + 1])
        args.remove(sys.argv[sys.argv.index('--delta') + 1])
    dry = '--dry' in sys.argv
    if '--eps' in sys.argv:  # (to look for near misses: faces a little further apart than one plane)
        global EPS
        EPS = float(sys.argv[sys.argv.index('--eps') + 1])
        args.remove(sys.argv[sys.argv.index('--eps') + 1])
    for path in args:
        js, binary = load(path)
        report = []
        names = {n['mesh']: n.get('name', '?') for n in js.get('nodes', []) if 'mesh' in n}
        for i, mesh in enumerate(js['meshes']):
            before, after = fix_mesh(js, binary, mesh, delta, dry)
            if before:
                report.append('%s %d -> %d' % (names.get(i, mesh.get('name', '?')), before, after))
        if not dry:
            save(path, js, binary)
        print('%s: %s' % (path.replace('\\', '/').split('/')[-1], '; '.join(report) or 'nothing flickers'))


main()
