# The cases' pictures (owner, 2026-11-17: "let us change the pumpkins to pet cases", "skin cases are needed too";
# "build the 3D cases yourself"): five cases built here of plain parts and rendered as 512 px icons with a dark
# outline, in the manner of the painted item icons. Four pet cases (they keep the pumpkins' ids in code) and the
# weapon skin case.
#   blender -b --python build_cases.py            -> art/roblox-import-v1/cases/<Name>.png
import bpy, bmesh, math, os, sys
from mathutils import Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'cases')
INK_HEX = '2B1830'


def srgb(hex_):
    c = [int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def mix(a, b, t):
    return [a[i] + (b[i] - a[i]) * t for i in range(3)]


MATS = {}


def toon(hex_):
    """Three flat tones of one colour, picked by how the light falls: shade, the colour, a highlight."""
    if hex_ in MATS:
        return MATS[hex_]
    base = srgb(hex_)
    m = bpy.data.materials.new('toon_' + hex_)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    diff = nt.nodes.new('ShaderNodeBsdfDiffuse')
    diff.inputs['Color'].default_value = (1, 1, 1, 1)
    to_rgb = nt.nodes.new('ShaderNodeShaderToRGB')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.interpolation = 'CONSTANT'
    els = ramp.color_ramp.elements
    els[0].position = 0
    els[0].color = (*mix(base, [0.10, 0.03, 0.16], 0.36), 1)
    els[1].position = 0.30
    els[1].color = (*base, 1)
    hi = els.new(0.72)
    hi.color = (*mix(base, [1, 1, 1], 0.38), 1)
    emit = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(diff.outputs[0], to_rgb.inputs[0])
    nt.links.new(to_rgb.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], emit.inputs[0])
    nt.links.new(emit.outputs[0], out.inputs[0])
    MATS[hex_] = m
    return m


def ink():
    if 'ink' in MATS:
        return MATS['ink']
    m = bpy.data.materials.new('ink')
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    emit = nt.nodes.new('ShaderNodeEmission')
    emit.inputs[0].default_value = (*srgb(INK_HEX), 1)
    nt.links.new(emit.outputs[0], out.inputs[0])
    m.use_backface_culling = True
    MATS['ink'] = m
    return m


def finish(ob, hex_, outline=0.045):
    ob.data.materials.append(toon(hex_))
    ob.data.materials.append(ink())
    for p in ob.data.polygons:
        p.use_smooth = True
    if outline:
        # the outline: the shape again, a little bigger, inside out and dark (only its far side is seen)
        s = ob.modifiers.new('outline', 'SOLIDIFY')
        s.thickness = outline
        s.offset = 1
        s.use_flip_normals = True
        s.use_rim = False
        s.material_offset = 1
    return ob


def from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def box(name, size, at, hex_, bevel=0.06, rot=(0, 0, 0), outline=0.045):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=3, profile=0.5, affect='EDGES')
    ob = from_bm(name, bm)
    ob.location = at
    ob.rotation_euler = rot
    return finish(ob, hex_, outline)


def disc(name, radius, depth, at, hex_, outline=0.04, sx=1.0, sz=1.0):
    """A coin standing on the front face (its axis along Y)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=radius, radius2=radius, depth=depth)
    bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=__import__('mathutils').Matrix.Rotation(math.pi / 2, 3, 'X'))
    for v in bm.verts:
        v.co.x *= sx
        v.co.z *= sz
    ob = from_bm(name, bm)
    ob.location = at
    return finish(ob, hex_, outline)


def plate(name, points, depth, at, hex_, outline=0.04, rot=(0, 0, 0)):
    """A flat shape drawn in XZ and given a thickness along Y."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, 0, z)) for x, z in points]
    face = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[face])
    for v in [g for g in r['geom'] if isinstance(g, bmesh.types.BMVert)]:
        v.co.y -= depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = from_bm(name, bm)
    ob.location = at
    ob.rotation_euler = rot
    finish(ob, hex_, outline)
    for p in ob.data.polygons:
        p.use_smooth = False
    return ob


def paw(at, size, hex_):
    y = at[1]
    disc('pad', size * 0.50, 0.08, (at[0], y, at[2] - size * 0.22), hex_, sx=1.15, sz=0.9)
    for dx, dz, r in ((-0.62, 0.32, 0.22), (-0.22, 0.62, 0.24), (0.22, 0.62, 0.24), (0.62, 0.32, 0.22)):
        disc('toe', size * r, 0.08, (at[0] + dx * size, y, at[2] + dz * size), hex_, sz=1.15)


