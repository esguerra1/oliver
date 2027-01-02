"""Pinta el cuarto de la cabaña, uno por nivel: pared del fondo, suelo de tablas, ventanas al vacío y la alfombra de la casa.

  python3 tools/world/build_house.py      assets/world/house_{1,2,3}.png y su alfombra, house_rug_{1,2,3}.png

Los muebles son WorldProp (parlor.py) y los coloca HomeGround.FURNITURE; HomeGround.ROOMS tiene las mismas medidas que SIZES.
El suelo va más oscuro y apagado que los muebles para que se despeguen; cada casa cambia de pared: troncos, cal con entramado, papel pintado.
"""
import math
import os
import random

from garden import INK, LEAF, ROOT, WOOD, Pix, hx
from houses import DARK, GLASS, GOLD, LIME, beam, bloom, box, chip, dim, put, slant
from parlor import LINEN, OAK, WINE, rug
from town import MARBLE, VIOLET
from yard import PLUM, TEAL

W, H = 720, 420
CX, CY = 360, 230                                                    # (0, 0): centro del suelo
SIZES = ((220, 124), (440, 184), (560, 216))                          # ancho y alto del suelo
WALL = 76
WINDOWS = ((-80,), (-192,), (-250, -200))
VOID = hx('#0d0a16 #17101f')
FLOOR = hx('#33222a #4c3336 #60423e #734f47 #875f52 #a07462')
PAPER = hx('#241838 #33224c #412c5e #543a74 #6e4e90')
SKY = hx('#14122e #241f4e #3a3176 #5a48b8 #a48cf0 #e6fff6')
DRAPE = (WINE, TEAL, PLUM)
RUGS = ((WINE, GOLD, 'step', 104, 48), (TEAL, GOLD, 'leaf', 140, 64), (PLUM, GOLD, 'step', 160, 76))


