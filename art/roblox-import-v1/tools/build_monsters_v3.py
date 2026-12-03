"""Seven original monster families for the road's locations 7-12 (owner, 2026-11-23: "there are not enough monsters
on the locations, some repeat - add some to your taste"; then "yes, do it" to new families with art of their own).

Built with art/blender/kit.py straight into the form the game uses (see rigidify.py, normalize_v5.lua): one mesh a
limb group (Body, Head, ArmL, ArmR, LegL, LegR, TendrilL, TendrilR) with baked sRGB vertex colours, a static GLB a
model and a JSON beside it with the groups' pivots and the bounds in glTF space. A family is a road form
(<Family>_Aggressive) and six looks for the farm (<Family>Farmer .. <Family>King): the same creature in a hat and
with a tool of its trade.

  blender -b --python build_monsters_v3.py -- [Family ...]     -> art/roblox-import-v1/monsters-v3/*.glb, *.json
                                                                   and a preview sheet a family in the scratch folder
Authoring space: Z up, the creature faces -Y, its left is +X (so ArmL is at +X).
"""
import bpy, bmesh, json, math, os, sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'art' / 'blender'))
import kit

OUT = ROOT / 'art' / 'roblox-import-v1' / 'monsters-v3'
OUT.mkdir(exist_ok=True)
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
PREVIEW = None
for a in list(ARGS):
    if a.startswith('--preview='):
        PREVIEW = Path(a.split('=', 1)[1]); ARGS.remove(a)
LOOKS = ['Farmer', 'Miner', 'Punk', 'Knight', 'Assassin', 'King']
EYE_RED = 'FF3526'


class Model:
    def __init__(self, name):
        self.name = name
        self.a = kit.asset(name)
        self.parts, self.piv = {}, {}

    def g(self, group):
        if group not in self.parts:
            self.parts[group] = self.a.part(group, attach=group, ao=.32, ao_dist=.45, grad=.08)
        return self.parts[group]

    def pivot(self, group, p):
        self.piv[group] = tuple(p)


# ---------------------------------------------------------------- small shapes
def seg(p, h, t, r1, r2, col, n=8):
    h, t = Vector(h), Vector(t)
    q = (t - h).to_track_quat('Z', 'Y')
    rings = []
    for u, r in [(0, r1), (.18, r1 * 1.06), (.82, r2 * 1.06), (1, r2)]:
        rings.append([h.lerp(t, u) + q @ Vector((r * math.cos(j * math.tau / n), r * math.sin(j * math.tau / n), 0)) for j in range(n)])
    p.loft(rings, col, smooth=False)


def ball(p, c, r, col, sub=2):
    p.sphere(c, r, col, sub=sub, smooth=False)


def cone(p, base, tip, r, col, n=6):
    seg(p, base, tip, r, r * .05, col, n)


def tooth(p, c, length, width, col='E8DEC0', up=False):
    x, y, z = c
    cone(p, (x, y, z), (x, y - .02, z + length if up else z - length), width, col, 5)


def eye(p, c, r, aggr, col='F5E26B', pupil='15121A'):
    x, y, z = c
    ball(p, c, (r, r * .7, r), EYE_RED if aggr else col, 2)
    ball(p, (x, y - r * .55, z), (r * .42, r * .3, r * .42), pupil, 1)


