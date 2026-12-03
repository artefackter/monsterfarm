"""The Facepalm Cat's picture for the pets window (owner, 2026-11-24: "add a 2D icon for the facepalm cat" - the
dragon and the banker bed have painted ones, the cat was shown as its 3D model).

The cat is the game's own (src/shared/PetModel.lua, cat): a cream box of a cat with a brown face and half-closed
eyes, whose tail ends in a second, angry little head. Built here block for block from the same numbers (Roblox x, y,
z -> x, z, y: it faces -Y here), the corners softened, and shot as a sticker (monster_icons_v3.shoot).

  blender -b --python pet_icon_cat.py   -> art/roblox-import-v1/pet-icons/FacepalmCat.png (512x512)
"""
import bpy, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build_monsters_v3 as B
import monster_icons_v3 as I

OUT = B.ROOT / 'art' / 'roblox-import-v1' / 'pet-icons'
OUT.mkdir(exist_ok=True)


def cat(m):
    P = m.g('Body')
    cream, brown, dark, green, ink, red = 'F6C98F', 'A85A2E', '8C4723', 'A6D11A', '3A2414', 'C83A3A'

    def box(x, y, z, sx, sy, sz, col, rot=(0, 0, 0), bevel=.05):
        """Roblox numbers: centre x, y, z and size x, y, z."""
        P.box((x, z, y), (sx, sz, sy), col, rot=rot, bevel=bevel)

    box(0, 1.05, 0, 2, 1.3, 1.5, cream, bevel=.14)
    box(0, 1.08, -.77, 1.65, 1, .08, brown, bevel=.03)
    for sx in (-1, 1):
        box(sx * .42, 1.1, -.81, .42, .24, .06, green, bevel=.02)
        box(sx * .42, 1.2, -.82, .44, .11, .07, dark, bevel=.02)
        box(sx * .42, 1.08, -.84, .1, .15, .06, ink, bevel=.01)
        box(sx * .42, 1.36, -.83, .55, .08, .07, ink, bevel=.02)
        B.cone(P, (sx * .62, -.2, 1.68), (sx * .66, -.2, 2.3), .3, brown, 4)
        for sz in (-1, 1):
            box(sx * .66, .19, sz * .48, .36, .38, .36, cream, bevel=.06)
    box(0, .96, -.83, .18, .1, .07, ink, bevel=.02)
    box(0, .82, -.83, .3, .05, .07, ink, rot=(0, 8, 0), bevel=.01)
    # the tail: four blocks rising from the back, then the angry head
    for i, (y, z, tilt) in enumerate([(1.82, .95, -10), (2.32, 1.0, 5), (2.8, .85, 25), (3.18, .55, 45)]):
        box(0, y, z, .4, .56, .4, dark if i % 2 else brown, rot=(-tilt, 0, 0), bevel=.05)
    hy, hz = 3.55, .12
    box(0, hy, hz, .95, .82, .32, brown, bevel=.07)
    box(0, hy - .04, hz - .17, .7, .56, .05, cream, bevel=.02)
    for sx in (-1, 1):
        B.cone(P, (sx * .33, hz, hy + .36), (sx * .36, hz, hy + .74), .17, brown, 4)
        box(sx * .17, hy + .06, hz - .21, .17, .12, .04, green, bevel=.01)
        box(sx * .17, hy + .17, hz - .22, .22, .05, .05, ink, rot=(0, -sx * 26, 0), bevel=.01)
    box(0, hy - .17, hz - .21, .24, .18, .05, red, bevel=.02)


bpy.ops.wm.read_factory_settings(use_empty=True)
B.kit.ASSETS.clear()
m = B.Model('FacepalmCat')
cat(m)
I.shoot(m, 'FacepalmCat', 26, 10, OUT)
