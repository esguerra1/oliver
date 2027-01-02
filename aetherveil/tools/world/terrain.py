"""El pincel de suelo de la isla y la plaza: vacío, acantilado, césped de matas, tierra, losas, tablones, raíces y lianas.

`Ground` guarda el lienzo y sabe dónde hay tierra firme. `settle` reparte los objetos y es quien manda: nada flota, nada pisa el agua, una
valla u otra cosa, y nada queda escondido. Lo que no cabe se mueve un poco; si ni así, se quita, y si era importante, da error.
"""
import math
import os
import random

import numpy as np
from PIL import Image

from garden import GRASS, INK, LEAF, ROOT, WOOD

hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in s.split()], np.uint8)
VOID = hx('#0d0c1e #12122c #191a3c #27204e #3a2864 #55357c')
STAR = hx('#5a48b8 #9f8ff0 #cfe6ff #ffffff')
ROCK = hx('#1c1420 #33232c #4e3634 #6e4e40 #92694c #b88c62')
DIRT = hx('#4f3528 #6f4c34 #8d6440 #a67a4e #c0955f')
STONE = hx('#3d3c48 #5c5c66 #7d7d82 #9d9c98 #c0beb2')
PAVE = hx('#37334e #605c7a #827e98 #a09cb0 #c2bdcc')                     # calles de la ciudad: la misma piedra de sus muros, a la sombra
GILT = hx('#7a4a18 #c8882c #ffd35c')
WATER = hx('#1d4a72 #276a90 #3590aa #5cbcc4 #b8f2ea')
GR, WD, LF = (np.array(q, np.uint8) for q in (GRASS, WOOD, LEAF))
CUPS = [hx(q) for q in ('#ffffff #ffd84a', '#ff9cc4 #fff0c0', '#ffd84a #a8542a', '#b4a4ff #fff0c0')]
SOFT = ('flowers', 'weed', 'sunflower', 'reeds', 'lilies')             # no proyectan mancha en el suelo


def curve(a, m, b, n=12):
    return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * m[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * m[1] + t * t * b[1]) for t in np.linspace(0, 1, n)]