# ---------------------------------------------------------------- the looks: a hat and a tool of the trade
def dress(m, look, A):
    """A: anchors of the creature - top (x, y, z of the crown of its head), hw (half the head's width there), hat
    (the group the hat goes with), neck (x, y, z, radius) or None, right / left (x, y, z where a tool is held; the
    tool points up) with their groups rg / lg, back (x, y, z between the shoulders, behind)."""
    if not look:
        return
    tx, ty, tz = A['top']
    hw = A['hw']
    hat = m.g(A.get('hat', 'Head'))
    rx, ry, rz = A['right']
    lx, ly, lz = A['left']
    R, L = m.g(A.get('rg', 'ArmR')), m.g(A.get('lg', 'ArmL'))
    s = A.get('tool', 1)  # how big the tools are for this creature
    if look == 'Farmer':
        hat.cyl((tx, ty, tz + .04), hw * 1.9, hw * 1.9, .1, 'E7C766', seg=14)
        hat.cyl((tx, ty, tz + .38), hw * 1.02, hw * .82, .6, 'E7C766', seg=12)
        hat.cyl((tx, ty, tz + .16), hw * 1.06, hw * 1.04, .16, '9A3B2E', seg=12)
        # a pitchfork
        R.cyl((rx, ry, rz + 1.2 * s), .07 * s, .07 * s, 3.2 * s, '8A6238', seg=6)
        R.box((rx, ry, rz + 2.85 * s), (.8 * s, .1 * s, .1 * s), '8C939E', bevel=.02)
        for k in (-1, 0, 1):
            cone(R, (rx + k * .34 * s, ry, rz + 2.85 * s), (rx + k * .34 * s, ry, rz + 3.7 * s), .06 * s, 'A9B0BA', 5)
    elif look == 'Miner':
        hat.sphere((tx, ty, tz - hw * .1), (hw * 1.12, hw * 1.12, hw * .78), 'F2B01E', sub=2, smooth=False)
        hat.cyl((tx, ty - hw * .25, tz - hw * .05), hw * 1.3, hw * 1.3, .09, 'D99512', seg=12)
        hat.cyl((tx, ty - hw * 1.02, tz + hw * .2), .2, .2, .2, '3A3D45', rot=(90, 0, 0), seg=8)
        ball(hat, (tx, ty - hw * 1.14, tz + hw * .2), (.15, .06, .15), 'FFF6B0', 1)
        # a pickaxe
        R.cyl((rx, ry, rz + 1.0 * s), .08 * s, .08 * s, 2.8 * s, '8A6238', seg=6)
        cone(R, (rx, ry, rz + 2.3 * s), (rx - 1.0 * s, ry, rz + 1.95 * s), .16 * s, '8C939E', 5)
        cone(R, (rx, ry, rz + 2.3 * s), (rx + 1.0 * s, ry, rz + 1.95 * s), .16 * s, '8C939E', 5)
    elif look == 'Punk':
        for k in range(5):
            u = (k - 2) / 2
            cone(hat, (tx, ty + u * hw * .8, tz - hw * .12 - abs(u) * hw * .25), (tx, ty + u * hw * 1.05, tz + .95 - abs(u) * .3), hw * .26, 'E93BD2' if k % 2 == 0 else '7CF03A', 5)
        if A.get('neck'):
            nx, ny, nz, nr = A['neck']
            hat.torus((nx, ny, nz), nr * 1.08, .11, '1B1A22', seg=12, rseg=6)
            for k in range(8):
                a = k / 8 * math.tau
                cone(hat, (nx + math.cos(a) * nr * 1.1, ny + math.sin(a) * nr * 1.1, nz), (nx + math.cos(a) * (nr * 1.1 + .32), ny + math.sin(a) * (nr * 1.1 + .32), nz), .08, 'C9CED6', 4)
        # a bat with nails
        R.cyl((rx, ry, rz + 1.1 * s), .09 * s, .2 * s, 2.6 * s, '9A6B3C', seg=7)
        for k in range(4):
            a = k / 4 * math.tau + .4
            cone(R, (rx, ry, rz + (1.7 + k * .18) * s), (rx + math.cos(a) * .45 * s, ry + math.sin(a) * .45 * s, rz + (1.75 + k * .18) * s), .05 * s, 'C9CED6', 4)
    elif look == 'Knight':
        hat.sphere((tx, ty, tz - hw * .55), (hw * 1.2, hw * 1.25, hw * 1.2), 'AEB6C2', sub=2, smooth=False)
        hat.box((tx, ty - hw * 1.12, tz - hw * .55), (hw * 1.5, .12, .16), '1A1C22', bevel=.02)
        hat.tube([(tx, ty + hw * .2, tz + hw * .5, .12), (tx, ty + hw * .5, tz + hw * 1.2, .2), (tx, ty + hw * 1.3, tz + hw * 1.1, .14), (tx, ty + hw * 1.7, tz + hw * .5, .05)], 'C7302B', seg=6, sub=2, smooth=False)
        # a sword and a shield
        R.cyl((rx, ry, rz + .1 * s), .08 * s, .08 * s, .7 * s, '5A4030', seg=6)
        R.box((rx, ry, rz + .5 * s), (.8 * s, .14 * s, .12 * s), 'D9B13B', bevel=.03)
        R.box((rx, ry, rz + 1.9 * s), (.26 * s, .07 * s, 2.7 * s), 'D5DBE3', bevel=.03, taper=.35)
        L.cyl((lx + .08, ly - .35 * s, lz + .4 * s), 1.0 * s, 1.0 * s, .14 * s, '3E5C9A', rot=(90, 0, 0), seg=12)
        L.cyl((lx + .08, ly - .43 * s, lz + .4 * s), .78 * s, .78 * s, .06 * s, 'D9B13B', rot=(90, 0, 0), seg=12)
        ball(L, (lx + .08, ly - .5 * s, lz + .4 * s), (.26 * s, .14 * s, .26 * s), 'AEB6C2', 1)
    elif look == 'Assassin':
        hat.sphere((tx, ty + hw * .15, tz - hw * .5), (hw * 1.24, hw * 1.34, hw * 1.26), '2A2D3A', sub=2, smooth=False)
        cone(hat, (tx, ty + hw * .5, tz + hw * .3), (tx, ty + hw * 1.7, tz + hw * .95), hw * .55, '2A2D3A', 6)
        hat.box((tx, ty - hw * 1.02, tz - hw * .45), (hw * 1.5, .3, hw * .75), '101116', bevel=.05)
        if A.get('neck'):
            nx, ny, nz, nr = A['neck']
            hat.torus((nx, ny, nz), nr * 1.1, .2, 'B3261E', seg=12, rseg=6)
            hat.box((nx + nr * .7, ny - nr * .9, nz - .7), (.34, .1, 1.3), 'B3261E', bevel=.03)
        # two daggers
        for P, (x, y, z) in ((R, (rx, ry, rz)), (L, (lx, ly, lz))):
            P.cyl((x, y, z + .05 * s), .07 * s, .07 * s, .5 * s, '2A2D3A', seg=6)
            P.box((x, y, z + .33 * s), (.42 * s, .12 * s, .08 * s), '8C939E', bevel=.02)
            P.box((x, y, z + 1.0 * s), (.2 * s, .06 * s, 1.3 * s), 'D5DBE3', bevel=.02, taper=.2)
    elif look == 'King':
        hat.cyl((tx, ty, tz + .2), hw * .95, hw * 1.05, .42, 'F0C230', seg=10)
        for k in range(5):
            a = k / 5 * math.tau + math.pi / 2
            x, y = tx + math.cos(a) * hw * .98, ty + math.sin(a) * hw * .98
            cone(hat, (x, y, tz + .36), (x * 1.0, y, tz + .98), .2, 'F0C230', 4)
            ball(hat, (x + math.cos(a) * .06, y + math.sin(a) * .06, tz + .24), .11, 'D4283A' if k % 2 == 0 else '2F8FE0', 1)
        # a cloak down the back, a sceptre
        bx, by, bz = A['back']
        w = A.get('cloak', 1.5)
        rows = []
        for i in range(5):
            u = i / 4
            z = bz - u * A.get('cloak_len', 3.4)
            ww = w * (.75 + .5 * u)
            rows.append([(bx - ww, by + .12 + u * .5, z), (bx - ww * .4, by + .3 + u * .7, z), (bx + ww * .4, by + .3 + u * .7, z), (bx + ww, by + .12 + u * .5, z)])
        B = m.g('Body')
        B.loft(rows, '6A2FA0', wrap=False, smooth=False)
        B.loft([[(q[0], q[1] + .06, q[2]) for q in reversed(r)] for r in rows], '4B1F78', wrap=False, smooth=False)
        B.box((bx, by + .14, bz + .1), (w * 1.7, .3, .36), 'F4EFE2', bevel=.08)
        R.cyl((rx, ry, rz + 1.0 * s), .08 * s, .08 * s, 2.6 * s, 'F0C230', seg=6)
        ball(R, (rx, ry, rz + 2.5 * s), .3 * s, 'D4283A', 2)
        R.torus((rx, ry, rz + 2.2 * s), .2 * s, .06 * s, 'F0C230', seg=8, rseg=5)


