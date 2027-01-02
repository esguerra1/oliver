"""Pinta el cuarto de la cabaña, uno por nivel: pared del fondo, suelo de tablas, ventanas al vacío y la alfombra de la casa.

  python3 tools/world/build_house.py      assets/world/house_{nivel}_{pared}.png, house_floor_{nivel}_{suelo}.png, sus máscaras para teñir y la alfombra

Los muebles son WorldProp (parlor.py) y los coloca HomeLayout.FURNITURE; HomeLayout.ROOMS tiene las mismas medidas que SIZES.
El suelo va más oscuro y apagado que los muebles para que se despeguen; cada casa trae su pared (troncos, cal, papel) y HomeStyle vende las demás.
"""
import math
import os
import random
from multiprocessing import Pool

from PIL import Image

from garden import INK, ROOT, hx
from houses import ASHLAR, DARK, GOLD, LIME, TAGS, WOOD as RAW, Build, beam, bloom, box, chip, dim, put
from parlor import LINEN, OAK, WINE, rug
from town import MARBLE, VIOLET
from worlds import ADOBE, BASALT, CHINA, LACQUER as RED
from yard import FIRE, PLUM, TEAL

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
LOG, LACQUER = list(RAW), list(RED)                                   # copias: aquí se tiñen de otra manera que por fuera
STAR = hx('#10163a #18204e #222c66 #324088 #4a5cae')
SPINES = [hx(c) for c in ('#3a1420 #6e2432 #a8404a #d8776a', '#14304a #23587a #3c8aa8 #7cc4cc', '#1c3a2a #32603e #5a9055 #9cc47c', '#2e1c50 #54367e #8460b4 #baa0e0', '#4a3014 #8a5c22 #c8963a #f0cc70')]
FINISHES = ('logs', 'plaster', 'paper', 'stone', 'stars', 'books', 'adobe', 'basalt', 'waves', 'china', 'forest')
FLOORS = ('planks', 'parquet', 'flags', 'checker', 'mosaic', 'moss', 'carpet', 'lava', 'sky')
SLAB = hx('#35323f #54515e #75727c #93909a #b0adb2 #cbc8c8')
TURF = hx('#1c3a30 #2a5638 #3e7442 #5a9450 #84b866 #b4d88c')
PILE = hx('#3a1a34 #572548 #76345a #93486c #b0637f #cc8698')
TIDE = hx('#123048 #1a4a64 #24687e #3a8c98 #6ab8b4 #b4e4d4')
NIGHTFALL = hx('#0c1030 #141a46 #1e2660 #2c367e #4450a4 #7c8cdc')
CLAY = hx('#3c2a2a #5a3e38 #7c5848 #96705a #ae886c #c4a084')
GROVE = hx('#12282c #1a3c36 #285640 #3c744a #5c965a #94c07a')
DRAPE = (WINE, TEAL, PLUM)
# Lo que se tiñe por dentro: 1 suelo, 2 paredes, 3 cortinas y felpudo.
TAGS.update({id(r): part for part, ramps in ((1, (FLOOR, SLAB, TURF, PILE, NIGHTFALL)), (2, (LOG, LIME, PAPER, ASHLAR, STAR, ADOBE, BASALT, TIDE, CHINA, GROVE)), (3, DRAPE)) for r in ramps})
RUGS = ((WINE, GOLD, 'step', 104, 48), (TEAL, GOLD, 'leaf', 140, 64), (PLUM, GOLD, 'step', 160, 76))


