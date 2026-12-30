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
    cloth='#5a2c3f #8d4250 #bd6a63 #e4a183 #3e2033', grass='#1d5150 #2b6f62 #429078 #7fc096 #173e44').items()})
F.NAMES[:] = list(F.MAT)
Y0 = math.radians(0)


class Scene:
    """Un lienzo con ejes en píxeles: x derecha, y arriba, z hacia la cámara."""

    def __init__(self, size, foot=None, seed=1):
        F.FOOT = foot if foot is not None else size - 14
        self.foot, self.R, self.rng = F.FOOT, F.Raster(size), random.Random(seed)

    def ball(self, x, y, z, r, mat, part=1, bias=0., dark=0., keep=None):
        r = r if isinstance(r, (tuple, list)) else (r, r, r)
        self.R.ell((x, y / F.COS, z), r, Y0, part, mat, bias, keep=keep, dark=dark)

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
    m = F.NAMES.index(mat)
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
                    s.R.mat[Y:Y + 3, X:X + 2], s.R.tone[Y:Y + 3, X:X + 2] = F.NAMES.index(mat), 1. if i == 2 else .5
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


PROPS = dict(
    furnace=furnace, anvil=anvil, board=board, barrel=barrel, table=table, stall=stall, portal=portal, root_arch=root_arch,
    tree_a=tree('leaf', 1), tree_b=tree('leaf2', 5, 82, 27), tree_coral=tree('coral', 3, 70, 29), tree_violet=tree('violetleaf', 7, 76, 30),
    pine=pine('leaf2', 1), pine_frost=pine('frostleaf', 2), great_tree=great_tree,
    bush=bush('leaf', 1), bush_flower=bush('leaf2', 2, 'coral'), bush_frost=bush('frostleaf', 3), bush_violet=bush('violetleaf', 4, 'glow'),
    fern=fern, reeds=reeds,
    mushroom_big=mushrooms(((0, 0, 40, 19), (-17, 6, 18, 9), (15, 8, 12, 7)), 96), mushroom_small=mushrooms(((-5, 0, 11, 6), (5, 3, 7, 4.5), (1, 8, 4, 3)), 44),
    rock_a=rock(((0, 0, 16, 20), (15, 6, 8, 9)), 72, 2), rock_b=rock(((0, 0, 9, 10),), 44, 5), rock_big=rock(((0, 0, 24, 34), (-22, 6, 13, 17), (21, 8, 10, 12)), 110, 9),
    crystal=crystal('glow', 64, ((-1, 0, 2, 36, 5.5), (-10, 4, -7, 19, 4), (9, 5, 8, 23, 4))), crystal_aether=crystal('aether', 64, ((0, 0, -3, 34, 5.5), (9, 4, 7, 20, 4), (-9, 5, -8, 16, 4))),
    pillar=pillar(56, False), pillar_broken=pillar(30, True), wall=wall_piece, monolith_spore=monolith('cap'), monolith_frost=monolith('glow'),
    lantern=lantern, campfire=campfire, tent=tent, crate=crate, log=log)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    for name, make in PROPS.items():
        if only and name not in only:
            continue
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
    print(len(PROPS), 'objetos')
