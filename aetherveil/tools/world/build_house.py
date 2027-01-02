"""Pinta el cuarto de la cabaña, uno por nivel: pared del fondo, suelo de tablas, ventanas al vacío y la alfombra de la casa.

  python3 tools/world/build_house.py      assets/world/house_{nivel}_{acabado}.png, su máscara para teñir y la alfombra, house_rug_{nivel}.png

Los muebles son WorldProp (parlor.py) y los coloca HomeLayout.FURNITURE; HomeLayout.ROOMS tiene las mismas medidas que SIZES.
El suelo va más oscuro y apagado que los muebles para que se despeguen; cada casa trae su pared (troncos, cal, papel) y HomeStyle vende las demás.
"""
import math
import os
import random

from PIL import Image

from garden import INK, ROOT, hx
from houses import ASHLAR, DARK, GOLD, LIME, TAGS, WOOD as RAW, Build, beam, bloom, box, chip, dim, put
from parlor import LINEN, OAK, WINE, rug
from town import MARBLE, VIOLET
from yard import PLUM, TEAL

W, H = 720, 420
CX, CY = 360, 230                                                    # (0, 0): centro del suelo
SIZES = ((220, 124), (440, 184), (560, 216))                          # ancho y alto del suelo
WALL = 76
WINDOWS = ((-80,), (-192,), (-250, -200))
HOLE = (1, 2, 3)
VOID = hx('#0d0a16 #17101f')
FLOOR = hx('#33222a #4c3336 #60423e #734f47 #875f52 #a07462')
PAPER = hx('#241838 #33224c #412c5e #543a74 #6e4e90')
SKY = hx('#14122e #241f4e #3a3176 #5a48b8 #a48cf0 #e6fff6')
LOG = list(RAW)
STAR = hx('#10163a #18204e #222c66 #324088 #4a5cae')
SPINES = [hx(c) for c in ('#3a1420 #6e2432 #a8404a #d8776a', '#14304a #23587a #3c8aa8 #7cc4cc', '#1c3a2a #32603e #5a9055 #9cc47c', '#2e1c50 #54367e #8460b4 #baa0e0', '#4a3014 #8a5c22 #c8963a #f0cc70')]
FINISHES = ('logs', 'plaster', 'paper', 'stone', 'stars', 'books')
DRAPE = (WINE, TEAL, PLUM)
# Lo que se tiñe por dentro: 1 suelo, 2 paredes, 3 cortinas y felpudo.
TAGS.update({id(r): part for part, ramps in ((1, (FLOOR,)), (2, (LOG, LIME, PAPER, ASHLAR, STAR)), (3, DRAPE)) for r in ramps})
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