def floor(p, kind, x0, y0, x1, y1):
    if kind == 'planks':
        planks(p, x0, y0, x1, y1)
        return
    wide = x1 - x0
    for y in range(y0, y1):
        for x in range(x0, x1):
            u, v = x - x0, y - y0
            ramp, t = FLOOR, 3
            if kind == 'parquet':                                                        # espiga
                a, b = (u + v) % 24, (u - v) % 24
                col = u // 12
                s = (v + (u % 12 if col % 2 else 11 - u % 12)) % 8
                k = (v + (u % 12 if col % 2 else 11 - u % 12)) // 8
                t = 1 if s == 0 or u % 12 == 0 else 3 + (chip(col, k) > .6) - (chip(col, k, 5) > .7) + (s == 1)
            elif kind == 'flags':                                                        # losas desiguales
                ramp = SLAB
                row, k = divmod(v, 20)
                i = u + row * 17
                n, j = divmod(i, 34)
                cut = 12 + int(chip(n, row) * 12)
                j, n = (j, n * 2) if j < cut else (j - cut, n * 2 + 1)
                t = 0 if k == 0 or j == 0 else 3 + (chip(n, row, 3) > .65) - (chip(n, row, 8) > .7) + (k == 1 or j == 1) - (k > 17) - (chip(x // 3, y // 2, 6) > .93)
            elif kind == 'checker':                                                      # damero de mármol
                i, j = (u - wide // 2 + 480) // 20, v // 16
                a, b = (u - wide // 2 + 480) % 20, v % 16
                dark = (i + j) % 2
                vein = math.sin(u * .21 + v * .33 + chip(i, j) * 9) > .95
                t = (1 if dark else 4) + (a == 1 or b == 1) - (a == 19 or b == 15) + (vein if dark else -vein) + ((a + b) in (9, 10)) * .6
                ramp = SLAB
            elif kind == 'mosaic':                                                       # estrellas de azulejo
                a, b = abs((u - wide // 2 + 480) % 32 - 16), abs(v % 24 - 12) * 1.33
                star = min(max(a, b), (a + b) * .72)
                if star < 4:
                    ramp, t = GOLD, int(star < 2.4)
                elif star < 9.4:
                    ramp, t = TIDE, 1 if star > 8.4 or 4 <= star < 5 else 2 + (v % 24 < 12)
                else:
                    ramp, t = CLAY, 1 if star < 10.4 else 2 if min(abs(a - 16), abs(b - 16)) < 1 else 3 + (chip(x // 5, y // 4) > .6)
            elif kind == 'moss':                                                         # musgo vivo
                ramp = TURF
                t = 2.3 + .5 * math.sin(u * .09 + v * .05) * math.sin(v * .13 - u * .03) + .4 * math.sin(u * .21 - v * .17) + .8 * (chip(x // 3, y // 2) > .6) - .8 * (chip(x // 2, y // 3, 5) > .74) + (chip(x, y, 2) > .95)
                if chip(x // 2, y // 2, 11) > .975:
                    ramp, t = LINEN if chip(x // 2, y // 2, 4) > .5 else GOLD, 3
            elif kind == 'carpet':                                                       # moqueta con cenefa
                ramp = PILE
                e = min(u, wide - 1 - u, v, y1 - 1 - y)
                a, b = u % 24 - 12, (v + (u // 24) % 2 * 9) % 18 - 9
                lozenge = abs(a) / 12 + abs(b) / 9
                t = 3 + ((x + y) % 2) * .5 - (abs(lozenge - .8) < .08) * 1.6 + (lozenge < .22) * 1.5
                if e in (6, 7, 12):
                    ramp, t = GOLD, 1 + (e == 7)
                elif e < 12:
                    t = 1 + (e > 7) * ((u + v) % 6 < 3)
            elif kind == 'lava':                                                         # basalto con rescoldo entre juntas
                ramp = BASALT
                row, k = divmod(v, 22)
                n, j = divmod(u + row % 2 * 16, 32)
                crack = min(k, 22 - k, j, 32 - j) - .9 * math.sin(u * .6 + row) - .8 * math.sin(v * .7 + n)
                hot = .5 + .5 * math.sin(u * .045 + 1) * math.sin(v * .06 + 2)
                if crack < 1.1:
                    ramp, t = (FIRE, .4 + 2.2 * hot) if hot > .62 else (BASALT, 0)
                else:
                    t = 2 + (crack < 3) + (chip(n, row) > .6) - (chip(x // 4, y // 3, 2) > .85)
            else:                                                                        # un cielo bajo el cristal
                ramp = NIGHTFALL
                t = 1.4 + 1.1 * math.sin(u * .03 + math.sin(v * .04) * 2) + .6 * math.sin(v * .05 + u * .015)
                i, j = u % 40, v % 30
                if i == 0 or j == 0:
                    ramp, t = GOLD, 0 + (i == 0 and j == 0) * 2
                elif i == 1 or j == 1:
                    t += 1.2
                elif (i - j) % 40 in (8, 9, 12):
                    t += .7
                elif chip(x, y, 9) > .985:
                    ramp, t = LINEN, 3 + (chip(x, y, 3) > .5)
            near = min(u, x1 - 1 - x, v * .7)
            put(p, x, y, ramp, max(0, t - (near < 3) - (near < 9 and (x + y) % 2 == 0)))


def planks(p, x0, y0, x1, y1):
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
            elif kind == 'adobe':                                                        # barro con zócalo de azulejo
                if v > y0 - top - 30:
                    a, b = abs(u % 16 - 8), abs((v - (y0 - top - 30)) % 12 - 6) * 1.33
                    d = a + b
                    edge = v < y0 - top - 27
                    put(p, x, y, GOLD if edge or d < 2.5 else TIDE, 2 if edge or d < 2.5 else 1 if abs(d - 8) < 1 else 3 if d < 8 else 4)
                else:
                    put(p, x, y, ADOBE, 3 + (chip(x // 10, y // 6) > .6) - (chip(x // 6, y // 4, 7) > .86) - (v < 13) - (v < 10))
            elif kind == 'basalt':                                                       # bloques con rescoldo
                row, k = divmod(v, 13)
                i, n = (u + row % 2 * 14) % 28, (u + row % 2 * 14) // 28
                hot = k == 0 or i == 0
                glow = math.sin(u * .05 + row * 1.7) * math.sin(u * .013 + 2) > .25
                put(p, x, y, FIRE if hot and glow else BASALT, (1 + (v > 38)) if hot and glow else 0 if hot else 2 + (chip(row, n) > .6) + (k == 1 or i == 1) - (k > 10) - (v < 12))
            elif kind == 'waves':                                                        # mural de olas
                row = v // 11
                c = math.hypot((u + row % 2 * 13) % 26 - 13, (v % 11 - 11) * 1.25)
                ring = int(c / 3.2)
                put(p, x, y, TIDE, (4 if ring == 3 else 2 if ring % 2 else 1) + (row < 2) * -1 + (c < 2) * 2 + (ring == 3 and v > 40))
            elif kind == 'china':                                                        # porcelana con biombos
                put(p, x, y, CHINA, 3 - (v < 12) + .6 * math.sin(u * .1 + v * .05))
            elif kind == 'forest':                                                       # bosque pintado, tres planos
                t = .6 + v / 40
                for plane, (step, wide, tone) in enumerate(((17, 2, 1.8), (29, 4, 1.), (47, 7, 0))):
                    a = (u + plane * 11 + int(chip(u // step, plane) * 6)) % step
                    if a < wide:
                        t = tone + (a == 0) * .9
                    crown = 16 + plane * 5 + 6 * math.sin(u * (.16 - plane * .03) + plane * 2) + 3 * math.sin(u * .37 + plane)
                    if v < crown and plane != 1:
                        t = min(t, 2.6 - plane) + (chip(x // 3, y // 2, plane) > .7)
                put(p, x, y, GROVE, t + 1.5 * (v > y0 - top - 34) * (chip(x // 2, 5) * 12 > y0 - top - 24 - v))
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
    if kind == 'china':                                                                  # oro en las grietas, pies lacados y bambú pintado
        for k in range((x1 - x0) // 46):
            x, y = x0 + 20 + k * 46 + chip(k) * 14, top + 10.
            while y < y0 - 8:
                p.dot(x, y, GOLD[2]), p.dot(x + 1, y, GOLD[1])
                x, y = x + chip(int(y), k) * 2.6 - 1.3, y + 1
        for x in range(x0, x1, 46):
            beam(p, x, top, x + 7, y0, LACQUER, 0)
        beam(p, x0, top + 20, x1, top + 26, LACQUER, 0)
    if kind == 'forest':                                                                 # luciérnagas
        rnd = random.Random(7)
        for _ in range((x1 - x0) // 9):
            x, y = rnd.randrange(x0 + 4, x1 - 4), rnd.randrange(top + 22, y0 - 14)
            put(p, x, y, GOLD, 3), put(p, x + 1, y, GOLD, 1), put(p, x, y + 1, GOLD, 1)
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


def sides(level):
    w, h = SIZES[level]
    return CX - w // 2, CX + w // 2, CY - h // 2, CY + h // 2


def ground(level, kind):
    """El suelo va en su propio dibujo: se elige aparte de las paredes."""
    p = Build(W, H, level)
    x0, x1, y0, y1 = sides(level)
    floor(p, kind, x0, y0, x1, y1)
    p.tag[p.tag > 0] = 1
    dim(p, x0, y0, x1, y0 + 5, .6), dim(p, x0, y0 + 5, x1, y0 + 9, .8)                   # la pared le da sombra
    return p


def house(level, kind):
    p = Build(W, H, level)
    box(p, 0, 0, W, H, VOID[0])
    x0, x1, y0, y1 = sides(level)
    top = y0 - WALL
    box(p, x0, y0, x1, y1, HOLE)
    wall(p, kind, x0, x1, top, y0)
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
def keep(p, name):
    mask = p.mask(1)
    p.a[(p.a[..., :3] == HOLE).all(-1)] = 0
    Image.fromarray(p.a).save(os.path.join(OUT, name), optimize=True)
    mask.save(os.path.join(OUT, 'masks', name), optimize=True)


def room(level):
    for kind in FINISHES:
        keep(house(level, kind), 'house_%d_%s.png' % (level + 1, kind))
    for kind in FLOORS:
        keep(ground(level, kind), 'house_floor_%d_%s.png' % (level + 1, kind))
    ramp, trim, kind, rw, rh = RUGS[level]
    rug(ramp, trim, kind, rw, rh).save(os.path.join(OUT, 'house_rug_%d.png' % (level + 1)), optimize=True)
if __name__ == '__main__':
    with Pool(3) as pool:
        pool.map(room, range(3))
    print('casas', 3 * len(FINISHES), 'suelos', 3 * len(FLOORS))