# ---------------------------------------------------------------- the seven creatures
def shackler(m, look, aggr):
    """The prison's: a hunched brute in convict stripes, an iron cage locked over its head, a ball on a chain."""
    skin, rag, stripe, iron = ('6F7D6B' if not aggr else '5E6E5C'), 'CFC8B6', '3A3A46', '4B4E58'
    B = m.g('Body')
    rings = []
    prof = [(2.1, .95, .75), (2.6, 1.1, .85), (3.3, 1.25, .95), (4.0, 1.5, 1.05), (4.7, 1.62, 1.0), (5.2, 1.3, .85)]
    for z, rx, ry in prof:
        rings.append([(rx * math.cos(j * math.tau / 10), .15 + ry * math.sin(j * math.tau / 10), z) for j in range(10)])
    B.loft(rings, lambda i: rag if i % 2 == 0 else stripe, smooth=False)
    ball(B, (0, .35, 4.9), (1.2, .8, .7), skin, 2)  # the hump
    # the head in its cage
    H = m.g('Head'); m.pivot('Head', (0, -.1, 5.2))
    hc = (0, -.45, 5.75)
    ball(H, hc, (.62, .6, .66), skin, 2)
    ball(H, (0, -.92, 5.56), (.42, .2, .2), '1A1418', 2)
    for k in range(5):
        tooth(H, ((k - 2) * .15, -1.08, 5.62), .16, .055)
    eye(H, (-.22, -.98, 5.9), .15, aggr); eye(H, (.24, -.98, 5.9), .11, aggr)
    for k in range(8):
        a = k / 8 * math.tau + .39
        x, y = math.cos(a) * .8, hc[1] + math.sin(a) * .8
        H.cyl((x, y, 5.78), .05, .05, 1.5, iron, seg=5)
    H.torus((0, hc[1], 6.5), .8, .08, iron, seg=12, rseg=5); H.torus((0, hc[1], 5.06), .8, .08, iron, seg=12, rseg=5)
    H.box((0, hc[1] - .86, 5.5), (.3, .14, .36), 'C9A23A', bevel=.04)  # the lock
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        sh, el, wr = (side * 1.6, .05, 4.75), (side * 2.05, -.1, 3.25), (side * 1.95, -.55, 1.85)
        A = m.g('Arm' + s); m.pivot('Arm' + s, sh)
        seg(A, sh, el, .5, .42, skin); seg(A, el, wr, .44, .4, skin)
        ball(A, (wr[0], wr[1] - .1, wr[2] - .3), (.52, .5, .5), skin, 2)
        A.torus((wr[0], wr[1], wr[2] + .2), .46, .1, iron, seg=10, rseg=5)
        hip, an = (side * .6, .2, 2.3), (side * .68, .1, .35)
        Lg = m.g('Leg' + s); m.pivot('Leg' + s, hip)
        seg(Lg, hip, an, .5, .38, stripe if side > 0 else rag)
        ball(Lg, (an[0], an[1] - .28, .26), (.44, .66, .27), '2A2A30', 2)
    if not look:  # the ball on its chain, in the right fist
        A = m.g('ArmR')
        for k in range(4):
            A.torus((-1.95, -.75, 1.25 - k * .22), .11, .035, iron, rot=(90, 0, k * 90), seg=6, rseg=4)
        ball(A, (-1.95, -.8, .5), .5, '33353D', 2)
    if aggr:
        for k in range(4):
            cone(B, ((k - 1.5) * .5, .85, 4.9 - abs(k - 1.5) * .15), ((k - 1.5) * .6, 1.5, 5.4), .16, 'C9C3B4', 5)
    dress(m, look, dict(top=(0, hc[1], 6.52), hw=.8, neck=None, right=(-1.95, -.75, 1.6), left=(1.95, -.75, 1.6), back=(0, 1.05, 4.9), cloak=1.3, cloak_len=3.6))
    return 12


