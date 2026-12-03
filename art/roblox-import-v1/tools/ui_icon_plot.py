"""The Plot button's icon (2026-11-24: the owner asked for a Plot icon where Auto-fire's was - the list of the
monsters planted). A soil bed by a bit of fence, a monster's head and hands out of it, two sprouts: the game's own
farm in one picture, in the stickers' look (monster_icons_v3.shoot).

  blender -b --python ui_icon_plot.py   -> art/roblox-import-v1/ui-icons/plot.png (512x512)
"""
import bpy, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build_monsters_v3 as B
import monster_icons_v3 as I

OUT = B.ROOT / 'art' / 'roblox-import-v1' / 'ui-icons'
OUT.mkdir(exist_ok=True)


def plot(m):
    P = m.g('Body')
    soil, furrow, wood, rail = '8A5630', '6B3F20', 'E6B672', 'C08A4A'
    skin, shade = 'A983FF', '8B62EC'
    # the fence behind
    for x in (-1.95, -.65, .65, 1.95):
        P.box((x, 1.3, 1.6), (.56, .3, 2.6), wood, bevel=.1)
        P.box((x, 1.3, 2.95), (.4, .3, .4), wood, rot=(0, 45, 0), bevel=.05)
    for z in (1.2, 2.15):
        P.box((0, 1.46, z), (4.7, .2, .36), rail, bevel=.06)
    # the bed
    P.box((0, 0, .5), (5.0, 2.8, 1.0), soil, bevel=.3, seg=3)
    for x in (-1.75, -.6, .6, 1.75):
        P.box((x, .1, 1.01), (.2, 2.1, .1), furrow, bevel=.04)
    # the monster coming up: its head, two little horns, the hands on the soil
    B.ball(P, (0, -.25, 1.8), (1.16, 1.02, 1.05), skin, 3)
    for side in (-1, 1):
        B.cone(P, (side * .72, -.2, 2.6), (side * 1.18, -.2, 3.3), .27, 'F6ECD4', 6)
        B.ball(P, (side * .44, -1.12, 2.0), (.31, .2, .33), 'FFF6C8', 2)
        B.ball(P, (side * .44, -1.29, 1.98), (.13, .08, .16), '1B1326', 1)
        B.ball(P, (side * 1.72, -1.05, 1.14), (.44, .38, .3), shade, 2)
        for k in (-1, 0, 1):
            B.ball(P, (side * 1.72 + k * .26, -1.4, 1.06), (.14, .2, .15), shade, 1)
    B.ball(P, (0, -1.14, 1.45), (.48, .16, .2), '2A1638', 2)
    for x in (-.2, .2):
        B.tooth(P, (x, -1.27, 1.56), .2, .1, 'FFFFFF')
    # sprouts at the corners
    for x, y in ((-2.05, -.95), (2.05, -.95)):
        P.cyl((x, y, 1.22), .07, .06, .5, '4E9F2A', seg=6)
        for side in (-1, 1):
            B.ball(P, (x + side * .24, y, 1.56), (.3, .14, .17), '6FD23A', 2)


bpy.ops.wm.read_factory_settings(use_empty=True)
B.kit.ASSETS.clear()
m = B.Model('plot')
plot(m)
I.shoot(m, 'plot', 22, 24, OUT)
