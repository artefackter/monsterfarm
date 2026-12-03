"""flicker_check.py - does a model look the same after unflicker.py? (2026-11-28)

Renders the old and the new file from four sides in Blender (flat light, the models' own vertex colours) and counts
the pixels that differ clearly. A hair of movement shifts an edge by a pixel at most; a patch of another colour - a
layer that came up from under a surface, or a detail that sank - shows as a share of the picture.

    blender -b --python flicker_check.py -- <folder with the old files> <folder with the new files> [name ...]
Prints one line per model: the largest share of clearly different pixels among the four views, in percent.
With --sheet <folder> it also saves old | new | difference for every model above 0.4%.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index('--') + 1:]
sheet = None
if '--sheet' in argv:
    sheet = argv[argv.index('--sheet') + 1]
    argv.remove('--sheet')
    argv.remove(sheet)
    os.makedirs(sheet, exist_ok=True)
old_dir, new_dir = argv[0], argv[1]
names = argv[2:] or sorted(f[:-4] for f in os.listdir(new_dir) if f.endswith('.glb'))
SIZE = 320
VIEWS = [(0, 0.25), (math.pi / 2, 0.2), (math.pi, 0.25), (-math.pi / 2, 0.2), (math.pi * 0.25, 0.9)]


def shots(path, frame=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    scene = bpy.context.scene
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for o in scene.objects:
        if o.type == 'MESH':
            for c in o.bound_box:
                w = o.matrix_world @ Vector(c)
                lo = Vector((min(lo.x, w.x), min(lo.y, w.y), min(lo.z, w.z)))
                hi = Vector((max(hi.x, w.x), max(hi.y, w.y), max(hi.z, w.z)))
    if frame is None:
        frame = ((lo + hi) / 2, (hi - lo).length / 2)
    mid, radius = frame
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    scene.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = radius * 2.1
    cam.data.clip_end = radius * 20
    scene.camera = cam
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'FLAT'
    scene.display.shading.color_type = 'VERTEX'
    scene.display.render_aa = 'OFF'
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'
    out = []
    tmp = os.path.join(bpy.app.tempdir, 'flicker_check.png')
    for yaw, up in VIEWS:
        d = Vector((math.sin(yaw) * math.cos(up), -math.cos(yaw) * math.cos(up), math.sin(up)))
        cam.location = mid + d * radius * 6
        cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(tmp)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE, SIZE, 4)[:, :, :3]
        bpy.data.images.remove(img)
        out.append(px)
    return out, frame


def save(path, rows):
    h = len(rows) * SIZE
    w = 3 * SIZE
    canvas = np.zeros((h, w, 4), dtype=np.float32)
    canvas[:, :, 3] = 1
    for r, (a, b) in enumerate(rows):
        y = (len(rows) - 1 - r) * SIZE
        canvas[y:y + SIZE, 0:SIZE, :3] = a
        canvas[y:y + SIZE, SIZE:2 * SIZE, :3] = b
        canvas[y:y + SIZE, 2 * SIZE:3 * SIZE, :3] = np.clip(np.abs(a - b) * 4, 0, 1)
    img = bpy.data.images.new('sheet', w, h)
    img.pixels = canvas.reshape(-1).tolist()
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


worst = []
for name in names:
    a_path, b_path = os.path.join(old_dir, name + '.glb'), os.path.join(new_dir, name + '.glb')
    if not (os.path.exists(a_path) and os.path.exists(b_path)):
        continue
    a, frame = shots(a_path)
    b, _ = shots(b_path, frame)
    share = []
    for x, y in zip(a, b):
        diff = np.abs(x - y).max(axis=2)
        share.append(float((diff > 0.12).mean()) * 100)
    top = max(share)
    worst.append((top, name))
    print('@@ %-28s %.2f%%  (views: %s)' % (name, top, ' '.join('%.2f' % s for s in share)))
    if sheet and top > 0.4:
        save(os.path.join(sheet, name + '.png'), list(zip(a, b)))
worst.sort(reverse=True)
print('@@ WORST: ' + ', '.join('%s %.2f%%' % (n, t) for t, n in worst[:12]))