def mannequin(m, look, aggr):
    """The mall's: a shop dummy come alive - smooth, faceless, cracked across the head, ball joints, a price tag."""
    pale, joint, dark = ('E9DCC6' if not aggr else 'D9CDB8'), '8B7E6C', '17131B'
    B = m.g('Body')
    rings = []
    for z, rx, ry in [(3.5, .55, .4), (3.9, .62, .42), (4.4, .44, .32), (5.0, .56, .38), (5.7, .82, .44), (6.1, .7, .38)]:
        rings.append([(rx * math.cos(j * math.tau / 10), .05 + ry * math.sin(j * math.tau / 10), z) for j in range(10)])
    B.loft(rings, pale, smooth=False)
    ball(B, (0, .05, 3.45), (.6, .44, .4), joint, 2)
    B.cyl((0, -.3, 5.55), .16, .16, .04, 'C7302B', rot=(90, 0, 0), seg=4)  # a sale sticker on the chest
    H = m.g('Head'); m.pivot('Head', (0, 0, 6.2))
    seg(H, (0, 0, 6.05), (0, -.03, 6.5), .17, .15, joint)
    hc = (0, -.08, 7.1)
    ball(H, hc, (.5, .56, .68), pale, 3)
    # the crack, and what looks out of it
    H.prism([(-.12, 7.82), (.1, 7.4), (-.04, 7.25), (.2, 6.95), (.3, 7.0), (.12, 7.3), (.3, 7.45), (.02, 7.86)], .5, dark, c=(.12, -.42, 0), bevel=0, smooth=False)
    eye(H, (.2, -.6, 7.25), .1, aggr, col='F5E26B')
    if aggr:
        for k in range(6):
            tooth(H, ((k - 2.5) * .11, -.6, 6.72), .16, .045)
        H.box((0, -.55, 6.76), (.75, .12, .14), dark, bevel=.02)
    H.cyl((.32, -.3, 6.3), .2, .2, .03, 'F4EFE2', rot=(90, 20, 0), seg=4)  # the price tag
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        sh, el, wr = (side * .92, .02, 5.85), (side * 1.18, -.05, 4.7), (side * 1.3, -.4, 3.6)
        A = m.g('Arm' + s); m.pivot('Arm' + s, sh)
        ball(A, sh, .24, joint, 2); seg(A, sh, el, .19, .16, pale); ball(A, el, .2, joint, 2); seg(A, el, wr, .16, .12, pale)
        if side < 0 or look:
            ball(A, (wr[0], wr[1] - .05, wr[2] - .22), (.16, .2, .3), pale, 2)
        else:  # the left hand is gone: the bare steel rod of the stand
            A.cyl((wr[0], wr[1], wr[2] - .4), .05, .05, .9, 'AEB6C2', seg=6)
            cone(A, (wr[0], wr[1], wr[2] - .8), (wr[0] + .1, wr[1] - .5, wr[2] - 1.0), .06, 'AEB6C2', 5)
        hip, kn, an = (side * .34, .05, 3.4), (side * .4, -.05, 1.85), (side * .42, .1, .3)
        Lg = m.g('Leg' + s); m.pivot('Leg' + s, hip)
        seg(Lg, hip, kn, .25, .2, pale); ball(Lg, kn, .22, joint, 2); seg(Lg, kn, an, .19, .13, pale)
        ball(Lg, (an[0], an[1] - .22, .16), (.2, .44, .17), pale, 2)
    dress(m, look, dict(top=(0, hc[1], 7.72), hw=.5, neck=(0, -.02, 6.3, .2), right=(-1.3, -.5, 3.45), left=(1.3, -.5, 3.45), back=(0, .5, 6.0), cloak=.85, cloak_len=3.4, tool=.85))
    return 12