def crescent(at, size, hex_):
    pts = []
    n = 18
    for i in range(n + 1):  # the outer arc
        a = math.radians(50 + 260 * i / n)
        pts.append((math.cos(a) * size, math.sin(a) * size))
    for i in range(n + 1):  # back along the inner one
        a = math.radians(310 - 260 * i / n)
        pts.append((math.cos(a) * size * 0.78 + size * 0.38, math.sin(a) * size * 0.78))
    plate('moon', pts, 0.08, at, hex_)


def star(at, size, hex_, rot=(0, 0, 0)):
    pts = []
    for i in range(8):
        a = math.pi / 2 + i * math.pi / 4
        r = size if i % 2 == 0 else size * 0.28
        pts.append((math.cos(a) * r, math.sin(a) * r))
    plate('star', pts, 0.06, at, hex_, outline=0.035, rot=rot)


def crosshair(at, size, hex_):
    pts_o, pts_i = [], []
    n = 28
    bm = bmesh.new()
    for i in range(n):
        a = 2 * math.pi * i / n
        pts_o.append(bm.verts.new((math.cos(a) * size, 0, math.sin(a) * size)))
        pts_i.append(bm.verts.new((math.cos(a) * size * 0.70, 0, math.sin(a) * size * 0.70)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((pts_o[i], pts_o[j], pts_i[j], pts_i[i]))
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    for v in [g for g in r['geom'] if isinstance(g, bmesh.types.BMVert)]:
        v.co.y -= 0.07
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = from_bm('ring', bm)
    ob.location = at
    finish(ob, hex_, 0.035)
    for p in ob.data.polygons:
        p.use_smooth = False
    for dx, dz, w, h in ((0, 1.0, 0.16, 0.5), (0, -1.0, 0.16, 0.5), (1.0, 0, 0.5, 0.16), (-1.0, 0, 0.5, 0.16)):
        box('tick', (w * size, 0.07, h * size), (at[0] + dx * size, at[1] - 0.035, at[2] + dz * size), hex_, bevel=0.01, outline=0.035)
    disc('dot', size * 0.16, 0.07, (at[0], at[1] - 0.035, at[2]), hex_, outline=0.035)


def case(spec):
    W, D, H, LID = spec['w'], spec['d'], spec['h'], spec['lid']
    front = -D / 2
    box('body', (W, D, H), (0, 0, H / 2), spec['body'], 0.09)
    box('lid', (W + 0.08, D + 0.08, LID), (0, 0, H + 0.05 + LID / 2), spec['lidc'], 0.11)
    top = H + 0.05 + LID
    for x in spec['bands']:  # straps round the case, front to back over the lid
        box('band', (0.2, D + 0.16, top + 0.07), (x * W / 2, 0, (top + 0.05) / 2), spec['metal'], 0.035)
    for sx in (-1, 1):  # corner pieces
        for sy in (-1, 1):
            box('foot', (0.3, 0.3, 0.26), (sx * (W / 2 - 0.09), sy * (D / 2 - 0.09), 0.1), spec['metal'], 0.05)
            box('cap', (0.3, 0.3, 0.24), (sx * (W / 2 - 0.07), sy * (D / 2 - 0.07), top - 0.07), spec['metal'], 0.05)
    for z in spec.get('planks', ()):  # the grooves of a crate's boards
        box('groove', (W + 0.02, D + 0.02, 0.035), (0, 0, z * H), spec['dark'], 0, outline=0)
    if spec.get('stripe'):
        box('stripe', (W + 0.03, D + 0.03, H * 0.16), (0, 0, H * 0.16), spec['stripe'], 0.02, outline=0)
    # the latch on the seam
    box('latch', (0.34, 0.12, 0.36), (spec.get('latch_x', 0), front - 0.07, H + 0.02), spec['metal'], 0.04)
    box('key', (0.12, 0.06, 0.14), (spec.get('latch_x', 0), front - 0.14, H - 0.02), spec['gem'], 0.03, outline=0.03)
    ez = H * 0.44
    if spec['emblem'] == 'paw':
        paw((spec.get('emblem_x', 0), front - 0.045, ez), min(H * 0.3, 0.36), spec['mark'])
    elif spec['emblem'] == 'moon':
        crescent((spec.get('emblem_x', 0) - 0.05, front, ez), H * 0.30, spec['mark'])
    elif spec['emblem'] == 'cross':
        crosshair((spec.get('emblem_x', 0), front, H * 0.56), H * 0.29, spec['mark'])
    if spec.get('handle'):
        for sx in (-1, 1):
            box('post', (0.12, 0.14, 0.22), (sx * 0.42, 0, top + 0.09), spec['metal'], 0.03)
        box('grip', (1.0, 0.16, 0.13), (0, 0, top + 0.22), spec['metal'], 0.05)
    for sx, sz, s in spec.get('stars', ()):
        star((sx, front - 0.5, sz), s, spec['spark'])
    return top


SPECS = {
    # the pet cases (ids as the pumpkins they replace)
    'Pumpkin': dict(w=2.0, d=1.4, h=1.05, lid=0.42, body='B9793F', lidc='CC8A49', dark='7A4A25', metal='8E9AA8', gem='F4D35E', mark='FFE9C2',
                    bands=(-0.62, 0.62), planks=(0.36, 0.70), emblem='paw'),
    'BigPumpkin': dict(w=2.1, d=1.5, h=1.5, lid=0.5, body='3F8FE0', lidc='56A6F2', dark='2A62A8', metal='E6EEF7', gem='FF5C7A', mark='FFFFFF',
                       bands=(-0.66, 0.66), emblem='paw'),
    'GoldenPumpkin': dict(w=2.1, d=1.5, h=1.35, lid=0.5, body='FFC62E', lidc='FFD95A', dark='C98A0E', metal='E08A12', gem='FF3B5C', mark='FFF6C9',
                          bands=(-0.64, 0.64), emblem='paw', spark='FFFFFF', stars=((-1.0, 1.95, 0.24), (1.12, 0.42, 0.19), (0.95, 2.15, 0.14))),
    'LunarPumpkin': dict(w=2.1, d=1.5, h=1.35, lid=0.5, body='7B3FD9', lidc='9258EE', dark='4B2496', metal='3A2470', gem='7DFFE0', mark='FFE14D',
                         bands=(-0.64, 0.64), emblem='moon', spark='FFE14D', stars=((-1.0, 1.95, 0.24), (1.12, 0.42, 0.19), (0.95, 2.15, 0.14))),
    # the weapon skin case: a long flat gun case with a carrying handle
    'SkinCase': dict(w=2.9, d=1.3, h=0.98, lid=0.4, body='55683F', lidc='63784A', dark='39472A', metal='2F343B', gem='FF8A1F', mark='FFE9C2',
                     bands=(-0.72, 0.72), stripe='FF8A1F', emblem='cross', handle=True, emblem_x=0),
}


def render(name, spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    sc = bpy.context.scene
    top = case(spec)
    # frame everything
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for ob in sc.objects:
        if ob.name.startswith('star'):
            continue
        for c in ob.bound_box:
            p = ob.matrix_world @ Vector(c) if ob.matrix_world else Vector(c)
            p = Vector((ob.location.x + c[0], ob.location.y + c[1], ob.location.z + c[2]))
            lo = Vector((min(lo[i], p[i]) for i in range(3)))
            hi = Vector((max(hi[i], p[i]) for i in range(3)))
    centre = (lo + hi) / 2
    radius = (hi - lo).length / 2
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    sc.collection.objects.link(cam)
    cam.data.lens = 85
    direction = Vector((0.62, -1.0, 0.62)).normalized()
    cam.location = centre + direction * radius * 5.0
    cam.rotation_euler = (centre - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy = 3.2
    sun.data.angle = 0.02
    sun.data.use_shadow = False  # (the outline shell would shade everything under it)
    sc.collection.objects.link(sun)
    sun.rotation_euler = (Vector((-0.45, -0.5, 0.75))).to_track_quat('Z', 'Y').to_euler()
    for engine in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            sc.render.engine = engine
            break
        except TypeError:
            continue
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 512
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    world = bpy.data.worlds.new('w')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.12
    sc.world = world
    os.makedirs(OUT, exist_ok=True)
    sc.render.filepath = os.path.join(OUT, name + '.png')
    bpy.ops.render.render(write_still=True)
    print('rendered', sc.render.filepath, 'engine', sc.render.engine)


only = [a for a in sys.argv[sys.argv.index('--') + 1:]] if '--' in sys.argv else []
for name, spec in SPECS.items():
    if not only or name in only:
        render(name, spec)
