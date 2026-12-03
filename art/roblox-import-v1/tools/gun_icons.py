# Painted-looking shop pictures for the five guns of 2026-11-18 (owner: "make proper 2D icons for the new weapons, like
# the ones already there - they are 3D in the shop"). The older guns' pictures are drawings: a flat side view, the
# muzzle to the right, a thick dark outline, inner ink lines, flat colours in two or three tones. This draws the same
# from the gun's own model:
#   * an orthographic side view, the muzzle to the right;
#   * the model's own colours through a three-step toon ramp (no soft shading), a little more saturated;
#   * Freestyle ink lines on creases, borders and material edges;
#   * a thick outline round the whole gun, grown from the picture's alpha (numpy);
#   * fitted into 512 x 512 with a margin.
#   blender --background --factory-startup --python gun_icons.py -- <out dir> <a.glb> [b.glb ...]
import bpy, sys, os, math
import numpy as np

ARG = sys.argv[sys.argv.index('--') + 1:]
OUT, FILES = ARG[0], ARG[1:]
SIZE, FINAL = 1536, 512
INK = (0.008, 0.006, 0.016)  # (scene-linear: a near-black violet, as the older pictures have)
OUTLINE = 15  # pixels at SIZE
os.makedirs(OUT, exist_ok=True)


def toon(mat):
    nt = mat.node_tree
    out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    colour = None
    flat = (0.5, 0.5, 0.5, 1)
    if bsdf:
        sock = bsdf.inputs['Base Color']
        if sock.is_linked:
            colour = sock.links[0].from_socket
        else:
            flat = tuple(sock.default_value)
    diff = nt.nodes.new('ShaderNodeBsdfDiffuse')
    diff.inputs['Color'].default_value = (1, 1, 1, 1)
    to_rgb = nt.nodes.new('ShaderNodeShaderToRGB')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.interpolation = 'CONSTANT'
    e = ramp.color_ramp.elements
    e[0].position, e[0].color = 0.0, (0.34, 0.34, 0.42, 1)
    e[1].position, e[1].color = 0.2, (0.72, 0.72, 0.78, 1)
    hi = e.new(0.62)
    hi.color = (1.3, 1.3, 1.26, 1)
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 1
    sat = nt.nodes.new('ShaderNodeHueSaturation')
    sat.inputs['Saturation'].default_value = 1.4
    sat.inputs['Value'].default_value = 1.05
    em = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(diff.outputs[0], to_rgb.inputs[0])
    nt.links.new(to_rgb.outputs[0], ramp.inputs[0])
    if colour:
        nt.links.new(colour, sat.inputs['Color'])
    else:
        sat.inputs['Color'].default_value = flat
    nt.links.new(sat.outputs[0], mix.inputs[6])
    nt.links.new(ramp.outputs[0], mix.inputs[7])
    nt.links.new(mix.outputs[2], em.inputs[0])
    nt.links.new(em.outputs[0], out.inputs['Surface'])


def render(path):
    name = os.path.splitext(os.path.basename(path))[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in scene.objects if o.type == 'MESH']
    for m in {s.material for o in meshes for s in o.material_slots if s.material}:
        toon(m)
    for o in meshes:
        for p in o.data.polygons:
            p.use_smooth = False
    # bounds seen from the side: -Y (the muzzle, glTF +Z) to the right, Z up
    lo, hi = [1e9] * 3, [-1e9] * 3
    for o in meshes:
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            for k in range(3):
                lo[k] = min(lo[k], w[k])
                hi[k] = max(hi[k], w[k])
    cy, cz = (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2
    span = max(hi[1] - lo[1], hi[2] - lo[2])
    cam = bpy.data.cameras.new('c')
    cam.type = 'ORTHO'
    cam.ortho_scale = span * 1.16
    camo = bpy.data.objects.new('c', cam)
    scene.collection.objects.link(camo)
    camo.location = (-20, cy, cz)
    camo.rotation_euler = (math.radians(90), 0, math.radians(-90))
    scene.camera = camo
    sun = bpy.data.lights.new('s', 'SUN')
    sun.energy = 3.2
    sun.use_shadow = False
    suno = bpy.data.objects.new('s', sun)
    scene.collection.objects.link(suno)
    # from the camera's side, above and a little ahead: the side is the middle tone, tops light, undersides dark
    suno.rotation_euler = (math.radians(0), math.radians(-52), math.radians(8))
    scene.world = bpy.data.worlds.new('w')
    scene.world.use_nodes = False
    scene.world.color = (0, 0, 0)
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = 'Standard'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    # ink
    scene.render.use_freestyle = True
    scene.render.line_thickness = 3.2
    vl = scene.view_layers[0]
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(112)
    for ls in list(fs.linesets):
        fs.linesets.remove(ls)
    ls = fs.linesets.new('ink')
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = True
    ls.select_material_boundary = True
    ls.select_external_contour = True
    ls.linestyle.color = INK
    ls.linestyle.thickness = 3.2
    raw = os.path.join(OUT, name + '_raw.png')
    scene.render.filepath = raw
    bpy.ops.render.render(write_still=True)

    img = bpy.data.images.load(raw)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE, SIZE, 4)
    alpha = a[:, :, 3]
    solid = (alpha > 0.5).astype(np.float32)
    grown = solid.copy()
    r = OUTLINE
    for dy in range(-r, r + 1):
        w = int(math.sqrt(r * r - dy * dy))
        row = np.roll(solid, dy, axis=0)
        acc = row.copy()
        # a run of w to either side: a running maximum by doubling shifts would be quicker; this is small enough
        for dx in range(1, w + 1):
            acc = np.maximum(acc, np.roll(row, dx, axis=1))
            acc = np.maximum(acc, np.roll(row, -dx, axis=1))
        grown = np.maximum(grown, acc)
    # soften the outline's edge by one pixel
    soft = (grown + np.roll(grown, 1, 0) + np.roll(grown, -1, 0) + np.roll(grown, 1, 1) + np.roll(grown, -1, 1)) / 5
    out = np.zeros_like(a)
    for k in range(3):
        out[:, :, k] = a[:, :, k] * alpha + INK[k] * (1 - alpha)
    out[:, :, 3] = np.maximum(alpha, soft)
    # crop to the drawing, pad to a square with a margin
    ys, xs = np.where(out[:, :, 3] > 0.02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    crop = out[y0:y1, x0:x1]
    h, w = crop.shape[:2]
    side = int(max(h, w) * 1.04)
    sq = np.zeros((side, side, 4), dtype=np.float32)
    oy, ox = (side - h) // 2, (side - w) // 2
    sq[oy:oy + h, ox:ox + w] = crop
    res = bpy.data.images.new(name, side, side, alpha=True)
    res.pixels = sq.reshape(-1).tolist()
    res.scale(FINAL, FINAL)
    res.filepath_raw = os.path.join(OUT, name + '.png')
    res.file_format = 'PNG'
    res.save()
    os.remove(raw)
    print('ICON', name, 'drawn', w, 'x', h)


for f in FILES:
    render(f)