def doughboy(m, look, aggr):
    """The pizzeria's: a lump of dough that got out of the oven - a baked crust on top, a mouth full of sauce."""
    dough, crust, sauce, cheese = ('F1DBAA' if not aggr else 'E7CF9C'), 'C98B3D', 'B3261E', 'F4C430'
    B = m.g('Body')
    ball(B, (0, .1, 1.85), (1.75, 1.5, 1.45), dough, 3)
    for k, (x, z, r) in enumerate([(-.9, 1.5, .24), (.7, 1.2, .2), (1.1, 2.3, .22), (-.2, .95, .18)]):
        B.cyl((x, -1.5 * math.sqrt(max(.05, 1 - (x / 1.75) ** 2 - ((z - 1.85) / 1.45) ** 2)) + .08, z), r, r, .08, '9C2B22', rot=(90, 0, 0), seg=8)
    H = m.g('Head'); m.pivot('Head', (0, 0, 2.9))
    hc = (0, -.05, 3.55)
    ball(H, hc, (1.42, 1.28, 1.05), dough, 3)
    ball(H, (0, .0, 4.02), (1.5, 1.36, .72), crust, 3)  # the baked crust, like a cap
    for k in range(7):
        a = k / 7 * math.tau
        ball(H, (math.cos(a) * 1.3, math.sin(a) * 1.18, 3.82), (.28, .28, .2), crust, 1)
    # the mouth: sauce, and strings of cheese across it
    ball(H, (0, -1.12, 3.2), (.8, .3, .36 if not aggr else .5), sauce, 2)
    for k in range(4 if not aggr else 6):
        x = (k - (1.5 if not aggr else 2.5)) * .3
        H.cyl((x, -1.34, 3.2), .045, .045, .64 if not aggr else .9, cheese, seg=5)
    for side in (-1, 1):
        ball(H, (side * .55, -1.1, 3.78), (.2, .12, .2), '14110F', 2)
        ball(H, (side * .55, -1.19, 3.78), (.09, .05, .09), EYE_RED if aggr else '7CC23A', 1)
    for k in range(5):  # cheese running down
        x = (k - 2) * .55
        H.tube([(x, -1.05, 3.6, .1), (x * 1.02, -1.3 + abs(x) * .2, 3.25, .08), (x * 1.03, -1.34 + abs(x) * .2, 2.8 - (k % 2) * .25, .04)], cheese, seg=5, sub=2, smooth=False)
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        sh, wr = (side * 1.55, -.1, 2.5), (side * 2.25, -.5, 1.4)
        A = m.g('Arm' + s); m.pivot('Arm' + s, sh)
        seg(A, sh, wr, .46, .38, dough); ball(A, (wr[0] + side * .08, wr[1] - .1, wr[2] - .12), (.5, .46, .44), dough, 2)
        hip, an = (side * .75, .15, .95), (side * .85, .05, .3)
        Lg = m.g('Leg' + s); m.pivot('Leg' + s, hip)
        seg(Lg, hip, an, .5, .46, dough); ball(Lg, (an[0], an[1] - .2, .25), (.5, .62, .26), crust, 2)
    dress(m, look, dict(top=(0, 0, 4.66), hw=1.0, neck=None, right=(-2.33, -.7, 1.2), left=(2.33, -.7, 1.2), back=(0, 1.3, 3.4), cloak=1.5, cloak_len=2.6))
    return 9


def twinfang(m, look, aggr):
    """The zoo's: something bred behind the cages - one mangy body, two heads that never agree."""
    fur, dark, belly = ('B27C46' if not aggr else '9E6B3A'), '5B3B22', 'D9B98A'
    B = m.g('Body')
    ball(B, (0, .5, 2.3), (1.05, 1.9, .95), fur, 3)
    ball(B, (0, .45, 1.9), (.85, 1.6, .6), belly, 2)
    for k in range(5):
        y = -.7 + k * .6
        B.box((0, y, 3.18 - abs(k - 2) * .07), (1.5, .18, .16), dark, bevel=.05)
    for k in range(7):  # a ridge of bristle
        cone(B, (0, -.9 + k * .45, 3.15), (0, -.75 + k * .45, 3.75 if k % 2 == 0 else 3.55), .13, dark, 4)
    B.tube([(0, 2.3, 2.4, .2), (0, 3.1, 2.7, .15), (.2, 3.7, 2.3, .1), (.3, 3.9, 1.8, .16)], dark, seg=6, sub=2, smooth=False)
    B.torus((0, -1.0, 2.5), 1.02, .12, '8C2A2A', rot=(90, 0, 0), seg=12, rseg=5)  # the zoo's collar
    B.box((0, -1.08, 1.5), (.3, .08, .36), 'D9B13B', bevel=.03)  # and its tag
    H = m.g('Head'); m.pivot('Head', (0, -1.3, 2.7))
    tops = []
    for side in (-1, 1):
        base, hc = (side * .45, -1.2, 2.75), (side * .85, -2.35, 3.3 + (0 if side > 0 else -.35))
        seg(H, base, hc, .42, .36, fur)
        ball(H, hc, (.56, .6, .52), fur, 2)
        sn = (hc[0] + side * .05, hc[1] - .75, hc[2] - .12)
        seg(H, (hc[0], hc[1] - .3, hc[2] - .08), sn, .36, .22, fur)
        ball(H, (sn[0], sn[1] - .05, sn[2] + .08), .12, '1A1418', 1)
        ball(H, (hc[0], hc[1] - .62, hc[2] - .34), (.3, .42, .12 if not aggr else .2), '3A1418', 2)
        for k in range(4):
            tooth(H, (hc[0] + (k - 1.5) * .13, hc[1] - .85 + abs(k - 1.5) * .1, hc[2] - .24), .2 if k in (0, 3) else .12, .05)
        for e in (-1, 1):
            eye(H, (hc[0] + e * .26, hc[1] - .5, hc[2] + .2), .1, aggr)
            H.prism([(-.16, 0), (.16, 0), (0, .5)], .08, dark, c=(hc[0] + e * .36, hc[1] + .05, hc[2] + .42), rot=(0, e * 22, 0), bevel=0, smooth=False)
        tops.append(hc)
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        sh, kn, pw = (side * .8, -.75, 2.1), (side * 1.0, -1.05, 1.15), (side * 1.0, -1.25, .22)
        A = m.g('Arm' + s); m.pivot('Arm' + s, sh)
        seg(A, sh, kn, .36, .26, fur); seg(A, kn, pw, .24, .19, fur); ball(A, (pw[0], pw[1] - .16, .16), (.26, .36, .17), dark, 2)
        hip, hk, hp = (side * .78, 1.6, 2.15), (side * 1.0, 2.2, 1.2), (side * .98, 1.85, .22)
        Lg = m.g('Leg' + s); m.pivot('Leg' + s, hip)
        seg(Lg, hip, hk, .44, .28, fur); seg(Lg, hk, hp, .25, .19, fur); ball(Lg, (hp[0], hp[1] - .16, .16), (.26, .36, .17), dark, 2)
    lh = tops[1]  # the hat goes on its left head; the tools are strapped to its back
    dress(m, look, dict(top=(lh[0], lh[1], lh[2] + .5), hw=.52, neck=None, right=(-.55, .3, 3.2), left=(.55, .3, 3.2), rg='Body', lg='Body', back=(0, 1.9, 3.1), cloak=.9, cloak_len=1.6, tool=.75))
    return 7