def floor(p, x0, y0, x1, y1):
    """Tablas a lo largo: cada una con su tono, veta, testa y clavos; oscurece contra las paredes."""
    for y in range(y0, y1):
        row, v = divmod(y - y0, 11)
        x, k = x0 - int(chip(row, 3) * 50), 0
        while x < x1:
            long = 46 + int(chip(row, k, 5) * 40)
            tone = 3 + (chip(row, k, 9) > .7) - (chip(row, k, 11) > .72)
            for i in range(max(0, x0 - x), min(long, x1 - x)):
                a = x + i
                grain = math.sin(i * .12 + row * 2 + math.sin(v * .9 + k) * 1.3) > .93 or chip(a // 5, y, 4) > .95
                t = 0 if v == 0 or i == 0 else tone + (v == 1) - (v == 10) - grain
                if i in (3, long - 3) and v in (3, 8):
                    t = 1
                near = min(a - x0, x1 - 1 - a, (y - y0) * .7)
                put(p, a, y, FLOOR, max(0, t - (near < 3) - (near < 9 and (a + y) % 2 == 0)))
            x, k = x + long, k + 1


def wall(p, level, x0, x1, top, y0):
    for y in range(top, y0):
        v = y - top
        for x in range(x0, x1):
            u = x - x0
            if level == 0:                                                               # troncos
                r = v % 13
                put(p, x, y, WOOD, 0 if r == 0 else 3 + (r in (2, 3)) - (r > 8) - (r > 10) - (chip(x // 9, v // 13, r // 4) > .84))
            elif level == 1:                                                             # cal
                put(p, x, y, LIME, 2 + (chip(x // 9, y // 5) > .5) - (chip(x // 4, y // 3, 7) > .93) - (v < 9) - (v < 6))
            else:                                                                        # papel con ramo de oro
                a, b = u % 28 - 14, (v + (14 if (u // 28) % 2 else 0)) % 28 - 14
                d = abs(a) / 9 + abs(b) / 12
                flower = math.hypot(a, b) < 2.4
                vine = .82 < d < 1.0 or abs(a) < 1 and 4 < abs(b) < 10
                leaf = math.hypot(abs(a) - 4, abs(b) - 5) < 2.1
                put(p, x, y, GOLD if flower else PAPER, 1 + (a < 0) if flower else 4 if leaf and a < 0 else 3 if leaf or vine else 1 + (u // 14) % 2 - (v < 9))
    if level == 1:                                                                       # entramado que aguanta el techo
        n = 6
        for i in range(n + 1):
            x = x0 + (x1 - x0 - 7) * i // n
            beam(p, x, top, x + 8, y0, OAK)
        beam(p, x0, top + 22, x1, top + 28, OAK)
    if level:                                                                            # zócalo de cuarterones
        low = y0 - (22 if level == 1 else 28)
        for x in range(x0, x1, 22):
            for y in range(low + 5, y0 - 5):
                for i in range(min(22, x1 - x)):
                    e = min(i - 2, 19 - i, y - low - 7, y0 - 8 - y)
                    put(p, x + i, y, OAK, 3 if e < 0 else 1 if e == 0 else 2 + (e == 1 and i < 11))
        beam(p, x0, low, x1, low + 6, OAK, 1), beam(p, x0, y0 - 6, x1, y0, OAK, 0)
    else:
        beam(p, x0, y0 - 6, x1, y0, OAK, 0)
    beam(p, x0, top, x1, top + 8, OAK, 0 if level < 2 else 1)                            # viga de cabeza
    if level == 2:
        for x in range(x0 + 4, x1 - 3, 8):
            box(p, x, top + 8, x + 4, top + 11, OAK[3]), p.dot(x + 1, top + 4, GOLD[2])


def window(p, cx, y0, w, h, cloth, seed):
    """Ventana de cuarterones al cielo violeta, con cortinas recogidas y jardinera."""
    rnd = random.Random(seed)
    x0, x1 = cx - w // 2, cx + w // 2
    beam(p, x0 - 4, y0 - 4, x1 + 4, y0 + h + 4, OAK, 1)
    for y in range(y0, y0 + h):
        for x in range(x0, x1):
            cloud = math.sin(x * .2 + seed) + math.cos(y * .33 + x * .11)
            put(p, x, y, SKY, 1 + (cloud > .4) + (cloud > 1.2) + (y > y0 + h * .7))
    for _ in range(12):
        p.dot(x0 + rnd.randrange(w), y0 + rnd.randrange(h), SKY[rnd.choice((4, 5))])
    p.ball(x0 + w * .68, y0 + 8, 4, 4, hx('#a48cf0 #d8c8ff #f6f0ff'))
    box(p, cx - 1, y0, cx + 1, y0 + h, OAK[4]), box(p, x0, y0 + h // 2 - 1, x1, y0 + h // 2 + 1, OAK[4])
    box(p, cx, y0, cx + 1, y0 + h, OAK[2])
    for s in (-1, 1):
        for y in range(y0 - 3, y0 + h + 7):
            v = (y - y0 + 3) / (h + 10)
            wide = 10 - 6 * math.sin(min(1, v / .66) * math.pi / 2) + (max(0, v - .66) * 13)
            for i in range(int(wide) + 1):
                x = x0 - 4 + i if s < 0 else x1 + 3 - i
                put(p, x, y, GOLD if .62 < v < .68 else cloth, 3 + (i % 4 == 1) - (i % 4 == 3) - (s > 0) * .6 - (v < .08))
    beam(p, x0 - 8, y0 - 7, x1 + 8, y0 - 3, GOLD, -1)
    beam(p, x0 - 5, y0 + h + 3, x1 + 5, y0 + h + 8, OAK, 1)
    bloom(p, x0 + 7, y0 + h + 2, w - 14, .6)


for level, (w, h) in enumerate(SIZES):
    p = Pix(W, H, level)
    box(p, 0, 0, W, H, VOID[0])
    x0, x1, y0, y1 = CX - w // 2, CX + w // 2, CY - h // 2, CY + h // 2
    top = y0 - WALL
    floor(p, x0, y0, x1, y1)
    wall(p, level, x0, x1, top, y0)
    dim(p, x0, y0, x1, y0 + 5, .6), dim(p, x0, y0 + 5, x1, y0 + 9, .8)                   # la pared da sombra al suelo
    for at in WINDOWS[level]:
        cx = CX + at
        window(p, cx, top + 15, 32, 26, DRAPE[level], level * 9 + at)
        for y in range(y0 + 9, min(y1, y0 + 52)):                                        # luna en el suelo, cortada por los cuarterones
            for x in range(x0, x1):
                u, v = x - cx - (y - y0) * .35, y - y0 - 9
                if abs(u) < 17 and abs(u) > 1 and v % 22 > 1:
                    r, g, b = (int(c) for c in p.a[y, x, :3])
                    p.a[y, x, :3] = (min(255, r * 1.06 + 6), min(255, g * 1.06 + 8), min(255, b * 1.14 + 26))
    for s in (x0 - 10, x1):                                                              # muros laterales y frontal, vistos por arriba
        beam(p, s, top - 6, s + 10, y1 + 12, OAK, -1)
    beam(p, x0 - 10, top - 8, x1 + 10, top + 1, OAK, 0)
    beam(p, x0 - 10, y1, x1 + 10, y1 + 12, OAK, -1)
    for s in (CX - 24, CX + 16):                                                         # jambas de la puerta
        beam(p, s, y1 - 4, s + 8, y1 + 13, OAK, 1)
    box(p, CX - 16, y1, CX + 16, y1 + 12, SKY[2]), box(p, CX - 14, y1 + 5, CX + 14, y1 + 12, SKY[3]), box(p, CX - 10, y1 + 9, CX + 10, y1 + 12, SKY[4])
    for y in range(y1 - 15, y1 - 3):                                                     # felpudo
        for x in range(CX - 18, CX + 18):
            e = min(x - CX + 18, CX + 17 - x, y - y1 + 15, y1 - 4 - y)
            put(p, x, y, GOLD if e == 1 else DRAPE[level], 1 if e == 1 else 1 + (e > 1) + ((x + y) % 4 == 0 and e > 1))
    img = p.image(below=1)
    img.convert('RGB').save(os.path.join(ROOT, 'assets', 'world', 'house_%d.png' % (level + 1)), optimize=True)
    ramp, trim, kind, rw, rh = RUGS[level]
    rug(ramp, trim, kind, rw, rh).save(os.path.join(ROOT, 'assets', 'world', 'house_rug_%d.png' % (level + 1)), optimize=True)
print('casas', len(SIZES))