class Ground:
    def __init__(s, w, h, ox, oy, seed=8, grass=GR, cups=CUPS, rock=ROCK, bark=WD):
        s.GR, s.cups, s.ROCK, s.bark = grass, cups, rock, bark
        s.W, s.H, s.OX, s.OY = w, h, ox, oy
        y, x = np.mgrid[0:h, 0:w].astype(float)
        s.X, s.Y = x - ox, y - oy
        s.rnd = random.Random(seed)
        s.N5, s.N14, s.N34, s.N90 = (s.noise(c, seed + 13 + i) for i, c in enumerate((5, 14, 34, 90)))
        s.slabs, s._alpha = [], {}

    def noise(s, cell, seed):
        g = np.random.default_rng(seed).uniform(-1, 1, (s.H // cell + 3, s.W // cell + 3))
        y, x = np.mgrid[0:s.H, 0:s.W] / cell
        i, j = y.astype(int), x.astype(int)
        u, v = y - i, x - j
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u

    # --- pinceles
    def dot(s, x, y, c):
        x, y = int(round(x + s.OX)), int(round(y + s.OY))
        if 0 <= x < s.W and 0 <= y < s.H:
            s.img[y, x] = c

    def shade(s, where, palette, tone):
        s.img[where] = palette[np.clip(np.broadcast_to(tone, (s.H, s.W)).astype(int), 0, len(palette) - 1)][where]

    def segment(s, ax, ay, bx, by):
        u = np.clip(((s.X - ax) * (bx - ax) + (s.Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 + 1e-6), 0, 1)
        return np.hypot(s.X - ax - u * (bx - ax), (s.Y - ay - u * (by - ay)) * 1.15)

    def route(s, curves, half):
        """Distancia al borde de unos caminos curvos; negativa dentro."""
        return np.minimum.reduce([s.segment(*i, *j) for q in curves for i, j in zip(curve(*q), curve(*q)[1:])]) - half

    def blob(s, cx, cy, rx, ry):
        """Rectángulo blando: distancia al borde, negativa dentro."""
        x, y = (s.X - cx) / rx, (s.Y - cy) / ry
        return (np.maximum(np.abs(x), np.abs(y)) * .5 + np.hypot(x, y) * .5 - 1) * min(rx, ry)

    # --- lo grande
    def shape(s, rx, ry, drop, square=5.4):
        """Nebulosa, contorno de la isla (k < 1), acantilado de sillares y prado de dos verdes."""
        s.RX, s.RY = rx, ry
        X, Y, W, H, rnd = s.X, s.Y, s.W, s.H, s.rnd
        cloud = s.N90 * .9 + s.N34 * .4 + .14 * s.N14 + .55 * np.abs(X) / s.OX - .35
        s.img = VOID[np.digitize(cloud, (-.55, -.1, .35, .68, .95))]
        for _ in range(W * H // 1700):
            x, y = rnd.randrange(3, W - 3), rnd.randrange(3, H - 3)
            s.img[y, x] = STAR[rnd.choice((0, 0, 1, 1, 2))]
            if rnd.random() < .06:
                for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    s.img[y + b, x + a] = STAR[1]
                s.img[y, x] = STAR[3]
        s.ang = np.arctan2(Y / ry, X / rx)
        step = .014 * np.tanh(3 * np.sin(s.ang * 9 + .5)) + .009 * np.tanh(3 * np.sin(s.ang * 17 + 1)) + .008 * s.N34
        s.k = (np.abs(X / rx) ** square + np.abs(Y / ry) ** square) ** (1 / square) + step + .005 * s.N14
        s.land = s.k < 1
        s.column = np.where(s.land.any(0), H - 1 - np.argmax(s.land[::-1], 0), -1)
        fall, xs = np.arange(H)[:, None] - s.column[None, :], np.arange(W)
        hang = drop + 16 * np.sin(xs / 37.) + 13 * np.sin(xs / 13.1 + 1) + 26 * np.maximum(0, np.sin(xs / 61. + .7)) ** 2
        side = (s.column[None, :] >= 0) & (fall > 0) & (fall < hang[None, :] * (1 - np.abs(X / rx) ** 7 * .75)) & (np.abs(X) < rx * .992)
        cells = np.random.default_rng(4).uniform(-.34, .34, (H // 30 + 3, W // 24 + 3, 2))
        best, second, who = np.full((H, W), 1e9), np.full((H, W), 1e9), np.zeros((H, W, 2))
        gy, gx = (np.arange(H)[:, None] // 30 + np.zeros((1, W), int)), (np.arange(W)[None, :] // 24 + np.zeros((H, 1), int))
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                i, j = np.clip(gy + a, 0, cells.shape[0] - 1), np.clip(gx + b, 0, cells.shape[1] - 1)
                dy, dx = (np.arange(H)[:, None] - (i + .5 + cells[i, j, 0]) * 30) / 1.3, np.arange(W)[None, :] - (j + .5 + cells[i, j, 1]) * 24
                far = np.hypot(dx, dy)
                near = far < best
                second = np.where(near, best, np.minimum(second, far))
                who = np.where(near[..., None], np.stack([dx, dy], -1), who)
                best = np.minimum(best, far)
        seam = second - best
        tone = 3 + (-who[..., 1] * .09 - who[..., 0] * .05) + .7 * s.N14 - fall / drop * 1.7
        s.shade(side, s.ROCK, np.where(seam < 1.8, 0, np.where(seam < 3.6, np.minimum(tone, 1.4), tone)))
        solid = side | s.land
        s.img[side & (np.roll(~solid, -1, 0) | np.roll(~solid, 1, 1) | np.roll(~solid, -1, 1))] = s.ROCK[0]
        s.shade(s.land, s.GR, 2 + (s.N34 + .5 * s.N14 + .3 * s.N5 > .38).astype(int))
        s.water = np.full((H, W), 1e9)

    def dirt(s, field, motes=1500):
        """Tierra batida donde el campo es negativo, con motas y piedrecillas."""
        s.field = field + 4.5 * s.N14 + 2.2 * s.N5
        s.earth = s.land & (s.field < 0) & (s.k < .965)
        s.shade(s.earth, DIRT, 3 + (s.N34 + .4 * s.N14 > .5).astype(int) - (s.N14 + .4 * s.N5 < -.62) - (s.field > -3))
        for _ in range(motes):
            x, y = s.rnd.randrange(4, s.W - 4), s.rnd.randrange(6, s.H - 6)
            if s.earth[y, x] and s.field[y, x] < -5:
                if s.rnd.random() < .75:
                    s.img[y, x:x + s.rnd.choice((2, 3, 4))] = DIRT[s.rnd.choice((1, 2, 4))]
                else:
                    s.img[y:y + 2, x:x + 3] = STONE[2]
                    s.img[y, x:x + 2] = STONE[4]
                    s.img[y + 2, x:x + 3] = DIRT[1]

    def slab(s, x, y, r, flat=.72):
        """Una losa irregular; no pisa a las demás."""
        if any(math.hypot(x - a, (y - b) * 1.3) < r + c + 1.2 for a, b, c in s.slabs):
            return
        s.slabs.append((x, y, r))
        q = np.s_[int(y + s.OY - r - 3):int(y + s.OY + r + 4), int(x + s.OX - r - 3):int(x + s.OX + r + 4)]
        d = np.hypot((s.X[q] - x) / r, (s.Y[q] - y) / (r * flat)) + .16 * s.N5[q]
        part = s.img[q]
        part[d < 1.22] = DIRT[0]
        t = np.clip(2 + (s.Y[q] < y - r * .15).astype(int) + (d < .5) * (s.rnd.random() < .5) - (s.Y[q] > y + r * .4), 0, 4)
        part[d < 1] = STONE[t][d < 1]

    def scatter(s, cx, cy, rx, ry, n, lo=3, hi=8):
        for _ in range(n):
            a, m = s.rnd.random() * math.tau, math.sqrt(s.rnd.random())
            x, y = cx + rx * m * math.cos(a), cy + ry * m * math.sin(a)
            i, j = int(y + s.OY), int(x + s.OX)
            if s.earth[i, j] and s.field[i, j] < -6:
                s.slab(x, y, s.rnd.uniform(lo, hi))

    def rings(s, cx, cy, r, gap=11, grass=.15, ramp=STONE, stone_=13):
        """Plazuela de losas en anillos, con hierba en las juntas."""
        ring = np.hypot(s.X - cx, (s.Y - cy) * 1.4)
        rows = (ring / gap).astype(int)
        stone = np.arctan2((s.Y - cy) * 1.4, s.X - cx) * np.maximum(rows, 1) * gap / stone_ + rows * .5
        joint = (ring % gap < 1.6) | (stone % 1 < .13)
        paved = ring < r
        s.shade(ring < r + 3, s.GR, 1)
        s.shade(paved, ramp, np.where(joint, 0, 2 + ((np.floor(stone) * 37 + rows * 53) % 5 / 2.2).astype(int) - (ring > r - 4) + (ring % gap < 3)))
        s.img[paved & joint & (s.N14 > grass)] = s.GR[1]
        return ring

    def cobbles(s, field, size=(17, 11), moss=.35, ramp=STONE):
        """Calle empedrada: losas a soga, bordillo claro y musgo en alguna junta."""
        X, Y = s.X + 2 * s.N14, s.Y + 1.2 * s.N14
        i = np.floor(Y / size[1]).astype(int)
        off = X + (i % 2) * size[0] * .5 + 900 * size[0]
        j = np.floor(off / size[0]).astype(int)
        u, v = off % size[0], Y % size[1]
        key = (i * 7919 + j * 104729) % 9973
        corner = np.minimum(u, size[0] - u) + np.minimum(v, size[1] - v) < 2.4
        tone = np.where((u < 1.2) | (v < 1.2) | corner, 0, 2 + (key % 5 == 0) - (key % 4 == 1) + (v < 2.6) - (v > size[1] - 2))
        on = s.land & (field < 0)
        s.shade(s.land & (field < 5), s.GR, 1)
        s.shade(s.land & (field < 3.4), ramp, np.where(field > 2.2, 0, 3 + ((s.X + s.Y) % 15 < 1.5) * -2))
        s.shade(on, ramp, tone)
        s.img[on & (tone == 0) & (s.N14 > moss)] = s.GR[1]

    def basin(s, field, rim=5):
        """Estanque con brocal de piedra labrada. field: negativo dentro."""
        s.water = np.minimum(s.water, field)
        s.shade(field < rim + 3, s.GR, 1)
        s.shade(field < rim, PAVE, np.where(field > rim - 1.3, 0, np.where(field < 1.2, 1, 4 - ((s.X + s.Y * .7) % 14 < 1.4) * 2)))
        s.shade(np.abs(field - 2.4) < .6, GILT, 1 + (s.Y < s.Y[field < 0].mean()))
        glint = np.sin(s.X * .11 + s.N14 * 2 + s.Y * .35) + .5 * s.N5
        s.shade(field < 0, WATER, 1 + (field < -7) * 1 - (np.roll(field, 6, 0) > 0) * 2 + (glint > 1.05) * 2 + (glint > 1.3))

    def plank(s, x, y, a, long=22, wide=6):
        c, n = math.cos(a), math.sin(a)
        q = np.s_[int(y + s.OY - long):int(y + s.OY + long), int(x + s.OX - long):int(x + s.OX + long)]
        u, v = (s.X[q] - x) * c + (s.Y[q] - y) * n, -(s.X[q] - x) * n + (s.Y[q] - y) * c
        part = s.img[q]
        part[(np.abs(u) < long / 2 + 1.2) & (np.abs(v) < wide / 2 + 1.2)] = WD[0]
        on = (np.abs(u) < long / 2) & (np.abs(v) < wide / 2)
        tone = np.clip(3 + (v < -wide * .2).astype(int) - (v > wide * .28) - ((u * 1.7 + v * 5).astype(int) % 9 == 0), 0, 5)
        part[on] = WD[tone][on]

    def trail(s, a, m, b, gap=10):
        p, left = curve(a, m, b, 60), 0
        for (x0, y0), (x1, y1) in zip(p, p[1:]):
            left += math.hypot(x1 - x0, y1 - y0)
            if left >= gap:
                left = 0
                s.plank(x1, y1, math.atan2(y1 - y0, x1 - x0) + math.pi / 2 + s.rnd.uniform(-.12, .12))

    def deck(s, x0, y0, x1, y1, along):
        on = (s.X >= x0) & (s.X < x1) & (s.Y >= y0) & (s.Y < y1)
        q = (s.X if along == 'x' else s.Y).astype(int)
        s.shade(on, WD, np.where(q % 8 == 0, 0, 3 + (q % 8 == 1) - (q // 8 % 3 == 0) - (((s.X * 5 + s.Y * 3).astype(int) % 31) == 0)))
        return on

    def jetty(s, x0, x1, y0, y1):
        """Embarcadero que sale por el borde de abajo."""
        s.deck(x0, y0, x1, y1, 'y')
        for x in (x0, x1 - 1):
            s.img[(np.abs(s.X - x) < 1.3) & (s.Y > y0) & (s.Y < y1 + 6)] = WD[0]
        s.img[(s.X > x0) & (s.X < x1) & (s.Y >= y1) & (s.Y < y1 + 6)] = WD[1]

    # --- césped
    def blade(s, x, y, tall, lean, dark, bright):
        for i in range(tall):
            t = i / max(1, tall - 1)
            s.dot(x + lean * t * t, y - i, s.GR[int(round(dark + (bright - dark) * t))])

    def tuft(s, x, y, size, glow=0):
        """Mata: hojas en abanico, oscuras en el pie."""
        n = 3 + int(size * .7)
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            s.blade(x + u * size * .42, y + (1 - abs(u)), max(3, int(size * (1 - .42 * abs(u)) * s.rnd.uniform(.8, 1.1))), u * size * .5, 1, 3 + glow + (u < 0))

    def meadow(s, bare, flowers=900):
        """Matas bajas por el prado, altas en corros y junto a lo pisado; florecillas con su tallo. Nada asoma fuera de la isla."""
        lawn, spots, rnd = s.land & ~bare, [], s.rnd
        for gy in range(0, s.H, 9):
            for gx in range(0, s.W, 11):
                x, y = gx + rnd.uniform(-5, 5), gy + rnd.uniform(-4, 4)
                i, j = int(min(s.H - 1, max(0, y))), int(min(s.W - 1, max(0, x)))
                if s.k[i, j] < .955 and lawn[i, j]:
                    lush = s.N34[i, j] + .5 * s.N14[i, j]
                    edge = bare[min(s.H - 1, i + 9), j] or bare[max(0, i - 7), j] or bare[i, min(s.W - 1, j + 9)] or bare[i, max(0, j - 9)]
                    if rnd.random() < (.95 if edge else .30 + .42 * (lush > .1)):
                        spots.append((y - s.OY, x - s.OX, rnd.uniform(4, 7) + 2 * edge, int(lush > .3)))
                    if lush > .42 and rnd.random() < .16:
                        spots.append((y - s.OY, x - s.OX, rnd.uniform(13, 18), 1))
        for y, x, size, glow in sorted(spots):
            s.tuft(x, y, size, glow)
        for _ in range(flowers):
            x, y = rnd.randrange(8, s.W - 8), rnd.randrange(8, s.H - 8)
            if lawn[y, x] and s.k[y, x] < .95 and s.N34[y, x] - .6 * s.N14[y, x] > .25:
                c = s.cups[int((s.N90[y, x] + 1) * 4 + rnd.random()) % len(s.cups)]
                for a, b, q in ((0, 2, 1), (0, 3, 1), (0, 4, 0), (-1, 3, 3), (1, 2, 3), (-2, 4, 2), (2, 4, 2), (-1, 5, 0), (0, 5, 0), (1, 5, 0)):
                    s.img[y + b, x + a] = s.GR[q]
                for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    s.img[y + b, x + a] = c[0]
                s.img[y, x] = c[1]

    def fringe(s, gap=None):
        """La hierba se vuelca por el borde. gap: (x, medio ancho) del embarcadero, que se deja libre."""
        rnd = s.rnd
        for x in range(0, s.W, 3):
            if s.column[x] >= 0 and not (gap and abs(x - s.OX - gap[0]) < gap[1]):
                for q in range(3):
                    long = rnd.randint(5, 15)
                    for i in range(long):
                        s.dot(x - s.OX + q + math.sin(i * .5 + x) * .7, s.column[x] - s.OY - 3 + i, s.GR[max(0, 4 - int(i / long * 4.4))])
        for way in (-1, 1):
            for y in range(40, s.H - 6, 2):
                row = np.nonzero(s.land[y])[0]
                if len(row):
                    for q in range(4):
                        s.dot((row[0] if way < 0 else row[-1]) - s.OX + way * (q - 2), y - s.OY + q, s.GR[max(1, 4 - q)])
        s.img[s.land & ~np.roll(s.land, 2, 0)] = s.GR[5]

    def vine(s, x, long, sway):
        y0 = s.column[int(x + s.OX)] - s.OY - 2
        for i in range(long):
            cx = x + math.sin(i * .09 + sway) * 5
            s.dot(cx, y0 + i, LF[2])
            if i % 6 == 3:
                for side in (-1, 1):
                    for q in range(1, 4):
                        s.dot(cx + side * q, y0 + i - (q == 2), LF[4 if side < 0 else 3])

    def root(s, x, long, lean, wide, y0=None, depth=0):
        """Sale de la roca, se retuerce y se divide; la parte que cuelga va siempre unida a la gruesa."""
        y0 = s.column[int(x + s.OX)] - s.OY + 16 if y0 is None else y0
        drift = s.rnd.random() * 6
        for i in range(long):
            t = i / long
            w = max(1, round(wide * (1 - t) ** .8))
            cx = x + lean * t * 26 + math.sin(i * .11 + drift) * (1 + 2.2 * t) - math.sin(drift)
            for q in range(-1, w + 1):
                s.dot(cx + q, y0 + i, INK if q in (-1, w) and w > 1 else s.bark[3 if q <= w * .4 else 2])
            if depth < 2 and w > 1 and i in (int(long * .4), int(long * .62)):
                side = 1 if (i + depth) % 2 else -1
                s.root(cx, int(long * (.5 - .12 * depth)), lean + side * 1.1, max(1, w - 1), y0 + i, depth + 1)

    # --- objetos
    def alpha(s, kind):
        if kind not in s._alpha:
            s._alpha[kind] = np.asarray(Image.open(os.path.join(ROOT, 'assets', 'world', 'props', kind + '.png')).convert('RGBA'))[..., 3] > 128
        return s._alpha[kind]

    def foot(s, kind, x, y, rows=7):
        """Lo que pisa: x0, x1, y0, y1."""
        a = s.alpha(kind)
        on = np.nonzero(a[-26 - rows:-26].any(0))[0]
        return x - a.shape[1] // 2 + on[0], x - a.shape[1] // 2 + on[-1], y - 7, y + 1

    def firm(s, x0, x1, y0, y1):
        q = np.s_[int(y0 + s.OY):int(y1 + s.OY) + 3, int(x0 + s.OX) - 2:int(x1 + s.OX) + 3]
        return s.k[q].size > 0 and (s.k[q] < .95).all() and (s.water[q] > 10).all()

    def hidden(s, kind, x, y, drawn):
        """Cuánto taparía de otro, o cuánto lo taparían a él."""
        a, worst = s.alpha(kind), 0
        h, w = a.shape
        for other, ox, oy in drawn:
            b = s.alpha(other)
            dx, dy = (x - w // 2) - (ox - b.shape[1] // 2), (y - h) - (oy - b.shape[0])
            x0, x1, y0, y1 = max(0, -dx), min(w, b.shape[1] - dx), max(0, -dy), min(h, b.shape[0] - dy)
            if x0 < x1 and y0 < y1:
                both = (a[y0:y1, x0:x1] & b[y0 + dy:y1 + dy, x0 + dx:x1 + dx]).sum()
                worst = max(worst, both / (a if oy > y else b).sum())
        return worst

    def settle(s, props, solid, taken, free, wet, keep, corners=()):
        """Coloca `props`. solid: edificios ya puestos (x, y, tipo); taken: rectángulos ocupados; free: los que no comprueban suelo ni choque;
        wet: los del agua; keep: los que no pueden faltar; corners: rincones que se dejan libres."""
        taken, drawn, out, gone, moved = list(taken), [], [], [], 0
        for x, y, kind in solid:
            x0, x1, _, y1 = s.foot(kind, x, y, 16)
            assert s.firm(x0, x1, y - 7, y1), ('edificio sin suelo', kind)
            taken.append((x0 - 2, x1 + 2, y - 18, y1))
            drawn.append((kind, x, y))

        def fits(kind, x, y):
            if kind in wet or kind in free:
                return True
            f = s.foot(kind, x, y)
            return (s.firm(*f) and not any(f[0] < t[1] + 2 and f[1] > t[0] - 2 and f[2] < t[3] and f[3] > t[2] for t in taken) and s.hidden(kind, x, y, drawn) < .22
                    and all(abs(x - a) > 16 + (f[1] - f[0]) / 2 or abs(y - b) > 14 for a, b in corners))

        for kind, x, y, *flip in sorted(props, key=lambda q: -s.alpha(q[0]).sum()):
            ways = ((x + int(r * math.cos(a)), y + int(r * .7 * math.sin(a))) for r in range(0, 78, 6) for a in np.linspace(0, math.tau, 12, False))
            spot = next((w for w in ways if fits(kind, *w)), None)
            if spot is None:
                assert kind not in keep, ('no cabe', kind, x, y)
                gone.append((kind, x, y))
                continue
            moved += spot != (x, y)
            out.append((kind, *spot, *flip))
            drawn.append((kind, *spot))
            if kind not in wet and kind not in free:
                taken.append(s.foot(kind, *spot))
        lost = [c for c in corners if not s.firm(c[0] - 14, c[0] + 14, c[1] - 8, c[1])]
        assert not lost, ('rincones sin suelo', lost)
        print('recolocados', moved, 'quitados', gone)
        for kind, x, y in [(q[0], q[1], q[2]) for q in out] + [(c, a, b) for a, b, c in solid]:
            if kind not in wet and not kind.startswith(SOFT):
                s.contact(kind, x, y)
        return out

    def contact(s, kind, x, y):
        """Mancha de contacto, y hierba alta al pie de los árboles."""
        tree = kind.startswith('tree')
        x0, x1, _, _ = s.foot(kind, x, y, 7 if tree else 16)
        rx = (x1 - x0) / 2 + (13 if tree else 4)
        d = np.hypot((s.X - (x0 + x1) / 2 - 2) / rx, (s.Y - y + 1) / min(13, max(4, rx * .42))) + .1 * s.N5
        for reach, dark in ((1, .8), (.68, .82)):
            on = (d < reach) & s.land
            s.img[on] = (s.img[on] * np.array([dark * .94, dark, min(1, dark * 1.06)])).astype(np.uint8)
        for q in range(9 if tree else 0):
            s.tuft(x + (q - 4) * 3 + s.rnd.uniform(-1, 1), y + 2 + 3 * math.sin(q / 8 * math.pi), s.rnd.uniform(4, 7))

    def edge(s, jetty, n=132):
        """Por dónde se anda: el borde, algo metido, con la punta del embarcadero (x, medio ancho, y)."""
        out, inner = [], s.k < .975
        for q in range(n):
            b = q / n * math.tau
            r = next(r for r in np.arange(1.3, .4, -.004) if inner[min(s.H - 1, max(0, int(s.RY * r * math.sin(b) + s.OY))), min(s.W - 1, max(0, int(s.RX * r * math.cos(b) + s.OX)))])
            x, y = s.RX * r * math.cos(b), s.RY * r * math.sin(b)
            if abs(x - jetty[0]) < jetty[1] + 4 and y > 0:
                continue
            if out and out[-1][0] > jetty[0] > x and y > 0:                               # se pasa por delante del embarcadero: cuatro esquinas a escuadra
                out += [(jetty[0] + jetty[1], y), (jetty[0] + jetty[1], jetty[2]), (jetty[0] - jetty[1], jetty[2]), (jetty[0] - jetty[1], y)]
            out.append((x, y))
        return out

    def save(s, name):
        Image.fromarray(s.img).save(os.path.join(ROOT, 'assets', 'world', name + '.png'), optimize=True)


def walls(name, *rings):
    segs = [c for ring in rings for p, q in zip(ring, ring[1:] + ring[:1]) for c in (*p, *q)]
    with open(os.path.join(ROOT, 'world', 'maps', name + '.tres'), 'w') as f:
        f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % ', '.join('%.1f' % c for c in segs))


PROP, FENCE = 'type="PackedScene" path="res://world/props/world_prop.tscn"', 'type="Script" path="res://world/props/fence_run.gd"'


def scene(name, props, fences, more, body):
    """<mapa>_props.tscn. more: recursos propios, del 3 en adelante; body: sus nodos."""
    with open(os.path.join(ROOT, 'world', 'maps', name + '_props.tscn'), 'w') as f:
        f.write('[gd_scene format=3]\n\n')
        for i, line in enumerate((PROP, FENCE, *more), 1):
            f.write('[ext_resource %s id="%d"]\n' % (line, i))
        f.write('\n[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
        for i, (kind, x, y, *flip) in enumerate(props):
            f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
        for i, (x, y, n, away) in enumerate(fences):
            f.write('\n[node name="Fence_%d" type="StaticBody2D" parent="."]\ny_sort_enabled = true\nposition = Vector2(%d, %d)\nscript = ExtResource("2")\nposts = %d\naway = %s\n' % (i, x, y, n, 'true' if away else 'false'))
        f.write(body)