def riftling(m, look, aggr):
    """The rift's: a hooded cloak with nobody in it - where the body should be the cloth is torn from top to bottom,
    and through the tear another place shines, with one eye in it. It hangs in the air; its hem never touches."""
    cloth, dark, glow, core = ('2C2456' if not aggr else '3A1E48'), '171232', ('E94BEF' if not aggr else 'FF4A3A'), 'FFE6FF'
    B = m.g('Body')
    rings = []
    for z, rx, ry in [(5.5, .55, .45), (4.9, .95, .68), (4.0, 1.15, .8), (3.0, 1.28, .88), (2.2, 1.12, .78), (1.9, .9, .62)]:
        rings.append([(rx * math.cos(j * math.tau / 12), .05 + ry * math.sin(j * math.tau / 12), z) for j in range(12)])
    B.loft(rings, lambda i: cloth if i < 3 else dark, smooth=False)
    # the tear: a long bright wound down the front, wider when it is angry, and the eye that looks through
    w = .2 if not aggr else .34
    B.prism([(0, 5.1), (w, 4.3), (w * .6, 3.4), (w * 1.2, 2.9), (0, 2.25), (-w, 3.0), (-w * .5, 3.7), (-w * 1.1, 4.4)], .5, glow, c=(0, -.72, 0), bevel=0, smooth=False)
    B.prism([(0, 4.9), (w * .4, 4.2), (w * .3, 3.3), (0, 2.6), (-w * .35, 3.4), (-w * .4, 4.3)], .56, core, c=(0, -.74, 0), bevel=0, smooth=False)
    ball(B, (0, -.98, 3.9), (.2, .12, .2 if not aggr else .3), '0E0A14', 2)
    for k, (x, z) in enumerate([(-.75, 4.5), (.8, 4.1), (-.9, 3.2), (.7, 2.9), (-.4, 2.5), (.95, 3.6)]):  # stars in the cloth
        y = .05 - .82 * math.sqrt(max(.05, 1 - (x / 1.25) ** 2))
        ball(B, (x, y, z), .06 + (k % 2) * .03, 'CFEFFF', 1)
    H = m.g('Head'); m.pivot('Head', (0, 0, 5.4))
    hc = (0, -.05, 6.1)
    ball(H, hc, (.78, .82, .82), cloth, 3)
    cone(H, (0, .35, 6.5), (0, 1.45, 6.95), .5, cloth, 6)  # the hood's point
    ball(H, (0, -.5, 6.02), (.56, .42, .56), '0A0812', 2)  # nothing under the hood
    for side in (-1, 1):
        ball(H, (side * .2, -.86, 6.1), (.09, .05, .12 if not aggr else .16), glow, 1)
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        # sleeves with nothing in them but long hooked fingers of light
        A = m.g('Arm' + s); m.pivot('Arm' + s, (side * .95, 0, 4.85))
        A.tube([(side * .95, 0, 4.85, .34), (side * 1.6, -.25, 4.0, .3), (side * 1.9, -.6, 3.0, .36), (side * 1.85, -.85, 2.6, .4)], cloth, seg=7, sub=3, smooth=False)
        for k in range(3):
            cone(A, (side * 1.85 + (k - 1) * .16, -.9, 2.55), (side * 1.85 + (k - 1) * .3, -1.3 - (k % 2) * .1, 1.75), .07, glow, 4)
        T = m.g('Tendril' + s); m.pivot('Tendril' + s, (side * .5, .1, 2.0))
        for k in range(3):  # the torn hem
            x = side * (.15 + k * .34); y = .1 + (k - 1) * .3
            T.tube([(x, y, 2.05, .2), (x * 1.1, y + .08, 1.5 - k * .08, .15), (x * 1.2 + side * .08, y - .08, .95 + k * .12, .09), (x * 1.15, y + .1, .45 + k * .2, .03)], dark if k % 2 else cloth, seg=5, sub=3, smooth=False)
    dress(m, look, dict(top=(0, hc[1], 6.9), hw=.72, neck=(0, 0, 5.42, .58), right=(-1.85, -1.0, 2.2), left=(1.85, -1.0, 2.2), back=(0, .78, 5.0), cloak=.95, cloak_len=2.8, tool=.9))
    return 8


