"""Genera los objetos del escenario (árboles, rocas, ruinas, luces) con el mismo sombreado que los personajes.

  python3 tools/world/build_props.py

Escribe assets/world/props/<nombre>.png. La base del objeto queda centrada, BELOW px por encima del borde inferior: el nodo
WorldProp la coloca en su origen, así el orden por Y y las colisiones salen solos.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'characters'))
import figure as F  # noqa: E402

BELOW, PAD = 26, 4                 # píxeles vacíos bajo la base y a los lados (margen para el viento)
OUT = os.path.join(HERE, '..', '..', 'assets', 'world', 'props')
F.INK = (22, 22, 40)
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    leaf='#17414a #20615c #2f8270 #62b089 #12303c', leaf2='#1a3a55 #235a72 #33808d #6cb9ae #142b43',
    coral='#6b2c52 #a34563 #d2696f #f5a487 #4a2043', violetleaf='#3a2b66 #57409a #7f62c4 #b79ae8 #281f4b',
    frostleaf='#3d6c93 #5e9dbd #93cfdc #dff7f7 #2c4e74', trunk='#2f2433 #4a3540 #6b4d4c #94705f #211a2a',
    stone='#39405a #535d78 #7a859b #a9b4bf #272b42', darkstone='#2b2f49 #3d4460 #575f7c #7f8aa0 #1f2138',
    mossy='#1f4a44 #2f6d56 #4d9468 #86bd7b #173640', cap='#5a2461 #8c3a86 #c25fa8 #f29bc8 #3c1a47',
    stem='#6f6486 #998eae #c9bfd2 #f1eaf0 #4c4463', glow='#1f97a3 #3fd0c9 #8ff5e4 #eafff7 #17687c',
    warm='#c4602c #f0953e #ffc863 #fff3b8 #7f3a2a', aether='#5a3bb5 #8d63e8 #c29cff #f3e6ff #3b2780',
    cloth='#5a2c3f #8d4250 #bd6a63 #e4a183 #3e2033', basalt='#2a2130 #3e303d #584550 #83686a #191320', darkbasalt='#1f1826 #2f2430 #433540 #655058 #130e1a', ash='#4a3f4a #6a5c63 #8f7f80 #b9a9a2 #322a36',
    lava='#c22a18 #f25a1e #ffa536 #ffeb94 #74161a', charred='#1d1620 #30242b #4a3636 #70524a #120d16', obsid='#2a1b4a #45307a #7a5cc0 #d6c2ff #180f30', brass='#6a3b22 #a4642d #d99a45 #ffdf8c #42231c',
    sandst='#8f5f3a #bb8a50 #dfb673 #f7dfa4 #5f3d2a', darksand='#6d4430 #935f3c #bb8550 #dcae72 #472c24', dune='#a8743f #cf9d57 #ecc57e #fbe6b0 #7d5133', cactus='#2a5a3e #3f8050 #62a860 #a5d57c #1b3d34',
    palm='#2f6a3a #4c9444 #7fc058 #c3e682 #1f4632', bone='#a08a72 #cbb798 #ebdcc0 #fffaec #6f5c50', gold='#8a5a1c #c98f2c #f3c64e #fff1a8 #573716', rug='#7a2440 #b23a50 #e0685c #f7ab84 #4c1833',
    plank='#5a3a34 #82584a #a87a5a #d0a578 #3e2830', tile='#5a2a52 #8a4468 #b8667a #e39a94 #3c1c40', soil='#3a2630 #55383a #74504a #967060 #281a26',
    sea='#1d5a68 #2f8088 #57aca4 #a2dccb #123e50', darksea='#163c50 #225a68 #3a7f86 #6fb0a8 #0f2a3c', kelp='#2a6a3c #4f9a48 #8cc65c #d0ea90 #1b4a34', shell='#b06a86 #dc98a6 #f6c8c4 #fff0e6 #7c4668', pearl='#7fb4d6 #bfe2f2 #f2fcff #ffffff #5a86b4',
    grass='#1d5150 #2b6f62 #429078 #7fc096 #173e44').items()})


def duller(name, sat=.76, light=.77):
    """El mismo material, menos vivo y más hondo: para lo que hace de fondo y no debe competir con quien pelea."""
    out = []
    for c in F.MAT[name]:
        grey = sum(c) / 3
        out.append(tuple(int((grey + (q - grey) * sat) * light) for q in c))
    return out


F.MAT.update(amethyst=duller('aether'), turquoise=duller('glow'))
F.NAMES[:] = list(F.MAT)
Y0 = math.radians(0)


SWAP = {}                          # cambia materiales: el mismo objeto con la paleta de otro lugar


class Scene:
    """Un lienzo con ejes en píxeles: x derecha, y arriba, z hacia la cámara."""

    def __init__(self, size, foot=None, seed=1):
        F.FOOT = foot if foot is not None else size - 14
        self.foot, self.R, self.rng = F.FOOT, F.Raster(size), random.Random(seed)
        self.lift = 0                                                         # sube lo que va delante de un sillar (z alta) hasta su sitio

    def ball(self, x, y, z, r, mat, part=1, bias=0., dark=0., keep=None):
        r = r if isinstance(r, (tuple, list)) else (r, r, r)
        mat = SWAP.get(mat, mat) if isinstance(mat, str) else tuple(SWAP.get(m, m) if isinstance(m, str) else m for m in mat)
        self.R.ell((x, (y + self.lift) / F.COS, z), r, Y0, part, mat, bias, keep=keep, dark=dark)

    def rod(self, a, b, ra, rb, mat, part=1, bias=0., n=16, dark=0.):
        for i in range(n + 1):
            u = i / n
            self.ball(*[a[j] + (b[j] - a[j]) * u for j in range(3)], ra + (rb - ra) * u, mat, part, bias, dark)

    def crown(self, c, r, mat, puff=6., count=110, part=1, bright=0., flat=1.):
        """Copa de matas de hojas del mismo tamaño y bien repartidas (espiral de Fibonacci), más oscuras abajo."""
        self.ball(*c, [q * .9 for q in r], mat, part, -3, .45)
        for i in range(count):
            v = 1 - 2 * (i + .5) / count
            a = i * 2.399963 + self.rng.uniform(-.25, .25)
            h = math.sqrt(1 - v * v)
            d = (h * math.cos(a), v, h * math.sin(a))
            if d[2] * .894 + d[1] * .447 < -.25:
                continue
            light = -.52 * d[0] + .70 * d[1] + .25 * d[2]
            size = puff * self.rng.uniform(.82, 1.15)
            self.ball(c[0] + d[0] * r[0], c[1] + d[1] * r[1] * flat, c[2] + d[2] * r[2], (size, size * .8, size), mat, part, 0, .42 - .62 * light - bright)

    def image(self):
        return self.R.draw()[0]


def block(s, x0, x1, y0, y1, depth, mat, part, seed=0):
    """Sillar: no es un elipsoide, se pinta directamente. Cara frontal, tapa clara y juntas."""
    R, rng = s.R, random.Random(seed)
    n = R.n
    cx = n // 2
    top, bottom = int(s.foot - y1), int(s.foot - y0)
    lid = max(2, int(depth * .45))
    m = F.NAMES.index(SWAP.get(mat, mat))
    for Y in range(top - lid, bottom):
        for X in range(cx + x0, cx + x1):
            on_lid = Y < top
            z = 50 + (0 if not on_lid else -(top - Y)) + part * .01
            if z > R.z[Y, X]:
                tone = .95 if on_lid else (.5 if X < cx + x0 + (x1 - x0) * .55 else .1)
                if not on_lid and Y == top:
                    tone = .95
                R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = z, part, m, tone
    for _ in range((x1 - x0) * (y1 - y0) // 90):                               # desconchones
        X, Y = cx + rng.randrange(x0 + 1, max(x0 + 2, x1 - 3)), rng.randrange(top + 2, max(top + 3, bottom - 2))
        R.tone[Y:Y + 2, X:X + 3] = -.3


# ---------------------------------------------------------------- vegetación
def tree(mat, seed, height=74, spread=30):
    def f():
        s = Scene(150, seed=seed)
        r = s.rng
        lean = r.uniform(-4, 4)
        s.rod((0, 1, 0), (lean, height * .55, 0), 6.0, 4.2, 'trunk', 1)
        for a in range(5):                                                      # raíces
            t = a / 5 * 6.28 + .4
            s.rod((0, 4, 0), (math.cos(t) * 11, .5, math.sin(t) * 9), 3.4, 1.2, 'trunk', 1, n=8)
        for dx, dy, k in ((-spread * .52, -10, .62), (spread * .55, -7, .60), (0, 0, .86), (-spread * .12, 17, .6)):
            q = spread * k
            s.crown((lean + dx, height * .78 + dy, 2 if k < .8 else 0), (q, q * .78, q * .8), mat, 5.6, int(q * q * .16) + 18, part=2 + int(k * 100))
        return s.image()
    return f


def pine(mat, seed):
    def f():
        s = Scene(150, seed=seed)
        s.rod((0, 1, 0), (0, 24, 0), 4.6, 4.0, 'trunk', 1)
        for i, (y, r) in enumerate(((22, 25), (38, 21), (54, 16), (69, 11), (82, 6))):
            for k in range(int(r * 1.7)):
                a = k * 2.399963
                d = math.sqrt((k + .5) / (r * 1.7))
                s.ball(math.cos(a) * r * d, y + (1 - d) * 11 - 3, math.sin(a) * r * d * .8, (4.6, 3.6, 4.6), mat, 10 + i, 0, .30 + .40 * math.cos(a) * d + d * .15 - i * .05)
        s.ball(0, 92, 0, (2.4, 5, 2.4), mat, 15)
        return s.image()
    return f


def great_tree():
    s = Scene(360, foot=310, seed=8)
    r = s.rng
    s.rod((0, 34, 0), (0, 130, -4), 33, 22, 'trunk', 1, n=50)
    for i in range(11):
        a = i / 11 * 6.28
        x, z = math.cos(a), math.sin(a)
        s.rod((x * 16, 34, z * 14), (x * 40, 10, z * 26), 13, 9, 'trunk', 2 + i % 3, n=24)
        s.rod((x * 40, 10, z * 26), (x * 84, 1, z * 44), 9, 2.5, 'trunk', 2 + i % 3, n=30)
        s.rod((x * 24, 6, z * 18), (x * 20, 118, z * 12), 5, 4, 'trunk', 2 + i % 3, 1, n=60)
    s.ball(0, 52, 26, (11, 18, 8), 'ink', 8, 6)                                  # hueco con el corazón de éter
    s.ball(0, 50, 34, (6, 10, 4), 'glow', 9, 10)
    for x, y, k in ((-78, 128, 52), (78, 132, 54), (-40, 172, 56), (42, 176, 56), (0, 142, 66), (0, 206, 50)):
        s.crown((x, y, 6 if k > 60 else 0), (k, k * .66, k * .7), 'leaf' if x else 'leaf2', 8.2, int(k * 3.4), part=20 + int(abs(x) + y))
    for _ in range(16):                                                         # lianas
        x, y = r.uniform(-105, 105), r.uniform(92, 112)
        for j in range(r.randrange(5, 13)):
            s.ball(x + math.sin(j * .7) * 1.5, y - j * 3.4, 0, (1.6, 2.0, 1.6), 'mossy' if j % 4 else 'glow', 60, 160)
    return s.image()


def bush(mat, seed, flower=None):
    def f():
        s = Scene(56, seed=seed)
        s.crown((0, 9, 0), (14, 9.5, 11), mat, 4.6, 54, part=1, bright=.05)
        if flower:
            for i in range(9):
                a = i * 2.4
                s.ball(math.cos(a) * 10, 10 + math.sin(a * 1.7) * 6, 11, 1.7, flower, 2, 6)
        return s.image()
    return f


def fern():
    s = Scene(48, seed=3)
    for i in range(11):
        a = i / 11 * 6.28 + .2
        for j in range(14):
            u = j / 13
            s.ball(math.cos(a) * 17 * u, 3 + 12 * math.sin(u * 2.5), math.sin(a) * 15 * u, 2.6 - u * 1.3, 'grass', 1 + i % 3, 0, .1 - u * .4)
    return s.image()


def reeds():
    s = Scene(56, seed=5)
    for i in range(13):
        x, z, h = s.rng.uniform(-10, 10), s.rng.uniform(-5, 5), s.rng.uniform(15, 30)
        s.rod((x, 0, z), (x * 1.35, h, z), 1.2, .8, 'grass', 1 + i % 3, n=22)
        if i % 3 == 0:
            s.rod((x * 1.35, h, z), (x * 1.4, h + 6, z), 1.8, 1.6, 'trunk', 5, 1, n=6)
    return s.image()


# ---------------------------------------------------------------- hongos, rocas y cristales
def mushrooms(items, n, cap='cap'):
    def f():
        s = Scene(n, seed=2)
        for i, (x, z, h, r) in enumerate(items):
            s.rod((x, 0, z), (x + h * .06, h, z), max(1.6, r * .34), max(1.3, r * .24), 'stem', 1 + i * 3, n=int(h) + 4)
            s.ball(x + h * .06, h - r * .10, z, (r * .86, r * .22, r * .86), 'glow', 2 + i * 3, .3)
            dots = lambda a, b, c: (np.sin(a * 5 + 1) * np.sin(c * 5 + .5) > .5)
            s.ball(x + h * .06, h, z, (r, r * .66, r), (cap, dots, 'glow'), 3 + i * 3, .6, 0, lambda a, b, c: b > -.05)
        return s.image()
    return f


def rock(items, n, seed, moss=True):
    def f():
        s = Scene(n, seed=seed)
        for i, (x, z, w, h) in enumerate(items):
            for k in range(7):
                s.ball(x + s.rng.uniform(-.4, .4) * w, h * s.rng.uniform(.2, .55), z + s.rng.uniform(-.3, .3) * w,
                       (w * s.rng.uniform(.5, .75), h * s.rng.uniform(.4, .6), w * .5), 'stone', 1 + i)
            if moss:
                s.ball(x - w * .15, h * .82, z, (w * .6, h * .22, w * .4), 'mossy', 1 + i, 2.5)
        return s.image()
    return f


def crystal(mat, n, items):
    """Prismas inclinados, cada uno con una cara clara y otra oscura."""
    def f():
        s = Scene(n, seed=4)
        for i, (x, z, dx, h, w) in enumerate(items):
            for j in range(int(h * 1.6)):
                u = j / (h * 1.6)
                q = w * (1 if u < .7 else (1 - u) / .3)
                s.ball(x + dx * u - q * .35, h * u, z, (max(.7, q * .65), 1.6, 2), mat, 1 + i, z * .1, -.55)
                s.ball(x + dx * u + q * .45, h * u, z, (max(.6, q * .55), 1.6, 1.6), mat, 1 + i, z * .1, .55)
        return s.image()
    return f


# ---------------------------------------------------------------- ruinas y campamento
def moss_on(s, spots):
    for x, y, r in spots:
        s.ball(x, y, 0, (r, r * .55, 3), 'mossy', 90, 160)
        for k in range(3):
            s.rod((x - r * .5 + k * r * .5, y, 0), (x - r * .5 + k * r * .5, max(1.5, y - r * (.7 + .5 * (k % 2))), 0), 1.4, .9, 'mossy', 90, 160, n=8)


def pillar(height, broken):
    def f():
        s = Scene(120, seed=height)
        block(s, -13, 13, 0, 9, 12, 'stone', 1, 1)
        y = 9
        i = 0
        while y < height:
            h = min(14, height - y)
            block(s, -9 + (i % 2), 9 + (i % 2) - 1, y, y + h, 9, 'stone', 2 + i, height + i)
            y, i = y + h, i + 1
        if broken:
            block(s, -9, -1, height, height + 7, 7, 'stone', 20, 5)
        else:
            block(s, -13, 13, height, height + 8, 11, 'stone', 21, 6)
        moss_on(s, ((-6, height + (6 if not broken else 0), 6), (8, 11, 5)))
        return s.image()
    return f


def wall_piece():
    s = Scene(120, seed=6)
    for row, (a, b) in enumerate(((-34, 34), (-34, 30), (-34, 8), (-30, -10))):
        x = a - (row % 2) * 6
        k = 0
        while x < b:
            w = 17 if (k + row) % 3 else 12
            block(s, max(a, x), min(b, x + w), row * 11, row * 11 + 11, 10, 'stone' if (k + row) % 4 else 'darkstone', 2 + row * 8 + k, row * 9 + k)
            x, k = x + w, k + 1
    moss_on(s, ((-20, 44, 7), (18, 24, 6), (28, 22, 5)))
    return s.image()


def monolith(mat):
    """Los dos monolitos corruptos que abren el Santuario."""
    def f():
        s = Scene(150, seed=9)
        block(s, -22, 22, 0, 8, 16, 'darkstone', 1, 1)
        block(s, -17, 17, 8, 14, 12, 'darkstone', 2, 2)
        for i in range(9):
            w = 13 - i * .55
            block(s, int(-w), int(w), 14 + i * 9, 23 + i * 9, 8 if i == 8 else 0, 'darkstone', 3, 20 + i)
        rune = ['..#..', '.#.#.', '#...#', '.#.#.', '..#..', '..#..', '#.#.#', '.###.', '..#..', '..#..', '.#.#.', '#...#']
        for j, row in enumerate(rune):
            for i, q in enumerate(row):
                if q == '#':
                    X, Y = 75 + (i - 2) * 3 - 1, int(s.foot - 82 + j * 5)
                    s.R.z[Y:Y + 3, X:X + 2], s.R.part[Y:Y + 3, X:X + 2] = 90, 3
                    s.R.mat[Y:Y + 3, X:X + 2], s.R.tone[Y:Y + 3, X:X + 2] = F.NAMES.index(SWAP.get(mat, mat)), 1. if i == 2 else .5
        moss_on(s, ((-14, 12, 6), (14, 6, 6)))
        return s.image()
    return f


def lantern():
    s = Scene(72, seed=1)
    s.rod((0, 0, 0), (0, 38, 0), 1.9, 1.7, 'trunk', 1, n=40)
    s.rod((0, 38, 0), (9, 41, 0), 1.6, 1.3, 'trunk', 1, n=12)
    s.ball(9, 31, 1, (4.6, 5.6, 4.6), 'warm', 3, 1, -.3)
    s.ball(9, 36.5, 1, (4.4, 1.7, 4.4), 'trunk', 4, 2)
    s.ball(9, 25.5, 1, (3, 1.3, 3), 'trunk', 4, 2)
    return s.image()


def campfire():
    s = Scene(56, seed=1)
    for i in range(9):
        a = i / 9 * 6.28
        s.ball(math.cos(a) * 11, 2, math.sin(a) * 10, (3.4, 2.8, 3.2), 'stone', 1 + i)
    for a in (.5, 2.2, 3.9):
        s.rod((math.cos(a) * 8, 2, math.sin(a) * 7), (0, 9, 0), 2, 1.6, 'trunk', 20, n=10)
    for x, h, r in ((0, 20, 5.4), (-4, 13, 4), (4, 14, 4)):
        s.rod((x, 5, 3), (x * .5, h, 3), r, .8, 'warm', 30, 3, n=18, dark=-.1)
    return s.image()


def tent():
    s = Scene(120, foot=96, seed=1)
    for i in range(31):
        u = i / 30
        for side in (-1, 1):
            s.rod((side * 1, 40, -16 + 32 * u), (side * 27, 1, -16 + 32 * u), 2.4, 2.4, 'cloth', 1 if side < 0 else 2, 0, n=26, dark=-.1 if side < 0 else .35)
    s.rod((0, 1, 17), (0, 36, 17), 8, .8, 'ink', 4, 3, n=30)
    s.rod((0, 40, -18), (0, 42, 20), 2, 2, 'warm', 5, 3, n=16)
    return s.image()


def crate():
    s = Scene(48, seed=1)
    block(s, -10, 10, 0, 15, 12, 'trunk', 1, 3)
    block(s, -10, 10, 6, 8, 0, 'cloth', 2, 3)
    return s.image()


def log():
    s = Scene(72, seed=1)
    s.rod((-20, 6, 0), (18, 6, 0), 6.4, 5.6, 'trunk', 1, n=30)
    s.ball(19, 6, 1, (2, 5, 5), 'stem', 2, 1)
    moss_on(s, ((-10, 10, 7), (4, 11, 5)))
    return s.image()


def furnace():
    """Horno de la Forja de Ceniza."""
    s = Scene(110, seed=2)
    block(s, -24, 24, 0, 30, 18, 'darkstone', 1, 1)
    block(s, -16, 16, 30, 42, 12, 'stone', 2, 2)
    block(s, -9, 9, 42, 64, 8, 'darkstone', 3, 3)
    block(s, -12, 12, 4, 19, 0, 'ink', 4, 4)
    for x, h, r in ((-6, 13, 4), (0, 17, 5), (6, 12, 4)):
        s.rod((x, 5, 9), (x * .7, h, 9), r, 1, 'warm', 30, 90, n=14, dark=-.2)
    return s.image()


def anvil():
    s = Scene(56, seed=1)
    s.rod((0, 0, 0), (0, 9, 0), 8, 7, 'trunk', 1, n=12)
    block(s, -5, 5, 9, 14, 5, 'darkstone', 2, 1)
    block(s, -12, 11, 14, 20, 8, 'stone', 3, 2)
    s.rod((11, 17, 0), (18, 18, 0), 3, 1, 'stone', 4, 3, n=10)
    return s.image()


def board():
    """Tablón de Contratos."""
    s = Scene(110, seed=1)
    for x in (-22, 22):
        s.rod((x, 0, 0), (x, 46, 0), 2.8, 2.6, 'trunk', 1, n=40)
    block(s, -24, 24, 14, 42, 4, 'trunk', 2, 5)
    for i, (x, y, w, h, m) in enumerate(((-20, 26, 11, 13, 'stem'), (-6, 29, 10, 10, 'warm'), (7, 24, 13, 15, 'stem'), (-13, 16, 10, 8, 'stem'), (1, 17, 6, 9, 'glow'))):
        block(s, x, x + w, y, y + h, 0, m, 3 + i, i)
    for x in (-26, 26):
        s.rod((0, 54, 2), (x, 43, 2), 3.4, 3.4, 'cloth', 9, 2, n=26)
    return s.image()


def barrel():
    s = Scene(48, seed=1)
    for i in range(18):
        s.ball(0, 1 + i, 0, 7.5 + 2 * math.sin(i / 17 * math.pi), 'trunk', 1)
    for y in (4, 14):
        s.ball(0, y, .6, (9.6, 1.4, 9.6), 'stone', 2, .6)
    s.ball(0, 18.5, 0, (6.6, 1.2, 6.6), 'cloth', 3, 1)
    return s.image()


def table():
    s = Scene(72, seed=1)
    for x in (-14, 14):
        s.rod((x, 0, 4), (x, 11, 4), 2, 2, 'trunk', 1, n=10)
    s.ball(0, 12, 0, (21, 3, 15), 'trunk', 2, 1)
    s.ball(0, 14, 0, (20, 1.4, 14), 'cloth', 3, 2)
    for x, z in ((-9, 3), (7, -2)):
        s.rod((x, 15, z), (x, 19, z), 2.4, 2.4, 'warm', 4, 4, n=6)
    s.ball(2, 16, 6, (4, 1.6, 3.4), 'stem', 5, 5)
    return s.image()


def stall():
    """Puesto del mercader: mostrador con toldo a rayas."""
    s = Scene(130, foot=108, seed=1)
    for x in (-30, 30):
        s.rod((x, 0, -8), (x, 50, -8), 2.4, 2.2, 'trunk', 1, n=40)
    block(s, -32, 32, 0, 15, 12, 'trunk', 2, 5)
    for i, (x, m) in enumerate(((-22, 'aether'), (-10, 'warm'), (2, 'glow'), (13, 'coral'), (23, 'mossy'))):
        s.ball(x, 20, 9, (3.6, 4.6, 3.6), m, 40 + i, 60)
    for i in range(8):
        x = -35 + i * 10
        for j in range(12):
            u = j / 11
            s.ball(x, 54 - 13 * u + 5 * math.sin(u * 3), -10 + 30 * u, (5.2, 2.2, 3), 'cloth' if i % 2 else 'stem', 60 + i % 2, 70)
        s.ball(x, 40, 20, (5, 3.6, 2.4), 'cloth' if i % 2 else 'stem', 60 + i % 2, 71)
    return s.image()


def portal():
    """Portal del Velo: aro rúnico con el velo dentro."""
    s = Scene(150, foot=128, seed=1)
    for i in range(48):
        a = i / 48 * 6.283
        x, y = math.cos(a) * 34, 44 + math.sin(a) * 36
        if y > 6:
            s.ball(x, y, 0, 6.4 if i % 6 else 8, 'darkstone' if i % 6 else 'stone', 1 + i % 2 + 2 * (i % 6 == 0), 0)
            if i % 6 == 3:
                s.ball(x, y, 5.5, 2.2, 'glow', 9, 3, -.4)
    for i in range(14):
        a, r = i * 2.4, 5 + i * 1.7
        s.ball(math.cos(a) * r, 44 + math.sin(a) * r, -5, (11, 11, 2), 'aether' if i % 3 else 'glow', 20, -8, -.2 + .3 * (i % 2))
    block(s, -46, 46, 0, 6, 16, 'stone', 30, 3)
    block(s, -36, 36, 6, 11, 10, 'darkstone', 31, 4)
    return s.image()


def root_arch():
    """Raíz gigante que sale del suelo."""
    s = Scene(150, foot=128, seed=4)
    for i in range(40):
        u = i / 39
        s.ball(-46 + 92 * u, 5 + 46 * math.sin(u * math.pi) ** .8, 5 * math.sin(u * 5), 9 - 4 * abs(u - .4), 'trunk', 1)
    moss_on(s, ((-30, 34, 7), (-8, 50, 8), (16, 48, 6), (34, 26, 5)))
    return s.image()


# ---------------------------------------------------------------- Páramo de Ceniza y Dunas
def dressed(make, **swap):
    def f():
        SWAP.update(swap)
        try:
            return make()
        finally:
            SWAP.clear()
    return f


def bare_tree(mat, seed, ember=False):
    """Tronco quemado: ramas que se parten en dos."""
    def f():
        s = Scene(150, seed=seed)
        r = s.rng

        def limb(p, ang, length, w, depth):
            q = (p[0] + math.cos(ang) * length, p[1] + math.sin(ang) * length, p[2] + r.uniform(-6, 6))
            s.rod(p, q, w, w * .62, mat, 2 + depth, n=int(length))
            if ember and depth == 3:
                s.ball(*q, 1.7, 'lava', 20, 4)
            if depth < 4:
                for turn in (r.uniform(.25, .6), -r.uniform(.25, .6)):
                    limb(q, ang + turn, length * r.uniform(.62, .82), w * .62, depth + 1)
        for a in range(5):
            t = a / 5 * 6.28 + .4
            s.rod((0, 4, 0), (math.cos(t) * 11, .5, math.sin(t) * 9), 3.4, 1.0, mat, 1, n=8)
        limb((0, 1, 0), 1.57 + r.uniform(-.12, .12), 27, 6.4, 0)
        return s.image()
    return f


def brazier():
    s = Scene(72, seed=1)
    for t in (.6, 2.5, 4.4):
        s.rod((math.cos(t) * 9, 0, math.sin(t) * 7), (0, 17, 0), 1.9, 1.7, 'charred', 1, n=18)
    s.ball(0, 20, 0, (10.5, 5.5, 10.5), 'brass', 2, .4, 0, lambda a, b, c: b < .3)
    s.ball(0, 22, 0, (9, 1.8, 9), 'charred', 3, 1)
    for x, h, r in ((0, 38, 5.6), (-5, 30, 4), (5, 31, 4)):
        s.rod((x, 22, 2), (x * .5, h, 2), r, .8, 'lava', 30, 4, n=18, dark=-.1)
    return s.image()


def great_forge():
    """La Gran Fragua, detrás de Vulcanor."""
    s = Scene(360, foot=310, seed=8)
    block(s, -104, 104, 0, 46, 30, 'darkbasalt', 1, 1)
    block(s, -78, 78, 46, 104, 24, 'basalt', 2, 2)
    block(s, -52, 52, 104, 150, 18, 'darkbasalt', 3, 3)
    for x in (-88, 88):
        block(s, x - 13, x + 13, 46, 176, 10, 'basalt', 4, x + 99)
        block(s, x - 17, x + 17, 176, 186, 14, 'brass', 5, 5)
        for i in range(6):
            s.ball(x + 3 * math.sin(i), 196 + i * 8, 0, 10 - i * 1.4, 'lava', 40, 30 - i)
    for i in range(40):                                                              # arco de bronce
        t = i / 39 * math.pi
        s.ball(math.cos(t) * 46, 6 + math.sin(t) * 74, 60, 6, 'brass', 6, 60)
    for y in range(4, 74, 5):
        w = 40 * math.sqrt(max(0, 1 - (y / 78) ** 2))
        s.ball(0, y, 58, (w, 6, 3), 'lava' if y < 46 else 'charred', 7, 55, -.35 + y / 120)
    for i in range(5):
        block(s, -40 + i * 18, -34 + i * 18, 4, 60 - abs(i - 2) * 6, 0, 'charred', 8, i)
        s.R.z[int(s.foot - 60):int(s.foot - 4), 180 - 40 + i * 18:180 - 34 + i * 18] += 90
    block(s, -10, 10, 112, 140, 4, 'brass', 9, 3)
    return s.image()


def great_idol():
    """Fachada del templo hundido en la arena."""
    s = Scene(360, foot=310, seed=8)
    for i, (w, a, b) in enumerate(((118, 0, 26), (104, 26, 92), (86, 92, 122), (62, 122, 150), (36, 150, 172))):
        block(s, -w, w, a, b, 24 - i * 3, 'sandst' if i % 2 else 'darksand', 1 + i, i)
    for x in (-82, -52, 52, 82):
        block(s, x - 9, x + 9, 24, 92, 8, 'sandst', 10, abs(x))
        block(s, x - 12, x + 12, 88, 97, 10, 'gold', 11, 4)
    block(s, -25, 25, 26, 84, 0, 'ink', 12, 1)
    for i in range(26):
        t = i / 25 * math.pi
        s.ball(math.cos(t) * 28, 60 + math.sin(t) * 28, 40, 4.4, 'gold', 13, 50)
    s.ball(0, 137, 40, (15, 15, 5), 'gold', 14, 60)
    s.ball(0, 137, 46, (8, 8, 4), 'glow', 15, 80, -.3)
    for i in range(12):
        t = i / 12 * 6.283
        s.rod((math.cos(t) * 16, 137 + math.sin(t) * 16, 40), (math.cos(t) * 25, 137 + math.sin(t) * 25, 40), 2.4, .8, 'gold', 16, 58, n=8)
    for x, r in ((-112, 26), (-60, 18), (64, 20), (114, 28), (0, 14)):               # arena amontonada
        s.ball(x, 2, 30, (r * 1.5, r * .5, 12), 'dune', 30, 70)
    return s.image()


def cactus():
    s = Scene(96, seed=1)
    ribs = lambda a, b, c: np.sin(a * 9) > .3
    s.rod((0, 0, 0), (0, 44, 0), 6.6, 5.8, ('cactus', ribs, 'palm'), 1, n=44)
    for x, y, h in ((-15, 17, 16), (14, 24, 13)):
        s.rod((0, y, 0), (x, y + 1, 0), 3.8, 4.0, ('cactus', ribs, 'palm'), 2, .5, n=14)
        s.rod((x, y + 1, 0), (x, y + h, 0), 4.2, 3.6, ('cactus', ribs, 'palm'), 2, .5, n=16)
        s.ball(x, y + h + 3, 2, 2.4, 'rug', 3, 3)
    s.ball(0, 50, 2, 3, 'rug', 3, 3)
    return s.image()


def palm_tree(seed):
    def f():
        s = Scene(150, seed=seed)
        lean = s.rng.uniform(-14, 14)
        for i in range(40):
            u = i / 39
            s.ball(lean * u * u, 66 * u, 0, (5.4 - 2 * u) * (1.12 if i % 4 == 0 else 1), 'trunk' if i % 4 else 'darksand', 1)
        for i in range(9):
            a = i / 9 * 6.28 + .3
            for j in range(18):
                u = j / 17
                x, y, z = math.cos(a) * 38 * u, 68 + 15 * math.sin(u * 2.6) - 17 * u * u, math.sin(a) * 26 * u
                s.ball(lean + x, y, z, (3.6 - 1.4 * u, 2.2, 3.6 - 1.4 * u), 'palm', 3 + i, 0, .25 - .5 * math.sin(a) * u + .2 * u)
        for x in (-4, 3):
            s.ball(lean + x, 63, 5, 3.4, 'darksand', 30, 6)
        return s.image()
    return f


def bones():
    """Costillas de un gusano antiguo."""
    s = Scene(120, seed=2)
    for i in range(4):
        x = -27 + i * 18
        h = 32 - abs(i - 1.4) * 5
        for z in (-9, 9):
            for j in range(26):
                t = j / 25
                s.ball(x + 5 * math.sin(t * 2.4), h * math.sin(t * 1.9), z * (1.5 - t * 1.25), 3.0 - 1.7 * t, 'bone', 1 + i + (z > 0) * 5)
    for i in range(9):
        s.ball(-32 + i * 8, 2.2, 0, (3.6, 3, 4.4), 'bone', 20 + i % 2)
    return s.image()


def urn():
    s = Scene(48, seed=1)
    for i in range(20):
        u = i / 19
        s.ball(0, 1 + 18 * u, 0, 4.4 + 5.2 * math.sin(u * 2.5 + .25), 'sandst' if i not in (9, 10, 11) else 'rug', 1 + (i in (9, 10, 11)))
    s.ball(0, 20, 0, (5, 1.6, 5), 'gold', 3, 1)
    return s.image()


def coral_fan(mat, seed, height=30):
    """Coral ramificado: cada rama se parte en dos, siempre hacia arriba y hacia fuera."""
    def f():
        s = Scene(96, seed=seed)
        r = s.rng

        def grow(p, way, size, left):
            tip = (p[0] + math.sin(way) * size, p[1] + math.cos(way) * size, p[2] + r.uniform(-2, 2))
            s.rod(p, tip, 1.3 + left * .75, .9 + left * .62, mat, 10 + left, .1 * (4 - left), n=7)
            if left:
                for turn in (-1, 1):
                    grow(tip, way * .8 + turn * r.uniform(.28, .62), size * r.uniform(.68, .86), left - 1)
            else:
                s.ball(*tip, 1.9, mat, 20, 1.2)
        for way in (-.55, 0., .5):
            grow((way * 8, 1, r.uniform(-3, 3)), way, height * .36, 3)
        s.ball(0, 1.5, 0, (9, 3.4, 7), 'darkstone', 1)
        return s.image()
    return f


def brain_coral(mat, seed):
    def f():
        s = Scene(72, seed=seed)
        folds = lambda p, q, r: np.abs(np.sin(p * 7 + 2.2 * np.sin(q * 5 + seed))) < .34
        for x, y, z, r in ((0, 7, 0, 12), (12, 4, 6, 7), (-11, 4, 5, 6)):
            s.ball(x, y, z, (r, r * .82, r * .9), (mat, folds, 'coral'), 3 + int(x), .2)
        return s.image()
    return f


def kelp(seed):
    def f():
        s = Scene(110, seed=seed)
        for i in range(6):
            x, tall, z = (i - 2.5) * 5, s.rng.uniform(38, 72), s.rng.uniform(-5, 5)
            for k in range(int(tall / 2)):
                t = k * 2 / tall
                q = x + 5 * math.sin(t * 5 + i * 1.3) * t
                s.ball(q, k * 2, z, 1.6 * (1 - .4 * t), 'leaf', 10 + i)
                if k % 3 == 1:
                    s.ball(q + (4 if k % 2 else -4), k * 2 + 2, z, (4.4, 2.0, 1.6), 'kelp', 10 + i, .3)
        return s.image()
    return f


def pearl_lamp():
    s = Scene(90)
    s.rod((0, 1, 0), (0, 24, 0), 5.4, 3.6, 'sea', 1)
    s.ball(0, 2, 0, (9, 3.6, 8), 'sea', 2, .2)
    for i in range(7):                                                                 # concha abierta que sostiene la perla
        t = (i / 6 - .5) * 2.5
        s.rod((0, 25, 0), (math.sin(t) * 13, 28 + math.cos(t) * 11, -4), 2.0, 2.6, 'shell', 3, .1 * (i % 2), n=8)
    s.ball(0, 32, 3, 6, 'pearl', 5, 1.5)
    return s.image()


def great_shell():
    """Al fondo del santuario: una concha colosal con una perla que late, entre columnas rotas y corales."""
    s = Scene(330)
    for x, h in ((-96, 88), (96, 104), (-126, 46), (126, 40)):
        s.rod((x, 0, -8), (x, h, -8), 11, 9.6, 'sea', 1, n=40)
        s.ball(x, h, -8, (15, 5, 13), 'sea', 2, .3)
        s.ball(x, 3, -8, (15, 5, 13), 'darksea', 2, .3)
    for i in range(15):
        t = (i / 14 - .5) * 2.7
        long = 118 - 20 * abs(t)
        tip = (math.sin(t) * long, 14 + math.cos(t) * long, -14 - 10 * abs(t))
        s.rod((math.sin(t) * 12, 14, 0), tip, 6, 11.5, 'shell' if i % 2 else 'pearl', 10 + i % 2, .1, n=34)
        s.ball(*tip, 12, 'shell', 12, .5)
    s.ball(0, 10, 14, (66, 12, 26), 'sea', 20, .5)
    s.ball(0, 17, 16, (52, 6, 19), 'coral', 21, .6)
    s.ball(0, 37, 24, 21, 'pearl', 30, 2.)
    s.ball(-7, 45, 40, (5, 4, 3), 'glow', 31, 3.)
    for x in (-74, -52, 58, 80):
        for k in range(4):
            a = (k - 1.5) * .4
            s.rod((x, 2, 22), (x + math.sin(a) * 24, 14 + math.cos(a) * 20, 20), 3.6, 1.8, 'coral', 40, .4, n=10)
    return s.image()


def dry_bush():
    s = Scene(48, seed=6)
    for i in range(15):
        a, b = s.rng.uniform(0, 6.28), s.rng.uniform(.5, 1.3)
        s.rod((0, 1, 0), (math.cos(a) * 16 * math.cos(b), 17 * math.sin(b), math.sin(a) * 12 * math.cos(b)), 1.4, .7, 'darksand' if i % 3 else 'dune', 1 + i % 3, n=14)
    return s.image()


ASH = dict(stone='basalt', darkstone='darkbasalt', mossy='ash')
SAND = dict(stone='sandst', darkstone='darksand', mossy='dune')
ROCK_A, ROCK_B = ((0, 0, 16, 20), (15, 6, 8, 9)), ((0, 0, 9, 10),)
def roof(s, cx, y0, y1, wide, mat, part=30, ridge=.62, over=5):
    """Tejado a dos aguas pintado como los sillares: hileras de teja solapadas que se estrechan hasta la cumbrera."""
    R = s.R
    mid, m, gold = R.n // 2 + cx, F.NAMES.index(SWAP.get(mat, mat)), F.NAMES.index('gold')
    top, bottom = int(s.foot - y1), int(s.foot - y0)
    for Y in range(top, bottom + 3):
        u = (bottom + 3 - Y) / (bottom + 3 - top)
        half = (wide + over) * (1 - u * (1 - ridge))
        line, inside = divmod(bottom + 2 - Y, 5)
        for X in range(int(mid - half), int(mid + half) + 1):
            if not 0 <= X < R.n:
                continue
            k = (X + (4 if line % 2 else 0)) % 8
            if Y >= bottom + 1 and k in (0, 7):                              # borde de tejas redondeadas
                continue
            tone = .55 - .5 * (X - mid + half) / (2 * half) + .25 * (inside >= 3) - .5 * (inside == 0) - .35 * (k == 0) + .12 * ((X // 8 * 7 + line * 5) % 3)
            R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = 60, part, m, tone
        for X in (int(mid - half), int(mid + half)):
            R.tone[Y, X] = .8 if X < mid else -.2
    for Y in range(top - 3, top + 2):                                         # cumbrera
        for X in range(int(mid - wide * ridge - 4), int(mid + wide * ridge + 5)):
            R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = 61, part + 1, gold if abs(X - mid) < 4 else m, .9 if Y < top - 1 else .2


def cabin(level):
    """Cabaña del Nexo: de choza de madera a casa de dos plantas con torre de éter."""
    def f():
        s = Scene(230)
        wide, tall = (30, 26) if level == 1 else (42, 30) if level == 2 else (48, 34)
        block(s, -wide, wide, 0, 6, 26, 'stone', 1, 3)
        block(s, -wide + 2, wide - 2, 6, 6 + tall, 24, 'plank', 2, 5)
        for x in range(-wide + 2, wide - 1, 11):                                       # vigas
            block(s, x, x + 3, 6, 6 + tall, 4, 'trunk', 3, x)
        block(s, -7, 8, 6, 26, 2, 'trunk', 4)
        block(s, -5, 6, 6, 24, 2, 'charred', 5)
        for x in ((-wide // 2 - 6, wide // 2 + 2) if level > 1 else (14,)):            # ventanas con luz
            block(s, x - 2, x + 8, 15, 26, 2, 'trunk', 6)
            block(s, x, x + 6, 17, 24, 2, 'warm', 7)
        roof(s, 0, 4 + tall, 4 + tall + (24, 28, 30)[level - 1], wide, 'tile')
        if level > 1:                                                                  # chimenea y farol
            block(s, wide - 20, wide - 11, 46, 74, 8, 'stone', 60, 2)
            s.ball(13, 30, 16, 3.4, 'warm', 61, 2)
        if level > 2:                                                                  # torre con cristal
            block(s, -62, -36, 0, 74, 18, 'stone', 40, 9)
            block(s, -54, -44, 44, 58, 2, 'glow', 41)
            roof2 = [(74 + i * 4, 17 - i * 2.2) for i in range(8)]
            for y, r in roof2:
                s.ball(-49, y, 2, (r, 3.4, r * .8), 'tile', 42 + int(y) % 2)
            s.rod((-49, 104, 2), (-49, 122, 2), 4.4, 1.2, 'glow', 50, 1.5)
            block(s, 44, 66, 0, 24, 18, 'plank', 20, 4)
            roof(s, 56, 22, 38, 13, 'tile', 35, .8, 3)
        for x in (-wide - 6, wide + 5):
            s.crown((x, 5, 12), (9, 6, 6), 'leaf', 3.4, 34, part=70 + int(x > 0), bright=.1)
        return s.image()
    return f


def mill():
    """Molino de Éter, sin aspas: las pone y las gira HomePlot."""
    s = Scene(170)
    for i in range(27):
        u = i / 26
        s.ball(0, 2 + u * 62, 0, (24 - 9 * u, 4, 20 - 8 * u), ('stone' if i < 6 else 'bone', lambda p, q, r: np.abs(np.sin(p * 9)) < .14, 'trunk'), 1 + i // 5 % 2, .05 * (i % 2))
    for i in range(8):
        s.ball(0, 66 + i * 3.2, 0, (19 - i * 2.2, 3.4, 16 - i * 2), 'tile', 20 + i % 2)
    block(s, -6, 7, 0, 20, 20, 'trunk', 30)
    block(s, -4, 5, 0, 18, 20, 'charred', 31)
    s.ball(0, 62, 18, 4.6, 'gold', 40, 1)
    for x in (-30, 31):
        s.ball(x, 5, 6, (7, 7, 6), 'cloth', 50, .3)
        s.ball(x, 12, 6, (3, 2, 3), 'warm', 51, .5)
    return s.image()


def bed():
    """Bancal: marco de tablas y surcos de tierra, visto desde arriba."""
    s = Scene(76)
    R = s.R
    cx, foot, plank, soil = R.n // 2, int(s.foot), F.NAMES.index('plank'), F.NAMES.index('soil')
    for Y in range(foot - 26, foot + 5):
        for X in range(cx - 25, cx + 25):
            rim = X < cx - 22 or X >= cx + 22 or Y < foot - 23 or Y >= foot - 1
            wave = math.sin((Y + .8 * math.sin(X * .7)) * 1.05)
            tone = (.9 if Y < foot - 23 or Y == foot - 1 or X == cx - 25 else .1 if Y > foot else .45) if rim else .15 + .5 * wave + (.3 if (X * 7 + Y * 13) % 29 == 0 else 0)
            R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = 50, 1 if rim else 2, plank if rim else soil, tone
    return s.image()


def crop(kind, stage):
    """Cultivos: brote, a medias y listo."""
    def f():
        s = Scene(70, seed=stage)
        for i, (x, z) in enumerate(((-12, 2), (-4, 8), (4, 0), (12, 7), (-8, 12), (7, 13))):
            if kind == 'wheat':
                h = (4, 13, 21)[stage]
                s.rod((x, 0, z), (x + 1, h, z), 1.3, 1.1, 'grass' if stage < 2 else 'gold', 10 + i, n=22)
                if stage:
                    for k in range(2 + stage * 2):
                        s.ball(x + 1 + (1.8 if k % 2 else -1.4), h - 3 + k * 1.7, z, (1.7, 1.8, 1.4), 'glow' if stage == 2 and k > 3 else 'warm', 20 + i, .5)
            elif kind == 'glow':
                h = (2, 6, 10)[stage]
                s.rod((x, 0, z), (x, h, z), 1.4, 1.2, 'stem', 10 + i, n=12)
                s.ball(x, h + 1.4, z, ((2.2, 1.8, 2), (4, 3, 3.6), (5.6, 4, 5))[stage], 'glow' if stage == 2 else 'cap', 20 + i, 1.2 * (stage == 2))
            elif kind == 'ember':
                h = (3, 9, 13)[stage]
                s.rod((x, 0, z), (x + 1, h, z), 1.3, 1, 'grass', 10 + i, n=14)
                if stage:
                    s.ball(x + 1, h + 1, z, (2.2, 2.6, 2.2) if stage == 1 else (3, 3.4, 3), 'coral' if stage == 1 else 'lava', 20 + i, 1.2 * (stage == 2))
                if stage == 2:
                    for k in (-1, 1):
                        s.ball(x + 1 + k * 3.2, h + .4, z, (2, 2.6, 1.8), 'coral', 30 + i)
                    s.ball(x + 1, h + 4.4, z, 1.4, 'gold', 40 + i, 2)
            elif kind == 'cactus':
                h = (3, 8, 13)[stage]
                s.rod((x, 0, z), (x, h, z), 2.4, 2, 'grass', 10 + i, n=14)
                if stage:
                    s.rod((x + 1, h * .45, z), (x + 4, h * .8, z), 1.4, 1.1, 'grass', 10 + i, n=8)
                if stage == 2:
                    s.ball(x, h + 2, z, 2.2, 'gold', 20 + i, 1.6)
                    s.ball(x + 4, h * .8 + 1.6, z, 1.5, 'coral', 30 + i)
            else:
                h = (3, 8, 13)[stage]
                for k in (-1, 0, 1):
                    s.rod((x, 0, z), (x + k * h * .42, h - abs(k) * 2, z), 1.5, 1, 'coral', 10 + i, .15, n=9)
                    if stage == 2:
                        s.ball(x + k * h * .42, h - abs(k) * 2, z, 1.6, 'pearl', 20 + i, 1.4)
        return s.image()
    return f


def node_wood():
    """Tronco de éter caído: la savia brilla."""
    s = Scene(86)
    s.rod((-22, 8, -2), (20, 8, 4), 8.6, 7.4, 'trunk', 1, n=22)
    for x in (-12, 2, 13):
        s.rod((x, 13, 4), (x + 5, 11, 8), 1.6, 1.0, 'glow', 5, 1.6, n=8)
    s.ball(21, 8, 6, (3, 6.4, 6), ('stem', lambda p, q, r: np.abs(np.sin(np.hypot(q, r) * 8)) < .4, 'trunk'), 6, .6)
    s.rod((-6, 14, 0), (-11, 25, -2), 2.6, 1.4, 'trunk', 7, n=8)
    s.crown((-12, 26, -2), (7, 5, 5), 'leaf2', 3, 26, part=8, bright=.15)
    return s.image()


def node_ore():
    s = Scene(80)
    for x, y, z, r in ((0, 9, 0, 14), (-13, 5, 6, 8), (13, 6, 5, 9)):
        s.ball(x, y, z, (r, r * .85, r * .8), 'basalt', 1 + (x > 0))
    for x, y, z, tx, ty in ((-3, 17, 8, -7, 27), (5, 16, 9, 9, 28), (0, 12, 13, 1, 20), (13, 11, 10, 18, 18), (-13, 9, 11, -17, 16)):
        s.rod((x, y, z), (tx, ty, z), 3.2, .8, 'lava', 10 + x % 5, .8, n=8)
    return s.image()


def node_fiber():
    s = Scene(80)
    s.rod((0, 1, 0), (2, 20, 0), 4.4, 3.4, 'stem', 1)
    s.ball(2, 25, 0, (17, 9, 13), 'cap', 2, .2, keep=lambda p, q, r: q > -.35)
    for i in range(9):                                                                 # fibras que cuelgan
        x = -12 + i * 3.4
        s.rod((x, 21, 7), (x + 1.5 * math.sin(i * 2), 5 + 4 * (i % 3), 8), 1.0, .7, 'glow' if i % 3 == 0 else 'cloth', 10 + i, .8, n=9)
    for x, z in ((-13, 5), (14, 6)):
        s.ball(x, 4, z, (5, 4, 4), 'cap', 30, .3)
    return s.image()


def node_bloom(leaf, flower, tall=24):
    """Áloe: hojas carnosas en roseta y una vara en flor. Es la fibra de donde no crecen setas."""
    def f():
        s = Scene(80)
        for i in range(11):
            a = -1.35 + i * .27
            back = i % 2
            long = 20 - 5 * abs(a) + 2 * back
            s.rod((a * 3, 2, 3 - back * 7), (math.sin(a) * long, 4 + math.cos(a) * long * .9, 6 - back * 10), 3.6, .7, leaf, 1 + i, .6 - back * .7, n=18)
        for x, h in ((0, tall), (-7, tall * .74), (7, tall * .8)):
            s.rod((x * .3, 4, 8), (x, h, 8), 1.2, 1., leaf, 20, 3, n=18)
            for j in range(4):
                s.ball(x + (1.8 if j % 2 else -1.8), h - 2 + j * 2.6, 9, 2.7 - j * .45, flower, 21, 5)
        return s.image()
    return f


def node_anemone():
    """Anémona: tentáculos con la punta encendida. La fibra del fondo del mar."""
    s = Scene(80)
    s.ball(0, 4, 0, (12, 5, 9), 'coral', 1)
    for i in range(19):
        a = i * 2.399963
        d = math.sqrt((i + .5) / 19)
        x, z = math.cos(a) * d, math.sin(a) * d
        for j in range(16):
            u = j / 15
            s.ball(x * (7 + 11 * u) + 1.6 * math.sin(u * 5 + i), 6 + u * (22 - 9 * d), z * (5 + 6 * u), 2.4 - .9 * u, 'coral' if u < .78 else 'pearl', 2 + i, .4)
    return s.image()


def fence():
    s = Scene(64)
    for x in (-18, 0, 18):
        s.rod((x, 0, 0), (x, 15, 0), 2.4, 2.2, 'plank', 2, .2)
        s.ball(x, 16, 0, 2.6, 'plank', 3, .5)
    for y in (6, 11):
        s.rod((-23, y, 1), (23, y, 1), 1.6, 1.6, 'plank', 1)
    return s.image()


def alembic():
    """Alambique: retorta de cristal sobre un hornillo."""
    s = Scene(110)
    block(s, -24, 24, 0, 14, 16, 'plank', 1, 4)
    s.ball(-9, 26, 4, (9.5, 9.5, 8), 'glow', 3, .6)
    s.rod((-9, 34, 4), (-9, 42, 4), 3.2, 2.6, 'glow', 3, .6)
    s.rod((-9, 42, 4), (13, 31, 4), 2.4, 1.6, 'brass', 4, .4)
    s.ball(14, 22, 4, (6, 7, 5.4), 'aether', 5, .7)
    s.rod((14, 28, 4), (14, 33, 4), 2.2, 2.6, 'brass', 6, .4)
    s.ball(-9, 16, 8, (6, 3, 4), 'lava', 7, 1.2)
    for x in (2, 21):
        s.ball(x, 17, 8, (2.6, 3.6, 2.4), 'coral', 8, .5)
    return s.image()


def sign():
    """Cartel de parcela libre."""
    s = Scene(70)
    s.rod((0, 0, 0), (0, 20, 0), 2.6, 2.4, 'trunk', 1)
    block(s, -17, 17, 14, 31, 3, 'plank', 2, 6)
    s.ball(0, 23, 6, 4.4, 'gold', 5, 1)
    return s.image()


# ---------------------------------------------------------------- muebles de la cabaña
def home_bed():
    s = Scene(90)
    block(s, -17, 17, 0, 10, 4, 'plank', 1, 2)
    block(s, -17, 17, 24, 44, 5, 'plank', 2, 4)
    block(s, -15, 15, 6, 11, 40, 'aether', 3, 1)
    block(s, -13, 13, 27, 33, 16, 'pearl', 4)
    s.lift = 27
    for x in (-16, 16):
        s.ball(x, 46, 62, 3.4, 'gold', 5, 1)
    return s.image()


def fireplace():
    """Chimenea de piedra con fuego encendido."""
    s = Scene(110)
    block(s, -26, 26, 0, 44, 16, 'stone', 1, 3)
    block(s, -30, 30, 42, 48, 20, 'plank', 2, 1)
    block(s, -15, 15, 0, 27, 0, 'charred', 3)
    s.lift = 29
    for x in (-8, 2, 9):
        s.rod((x - 5, 3, 64), (x + 5, 5, 64), 2.4, 2.2, 'trunk', 4, .2, n=8)
    for x, h in ((-8, 13), (-2, 20), (5, 16), (10, 10)):
        s.rod((x, 5, 66), (x + 1, 5 + h, 66), 3.8, .8, 'lava', 5, 1.4, n=10)
    s.rod((-18, 53, 62), (-18, 60, 62), 2.6, 2, 'glow', 6, 1, n=5)
    s.ball(16, 55, 62, (5, 4, 4), 'mossy', 7, .3)
    return s.image()


def bookshelf():
    s = Scene(100)
    block(s, -20, 20, 0, 50, 10, 'plank', 1, 6)
    rng = random.Random(4)
    for y in (5, 20, 35):
        block(s, -17, 17, y, y + 12, 0, 'charred', 2)
        x = -16
        while x < 14:
            w = rng.choice((3, 3, 4))
            block(s, x, x + w, y, y + rng.randrange(7, 12), 0, rng.choice(('coral', 'aether', 'glow', 'warm', 'cloth', 'mossy')), 3 + x % 5)
            x += w + (rng.random() < .2) * 3
    return s.image()


def coffer():
    """Cofre personal, ancho y con herrajes."""
    s = Scene(72)
    block(s, -18, 18, 0, 14, 0, 'plank', 1, 3)
    block(s, -19, 19, 13, 21, 18, 'tile', 2, 5)
    for x in (-13, 9):
        block(s, x, x + 4, 0, 22, 18, 'gold', 3)
    block(s, -3, 4, 9, 16, 0, 'gold', 4)
    return s.image()


def plant():
    s = Scene(72)
    block(s, -8, 8, 0, 10, 8, 'tile', 1, 2)
    s.lift = 27
    s.crown((0, 20, 60), (11, 9, 9), 'leaf2', 4, 40, part=2, bright=.15)
    return s.image()


def stand():
    """Peana del maniquí."""
    s = Scene(60)
    s.ball(0, 3, 0, (17, 5, 12), 'stone', 1)
    s.ball(0, 7, 0, (14, 3, 10), 'aether', 2, .3)
    return s.image()


def trophy(kind):
    """Recuerdo de un jefe vencido sobre su pedestal."""
    def f():
        s = Scene(80)
        block(s, -10, 10, 0, 14, 12, 'stone', 1, 2)
        block(s, -5, 5, 5, 9, 0, 'gold', 2)
        z, s.lift = 60, 25
        if kind == 'grove':
            s.crown((0, 27, z), (9, 8, 8), 'mossy', 4, 30, part=3, bright=.1)
            for x in (-4, 4):
                s.ball(x, 27, z + 12, 2, 'glow', 4, 2)
        elif kind == 'cinder':
            for x in (-1, 1):
                s.rod((x * 5, 26, z), (x * 13, 38, z), 3.6, 1, 'obsid', 3, .4)
            s.ball(0, 25, z, (8, 8, 7), 'basalt', 4)
            for x in (-3, 3):
                s.ball(x, 26, z + 9, 1.9, 'lava', 5, 2)
        elif kind == 'dunes':
            for i in range(9):
                t = i / 8 * 5.6
                s.ball(math.cos(t) * 7, 27 + math.sin(t) * 7, z, 4.4 - i * .28, 'gold' if i % 2 else 'bone', 3 + i % 2, .3)
        elif kind == 'quartz':
            for x, h, w in ((0, 26, 4.6), (-7, 16, 3.2), (7, 18, 3.2)):
                for i in range(int(h * 1.6)):
                    u = i / (h * 1.6)
                    s.ball(x * (1 + .5 * u), 18 + h * u, z, w * (1 if u < .65 else (1 - u) / .35) + .4, 'aether' if x else 'gold', 3 + (x > 0) + 2 * (x < 0), .5)
        else:
            s.rod((0, 18, z), (0, 40, z), 3, 1.4, 'pearl', 3, .3)
            for x in (-1, 1):
                s.rod((0, 24, z), (x * 10, 35, z), 2.6, 1, 'glow', 4, .5)
            s.ball(0, 23, z, (6, 4, 5), 'sea', 5, .4)
        return s.image()
    return f


def boat():
    """Barca voladora de Bram: casco de madera y vela de éter."""
    s = Scene(190)
    for i in range(41):
        u = i / 40 * 2 - 1
        dip = 11 * (1 - u * u)
        for k in range(4):
            s.ball(u * 54, 26 - dip + k * 3.4 + 5 * abs(u) ** 3, 8 - k * 3, (4.6, 2.8, 9 * math.sqrt(1.02 - u * u)), 'plank' if k % 2 else 'trunk', 1 + k)
    s.rod((0, 28, 0), (0, 108, 0), 3.2, 2.4, 'trunk', 20, n=40)
    for i in range(24):
        v = i / 23
        s.rod((3, 44 + v * 56, 2), (3 + 40 * (1 - v) ** .8 + 3, 44 + v * 52, 4 + 7 * math.sin(v * 3)), 2.2, 2.0, 'aether' if i % 6 else 'glow', 21, .3, n=12)
    s.ball(0, 111, 0, 4, 'glow', 22, 2)
    s.rod((54, 34, 0), (66, 46, 0), 3.4, 1.6, 'gold', 23, .5)
    s.ball(-46, 40, 4, 4, 'warm', 24, 2)
    return s.image()


def nexus_heart():
    """Centro de la plaza: cristal del Nexo sobre una fuente de raíces."""
    s = Scene(150)
    s.ball(0, 4, 0, (38, 8, 30), 'stone', 1)
    s.ball(0, 9, 2, (31, 5, 23), 'glow', 2, .8)
    for i in range(7):
        t = i / 7 * 6.283 + .3
        s.rod((math.cos(t) * 30, 4, math.sin(t) * 22), (math.cos(t) * 8, 36, math.sin(t) * 6), 5, 2.4, 'trunk', 3, n=18)
    for (x, y, tx, ty, r) in ((0, 34, 0, 88, 9), (-7, 34, -17, 66, 5), (8, 34, 18, 60, 5)):
        for k in range(26):
            u = k / 25
            s.ball(x + (tx - x) * u, y + (ty - y) * u, 6, r * (1 - abs(u - .35) * 1.15) + .8, 'aether', 10 + (x > 0) + 2 * (x < 0), .7)
    return s.image()


def node_solar():
    """Cristal Solar: cuarzo dorado que asoma de la roca."""
    s = Scene(72, seed=8)
    s.ball(-3, 4, 0, (15, 6, 10), 'darksand', 1)
    s.ball(10, 3, 5, (8, 4, 6), 'sandst', 2)
    for i, (x, z, dx, h, w) in enumerate(((-1, 2, 1, 30, 5.2), (-11, 6, -8, 17, 3.8), (9, 7, 8, 20, 3.8))):
        for j in range(int(h * 1.6)):
            u = j / (h * 1.6)
            q = w * (1 if u < .7 else (1 - u) / .3)
            s.ball(x + dx * u - q * .35, 4 + h * u, z + 6, (max(.7, q * .65), 1.6, 2), 'gold', 3 + i, 1.2)
            s.ball(x + dx * u + q * .45, 4 + h * u, z + 6, (max(.6, q * .55), 1.6, 1.6), 'warm', 3 + i, 1.8)
    return s.image()


def prism_lamp():
    """Farol del desierto: un cristal dorado flotando sobre un pie de piedra."""
    s = Scene(72)
    block(s, -8, 8, 0, 6, 9, 'stone', 1, 1)
    block(s, -4, 4, 6, 20, 5, 'stone', 2, 2)
    block(s, -7, 7, 20, 24, 8, 'darkstone', 3, 3)
    for j in range(24):
        u = j / 23
        s.ball(0, 28 + 16 * u, 6, 5.2 * math.sin(math.pi * (.08 + .88 * u)) + .4, 'gold', 4, 1.6)
    return s.image()


def great_prism():
    """Corona de cristales gigantes detrás del Oráculo."""
    s = Scene(250, seed=5)
    for i, (x, z, dx, h, w, mat) in enumerate(((0, -10, 0, 150, 17, 'amethyst'), (-34, -4, -16, 122, 13, 'turquoise'), (35, -4, 17, 128, 13, 'amethyst'), (-62, 4, -26, 84, 11, 'amethyst'), (64, 4, 26, 88, 11, 'turquoise'),
                                               (-88, 10, -20, 46, 9, 'turquoise'), (90, 10, 20, 50, 9, 'amethyst'), (-17, 6, -7, 70, 8, 'gold'), (19, 6, 8, 76, 8, 'gold'))):
        for j in range(int(h * .9)):
            u = j / (h * .9)
            q = w * (1 if u < .74 else (1 - u) / .26)
            s.ball(x + dx * u - q * .35, h * u, z, (max(.7, q * .66), 2.4, 3), mat, 1 + i, -.35)
            s.ball(x + dx * u + q * .45, h * u, z, (max(.6, q * .55), 2.4, 2.4), mat, 1 + i, .55)
    for i in range(12):
        s.ball(-92 + i * 17, 5, 14, (12, 7, 8), 'darksand' if i % 2 else 'sandst', 20 + i)
    return s.image()


QUARTZ = dict(stone='sandst', darkstone='darksand', mossy='amethyst')
SEA = dict(stone='sea', darkstone='darksea', mossy='kelp', basalt='sea')
# ---------------------------------------------------------------- piezas propias de un solo tramo
def fallen_tree():
    """Arboleda: un tronco vencido, hueco, con musgo y setas."""
    s = Scene(130, seed=4)
    s.rod((-40, 9, 0), (36, 8, 4), 10, 7.5, 'trunk', 1, n=60)
    s.ball(-42, 9, 3, (3, 7, 7), 'ink', 2, 3)
    for i in range(7):
        a = i / 7 * 6.28
        s.rod((-38, 9, 0), (-50 - 4 * (i % 2), 9 + math.sin(a) * 15, math.cos(a) * 9), 2.8, .9, 'trunk', 3, n=10)
    for x, h in ((14, 17), (30, 13)):
        s.rod((x, 12, 0), (x + 7, 12 + h, -2), 2.8, 1.2, 'trunk', 4, n=12)
        s.crown((x + 9, 14 + h, -2), (7, 5, 6), 'leaf', 3.4, 16, part=5)
    for i in range(20):
        s.ball(-30 + i * 3.2, 15.5 + math.sin(i * 1.9), 3 + 3 * math.sin(i), (4, 2, 4), 'mossy', 6, .5)
    for x, r in ((-24, 5), (-16, 3.6), (2, 4.4)):
        s.rod((x, 16, 6), (x, 21 + r, 6), 1.6, 1.4, 'stem', 7, 1, n=6)
        s.ball(x, 22 + r, 6, (r, r * .6, r), 'cap', 8, 1)
    return s.image()


def shrine_spore():
    """Arboleda: el altar donde los vecinos dejaban ofrendas a las raíces."""
    s = Scene(80, seed=3)
    block(s, -17, 17, 0, 7, 11, 'darkstone', 1, 1)
    block(s, -12, 12, 7, 15, 9, 'stone', 2, 2)
    s.ball(0, 20, 14, (10, 3.4, 7), 'stone', 3, 40)
    s.ball(0, 22, 16, (6, 2.2, 4.4), 'glow', 4, 60)
    for x in (-9, 8):
        s.rod((x, 17, 14), (x, 23, 14), 1.5, 1.4, 'stem', 5, 45, n=8)
        s.ball(x, 25, 14, (1.2, 2.2, 1.2), 'warm', 6, 50, -.3)
    for i in range(12):
        s.ball(-16 + i * 3, 7 + (i % 3), 20, (2.6, 1.6, 2), 'mossy', 7, 40)
    return s.image()


def geyser():
    """Páramo: respiradero de roca, con la garganta encendida."""
    s = Scene(90, seed=2)
    for ring, (r, h) in enumerate(((23, 3), (18, 8), (13, 13), (9, 17))):
        for i in range(18):
            a = i / 18 * 6.283 + ring * .3
            s.ball(math.cos(a) * r, h * s.rng.uniform(.7, 1.05), math.sin(a) * r * .8, s.rng.uniform(4, 5.6), 'basalt' if (i + ring) % 3 else 'ash', 1 + ring)
    s.ball(0, 18, 3, (8, 2.4, 6), 'lava', 9, 6, -.2)
    s.ball(0, 19, 4, (4.6, 1.6, 3.4), 'warm', 10, 9, -.4)
    for a in (.7, 2.2, 3.9, 5.3):
        for i in range(8):
            u = i / 7
            s.ball(math.cos(a + .25 * math.sin(u * 5)) * (9 + 15 * u), 16 * (1 - u) + 2, abs(math.sin(a)) * (7 + 12 * u) + 2, 1.5, 'lava', 11, 4)
    return s.image()


def weapon_rack():
    """Páramo: el armero del taller; las espadas siguen ahí."""
    s = Scene(90, seed=2)
    for x in (-24, 24):
        s.rod((x, 0, 0), (x, 31, 0), 2.6, 2.4, 'trunk', 1, n=30)
    for y in (12, 27):
        s.rod((-27, y, 1), (27, y, 1), 2., 2., 'trunk', 2, .5, n=40)
    for i, (x, long, mat) in enumerate(((-16, 30, 'stone'), (-6, 33, 'brass'), (5, 27, 'stone'), (15, 32, 'stone'))):
        s.rod((x, 4, 4), (x + 1, 4 + long * .72, 4), 1.9, 1.7, mat, 3 + i, 4, n=34)
        s.rod((x - 4, 5 + long * .74, 4), (x + 6, 5 + long * .74, 4), 1.4, 1.4, 'brass', 8 + i, 5, n=10)
        s.rod((x + 1, 6 + long * .74, 4), (x + 1, long + 2, 4), 1.5, 1.5, 'cloth', 12 + i, 4, n=8)
    return s.image()


def ribcage():
    """Dunas: lo que queda de un gusano que no cabía en el mapa."""
    s = Scene(190, foot=160, seed=2)
    for i in range(6):
        x = -66 + i * 26
        h = 70 - abs(i - 2.2) * 11
        for z in (-16, 16):
            for j in range(60):
                t = j / 59
                s.ball(x + 11 * math.sin(t * 2.6), h * math.sin(t * 1.85), z * (1.5 - t * 1.3), 4.6 - 2.9 * t, 'bone', 1 + i + (z > 0) * 7, 0, .35 if z < 0 else 0)
    for i in range(20):
        s.ball(-78 + i * 8, 3 + 1.4 * math.sin(i * .8), 0, (4.8, 4.4, 6), 'bone', 20 + i % 2)
    for x, r in ((-60, 15), (-8, 18), (48, 16)):
        s.ball(x, 0, 16, (r * 1.5, r * .36, 8), 'dune', 30, 12)
    return s.image()


def faceless():
    """Dunas: estatua del pueblo borrado. Alguien se llevó la cara y el nombre de la placa."""
    s = Scene(120, seed=5)
    block(s, -15, 15, 0, 13, 11, 'sandst', 1, 1)
    block(s, -8, 8, 4, 9, 0, 'darksand', 2, 2)
    for i in range(34):
        u = i / 33
        s.ball(0, 15 + 34 * u, 8, (11.5 - 4.5 * u + 1.2 * math.sin(u * 20) * (1 - u), 2.6, 7), 'sandst', 3, 40, .1 if i % 6 else .4)
    s.ball(0, 49, 8, (11, 4.4, 6.6), 'darksand', 4, 41)
    for x in (-1, 1):
        s.rod((x * 10, 47, 9), (x * 5, 35, 15), 3.4, 2.8, 'sandst', 5, 44, n=14)
    s.ball(0, 60, 9, (7, 8.4, 6.6), 'sandst', 6, 42)
    s.ball(0, 60, 15, (4.6, 5.8, 2), 'ink', 7, 50)
    s.ball(0, 66, 7, (8.4, 4.6, 7), 'darksand', 8, 43)
    for x, r in ((-13, 9), (11, 11)):
        s.ball(x, 2, 12, (r * 1.5, r * .5, 6), 'dune', 9, 60)
    return s.image()


def sunken_bell():
    """Santuario: la campana del campanario, caída y a medio hundir."""
    s = Scene(110, seed=3)
    for i in range(46):
        u = i / 45
        r = 8 + 9 * u ** .7 + 30 * max(0, u - .70) ** 1.5
        s.ball(-16 + (1 - u) * 20 + u * 6, 8 + (1 - u) * 34 + 4, 0, (r, 2.8, r * .9), 'brass' if i not in (26, 27, 35, 36) else 'gold', 1 + (i in (26, 27, 35, 36)), 0, .1)
    s.rod((2, 46, 0), (8, 55, 0), 3.4, 3.4, 'brass', 3, 1, n=10)
    s.ball(-10, 8, 8, (17, 4.6, 8), 'ink', 4, 6)
    for x, y, r in ((-20, 21, 3.6), (-14, 19, 2.6), (-2, 22, 3), (4, 27, 2.4), (-9, 30, 2)):
        s.ball(x, y, 15, (r, r * .8, 2), 'kelp', 5, 6)
    for x in (-32, 20, 30):
        s.ball(x, 3, 8, (8, 6, 7), 'darksea', 6 + x % 3)
    return s.image()


def wreck():
    """Santuario: la barca que no volvió."""
    s = Scene(130, seed=3)
    for side in (-1, 1):
        for i in range(52):
            t = i / 51 * 2 - 1
            if side > 0 and .05 < t < .34:
                continue
            for k in range(4):
                s.ball(t * 44, 3 + k * 4 + 9 * t * t + 3 * t, side * (15 - 4 + k * 1.6) * (1 - t * t) ** .6, (2.4, 2.6, 2.2), 'plank' if k != 3 else 'trunk', 1 + k + (side > 0) * 5, 0, .3 if side < 0 else 0)
    for x in (-22, -6, 12):
        s.rod((x, 10, -10), (x, 10, 10), 2, 2, 'trunk', 12, 1, n=14)
    s.rod((-6, 6, 0), (-22, 54, -2), 2.6, 1.6, 'trunk', 13, n=44)
    s.rod((-27, 40, -2), (-6, 46, -2), 1.5, 1.2, 'trunk', 13, n=18)
    for i in range(9):
        for j in range(5 - i // 3):
            s.ball(-23 + j * 3.4 + i * .9, 39 - i * 2.8, 0, (2.6, 2.2, 1.6), 'stem', 14, 1, .2 * (i % 2))
    for i in range(12):
        s.ball(-38 + i * 7 + s.rng.uniform(-2, 2), 2 + s.rng.uniform(0, 3), 14, (s.rng.uniform(3, 7), s.rng.uniform(1.6, 3.4), 4), 'darksea' if i % 4 else 'kelp', 15 + i % 2, 1)
    return s.image()


def mirror():
    """Cristal: un espejo en pie. El que mira no siempre es el que sale."""
    s = Scene(110, seed=3)
    block(s, -15, 15, 0, 7, 10, 'stone', 1, 1)
    for i in range(60):
        a = i / 60 * 6.283
        s.ball(math.cos(a) * 14, 36 + math.sin(a) * 27, 10, 3.2, 'gold', 2, 40)
    for i in range(40):
        y = -23 + i * 46 / 39
        w = 12 * math.sqrt(max(0, 1 - (y / 24.5) ** 2))
        s.ball(0, 36 + y, 9, (w, 1.6, 1.6), 'glow' if (i // 5) % 3 else 'aether', 3, 38, .35 if (i // 5) % 3 else .15)
    for i in range(22):
        s.ball(-7 + i * .55, 24 + i * 1.3, 12, 1.1, 'frostleaf', 4, 44, -.5)
    for x, h in ((-17, 15), (17, 20), (-11, 8)):
        for j in range(h):
            s.ball(x + j * .12 * (1 if x > 0 else -1), 5 + j, 18, max(.7, 3.4 * (1 - j / h) + .5), 'aether', 5, 46)
    s.ball(0, 65, 12, (4, 4.6, 3), 'aether', 6, 46, -.3)
    return s.image()


PROPS = dict(
    home_bed=home_bed, fireplace=fireplace, bookshelf=bookshelf, coffer=coffer, plant=plant, stand=stand, **{'trophy_' + k: trophy(k) for k in ('grove', 'cinder', 'dunes', 'sunken', 'quartz')},
    cabin_1=cabin(1), cabin_2=cabin(2), cabin_3=cabin(3), mill=mill, bed=bed, fence=fence, alembic=alembic, sign=sign, boat=boat, nexus_heart=nexus_heart, node_wood=node_wood, node_ore=node_ore, node_fiber=node_fiber,
    **{'crop_%s_%d' % (k, i): crop(k, i) for k in ('wheat', 'glow', 'salt', 'ember', 'cactus') for i in range(3)},
    node_solar=node_solar, crystal_solar=crystal('gold', 72, ((0, 0, 2, 46, 7), (-11, 5, -8, 26, 5), (11, 4, 8, 30, 5))), prism_lamp=dressed(prism_lamp, **QUARTZ), great_prism=great_prism,
    rock_quartz=dressed(rock(ROCK_A, 72, 2), **QUARTZ), rock_quartz_b=dressed(rock(ROCK_B, 44, 5), **QUARTZ), rock_quartz_big=dressed(rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9), **QUARTZ),
    pillar_quartz=dressed(pillar(56, False), **QUARTZ), pillar_quartz_broken=dressed(pillar(30, True), **QUARTZ), wall_quartz=dressed(wall_piece, **QUARTZ), monolith_prism=dressed(monolith('aether'), **QUARTZ), monolith_zenith=dressed(monolith('gold'), **QUARTZ),
    crystal_violet=crystal('amethyst', 72, ((0, 0, -3, 44, 7), (11, 4, 9, 27, 5), (-11, 5, -9, 22, 5))), crystal_cyan=crystal('turquoise', 72, ((-1, 0, 3, 42, 6.5), (-11, 4, -8, 24, 5), (10, 5, 9, 28, 5))),
    spire_violet=crystal('amethyst', 130, ((0, 0, 5, 96, 11), (15, 5, 14, 52, 7.5), (-14, 6, -13, 60, 8), (3, 10, -2, 30, 6))), spire_cyan=crystal('turquoise', 130, ((0, 0, -6, 88, 10.5), (-15, 5, -13, 48, 7.5), (13, 6, 15, 58, 8), (-3, 10, 3, 26, 6))),
    coral_red=coral_fan('coral', 3), coral_gold=coral_fan('warm', 8, 26), coral_violet=coral_fan('aether', 12, 34), brain_coral=brain_coral('shell', 1), kelp=kelp(4), kelp_b=kelp(9), pearl_lamp=pearl_lamp, great_shell=great_shell,
    rock_sea=dressed(rock(ROCK_A, 72, 2), **SEA), rock_sea_b=dressed(rock(ROCK_B, 44, 5), **SEA), rock_sea_big=dressed(rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9), **SEA),
    pillar_sea=dressed(pillar(56, False), **SEA), pillar_sea_broken=dressed(pillar(30, True), **SEA), wall_sea=dressed(wall_piece, **SEA), monolith_tide=dressed(monolith('glow'), **SEA), monolith_pearl=dressed(monolith('pearl'), **SEA),
    tent_sea=dressed(tent, cloth='kelp', warm='glow'),
    tree_burnt=bare_tree('charred', 4, True), tree_burnt_b=bare_tree('charred', 11), brazier=brazier, great_forge=great_forge, great_idol=great_idol,
    rock_ash=dressed(rock(ROCK_A, 72, 2), **ASH), rock_ash_b=dressed(rock(ROCK_B, 44, 5), **ASH), rock_ash_big=dressed(rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9), **ASH),
    crystal_ember=crystal('lava', 64, ((-1, 0, 2, 32, 5.5), (-10, 4, -7, 17, 4), (9, 5, 8, 21, 4))), crystal_obsidian=crystal('obsid', 64, ((0, 0, -3, 38, 6), (9, 4, 7, 22, 4.4), (-9, 5, -8, 18, 4.4))),
    pillar_ash=dressed(pillar(56, False), **ASH), pillar_ash_broken=dressed(pillar(30, True), **ASH), wall_ash=dressed(wall_piece, **ASH), monolith_ember=dressed(monolith('lava'), **ASH), monolith_obsidian=dressed(monolith('obsid'), **ASH),
    cactus=cactus, palm=palm_tree(3), palm_b=palm_tree(8), bones=bones, urn=urn, dry_bush=dry_bush,
    rock_sand=dressed(rock(ROCK_A, 72, 2), **SAND), rock_sand_b=dressed(rock(ROCK_B, 44, 5), **SAND), rock_sand_big=dressed(rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9), **SAND),
    pillar_sand=dressed(pillar(56, False), **SAND), pillar_sand_broken=dressed(pillar(30, True), **SAND), wall_sand=dressed(wall_piece, **SAND), monolith_sun=dressed(monolith('gold'), **SAND), monolith_moon=dressed(monolith('glow'), **SAND),
    tent_sand=dressed(tent, cloth='rug', warm='gold'),
    furnace=furnace, anvil=anvil, board=board, barrel=barrel, table=table, stall=stall, portal=portal, root_arch=root_arch,
    tree_a=tree('leaf', 1), tree_b=tree('leaf2', 5, 82, 27), tree_coral=tree('coral', 3, 70, 29), tree_violet=tree('violetleaf', 7, 76, 30),
    pine=pine('leaf2', 1), pine_frost=pine('frostleaf', 2), great_tree=great_tree,
    bush=bush('leaf', 1), bush_flower=bush('leaf2', 2, 'coral'), bush_frost=bush('frostleaf', 3), bush_violet=bush('violetleaf', 4, 'glow'),
    fern=fern, reeds=reeds,
    mushroom_big=mushrooms(((0, 0, 40, 19), (-17, 6, 18, 9), (15, 8, 12, 7)), 96), mushroom_small=mushrooms(((-5, 0, 11, 6), (5, 3, 7, 4.5), (1, 8, 4, 3)), 44),
    rock_a=rock(((0, 0, 16, 20), (15, 6, 8, 9)), 72, 2), rock_b=rock(((0, 0, 9, 10),), 44, 5), rock_big=rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9),
    crystal=crystal('glow', 64, ((-1, 0, 2, 36, 5.5), (-10, 4, -7, 19, 4), (9, 5, 8, 23, 4))), crystal_aether=crystal('aether', 64, ((0, 0, -3, 34, 5.5), (9, 4, 7, 20, 4), (-9, 5, -8, 16, 4))),
    pillar=pillar(56, False), pillar_broken=pillar(30, True), wall=wall_piece, monolith_spore=monolith('cap'), monolith_frost=monolith('glow'),
    lantern=lantern, campfire=campfire, tent=tent, crate=crate, log=log,
    # Lo que se recoge, con el aspecto de cada sitio.
    node_wood_cinder=dressed(node_wood, trunk='charred', glow='lava', stem='warm', leaf2='lava'), node_wood_dunes=dressed(node_wood, trunk='darksand', glow='gold', leaf2='palm'),
    node_wood_sunken=dressed(node_wood, trunk='darksea', glow='pearl', stem='sea', leaf2='kelp'), node_wood_quartz=dressed(node_wood, trunk='darksand', glow='aether', leaf2='aether'),
    node_ore_grove=dressed(node_ore, basalt='stone', lava='glow'), node_ore_dunes=dressed(node_ore, basalt='sandst', lava='gold'),
    node_ore_sunken=dressed(node_ore, basalt='sea', lava='pearl'), node_ore_quartz=dressed(node_ore, basalt='darksand', lava='aether'),
    node_fiber_cinder=dressed(node_fiber, cap='lava', stem='ash', leaf='charred', leaf2='charred'), node_fiber_dunes=node_bloom('cactus', 'coral'),
    node_fiber_sunken=node_anemone, node_fiber_quartz=node_bloom('violetleaf', 'gold', 28),
    fallen_tree=fallen_tree, shrine_spore=shrine_spore, geyser=geyser, weapon_rack=weapon_rack, ribcage=ribcage, faceless=faceless, sunken_bell=sunken_bell, wreck=wreck, mirror=dressed(mirror, **QUARTZ))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    from props_eclipse import ECLIPSE  # noqa: E402  (usan este mismo guion)
    from props_torn import COURT, MIRE, PEAKS  # noqa: E402
    EDGE = {**dict.fromkeys(ECLIPSE, (46, 24, 36)), **dict.fromkeys(MIRE, (8, 14, 24)), **dict.fromkeys(PEAKS, (14, 18, 34)), **dict.fromkeys(COURT, (24, 10, 26))}
    only = sys.argv[1:]
    for name, make in {**PROPS, **ECLIPSE, **MIRE, **PEAKS, **COURT}.items():
        if only and name not in only:
            continue
        F.INK = EDGE.get(name, (22, 22, 40))
        a = make()
        foot = int(F.FOOT)
        ys, xs = np.nonzero(a[..., 3])
        if ys.min() == 0 or xs.min() == 0 or xs.max() == a.shape[1] - 1 or ys.max() == a.shape[0] - 1:
            print('  CORTADO', name)
        # recorte simétrico: el origen queda siempre en el centro
        half = max(a.shape[1] // 2 - xs.min(), xs.max() + 1 - a.shape[1] // 2)
        c = a.shape[1] // 2
        a = np.pad(a, ((0, 30), (PAD, PAD), (0, 0)))[ys.min():foot + BELOW, c - half:c + half + 2 * PAD]
        Image.fromarray(a).save(os.path.join(OUT, name + '.png'), optimize=True)
    d = np.hypot(*(np.mgrid[0:128, 0:128] - 63.5)) / 64                         # halo de luz en bandas
    glow = np.zeros((128, 128, 4), np.uint8)
    glow[..., :3], glow[..., 3] = 255, np.select([d < .16, d < .32, d < .52, d < .75, d < 1], [150, 104, 64, 32, 13], 0)
    Image.fromarray(glow).save(os.path.join(OUT, '..', 'glow.png'), optimize=True)
    print(len(PROPS) + len(EDGE), 'objetos')
