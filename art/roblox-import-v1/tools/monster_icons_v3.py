"""Portraits of the seven families of 2026-11-23 (owner: "yes, draw them" - 42 looks had only the 3D stand-in).

The game's older portraits are painted stickers: the whole figure, three-quarter view, a heavy dark outline, strong
colours, nothing behind. These are rendered from the very models (build_monsters_v3.py) to look the same way:
Workbench, the vertex colours unlit but for a soft studio light and darkened creases, twice the size and scaled down,
then a dark outline grown round the figure.

  blender -b --python monster_icons_v3.py -- [Family ...]   -> art/roblox-import-v1/monster-icons-v3/<Id>.png (512x512)
"""
import bpy, math, sys
import numpy as np
from pathlib import Path
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build_monsters_v3 as B

OUT = B.ROOT / 'art' / 'roblox-import-v1' / 'monster-icons-v3'
OUT.mkdir(exist_ok=True)
SIZE, SUPER = 512, 2
OUTLINE = (0.075, 0.055, 0.10)  # the stickers' near-black violet
YAW = {'Twinfang': 52, 'Starmite': 42}  # the long ones are shown more from the side


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def render(family, look):
    name = family + look
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.kit.ASSETS.clear()
    m = B.Model(name)
    B.FAMILIES[family](m, look, False)
    shoot(m, name, YAW.get(family, 24), 12, OUT)


def shoot(m, name, yaw, pitch, folder):
    """The sticker picture of a kit model (also the interface's own icons: ui_icon_plot.py)."""
    objects, report = B.realize(m)
    # the stored colours are sRGB numbers (Roblox shows them raw); for Blender's eye they are made linear
    for o in objects:
        for d in o.data.color_attributes['Col'].data:
            c = d.color
            d.color = (linear(c[0]), linear(c[1]), linear(c[2]), 1)
    lo = Vector((min(v.co.x for o in objects for v in o.data.vertices), min(v.co.y for o in objects for v in o.data.vertices), min(v.co.z for o in objects for v in o.data.vertices)))
    hi = Vector((max(v.co.x for o in objects for v in o.data.vertices), max(v.co.y for o in objects for v in o.data.vertices), max(v.co.z for o in objects for v in o.data.vertices)))
    mid = (lo + hi) / 2
    scene = bpy.context.scene
    yaw, pitch = math.radians(yaw), math.radians(pitch)
    look_from = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
    cam_data = bpy.data.cameras.new('Icon'); cam_data.type = 'ORTHO'
    cam = bpy.data.objects.new('Icon', cam_data); scene.collection.objects.link(cam)
    cam.location = mid + look_from * 60
    cam.rotation_euler = (-look_from).to_track_quat('-Z', 'Y').to_euler()
    # how much of the picture the figure takes: its corners seen from the camera
    right = look_from.cross(Vector((0, 0, 1))).normalized(); up = right.cross(look_from).normalized()
    spans = [0, 0]
    for x in (lo.x, hi.x):
        for y in (lo.y, hi.y):
            for z in (lo.z, hi.z):
                v = Vector((x, y, z)) - mid
                spans[0] = max(spans[0], abs(v.dot(right))); spans[1] = max(spans[1], abs(v.dot(up)))
    cam_data.ortho_scale = max(spans) * 2 * 1.16
    scene.camera = cam
    scene.render.engine = 'BLENDER_WORKBENCH'
    sh = scene.display.shading
    sh.light = 'STUDIO'; sh.color_type = 'VERTEX'; sh.show_shadows = False
    sh.show_cavity = True; sh.cavity_type = 'BOTH'; sh.cavity_ridge_factor = 1.2; sh.cavity_valley_factor = 1.0
    sh.curvature_ridge_factor = 1.0; sh.curvature_valley_factor = 1.0
    sh.show_object_outline = True; sh.object_outline_color = OUTLINE
    sh.show_specular_highlight = True
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.view_settings.exposure = .62  # (the studio light alone leaves the colours a third darker than they are in the game)
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = SIZE * SUPER
    scene.render.image_settings.file_format = 'PNG'; scene.render.image_settings.color_mode = 'RGBA'
    raw = folder / ('_' + name + '.png')
    scene.render.filepath = str(raw)
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(str(raw))
    n = SIZE * SUPER
    px = np.empty(n * n * 4, dtype=np.float32); img.pixels.foreach_get(px)
    px = px.reshape(n, n, 4)
    bpy.data.images.remove(img)
    raw.unlink()
    # a touch more colour, the way the painted ones have it
    rgb = px[..., :3]
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = np.clip(grey + (rgb - grey) * 1.22, 0, 1)
    alpha = px[..., 3]
    # the sticker's outline: the figure's shape grown by a few pixels, dark, under the figure itself
    grown = alpha.copy()
    for _ in range(5 * SUPER):
        g = grown
        nb = np.zeros_like(g)
        nb[1:, :] = np.maximum(nb[1:, :], g[:-1, :]); nb[:-1, :] = np.maximum(nb[:-1, :], g[1:, :])
        nb[:, 1:] = np.maximum(nb[:, 1:], g[:, :-1]); nb[:, :-1] = np.maximum(nb[:, :-1], g[:, 1:])
        diag = np.zeros_like(g)
        diag[1:, 1:] = np.maximum(diag[1:, 1:], g[:-1, :-1]); diag[:-1, :-1] = np.maximum(diag[:-1, :-1], g[1:, 1:])
        diag[1:, :-1] = np.maximum(diag[1:, :-1], g[:-1, 1:]); diag[:-1, 1:] = np.maximum(diag[:-1, 1:], g[1:, :-1])
        grown = np.maximum(g, np.maximum(nb, diag * .7))
    out = np.empty_like(px)
    a = alpha[..., None]
    out[..., :3] = rgb * a + np.array(OUTLINE, dtype=np.float32) * (1 - a)
    out[..., 3] = grown
    # down to size
    out = out.reshape(SIZE, SUPER, SIZE, SUPER, 4).mean(axis=(1, 3))
    res = bpy.data.images.new(name, SIZE, SIZE, alpha=True)
    res.alpha_mode = 'STRAIGHT'
    res.pixels.foreach_set(out.astype(np.float32).ravel())
    res.filepath_raw = str(folder / (name + '.png')); res.file_format = 'PNG'
    res.save()
    bpy.data.images.remove(res)
    print('ICON', name)


if __name__ == '__main__':
    for family in B.FAMILIES:
        if B.ARGS and family not in B.ARGS:
            continue
        for look in B.LOOKS:
            render(family, look)