def hollownaut(m, look, aggr):
    """Space's: a suit somebody left - and something else moved in. It still walks; the visor is cracked from inside."""
    suit, trim, dark, slime = ('DCDFE5' if not aggr else 'C9CCD3'), 'E0762A', '14181F', ('5FD06A' if not aggr else 'D0483A')
    B = m.g('Body')
    rings = []
    for z, rx, ry in [(2.6, .82, .62), (3.2, .9, .68), (4.2, 1.02, .74), (4.9, 1.0, .7), (5.2, .7, .55)]:
        rings.append([(rx * math.cos(j * math.tau / 10), .08 + ry * math.sin(j * math.tau / 10), z) for j in range(10)])
    B.loft(rings, suit, smooth=False)
    B.box((0, .98, 4.2), (1.45, .7, 1.7), 'AEB6C2', bevel=.12)  # the pack
    B.box((0, -.66, 4.35), (.9, .14, .6), '3A3D45', bevel=.05)  # the chest panel
    for k, col in enumerate(('D4283A', 'F0C230', '5FD06A')):
        ball(B, (-.26 + k * .26, -.76, 4.4), .08, col, 1)
    B.torus((0, .08, 2.75), .88, .1, trim, seg=12, rseg=5)
    H = m.g('Head'); m.pivot('Head', (0, 0, 5.3))
    hc = (0, -.02, 6.2)
    ball(H, hc, (1.0, 1.0, .98), suit, 3)
    ball(H, (0, -.42, 6.2), (.8, .68, .68), dark, 3)  # the visor
    H.torus((0, 0, 5.38), .62, .14, trim, seg=12, rseg=5)
    # what grows out through the glass
    for k, (x, z, lx, lz) in enumerate([(-.3, 6.4, -1.4, 6.9), (.35, 6.1, 1.5, 5.6), (0, 5.95, .2, 4.9)] + ([(-.1, 6.5, .3, 7.6)] if aggr else [])):
        H.tube([(x, -.95, z, .15), ((x + lx) / 2, -1.45, (z + lz) / 2 + .15, .12), (lx, -1.55, lz, .08), (lx * 1.1, -1.3, lz - .3, .03)], slime, seg=6, sub=3, smooth=False)
    eye(H, (-.05, -1.0, 6.25), .16, aggr, col='E8F26B')
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        sh, el, wr = (side * 1.12, .05, 4.85), (side * 1.5, -.05, 3.8), (side * 1.52, -.4, 2.9)
        A = m.g('Arm' + s); m.pivot('Arm' + s, sh)
        ball(A, sh, .42, suit, 2); seg(A, sh, el, .38, .33, suit); seg(A, el, wr, .33, .3, suit)
        A.torus((wr[0], wr[1], wr[2] + .12), .32, .08, trim, seg=10, rseg=5)
        if side < 0 or look:
            ball(A, (wr[0], wr[1] - .08, wr[2] - .26), (.36, .36, .38), '3A3D45', 2)
        else:  # no glove on the left: what is inside reaches out
            for k in range(3):
                A.tube([(wr[0], wr[1], wr[2], .12), (wr[0] + (k - 1) * .3, wr[1] - .3, wr[2] - .6, .09), (wr[0] + (k - 1) * .5, wr[1] - .5 - k * .1, wr[2] - 1.25, .03)], slime, seg=5, sub=2, smooth=False)
        hip, kn, an = (side * .46, .1, 2.6), (side * .52, .0, 1.45), (side * .55, .1, .45)
        Lg = m.g('Leg' + s); m.pivot('Leg' + s, hip)
        seg(Lg, hip, kn, .44, .38, suit); seg(Lg, kn, an, .38, .36, suit)
        Lg.torus((kn[0], kn[1], kn[2]), .4, .07, trim, seg=10, rseg=5)
        Lg.box((an[0], an[1] - .2, .3), (.75, 1.15, .6), '3A3D45', bevel=.14)
    dress(m, look, dict(top=(0, hc[1], 7.14), hw=.82, neck=None, right=(-1.52, -.55, 2.7), left=(1.52, -.55, 2.7), back=(0, 1.36, 5.0), cloak=1.2, cloak_len=3.4))
    return 12


def starmite(m, look, aggr):
    """Space's too: a tick the size of a cart that rode in on a meteorite, crystals of it still growing on its back."""
    shell, dark, crystal = ('2D3760' if not aggr else '3A2A52'), '171B33', ('6FE6FF' if not aggr else 'FF6A5A')
    B = m.g('Body')
    ball(B, (0, .7, 1.65), (1.55, 1.9, .95), shell, 3)
    ball(B, (0, .7, 1.25), (1.3, 1.6, .6), dark, 2)
    for k, (x, y, h, r) in enumerate([(0, .6, 1.9, .42), (-.7, 1.1, 1.3, .32), (.75, .9, 1.45, .34), (.25, 1.7, 1.05, .28), (-.45, .1, 1.0, .26), (.6, .0, .8, .22)]):
        z0 = 1.65 + .95 * math.sqrt(max(.05, 1 - (x / 1.55) ** 2 - ((y - .7) / 1.9) ** 2)) - .15
        seg(B, (x, y, z0), (x * 1.25, y + (k % 2) * .2 - .1, z0 + h), r, r * .1, crystal, 5)
    H = m.g('Head'); m.pivot('Head', (0, -1.0, 1.6))
    hc = (0, -1.55, 1.5)
    ball(H, hc, (.85, .75, .62), shell, 2)
    for side in (-1, 1):
        H.tube([(side * .4, -2.05, 1.3, .16), (side * .75, -2.6, 1.15, .12), (side * .35, -3.0, 1.0, .04)], 'C9CED6', seg=5, sub=2, smooth=False)  # the mandibles
        for k, (ex, ez, r) in enumerate([(.2, 1.85, .13), (.5, 1.75, .1), (.72, 1.55, .08)]):
            ball(H, (side * ex, -2.1 + k * .14, ez), r, EYE_RED if aggr else crystal, 1)
    for side in (-1, 1):
        s = 'L' if side > 0 else 'R'
        for group, rows in (('Arm' + s, [(-.6,)]), ('Leg' + s, [(.4,), (1.5,)])):
            P = m.g(group)
            for (y,) in rows:
                root, knee, foot = (side * 1.15, y, 1.5), (side * 2.4, y - .35, 2.35), (side * 3.0, y - .55, .12)
                seg(P, root, knee, .24, .17, shell, 6); seg(P, knee, foot, .16, .05, dark, 6); ball(P, knee, .2, crystal, 1)
            m.pivot(group, (side * 1.15, rows[0][0], 1.5))
    dress(m, look, dict(top=(0, hc[1], 2.1), hw=.62, neck=None, right=(-.8, 1.2, 2.3), left=(.8, 1.2, 2.3), rg='Body', lg='Body', back=(0, 2.4, 2.2), cloak=1.0, cloak_len=1.3, tool=.7))
    return 5


