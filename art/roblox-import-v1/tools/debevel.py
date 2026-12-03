"""debevel.py - lighter copies of block-built models with the same look (2026-11-28, performance).

The farm fence and the plaza models are built of small boxes with bevelled edges: 44 to 108 triangles for what reads as
a plain box of 12 from where the player stands. This rebuilds every such piece as a plain box of the same extents,
keeping its place, its material, its texture (each face keeps the picture of the bevelled box's main face) and its
vertex colours. Pieces that are not boxes (gems, cloth, animals, round things) are left exactly as they are.

Run:  blender -b --python debevel.py -- <out dir> [--dry] [--bevel <max bevel, studs>]
Writes <out dir>/<Name>.glb for each model in JOBS and <out dir>/preview/<Name>.png (the old one left, the new right).
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
ENV = os.path.join(ART, 'export', 'environment-v4', 'GrowAZombie_GardenReplacement.glb')
CENTER = os.path.join(ART, 'center-review-v2', 'models')

# (source glb, object name or None for the only mesh, output name, anchor)
# anchor: None keeps the mesh where it is in the file; a tuple (x, depth) is where the asset's origin sits from the
# mesh's bounds centre along its length and across it - the origin goes to the ground under that point, and the mesh
# is turned half round so that the import pipeline (which turns it half round again) leaves it as the old asset was.
JOBS = [
    (ENV, 'ENV_Fence__Main', 'W_Fence', (0.305, 0.0)),
    (ENV, 'ENV_FencePost__Main', 'W_FencePost', (0.0, 0.0)),
    (os.path.join(CENTER, 'Gunsmith.glb'), None, 'Gunsmith', None),
    (os.path.join(CENTER, 'Brawler.glb'), None, 'Brawler', None),
    (os.path.join(CENTER, 'PetNursery.glb'), None, 'PetNursery', None),
    (os.path.join(CENTER, 'Skinner.glb'), None, 'Skinner', None),
    (os.path.join(CENTER, 'FenceBunting.glb'), None, 'FenceBunting', None),
    (os.path.join(CENTER, 'LanternPost.glb'), None, 'LanternPost', None),
    (os.path.join(CENTER, 'QuestBoard.glb'), None, 'QuestBoard', None),
]


def pieces_of(me):
    """original face index -> piece number (faces joined once coincident vertices are welded)"""
    bm = bmesh.new()
    bm.from_mesh(me)
    lay = bm.faces.layers.int.new('orig')
    for f in bm.faces:
        f[lay] = f.index
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    seen = set()
    out = {}
    n = 0
    for v in bm.verts:
        if v in seen:
            continue
        stack = [v]
        seen.add(v)
        while stack:
            x = stack.pop()
            for f in x.link_faces:
                out[f[lay]] = n
            for e in x.link_edges:
                o = e.other_vert(x)
                if o not in seen:
                    seen.add(o)
                    stack.append(o)
        n += 1
    bm.free()
    return out


def as_box(faces, uv, col_loop, col_vert, max_bevel):
    """the piece as a plain box: None if it is not a bevelled box, else (faces to make, bevel width)"""
    tri = sum(len(f.verts) - 2 for f in faces)
    if tri <= 12:
        return None
    areas = {f: f.calc_area() for f in faces}
    f1 = max(faces, key=lambda f: areas[f])
    n1 = f1.normal.copy()
    if n1.length < 0.5:
        return None
    perp = [f for f in faces if abs(f.normal.dot(n1)) < 0.02 and areas[f] > 1e-9]
    if not perp:
        return None
    f2 = max(perp, key=lambda f: areas[f])
    n2 = f2.normal - n1 * f2.normal.dot(n1)
    if n2.length < 0.5:
        return None
    n2.normalize()
    n3 = n1.cross(n2)
    axes = [n1, n2, n3]
    verts = {v for f in faces for v in f.verts}
    lo = [min(v.co.dot(a) for v in verts) for a in axes]
    hi = [max(v.co.dot(a) for v in verts) for a in axes]
    size = [hi[i] - lo[i] for i in range(3)]
    if min(size) < 1e-4:
        return None
    box_area = 2 * (size[0] * size[1] + size[1] * size[2] + size[2] * size[0])
    ratio = sum(areas.values()) / box_area
    if ratio < 0.80 or ratio > 1.03:
        return None
    made = []
    bevel = 0.0
    for i, a in enumerate(axes):
        j, k = (i + 1) % 3, (i + 2) % 3
        for sgn in (1, -1):
            plane = hi[i] if sgn > 0 else lo[i]
            fs = [f for f in faces if f.normal.dot(a * sgn) > 0.9995 and abs(f.verts[0].co.dot(a) - plane) < max(1e-3, size[i] * 0.01)]
            if not fs:
                return None
            if sum(areas[f] for f in fs) < 0.35 * size[j] * size[k]:
                return None
            loops = [l for f in fs for l in f.loops]
            pb = [l.vert.co.dot(axes[j]) for l in loops]
            pc = [l.vert.co.dot(axes[k]) for l in loops]
            mlo = (min(pb), min(pc))
            mhi = (max(pb), max(pc))
            bevel = max(bevel, mlo[0] - lo[j], hi[j] - mhi[0], mlo[1] - lo[k], hi[k] - mhi[1])
            coef = None
            if uv:
                A = np.array([[pb[n], pc[n], 1.0] for n in range(len(loops))])
                U = np.array([[l[uv].uv.x, l[uv].uv.y] for l in loops])
                if np.linalg.matrix_rank(A) == 3:
                    coef = np.linalg.lstsq(A, U, rcond=None)[0]
                else:
                    coef = np.array([[0, 0], [0, 0], [U[0][0], U[0][1]]])
            corners = [(0, 0), (1, 0), (1, 1), (0, 1)]
            if sgn < 0:
                corners.reverse()
            quad = []
            for cb, cc in corners:
                b = hi[j] if cb else lo[j]
                c = hi[k] if cc else lo[k]
                pos = axes[i] * plane + axes[j] * b + axes[k] * c
                # the picture: the main face's own corner (the box's face is a little bigger - the picture stretches by
                # the bevel's width instead of reaching into the neighbouring patch of the atlas)
                mb = mhi[0] if cb else mlo[0]
                mc = mhi[1] if cc else mlo[1]
                uvv = None
                if coef is not None:
                    r = np.array([mb, mc, 1.0]) @ coef
                    uvv = (float(r[0]), float(r[1]))
                near = min(loops, key=lambda l: (l.vert.co.dot(axes[j]) - b) ** 2 + (l.vert.co.dot(axes[k]) - c) ** 2)
                colour = None
                if col_loop:
                    colour = tuple(near[col_loop])
                elif col_vert:
                    colour = tuple(near.vert[col_vert])
                quad.append((pos, uvv, colour))
            made.append((quad, fs[0].material_index))
    if bevel > max_bevel:
        return None
    return made, bevel, tri


def debevel(obj, max_bevel, dry):
    me = obj.data
    piece = pieces_of(me)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    col_loop = bm.loops.layers.float_color.active or bm.loops.layers.color.active
    col_vert = bm.verts.layers.float_color.active or bm.verts.layers.color.active
    groups = {}
    for f in bm.faces:
        groups.setdefault(piece.get(f.index, -1), []).append(f)
    before = sum(len(f.verts) - 2 for f in bm.faces)
    drop, specs, bevels, kept = [], [], [], {}
    for faces in groups.values():
        r = as_box(faces, uv, col_loop, col_vert, max_bevel)
        if r:
            specs.append(r[0])
            bevels.append(r[1])
            drop.extend(faces)
        else:
            t = sum(len(f.verts) - 2 for f in faces)
            kept[t] = kept.get(t, 0) + 1
    after = before - sum(len(f.verts) - 2 for f in drop) + 12 * len(specs)
    if not dry:
        for made in specs:
            for quad, mat in made:
                vs = [bm.verts.new(q[0]) for q in quad]
                f = bm.faces.new(vs)
                f.material_index = mat
                f.smooth = False
                for l, q in zip(f.loops, quad):
                    if uv and q[1]:
                        l[uv].uv = q[1]
                    if col_loop and q[2]:
                        l[col_loop] = q[2]
                    elif col_vert and q[2]:
                        l.vert[col_vert] = q[2]
        bmesh.ops.delete(bm, geom=drop, context='FACES')
        bm.to_mesh(me)
        me.update()
    bm.free()
    bevels.sort()
    hist = {}
    for b in bevels:
        key = round(b, 2)
        hist[key] = hist.get(key, 0) + 1
    print('@@ %-14s triangles %6d -> %6d (%.0f%% less) | boxes rebuilt %d, pieces kept %d %s | bevel widths: %s' % (
        obj.name[:14], before, after, 100 - after * 100.0 / max(before, 1), len(specs), sum(kept.values()),
        dict(sorted(kept.items(), key=lambda kv: -kv[0] * kv[1])[:6]), dict(sorted(hist.items()))))
    return before, after


def preview(old, new, path, vertex):
    """the old one left, the new one right, from the front at an angle"""
    scene = bpy.context.scene
    lo = Vector((1e9, 1e9, 1e9))
    hi = -lo
    w = old.dimensions.x + 1.0
    old.location.x -= w / 2
    new.location.x += w / 2
    bpy.context.view_layer.update()
    for o in (old, new):
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            lo = Vector((min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)))
            hi = Vector((max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)))
    mid = (lo + hi) / 2
    radius = (hi - lo).length / 2
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    scene.collection.objects.link(cam)
    cam.data.lens = 50
    fov = 2 * math.atan(18 / 50.0)
    dist = radius / math.sin(fov / 2) * 0.62
    direction = Vector((0.0, -1.0, 0.42)).normalized()
    cam.location = mid + direction * dist
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.clip_end = dist * 4
    scene.camera = cam
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'VERTEX' if vertex else 'TEXTURE'
    scene.display.shading.show_cavity = False
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 760
    scene.render.film_transparent = False
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = argv[0] if argv else os.path.join(ART, 'lite-v1', 'models')
    dry = '--dry' in argv
    max_bevel = float(argv[argv.index('--bevel') + 1]) if '--bevel' in argv else 0.12
    only = argv[argv.index('--only') + 1].split(',') if '--only' in argv else None
    os.makedirs(os.path.join(out, 'preview'), exist_ok=True)
    total = [0, 0]
    for src, name, out_name, anchor in JOBS:
        if only and out_name not in only:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=src)
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        obj = next((o for o in meshes if o.name == name), None) if name else meshes[0]
        for o in list(bpy.data.objects):
            if o is not obj:
                bpy.data.objects.remove(o, do_unlink=True)
        # the file's own placement goes into the mesh
        me = obj.data
        me.transform(obj.matrix_world)
        obj.matrix_world.identity()
        if anchor:
            xs = [v.co.x for v in me.vertices]
            ys = [v.co.y for v in me.vertices]
            zs = [v.co.z for v in me.vertices]
            shift = Vector((anchor[0] - (min(xs) + max(xs)) / 2, anchor[1] - (min(ys) + max(ys)) / 2, -min(zs)))
            for v in me.vertices:
                v.co = v.co + shift
                v.co.x, v.co.y = -v.co.x, -v.co.y  # (half a turn about the upright axis)
        me.update()
        old = obj.copy()
        old.data = me.copy()
        old.name = out_name + '_old'
        bpy.context.scene.collection.objects.link(old)
        obj.name = out_name
        me.name = out_name
        b, a = debevel(obj, max_bevel, dry)
        total[0] += b
        total[1] += a
        if dry:
            continue
        old.hide_render = True
        old.select_set(False)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        kw = dict(filepath=os.path.join(out, out_name + '.glb'), export_format='GLB', use_selection=True, export_apply=False, export_yup=True)
        try:
            bpy.ops.export_scene.gltf(export_vertex_color='MATERIAL', **kw)
        except TypeError:
            bpy.ops.export_scene.gltf(**kw)
        old.hide_render = False
        try:
            preview(old, obj, os.path.join(out, 'preview', out_name + '.png'), len(me.uv_layers) == 0)
        except Exception as e:  # a render is only for the eye
            print('@@ preview failed for', out_name, e)
    print('@@ TOTAL %d -> %d' % (total[0], total[1]))


main()