def wall(p, kind, x0, x1, top, y0):
    for y in range(top, y0):
        v = y - top
        for x in range(x0, x1):
            u = x - x0
            if kind == 'logs':
                r = v % 13
                put(p, x, y, LOG, 0 if r == 0 else 3 + (r in (2, 3)) - (r > 8) - (r > 10) - (chip(x // 9, v // 13, r // 4) > .84))
            elif kind == 'plaster':
                put(p, x, y, LIME, 2 + (chip(x // 9, y // 5) > .5) - (chip(x // 4, y // 3, 7) > .93) - (v < 9) - (v < 6))
            elif kind == 'paper':                                                        # ramo de oro
                a, b = u % 28 - 14, (v + (14 if (u // 28) % 2 else 0)) % 28 - 14
                d = abs(a) / 9 + abs(b) / 12
                flower = math.hypot(a, b) < 2.4
                vine = .82 < d < 1.0 or abs(a) < 1 and 4 < abs(b) < 10
                leaf = math.hypot(abs(a) - 4, abs(b) - 5) < 2.1
                put(p, x, y, GOLD if flower else PAPER, 1 + (a < 0) if flower else 4 if leaf and a < 0 else 3 if leaf or vine else 1 + (u // 14) % 2 - (v < 9))
            elif kind == 'stone':                                                        # sillares
                row, k = divmod(v, 12)
                i, n = (u + row % 2 * 12) % 24, (u + row % 2 * 12) // 24
                t = 2 + (chip(row, n, 4) > .62) - (chip(row, n, 9) > .78) + (k == 1 or i == 1) - (k > 9)
                put(p, x, y, ASHLAR, 0 if k == 0 or i == 0 else max(1, t - (v < 12)))
            elif kind == 'stars':                                                        # noche estrellada, más clara abajo
                put(p, x, y, STAR, v / 20 + .8 * math.sin(x * .035 + math.sin(y * .06) * 2))
            else:                                                                        # estantería de pared a pared
                shelf = (v - 8) % 17
                if shelf < 3 or u % 56 < 4 or v < 8:
                    put(p, x, y, LOG, 0 if shelf == 2 or u % 56 in (0, 3) else 4 - shelf - (v < 10))
                    continue
                row, n, left = (v - 8) // 17, 0, u % 56 - 4
                while left >= 3 + int(chip(n, row, u // 56) * 4):
                    left -= 3 + int(chip(n, row, u // 56) * 4)
                    n += 1
                wide, tall = 3 + int(chip(n, row, u // 56) * 4), 9 + int(chip(n, row, 7) * 5)
                ramp = SPINES[int(chip(n, row, u // 56, 3) * 5)]
                up = 17 - shelf
                put(p, x, y, DARK, 1) if up > tall else put(p, x, y, GOLD if up in (4, tall - 2) and wide > 4 else ramp, 1 if up in (4, tall - 2) and wide > 4 else 0 if left == wide - 1 else 2 + (left == 0))
    if kind == 'stars':
        rnd = random.Random(x0)
        for cx in range(x0 + 26, x1 - 20, 62):                                           # constelaciones de oro
            pts = [(cx + rnd.randint(-22, 22), top + 16 + rnd.randint(0, 28)) for _ in range(4)]
            for a, b in zip(pts, pts[1:]):
                p.line(a, b, GOLD[0])
            for a, b in pts:
                for i, j, t in ((0, 0, 3), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2)):
                    put(p, a + i, b + j, GOLD, t)
        for _ in range((x1 - x0) // 5):
            put(p, rnd.randrange(x0, x1), rnd.randrange(top + 10, y0 - 28), SKY, rnd.choice((4, 5)))
    if kind == 'plaster':                                                                # entramado que aguanta el techo
        for i in range(7):
            x = x0 + (x1 - x0 - 7) * i // 6
            beam(p, x, top, x + 8, y0, OAK)
        beam(p, x0, top + 22, x1, top + 28, OAK)
    if kind in ('plaster', 'paper', 'stars'):                                            # zócalo de cuarterones
        low = y0 - (22 if kind == 'plaster' else 28)
        for x in range(x0, x1, 22):
            for y in range(low + 5, y0 - 5):
                for i in range(min(22, x1 - x)):
                    e = min(i - 2, 19 - i, y - low - 7, y0 - 8 - y)
                    put(p, x + i, y, OAK, 3 if e < 0 else 1 if e == 0 else 2 + (e == 1 and i < 11))
        beam(p, x0, low, x1, low + 6, OAK, 1)
    beam(p, x0, y0 - 6, x1, y0, OAK, 0)
    rich = kind in ('paper', 'stars', 'books')
    beam(p, x0, top, x1, top + 8, OAK, int(rich))                                        # viga de cabeza
    if rich:
        for x in range(x0 + 4, x1 - 3, 8):
            box(p, x, top + 8, x + 4, top + 11, OAK[3]), p.dot(x + 1, top + 4, GOLD[2])


def window(p, cx, y0, w, h, cloth):
    """Ventana de cuarterones al cielo violeta, con cortinas recogidas y jardinera."""
    x0, x1 = cx - w // 2, cx + w // 2
    beam(p, x0 - 4, y0 - 4, x1 + 4, y0 + h + 4, OAK, 1)
    for y in range(y0, y0 + h):
        for x in range(x0, x1):
            p.dot(x, y, HOLE)                                                            # hueco: el cielo lo pinta HomeSky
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


def house(level, kind):
    w, h = SIZES[level]
    p = Build(W, H, level)
    box(p, 0, 0, W, H, VOID[0])
    x0, x1, y0, y1 = CX - w // 2, CX + w // 2, CY - h // 2, CY + h // 2
    top = y0 - WALL
    floor(p, x0, y0, x1, y1)
    wall(p, kind, x0, x1, top, y0)
    dim(p, x0, y0, x1, y0 + 5, .6), dim(p, x0, y0 + 5, x1, y0 + 9, .8)                   # la pared da sombra al suelo
    for at in WINDOWS[level]:
        window(p, CX + at, top + 15, 32, 26, DRAPE[level])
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
    return p


OUT = os.path.join(ROOT, 'assets', 'world')
for level in range(3):
    for kind in FINISHES:
        p = house(level, kind)
        mask = p.mask(1)
        name = 'house_%d_%s.png' % (level + 1, kind)
        p.a[(p.a[..., :3] == HOLE).all(-1)] = 0
        Image.fromarray(p.a).save(os.path.join(OUT, name), optimize=True)
        mask.save(os.path.join(OUT, 'masks', name), optimize=True)
    ramp, trim, kind, rw, rh = RUGS[level]
    rug(ramp, trim, kind, rw, rh).save(os.path.join(OUT, 'house_rug_%d.png' % (level + 1)), optimize=True)
print('casas', 3 * len(FINISHES))