FAMILIES = {'Shackler': shackler, 'Mannequin': mannequin, 'Doughboy': doughboy, 'Twinfang': twinfang,
            'Riftling': riftling, 'Hollownaut': hollownaut, 'Starmite': starmite}


# ---------------------------------------------------------------- baking, export, the preview sheet
def material():
    mat = bpy.data.materials.get('MonsterVertexColour')
    if mat:
        return mat
    mat = bpy.data.materials.new('MonsterVertexColour'); mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .85
    vc = mat.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'Col'
    mat.node_tree.links.new(vc.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


def realize(m):
    """The kit's parts as one mesh object a group. Returns the objects and the report for the JSON."""
    bvh = kit._asset_bvh(m.a)
    objects = []
    report = {'name': m.name, 'pose': 'rest', 'groups': {}, 'pivots': {}}
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for group, part in m.parts.items():
        if len(part.bm.faces) == 0:
            continue
        verts, norms, cols, tris = kit.bake_part(part, bvh)
        me = bpy.data.meshes.new(group)
        me.from_pydata([tuple(v) for v in verts], [], [tuple(tris[i:i + 3]) for i in range(0, len(tris), 3)])
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        attr = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for d, c in zip(attr.data, cols):
            d.color = (c[0], c[1], c[2], 1.0)  # sRGB numbers, written as they are (Roblox shows them raw)
        me.color_attributes.active_color = attr
        me.color_attributes.render_color_index = 0
        me.materials.append(material())
        me.update()
        ob = bpy.data.objects.new(group, me)
        bpy.context.scene.collection.objects.link(ob)
        objects.append(ob)
        for v in verts:
            lo = Vector(map(min, lo, v)); hi = Vector(map(max, hi, v))
        report['groups'][group] = {'tris': len(tris) // 3, 'textured': False}
    for group, p in m.piv.items():
        if group in report['groups'] and group != 'Body':
            report['pivots'][group] = [p[0], p[2], -p[1]]
    report['bounds'] = [[lo.x, lo.z, -hi.y], [hi.x, hi.z, -lo.y]]
    return objects, report


def export(objects, report, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    kw = dict(filepath=str(OUT / (name + '.glb')), export_format='GLB', use_selection=True, export_skins=False,
              export_animations=False, export_yup=True, export_apply=True, export_materials='EXPORT')
    try:
        bpy.ops.export_scene.gltf(**kw, export_vertex_color='ACTIVE')
    except TypeError:
        bpy.ops.export_scene.gltf(**kw, export_colors=True)
    json.dump(report, open(OUT / (name + '.json'), 'w', encoding='utf-8'), indent=1)


def sheet(family, rows, path):
    """All of a family side by side, as the game will colour them: a look for the eye, not an asset."""
    scene = bpy.context.scene
    x = 0
    span = 0
    for objects, width in rows:
        for o in objects:
            o.location.x += x + width / 2
        x += width + 1.2
    span = x
    cam_data = bpy.data.cameras.new('Sheet'); cam_data.type = 'ORTHO'; cam_data.ortho_scale = span + 1
    cam = bpy.data.objects.new('Sheet', cam_data); scene.collection.objects.link(cam)
    top = max((o.bound_box[i][2] for objects, _ in rows for o in objects for i in range(8)), default=8)
    target = Vector((span / 2 - .6, 0, top / 2))
    cam.location = target + Vector((span * .0 + 9, -40, 14))
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'VERTEX'
    scene.display.shading.show_shadows = False
    scene.display.shading.show_cavity = True
    scene.render.film_transparent = False
    scene.world = scene.world or bpy.data.worlds.new('W')
    scene.world.color = (.42, .5, .58)
    scene.render.resolution_x = 2000
    scene.render.resolution_y = max(500, int(2000 * (top + 3) / (span + 1)))
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def main():
    for family, build in FAMILIES.items():
        if ARGS and family not in ARGS:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        kit.ASSETS.clear()
        rows = []
        for look in [None] + LOOKS:
            name = family + (look or '_Aggressive')
            m = Model(name)
            build(m, look, look is None)
            objects, report = realize(m)
            export(objects, report, name)
            for o in objects:  # (the group names are free again for the next model: Blender numbers a taken name)
                o.name = name + '_' + o.name; o.data.name = o.name
            b = report['bounds']
            rows.append((objects, b[1][0] - b[0][0]))
            print('DONE', name, {k: v['tris'] for k, v in report['groups'].items()}, 'height %.1f' % (b[1][1] - b[0][1]))
        if PREVIEW:
            sheet(family, rows, PREVIEW / (family + '.png'))


if __name__ == '__main__':  # (monster_icons_v3.py imports the creatures without building anything)
    main()
