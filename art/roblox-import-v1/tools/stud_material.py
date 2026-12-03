"""stud_material.py [out_dir]: draws the maps of the game's stud ("lego") look.

Fourth look, 2026-11-28 (owner, with close pictures of his other game running: "we have lost the lego effect on the
tiles ... look how the mobs and everything round them look. This we have lost, and it is very, very much needed"):
a stud is a rounded square with a DARK outline, flat, on the plate's own colour; the ground and the walls lie in a
checker of two shades, four studs to a square. Everything carries studs - mobs too.

    stud_ref_color.png    2 x 2 studs, grey, no alpha: the colour map of the stud MaterialVariant that stands in for
                          every solid material (the engine multiplies it by the part's colour on every graphics
                          level; a map with alpha turned the world white at level 5 and below)
    stud_ref_overlay.png  8 x 8 studs, black with alpha: the same studs on the checker, laid as a Texture on the
                          ground and the walls (a texture's tile can be cut to fit a stretch of wall, a material's
                          cannot - the round wall is ninety stretches)
    stud_plain.png        white: the colour map of the variant that keeps the stud material off the parts that
                          carry the overlay

Plain Python + numpy (Blender's Python has it): python -I stud_material.py
"""
import os
import struct
import sys
import zlib

import numpy as np

CELL = 128                               # pixels to a stud
HALF, CORNER, WIDTH = 0.30, 0.10, 0.075  # the stud: half its side, its corner's radius, the outline's width (in studs)
LINE = 0.30                              # how dark the outline is
CHECK = 0.10                             # how much darker the checker's dark squares are
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'materials')
os.makedirs(out, exist_ok=True)


def png(path, a):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, c = a.shape
    raw = b''.join(b'\x00' + a[y].tobytes() for y in range(h))

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0)) +
                chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    print(path, os.path.getsize(path))


def outline(cells):
    """1 on a stud's outline, 0 elsewhere."""
    size = cells * CELL
    i = (np.arange(size) + 0.5) / CELL
    u = (i % 1.0) - 0.5
    x, y = np.meshgrid(u, u)
    qx, qy = np.abs(x) - (HALF - CORNER), np.abs(y) - (HALF - CORNER)
    d = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - CORNER
    px = 1.0 / CELL
    return np.clip(0.5 - (np.abs(d + WIDTH / 2) - WIDTH / 2) / px, 0, 1)


ring = outline(2)
grey = 1.0 - ring * LINE
png(os.path.join(out, 'stud_ref_color.png'), np.stack([grey] * 3, -1))

ring8 = outline(8)
n = 8 * CELL
j = (np.arange(n) // (4 * CELL)) % 2
dark = ((j[:, None] + j[None, :]) % 2 == 1).astype(float)
alpha = 1.0 - (1.0 - ring8 * LINE) * (1.0 - dark * CHECK)
zero = np.zeros_like(alpha)
png(os.path.join(out, 'stud_ref_overlay.png'), np.stack([zero, zero, zero, alpha], -1))
png(os.path.join(out, 'stud_plain.png'), np.ones((8, 8, 3)))
