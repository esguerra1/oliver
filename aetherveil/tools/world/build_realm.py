"""Pinta los tres mapas de la segunda parte y calcula su colisión y sus objetos.

  python3 tools/world/build_realm.py mire|peaks|court [--look salida.png]

Cada mapa es una lista de salas (ROOMS) unidas por pasos (WAYS). Lo que queda fuera de ellos no se pisa, y en cada sitio es otra cosa:
agua negra en los pantanos, montaña y precipicio en las cumbres, vacío en la Corte. Las medidas del Santuario van a juego con RunDirector y Biomes.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
W, H, OX, OY = 1440, 2560, 720, 1180
WHO = next(q for q in sys.argv[1:] if q in ('mire', 'peaks', 'court'))
SEED = dict(mire=600, peaks=700, court=800)[WHO]
FILE = dict(mire='black_mire', peaks='frost_peaks', court='chaos_court')[WHO]
NAME = dict(mire='BlackMire', peaks='FrostPeaks', court='ChaosCourt')[WHO]
LAIR, TALL = (0, -710), 240
WIDE = dict(mire=330, peaks=330, court=360)[WHO]
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
X, Y = X - OX, Y - OY
RND = random.Random(SEED)
TAU = math.tau

# sala: (x, y, radio a lo ancho, a lo alto, suelo)     paso: (puntos, medio ancho, suelo)
ROOMS = dict(
    mire=((0, 1270, 160, 84, 'turba'), (0, 1040, 190, 92, 'turba'), (-430, 880, 185, 120, 'losa'), (430, 890, 165, 108, 'turba'), (0, 610, 255, 150, 'turba'), (-470, 200, 185, 132, 'losa'), (470, 200, 185, 132, 'turba'),
          (0, -40, 225, 130, 'espejo'), (0, -335, 185, 72, 'losa'), (*LAIR, WIDE, TALL, 'altar')),
    peaks=((0, 1270, 165, 84, 'nieve'), (0, 1000, 245, 120, 'nieve'), (-450, 820, 150, 92, 'nieve'), (440, 600, 160, 96, 'hielo'), (-450, 330, 185, 130, 'nieve'), (-10, 90, 235, 128, 'patio'), (470, 120, 180, 130, 'hielo'),
           (0, -150, 215, 92, 'patio'), (0, -335, 185, 72, 'patio'), (*LAIR, WIDE, TALL, 'celda')),
    court=((0, 1270, 165, 84, 'loza'), (-340, 1080, 180, 112, 'grove'), (340, 930, 180, 118, 'cinder'), (-370, 770, 180, 112, 'dunes'), (0, 560, 235, 132, 'sunken'), (455, 590, 150, 100, 'quartz'), (-465, 230, 185, 130, 'eclipse'), (465, 230, 185, 130, 'mire'),
           (0, 120, 150, 200, 'damero'), (0, -170, 235, 86, 'loza'), (0, -335, 185, 72, 'loza'), (*LAIR, WIDE, TALL, 'trono')))[WHO]
WAYS = dict(
    mire=((((0, 1270), (30, 1160), (0, 1040)), 44, 'tablas'), (((0, 1040), (-210, 1010), (-430, 880)), 42, 'tablas'), (((0, 1040), (210, 1000), (430, 890)), 42, 'tablas'), (((-430, 880), (-400, 720), (-180, 640), (0, 610)), 44, 'calzada'),
          (((430, 890), (400, 730), (180, 650), (0, 610)), 44, 'calzada'), (((0, 610), (-330, 520), (-500, 380), (-470, 200)), 44, 'tablas'), (((0, 610), (330, 520), (500, 380), (470, 200)), 44, 'tablas'), (((0, 610), (0, 300), (0, -40)), 46, 'calzada'),
          (((-470, 200), (-300, 60), (0, -40)), 42, 'tablas'), (((470, 200), (300, 60), (0, -40)), 42, 'tablas'), (((0, -40), (0, -335), (0, -520)), 46, 'calzada')),
    peaks=((((0, 1270), (0, 1000)), 52, 'pisada'), (((0, 1000), (-250, 930), (-450, 820)), 48, 'pisada'), (((-450, 820), (-230, 700), (20, 745), (240, 640), (440, 600)), 50, 'risco'), (((440, 600), (250, 470), (-20, 520), (-240, 400), (-450, 330)), 50, 'risco'),
           (((-450, 330), (-260, 170), (-10, 90)), 48, 'pisada'), (((-10, 90), (240, 60), (470, 120)), 48, 'pisada'), (((-10, 90), (0, -60), (0, -150)), 48, 'pisada'), (((0, -150), (0, -335), (0, -520)), 46, 'pisada')),
    court=((((0, 1270), (-130, 1180), (-340, 1080)), 40, 'puente'), (((-340, 1080), (0, 1040), (340, 930)), 40, 'puente'), (((340, 930), (0, 880), (-370, 770)), 40, 'puente'), (((-370, 770), (-210, 640), (0, 560)), 40, 'puente'), (((0, 560), (240, 600), (455, 590)), 40, 'puente'),
           (((0, 560), (-250, 470), (-420, 380), (-465, 230)), 40, 'puente'), (((0, 560), (230, 460), (420, 380), (465, 230)), 40, 'puente'), (((0, 560), (0, 300)), 44, 'puente'), (((0, 120), (0, -170), (0, -335)), 44, 'puente'), (((0, -335), (0, -520)), 46, 'escalera')))[WHO]


def hx(s):
    return np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in s.split()], np.float32)


def noise(cell, seed):
    """Ruido de valor suave, entre -1 y 1."""
    g = np.random.default_rng(seed + SEED).uniform(-1, 1, (H // cell + 3, W // cell + 3)).astype(np.float32)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32) / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


N5, N9, N16, N40, N90 = (noise(c, k) for k, c in enumerate((5, 9, 16, 40, 90)))
DUST = np.random.default_rng(SEED).random((H, W)).astype(np.float32)


def line(points):
    """Distancia a una quebrada y su rumbo en cada punto."""
    best, way, along, run = np.full((H, W), 1e9, np.float32), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32), 0.
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        dx, dy = bx - ax, by - ay
        q = math.hypot(dx, dy)
        t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (q * q), 0, 1)
        d = np.hypot(X - ax - t * dx, Y - ay - t * dy)
        m = d < best
        best[m], way[m], along[m] = d[m], math.atan2(dy, dx), (run + t * q)[m]
        run += q
    return best, way, along


def curved(points, n=10):
    """La misma quebrada con las esquinas redondeadas (Catmull-Rom)."""
    p = [points[0], *points, points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * ((2 * p[i][a]) + (p[i + 1][a] - p[i - 1][a]) * t + (2 * p[i - 1][a] - 5 * p[i][a] + 4 * p[i + 1][a] - p[i + 2][a]) * t * t + (3 * p[i][a] - p[i - 1][a] - 3 * p[i + 1][a] + p[i + 2][a]) * t ** 3) for a in (0, 1)))
    return out + [points[-1]]


rough = dict(mire=N40 * 13 + N16 * 7 + N9 * 3, peaks=N40 * 10 + N16 * 8 + N9 * 3, court=N16 * 5 + np.round(N40 * 2) * 5)[WHO]
dist, kind, way, along, rim = np.full((H, W), 1e9, np.float32), np.full((H, W), '', dtype='<U8'), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
for points, half, floor in WAYS:
    d, a, l = line(curved(points))
    d = d - half + rough * (.0 if floor in ('puente', 'escalera') else .45)
    m = d < dist
    dist[m], way[m], along[m], kind[m] = d[m], a[m], l[m], floor
for x, y, rx, ry, floor in ROOMS:
    k = np.hypot((X - x) / rx, (Y - y) / ry)
    d = (k - 1) * min(rx, ry) + (0 if floor in ('altar', 'celda', 'trono') else rough)
    m = ((d < dist) & ((d < 3) | (dist > 0))) | (d < -9)
    dist[m] = np.minimum(dist, d)[m] if floor != 'damero' else d[m]
    kind[m], rim[m] = floor, k[m]
inside = dist < 0
# la sala del jefe solo se toca con lo demás por su escalinata
lair_k = np.hypot((X - LAIR[0]) / WIDE, (Y - LAIR[1]) / TALL)
moat = (lair_k >= 1) & (lair_k < 1.0 + 26 / TALL) & (np.abs(X) > 46)
inside &= ~moat
SHALLOW = 24 if WHO == 'mire' else 0
wade = (dist < SHALLOW) & ~inside & ~moat & (lair_k > 1.12) & (Y > -400) if SHALLOW else np.zeros_like(inside)
for points, half, floor in WAYS:                      # los pasos que se abren y cierran no se pueden rodear por la orilla
    if floor == 'calzada':
        d = line(curved(points))[0]
        wade &= ~((d < half + 40) & (kind == 'calzada'))


def shift(mask, n):
    """Baja la máscara n píxeles."""
    out = np.zeros_like(mask)
    out[n:] = mask[:-n] if n > 0 else mask
    return out


def under(mask, depth):
    """Cuántos píxeles por debajo del borde sur queda cada punto (0 si no está debajo)."""
    out = np.zeros((H, W), np.int16)
    for n in range(depth, 0, -1):
        out[shift(mask, n) & ~mask] = n
    return out


def over(mask, tall):
    """Cuántos píxeles por encima del borde norte queda cada punto."""
    return under(mask[::-1], tall)[::-1]


def tone(v, ramp):
    return ramp[np.clip((v * len(ramp)).astype(int), 0, len(ramp) - 1)]


def put(img, mask, color):
    img[mask] = color[mask] if isinstance(color, np.ndarray) and color.ndim == 3 else color


def planks(img, m, ramp, size=11, gap=(0, 0)):
    """Tablones a lo ancho del paso."""
    row = np.floor(along / size).astype(int)
    edge = along % size
    shade = np.random.default_rng(5).random(4000)[np.abs(row) % 4000]
    img[m] = tone(.35 + .35 * shade + .18 * N5 + .1 * np.sin(np.hypot(X, Y) * .9), ramp)[m]
    put(img, m & (edge < 1.5), ramp[0])
    put(img, m & (edge >= 1.5) & (edge < 2.5), ramp[min(len(ramp) - 1, 3)] * 1.06)
    return row


def slabs(img, m, ramp, w=26, h=17, wear=.0):
    """Losas a soga, con desgaste y junta."""
    r = np.floor((Y + 2 * N16) / h).astype(int)
    x = X + (r % 2) * w * .5 + 2 * N16
    c = np.floor(x / w).astype(int)
    pick = np.random.default_rng(9).random((97, 89))[r % 97, c % 89]
    img[m] = tone(.22 + .42 * pick + .16 * N9 + .08 * N5, ramp)[m]
    fy, fx = (Y + 2 * N16) % h, x % w
    put(img, m & ((fy < 1.4) | (fx < 1.4)), ramp[0])
    put(img, m & (fy >= 1.4) & (fy < 2.5) & (fx > 1.4), ramp[-2])
    lost = m & (pick + .4 * N16 < wear)
    return pick, lost


def crack(img, m, seeds, color, light=None, wide=1.3, spread=.9):
    """Grietas: bordes de un mosaico de Voronoi deformado."""
    near, second = np.full((H, W), 1e9, np.float32), np.full((H, W), 1e9, np.float32)
    ys, xs = np.nonzero(m)
    if not len(ys):
        return near
    a, b, c, d = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    box = (slice(a, b), slice(c, d))
    for px, py in seeds:
        q = np.hypot(X[box] + 9 * N16[box] - px, (Y[box] + 9 * N9[box] - py) * 1.2)
        n, s = near[box], second[box]
        near[box], second[box] = np.minimum(n, q), np.where(q < n, n, np.minimum(s, q))
    e = second - near
    put(img, m & (e < wide), color)
    if light is not None:
        put(img, np.roll(m & (e < wide), 1, 0) & m & (e >= wide), light)
    return e


def dots(n, mask, gap=0):
    """Puntos al azar dentro de una máscara."""
    ys, xs = np.nonzero(mask)
    return [(int(xs[i]), int(ys[i])) for i in (RND.randrange(len(ys)) for _ in range(n))] if len(ys) else []


def stamp(img, x, y, rows, ramp):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != '.' and 0 <= y + j < H and 0 <= x + i < W:
                img[y + j, x + i] = ramp[int(c)]


TUFT = (('..3..', '.23.3', '12321', '.121.'), ('.3...', '.23.', '1232', '.11.'), ('3.2', '232', '121'))


# ------------------------------------------------------------------------------------------------ Pantanos de Éter Negro
def mire():
    img = np.zeros((H, W, 3), np.float32)
    deep = hx('#05080f #080d17 #0b1320 #101b2b #17273a #24394f')
    ripple = .22 + .20 * N90 + .13 * N40 + .10 * np.sin((Y + 5 * N40 + 2 * N9) * .42) * (.5 + .5 * N40)
    img[:] = tone(ripple, deep)
    # árboles hundidos y su reflejo: se ven bajo el agua, sin estar
    for k in range(150):
        x, y = RND.randrange(20, W - 20), RND.randrange(60, H - 60)
        if dist[y, x] < 70:
            continue
        t = RND.randrange(30, 90)
        for d in range(t):
            w = max(1, int(5 * (1 - d / t)))
            cx = int(x + 3 * math.sin(d * .25 + k))
            if y + d < H:
                img[y + d, max(0, cx - w):cx + w] = deep[1]
            if d % 15 == 9 and y + d < H:
                for q in range(int(18 * (1 - d / t))):
                    img[min(H - 1, y + d + q // 2), np.clip(cx + q * (1 if d % 2 else -1), 0, W - 1)] = deep[1]
    glint = (np.sin((Y + 9 * N40) * .55) > .93) & (DUST > .35) & (N16 > .18)
    put(img, glint, deep[4])
    put(img, glint & (N16 > .5), deep[5])
    for x, y in dots(520, dist > 30):                                       # nombres que aún flotan, a punto de apagarse
        n = RND.randrange(2, 6)
        img[y, x:x + n] = hx('#7c2a5e' if RND.random() < .7 else '#e85a9c')[0]
    # orilla que se vadea
    shallow = hx('#0c1a26 #122736 #1a3646 #284a58 #4a7480')
    img[wade] = tone(.35 + .22 * N16 + .16 * np.sin((Y + 4 * N16) * .6) - .012 * dist, shallow)[wade]
    put(img, wade & (np.abs(dist - 20) < 1.2), shallow[3])
    put(img, wade & (np.abs(dist - 12 + 2 * N9) < .8) & (DUST > .3), shallow[4])
    u = under(inside, 11)                                                   # la orilla: barro cortado y raíces
    bank = hx('#07090f #15131c #241d28 #3a2e36 #5a4848')
    put(img, u > 0, tone(.82 - u * .075 + .2 * N5, bank))
    put(img, (u == 11), bank[0])
    # suelos
    peat = hx('#15161f #1e1f29 #2a2833 #37323c #4a4248')
    moss = hx('#10241f #17352c #22493a #33644a #5a8c5e')
    wood = hx('#1a141c #33262a #4e3a38 #6c5146 #8e705a')
    slab = hx('#141c28 #1f2b39 #2d3c4b #3f5261 #5c7480 #86a0a4')
    m = inside & (kind == 'turba')
    img[m] = tone(.42 + .22 * N40 + .2 * N16 + .12 * N5, peat)[m]
    grow = (N40 + .6 * N16 + .5 * np.clip((dist + 46) / 40, 0, 1) > .34)
    put(img, m & grow, tone(.36 + .3 * N16 + .22 * N5, moss))
    put(img, m & grow & ~shift(grow, 2), moss[3])
    pool = m & (N40 - .5 * N16 < -.66) & (dist < -16)
    put(img, pool, tone(.4 + .2 * np.sin(Y * .7), deep))
    put(img, pool & ~shift(pool, 1), deep[5])
    m = inside & (kind == 'tablas')
    put(img, m, tone(.3 + .2 * N16, peat))
    board = m & (dist < -9)
    planks(img, board, wood, 10)
    put(img, board & (np.abs(dist + 12) < 1.3), wood[0])
    hole = board & (N16 + .4 * N9 > .72)
    put(img, hole, deep[1])
    m = inside & (kind == 'calzada')
    img[m] = tone(.3 + .2 * N16 + .12 * np.sin(Y * .6), shallow)[m]          # losas a ras de agua: se ve que aquí no siempre hubo suelo
    w = (np.floor(along / 24) % 2 * 13 + (dist if False else 0))
    step = m & (along % 24 > 3) & (dist < -7 + 3 * N9)
    pick, _ = slabs(img, step, slab, 30, 24)
    put(img, step & (N16 > .45), tone(.4 + .3 * N5, moss))
    m = inside & (kind == 'losa')
    pick, lost = slabs(img, m, slab, 30, 19, .22)
    put(img, lost, tone(.4 + .3 * N16 + .2 * N5, peat))
    put(img, m & (N16 + .7 * N40 > .5), tone(.38 + .3 * N16 + .2 * N5, moss))
    # El Espejo: un palmo de agua quieta con la luna dentro
    m = inside & (kind == 'espejo')
    img[m] = tone(.30 + .14 * N40 + .05 * np.sin(Y * .5 + 3 * N40), hx('#0a1220 #0f1b2c #16283c #203a50 #335268'))[m]
    for r in (60, 98, 140, 186):
        q = np.hypot(X, (Y + 40) * 1.55)
        put(img, m & (np.abs(q - r + 2 * N16) < .9), hx('#3c6078')[0])
    moon = m & (np.hypot(X - 20, (Y + 52) * 1.5) < 44 + 2 * np.sin(Y * 1.1))
    put(img, moon, tone(.66 + .2 * N16 - .08 * np.sin(Y * 1.2), hx('#5a2450 #8c3470 #d05a98 #ff9cc4 #ffd8e8')))
    put(img, m & (rim > .9), tone(.4 + .3 * N16 + .2 * N5, moss))
    # El Altar Ahogado
    m = inside & (kind == 'altar')
    cx, cy = X, (Y - LAIR[1]) * WIDE / TALL
    r, a = np.hypot(cx, cy), np.arctan2(cy, cx)
    ring = np.floor(r / 36).astype(int)
    cells = np.maximum(6, ring * 7)
    turn = (a / TAU + .5) * cells + ring * .37
    pick = np.random.default_rng(3).random((40, 200))[np.clip(ring, 0, 39), np.floor(turn).astype(int) % 200]
    sunk = pick + .5 * N40 < .30
    img[m] = tone(.2 + .5 * pick + .14 * N9, slab)[m]
    put(img, m & sunk, tone(.3 + .18 * N16 + .1 * np.sin(Y * .6), shallow))
    joint = (r % 36 < 1.8) | ((turn % 1) * TAU * r / cells < 1.8)
    put(img, m & joint, slab[0])
    put(img, m & ~sunk & ~joint & (r % 36 < 3.2), slab[-1])
    put(img, m & (N16 + .7 * N40 > .62) & (r > 90), tone(.38 + .3 * N16 + .2 * N5, moss))
    name = m & (np.abs(r - 234) < 11)                                       # el anillo de nombres; casi todos borrados
    put(img, name, hx('#0e0c16')[0])
    glyph = (((a / TAU + .5) * 96) % 1 > .3) & (np.abs(r - 234) < 7) & ((np.floor((r - 227) / 3.4) + np.floor(((a / TAU + .5) * 480))) % 3 != 0)
    lit = np.random.default_rng(8).random(96)[np.floor((a / TAU + .5) * 96).astype(int) % 96] > .62
    put(img, name & glyph, hx('#4a2c48')[0])
    put(img, name & glyph & lit, hx('#f0559a')[0])
    for q in (222, 246):
        put(img, m & (np.abs(r - q) < 1.5), hx('#7a9094')[0])
    eye = m & (r < 74)
    put(img, eye, tone(.30 + .1 * N40 + .05 * np.sin(Y * .5), hx('#04060c #070b15 #0b1422 #122034')))
    put(img, m & (np.abs(r - 74) < 3), hx('#a82c68')[0])
    put(img, m & (np.abs(r - 78) < 1.2), hx('#ff9cc4')[0])
    put(img, m & (rim > .965), hx('#131824')[0])
    put(img, m & (np.abs(rim - .96) < .006), hx('#66707c')[0])
    for x, y in dots(1500, inside & np.isin(kind, ('turba', 'losa')) & (dist < -8)):
        stamp(img, x, y, RND.choice(TUFT), moss[1:])
    for x, y in dots(170, inside & np.isin(kind, ('turba',)) & (dist < -14)):
        img[y, x:x + 2] = hx('#f0559a')[0]; img[y + 1, x] = hx('#ffd8e8')[0]
    return img


# ------------------------------------------------------------------------------------------------ Cumbres Escarchadas
def peaks():
    img = np.zeros((H, W, 3), np.float32)
    snow = hx('#3a4c74 #4f6590 #6c86ac #93aecb #bdd4e6 #e4f1f8')
    rock = hx('#0c101e #151c30 #222c46 #35435f #51617d #7d90a8')
    mist = hx('#070b18 #0c1324 #131d34 #1c2a48 #2a3d60')
    # el precipicio: a los lados del risco no hay montaña, hay aire
    void = (np.abs(Y - 615) < 200 + 30 * N40) | (Y < -395 + 8 * N16)
    img[:] = tone(.5 + .24 * N40 + .2 * N16 + .1 * N5, snow)
    drift = np.sin((Y * .8 + X * .35 + 26 * N40) * .11)                     # ventisqueros peinados por el viento
    img[:] = tone(.52 + .16 * drift + .2 * N40 + .07 * N5, snow)
    put(img, (drift > .82) & (drift < .9), snow[5])
    far = .30 + .34 * np.sin(Y * .018 + 1.8 * N90) * .5 + .22 * N90 + .06 * N16
    img[void] = tone(far, mist)[void]
    for k in range(26):                                                     # picos que asoman muy abajo
        px, py, pw = RND.randrange(-700, 700), RND.randrange(440, 800) if k % 2 else RND.randrange(-1150, -430), RND.randrange(40, 120)
        q = (Y - py) - np.abs(X - px) * 1.5 - 8 * N16
        m = void & (q > 0) & (q < pw) & (DUST > q / pw)
        put(img, m, mist[3])
        put(img, m & (q < 14) & (X < px), mist[4])
    edge = void & ~shift(void, 0) if False else void & (np.roll(~void, 3, 0))
    put(img, edge, rock[1])
    lip = ~void & np.roll(void, -3, 0)
    put(img, lip, snow[5])
    drop = under(~void, 54)
    put(img, (drop > 0) & void, tone(.72 - drop * .012 + .26 * np.sin(X * .35 + 3 * N16) * .5 + .2 * N9, rock))
    put(img, (drop > 50) & void & (DUST > .5), mist[2])
    # pared de montaña al norte de cada sala
    up = over(inside, 50) * ~void
    wall = up > 0
    strata = .5 + .2 * np.sin(X * .30 + 4 * N16) + .22 * N9 + .14 * np.sin(Y * .5 + 5 * N40) - .004 * (50 - up)
    put(img, wall, tone(strata, rock))
    put(img, wall & (up < 5), rock[0])
    put(img, wall & (up > 42 + 5 * N9), snow[5])
    put(img, wall & (up > 38 + 5 * N9) & (up <= 42 + 5 * N9), snow[2])
    ice = wall & (np.sin(X * .9 + 2 * N40) > .55) & (up > 30 + 10 * np.sin(X * .31)) & (up <= 40)
    put(img, ice, hx('#aadcee')[0])
    cliff = under(inside, 78) * void                                        # y precipicio al sur del risco
    put(img, cliff > 0, tone(.80 - cliff * .0105 + .24 * np.sin(X * .33 + 4 * N16) * .5 + .2 * N9, rock))
    put(img, (cliff > 0) & (cliff < 5), snow[4])
    put(img, (cliff > 66) & (DUST > .45), mist[2])
    side = ~inside & ~void & (dist < 9) & ~wall                             # a los lados, el corte de la nieve apilada
    put(img, side, tone(.46 + .3 * N9 - dist * .02, rock))
    put(img, side & (dist > 6), snow[5])
    # suelos
    m = inside
    img[m] = tone(.62 + .16 * N40 + .12 * N16 + .06 * N5, snow)[m]
    path = m & np.isin(kind, ('pisada', 'risco'))
    worn = np.clip((-dist - 10) / 14, 0, 1)
    img[path] = tone(.60 - .22 * worn + .14 * N16 + .08 * N5, snow)[path]
    steps = path & (np.abs(-dist - 34 - 5 * np.sign(np.sin(along * .22))) < 2.2) & (along % 14 < 5)
    put(img, steps, snow[1])
    put(img, np.roll(steps, 1, 0) & path & ~steps, snow[4])
    bare = m & (kind == 'risco') & (N16 + .5 * N9 > .44)
    put(img, bare, tone(.5 + .3 * N9, rock))
    put(img, bare & ~shift(bare, 1), rock[5])
    m = inside & (kind == 'hielo')
    icy = hx('#1c3c64 #2c5a88 #4a84ae #76b2d0 #a8dcec #e8fbff')
    lake = m & (dist < -20 + 6 * N16)
    img[lake] = tone(.40 + .18 * N40 + .1 * N16 + .16 * (np.sin((X - Y * 1.3 + 26 * N40) * .045) > .8), icy)[lake]
    pts = [(x, y) for cx, cy in ((440, 600), (470, 120)) for x, y in ((cx + RND.uniform(-170, 170), cy + RND.uniform(-120, 120)) for _ in range(15))]
    crack(img, lake, pts, icy[5], icy[1])
    put(img, lake & ~shift(lake, 3), icy[0])
    m = inside & (kind == 'patio')
    pave = m & (dist < -14 + 8 * N16)
    iron = hx('#111726 #1c2538 #2a374e #3c4c66 #566a86 #8096ae')
    slabs(img, pave, iron, 34, 22)
    put(img, pave & (N16 + .8 * N40 > .28), tone(.62 + .2 * N16 + .1 * N5, snow))
    # La Última Celda: una rueda de hierro clavada en el hielo
    m = inside & (kind == 'celda')
    cx, cy = X, (Y - LAIR[1]) * WIDE / TALL
    r, a = np.hypot(cx, cy), np.arctan2(cy, cx)
    img[m] = tone(.34 + .16 * N40 + .1 * N16 + .2 * (np.sin((X - Y * 1.2 + 30 * N40) * .03) > .86), icy)[m]
    pts = [(RND.uniform(-WIDE, WIDE), LAIR[1] + RND.uniform(-TALL, TALL)) for _ in range(46)]
    crack(img, m & (r < 210), pts, icy[5], icy[1])
    for q, w in ((214, 17), (96, 9), (322, 12)):
        b = m & (np.abs(r - q) < w)
        put(img, b, tone(.5 + .18 * N9 - (r - q) / w * .16, iron))
        put(img, m & (np.abs(r - q + w) < 1.6), iron[5]); put(img, m & (np.abs(r - q - w) < 1.6), iron[0])
        n = int(q / 9)
        rivet = b & (np.abs(((a / TAU + .5) * n) % 1 - .5) * TAU * q / n < 2.3) & (np.abs(r - q) < 2.3)
        put(img, rivet, iron[5])
    spoke = (np.abs(((a / TAU + .5) * 8) % 1 - .5) * TAU * r / 8 < 7) & (r > 104) & (r < 312) & (np.abs(r - 214) > 17)
    put(img, m & spoke, tone(.5 + .2 * N9, iron))
    put(img, m & spoke & (np.abs(((a / TAU + .5) * 8) % 1 - .5) * TAU * r / 8 > 5.4), iron[0])
    put(img, m & spoke & (r % 22 < 5), iron[4])
    tally = m & (np.abs(r - 268) < 9) & (((a / TAU + .5) * 200) % 1 < .34) & (((a / TAU + .5) * 40) % 1 < .82)      # rayas del recuento
    put(img, tally, hx('#d83a38')[0])
    put(img, m & (np.abs(r - 268) < 9) & (np.abs(((a / TAU + .5) * 40) % 1 - .38 - (r - 268) * .018) < .02), hx('#8c1424')[0])
    snowy = m & ((rim > .9 + .05 * N16) | ((N40 + .6 * N16 > .74) & (r > 118)))
    put(img, snowy, tone(.64 + .2 * N16 + .1 * N5, snow))
    put(img, snowy & ~shift(snowy, 2), snow[5])
    # la cuerda roja: el camino de Lyra, de poste en poste
    for k, (points, half, floor) in enumerate(WAYS[:5]):
        d, _, l = line([(x + 26 * math.sin(i * 1.3), y + 12 * math.cos(i)) for i, (x, y) in enumerate(curved(points, 14))])
        put(img, np.roll(inside & (d < 1.5), 2, 0) & inside, snow[1]); put(img, inside & (d < 1.5), hx('#a41e30')[0]); put(img, inside & (d < 1.5) & (l % 7 < 2), hx('#ff6a52')[0])
    for x, y in dots(900, ~inside & ~void & ~wall):
        img[y, x:x + RND.randrange(2, 7)] = snow[5]
    return img


# ------------------------------------------------------------------------------------------------ La Corte del Caos
def court():
    img = np.zeros((H, W, 3), np.float32)
    void = hx('#06040d #0a0715 #100b20 #18112e #241a42 #362658')
    img[:] = tone(.26 + .26 * N90 + .12 * N40, void)
    # una tela enorme, muy al fondo, a medio tejer
    weave = ((np.floor(X / 7) + np.floor(Y / 7)) % 2 == 0) & (N90 + .5 * N40 > .1)
    put(img, weave & (DUST > .12), tone(.40 + .26 * N90 + .1 * N40, void))
    for k in range(7):                                                      # aros de oro apagado, rotos
        cx, cy, q = RND.randrange(-650, 650), RND.randrange(-1000, 1300), RND.randrange(120, 340)
        r, a = np.hypot(X - cx, (Y - cy) * 1.5), np.arctan2(Y - cy, X - cx)
        put(img, (np.abs(r - q) < 1.6) & (np.sin(a * 2 + k) > -.55), hx('#4a3038')[0])
    for k in range(64):                                                     # hilos que cruzan el vacío de una isla a otra
        ax, ay, bx, by = RND.uniform(-760, 760), RND.uniform(-1180, 1380), RND.uniform(-760, 760), RND.uniform(-1180, 1380)
        n = int(math.hypot(bx - ax, by - ay))
        if n > 1100:
            continue
        t = np.linspace(0, 1, n * 2)
        xs, ys = (ax + (bx - ax) * t + OX).astype(int), (ay + (by - ay) * t + 46 * np.sin(np.pi * t) + OY).astype(int)
        ok = (xs >= 0) & (xs < W) & (ys >= 0) & (ys < H)
        img[ys[ok], xs[ok]] = hx('#8c1424' if k % 3 else '#4c0a1c')[0]
        if k % 5 == 0:
            img[np.clip(ys[ok] - 1, 0, H - 1), xs[ok]] = hx('#d83a38')[0]
    for x, y in dots(900, dist > 6):
        img[y, x] = hx(RND.choice(('#8c78a4', '#e8dcdc', '#ff6a52', '#5c4a76')))[0]
    china = hx('#3a2c48 #6c5a78 #a594a8 #d2c4cc #f0e6e4 #fffaf2')
    dark = hx('#120c1c #1e1530 #2e2146 #43325e #5f4a7c')
    for x, y in dots(260, dist > 46):                                       # añicos de loza a la deriva
        w = RND.randrange(3, 11)
        for j in range(w // 2 + 1):
            img[min(H - 1, y + j), x + j // 2:min(W, x + w - j)] = china[3 if j == 0 else 1]
    # lo que cuelga bajo cada isla: piedra rota y hebras
    jag = (26 + 20 * np.abs(np.sin(X * .045 + 3 * N90)) + 12 * np.abs(np.sin(X * .17)) + 6 * N5)
    solid = inside & ~np.isin(kind, ('puente', 'escalera'))
    u = under(solid, 64)
    put(img, (u > 0) & (u < jag) & ~inside, tone(.86 - u / jag * .8 + .16 * np.sin(X * .28 + 3 * N16) + .14 * N5, dark))
    put(img, (u > 0) & (u < 4) & ~inside, hx('#eab04a')[0]); put(img, (u >= 4) & (u < 6) & ~inside, hx('#6e3a1e')[0])
    hang = (u >= jag) & (u < 64) & (np.floor(X) % 9 == 0) & ~inside
    put(img, hang, hx('#a41e30')[0])
    u2 = under(inside & np.isin(kind, ('puente', 'escalera')), 7)
    put(img, (u2 > 0) & ~inside & (u == 0), tone(.8 - u2 * .1, hx('#2c0818 #4c0e24 #861a30 #be3038')))
    # trozos de mundos anteriores: se copian del mapa de verdad
    worlds = dict(grove=('whispering_grove', 0, -680), cinder=('cinder_moor', -490, -90), dunes=('lost_dunes', 0, -680), sunken=('sunken_sanctuary', 0, -680), quartz=('crystal_desert', 0, -680), eclipse=('eclipse_ruins', 0, 640), mire=('black_mire', -430, 880))
    for x, y, rx, ry, floor in ROOMS:
        if floor not in worlds:
            continue
        src, sx, sy = worlds[floor]
        old = np.asarray(Image.open(os.path.join(ROOT, 'assets', 'world', src + '_ground.png')).convert('RGB')).astype(np.float32)
        m = inside & (kind == floor) & (np.hypot((X - x) / rx, (Y - y) / ry) < 1.3)
        ys, xs = np.nonzero(m)
        img[m] = old[np.clip(ys - (y + OY) + sy + 1180, 0, old.shape[0] - 1), np.clip(xs - (x + OX) + sx + 720, 0, W - 1)]
    m = inside & (kind == 'loza')
    pick, lost = slabs(img, m, china, 38, 25)
    spots = [(RND.uniform(-240, 240), RND.uniform(y - 90, y + 90)) for y in (1270, -170, -335) for _ in range(11)]
    gold = hx('#6e3a1e #b06f2c #eab04a #fff0ae')
    crack(img, m, spots, gold[2], gold[0])
    # el damero: paños cosidos entre sí; algunos se hunden al compás
    m = inside & (kind == 'damero')
    gx, gy = np.floor((X + 20) / 40).astype(int), np.floor((Y + 20) / 40).astype(int)
    odd = (gx + gy) % 2 == 0
    img[m & odd] = tone(.56 + .16 * N9 + .1 * N5, china)[m & odd]
    img[m & ~odd] = tone(.5 + .2 * N9 + .1 * ((X + Y) % 4 < 2), hx('#3a0c1e #5c1428 #861a30 #a8283a'))[m & ~odd]
    ex, ey = (X + 20) % 40, (Y + 20) % 40
    put(img, m & ((ex < 1.5) | (ey < 1.5)), dark[0])
    put(img, m & (((np.abs(ex - 3) < 1) & (ey % 8 < 4)) | ((np.abs(ey - 3) < 1) & (ex % 8 < 4))), gold[2])
    # puentes de hilo trenzado
    m = inside & np.isin(kind, ('puente', 'escalera'))
    side = np.sin(way) * X - np.cos(way) * Y
    braid = np.sin(along * .42 + 2.2 * np.sin(side * .32))
    img[m] = tone(.5 + .3 * braid + .1 * N5, hx('#2c0818 #5c1226 #8c1c32 #be3038 #e85a4a'))[m]
    lane = m & (np.abs(dist + 9) < 2.4)
    put(img, lane, gold[2]); put(img, lane & (along % 9 < 3), gold[3]); put(img, m & (np.abs(dist + 12.4) < .9), dark[0])
    put(img, m & (dist > -3), hx('#2c0818')[0])
    step = m & (kind == 'escalera') & (dist < -14)
    put(img, step, tone(.85 - (Y % 12) * .05 + .1 * N9, china)); put(img, step & (Y % 12 < 1.5), gold[2]); put(img, step & (Y % 12 > 10.4), dark[1])
    # El salón del telar: un rosetón de loza cosido con oro, con doce pétalos de hilo
    m = inside & (kind == 'trono')
    cx, cy = X, (Y - LAIR[1]) * WIDE / TALL
    r, a = np.hypot(cx, cy), np.arctan2(cy, cx)
    img[m] = tone(.60 + .12 * N40 + .1 * N16 + .06 * N5, china)[m]
    petal = np.cos(a * 6)
    bloom = 148 + 74 * np.abs(petal) ** .7
    put(img, m & (r < bloom) & (r > 84), tone(.44 + .18 * N16 + .1 * ((r % 9) < 4) + .1 * np.abs(petal), hx('#3a0c1e #5c1428 #861a30 #b02c38 #d84a42')))
    put(img, m & (np.abs(r - bloom) < 2.6) & (r > 84), gold[2]); put(img, m & (np.abs(r - bloom + 4) < 1.1) & (r > 84), dark[1])
    vein = m & (r > 92) & (r < bloom - 10) & (np.abs(((a / TAU + .5) * 12) % 1 - .5) * TAU * r / 12 < 1.5)
    put(img, vein, gold[1])
    night = m & (r < 84)
    put(img, night, tone(.36 + .2 * N40 + .12 * N9, void)); put(img, night & (DUST > .988), china[5])
    put(img, m & (np.abs(r - 84) < 4.5), gold[2]); put(img, m & (np.abs(r - 84) < 1.2), gold[3]); put(img, m & (np.abs(r - 90) < 1.3), gold[0])
    needle = m & (r < 78) & (np.abs(((a / TAU + .5) * 12) % 1 - .5) * TAU * np.maximum(r, 1) / 12 < (78 - r) * .055)
    put(img, needle, hx('#b0b8c2')[0])
    spots = [(RND.uniform(-WIDE, WIDE), LAIR[1] + RND.uniform(-TALL, TALL)) for _ in range(30)]
    crack(img, m & (r > bloom + 8), spots, gold[2], gold[0])
    for q, w in ((330, 9),):
        band = m & (np.abs(r - q) < w)
        put(img, band, tone(.4 + .2 * N9, dark)); put(img, m & (np.abs(np.abs(r - q) - w) < 1.5), gold[2])
        put(img, band & (np.abs(r - q - 5 * np.sin(a * 48)) < 1.5), hx('#d83a38')[0]); put(img, band & (np.abs(r - q + 5 * np.sin(a * 48)) < 1.5), gold[1])
    put(img, m & (rim > .975), hx('#6c5a78')[0])
    return img


img = dict(mire=mire, peaks=peaks, court=court)[WHO]()
put(img, inside & (shift(~inside, 1)), img * .72)                            # el borde norte del suelo, en sombra
img = np.clip(img, 0, 255).astype(np.uint8)

# ------------------------------------------------------------------------------------------------ colisión
Q = 4
walk = (inside | wade)
free = walk[Q // 2::Q, Q // 2::Q].copy()


def grow(mask, n):
    for _ in range(n):
        mask = mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    return mask


def flood(free):
    seen, todo = np.zeros_like(free), [((ROOMS[0][1] + OY) // Q, (ROOMS[0][0] + OX) // Q)]
    seen[todo[0]] = True
    while todo:
        b, a = todo.pop()
        for c, d in ((b + 1, a), (b - 1, a), (b, a + 1), (b, a - 1)):
            if 0 <= c < free.shape[0] and 0 <= d < free.shape[1] and free[c, d] and not seen[c, d]:
                seen[c, d] = True
                todo.append((c, d))
    return seen


free &= grow(~grow(~free, 3), 3)
reach = flood(free)
for x, y, *_ in ROOMS:
    assert reach[(y + OY) // Q, (x + OX) // Q], 'no se llega a %d, %d' % (x, y)
shut = free.copy()
shut[(-456 + OY) // Q:(-436 + OY) // Q, (OX - 70) // Q:(OX + 70) // Q] = False
assert not flood(shut)[(LAIR[1] + OY) // Q, OX // Q], 'se entra al Santuario sin pasar por la puerta'


def contour(solid):
    """Marching squares sobre el borde suavizado: segmentos lisos, sin escalones donde engancharse."""
    f = solid.astype(float)
    for _ in range(2):
        f = (np.roll(f, 1, 0) + f * 2 + np.roll(f, -1, 0)) / 4
        f = (np.roll(f, 1, 1) + f * 2 + np.roll(f, -1, 1)) / 4
    segs = []
    for y in range(0, f.shape[0] - 2, 2):
        for x in range(0, f.shape[1] - 2, 2):
            q = [(x, y), (x + 2, y), (x + 2, y + 2), (x, y + 2)]
            v = [f[b, a] - .5 for a, b in q]
            cut = []
            for i in range(4):
                j = (i + 1) % 4
                if (v[i] < 0) != (v[j] < 0):
                    t = v[i] / (v[i] - v[j])
                    cut.append((q[i][0] + t * (q[j][0] - q[i][0]), q[i][1] + t * (q[j][1] - q[i][1])))
            for a, b in zip(cut[::2], cut[1::2]):
                segs += [a, b]
    return [((x + .5) * Q - OX, (y + .5) * Q - OY) for x, y in segs]


# ------------------------------------------------------------------------------------------------ objetos
# «objeto x y» (con - delante, mirando al otro lado). Lo que va fuera del suelo solo se mira.
SETS = dict(mire='''
name_post -92 1292, name_post 92 1292, wax_lamp -58 1214, wax_lamp 78 1214, name_boat -120 1330, ink_reeds 120 1326, ink_reeds_b -150 1246
willow_a -150 1090, drowned_root 140 1100, ink_lily -60 1120, mirror_mourner 96 1000, wax_lamp -40 975, ink_reeds 176 1040, name_post -120 990
mire_bell -430 850, stilt_hut_a -540 800, -stilt_hut_b -310 812, name_boat -500 975, wax_lamp -350 930, wax_lamp -520 912, mire_rock -572 920, ink_reeds_b -290 925, -name_post -470 810
willow_b 520 845, name_boat 395 950, drowned_root_b 350 850, mire_rock_b 540 940, ink_lily 470 975, wax_lamp 318 905, -ink_reeds 560 880
name_tree 0 540, willow_a -190 540, willow_b 190 540, wax_lamp -110 690, wax_lamp 110 690, drowned_root -170 690, drowned_root_b 175 690, mire_rock_b -70 742, ink_reeds 60 744, ink_reeds_b 226 620, ink_reeds -232 620
name_boat -560 130, name_boat -380 120, -name_boat -540 290, name_post -400 290, wax_lamp -595 210, wax_lamp -345 210, mire_rock -400 100, ink_reeds -520 92, -ink_reeds_b -430 318
willow_a 560 130, willow_b 380 130, willow_c 620 255, name_post 400 290, name_post 540 290, wax_lamp 345 210, wax_lamp 600 200, drowned_root 470 320, ink_lily 420 110
wax_lamp -160 28, wax_lamp 160 28, ink_lily -100 60, ink_lily 110 -120, ink_lily 40 62, ink_reeds -196 -50, ink_reeds_b 196 -50
name_post -140 -330, -name_post 140 -330, wax_lamp -72 -385, wax_lamp 72 -385, mirror_mourner -112 -372, -mirror_mourner 112 -372, drowned_root -150 -290, drowned_root_b 150 -290
name_tree 0 -962, willow_a -235 -900, willow_b 235 -900, mirror_mourner -300 -760, -mirror_mourner 300 -760, wax_lamp -306 -650, wax_lamp 306 -650, name_post -236 -560, -name_post 236 -560, wax_lamp -90 -500, wax_lamp 90 -500''', peaks='''
count_fire 54 1282, frost_cabin_a -116 1246, rope_post 108 1226, snow_rock_b -60 1326, snow_pine_a -176 1300, snow_pine_b 170 1284, rope_post -44 1164
frost_cabin_b -170 970, frost_cabin_a 166 966, -frost_cabin_b 30 918, hook_rack 210 1052, frozen_hand -176 1072, cell_lamp -70 1070, cell_lamp 82 1080, count_fire -40 1012, frost_cage 96 940, snow_rock_b 226 1000
rope_post -380 860, rope_post -520 812, frozen_hand -452 768, cell_lamp -560 850, snow_rock -410 752, ice_cluster_b -500 890
rope_post -232 682, rope_post 16 716, rope_post 244 612, ice_cluster_b -120 690, frozen_hand 130 728
ice_cluster 540 560, ice_cluster_b 380 552, rope_post 420 672, frozen_hand 520 660, cell_lamp 336 620, ice_cluster_b 580 630
rope_post 250 440, rope_post -20 492, rope_post -240 370, ice_cluster_b 120 500, frozen_hand -140 470
hook_rack -560 290, frost_cage -350 268, frost_cage -540 400, cell_lamp -600 350, cell_lamp -326 350, frozen_hand -400 420, snow_rock_b -620 300, count_fire -500 420
frost_cage -214 70, frost_cage 196 70, cell_lamp -120 180, cell_lamp 110 180, snow_rock_b -190 150, snow_rock_b 180 150
ice_cluster 560 70, ice_cluster 384 66, ice_cluster_b 620 140, frozen_hand 400 190, frozen_hand 560 200, cell_lamp 320 120, hook_rack 470 20, ice_cluster_b 500 226
cell_lamp -170 -190, cell_lamp 170 -190, frost_cage -184 -110, frost_cage 184 -110
cell_lamp -84 -385, cell_lamp 84 -385, frost_cage -140 -300, frost_cage 140 -300, cell_door -150 -372, cell_door 150 -372
cell_door 0 -972, cell_door -128 -958, cell_door 128 -958, cell_door -236 -908, cell_door 236 -908, cell_lamp -62 -946, cell_lamp 62 -946, cell_lamp -304 -780, cell_lamp 304 -780, frost_cage -316 -660, frost_cage 300 -660, cell_lamp -240 -552, cell_lamp 240 -552, cell_lamp -92 -500, cell_lamp 92 -500''', court='''
vow_candles -78 1236, vow_candles 78 1236, kintsugi_column -130 1266, kintsugi_column 130 1266, cut_threads -60 1330, cut_threads_b 70 1326, porcelain_mourner 116 1310, needle_pillar 30 1200
tree_coral -470 1040, tree_violet -230 1030, bush_flower -440 1130, mushroom_big -250 1130, crystal_aether -400 1020, needle_pillar -340 1020, fern -300 1158, cut_threads -420 1160, porcelain_headless -490 1100
brazier 210 920, brazier 470 920, rock_ash_big 440 860, crystal_ember 250 870, needle_pillar_b 340 860, pillar_ash_broken 240 990, mask_heap 440 1000, cut_threads_b 340 1020, anvil 400 850
palm -500 740, palm_b -250 720, faceless -430 700, urn -300 830, pillar_sand_broken -480 820, needle_pillar -370 700, bones -400 850, cut_threads -240 790
coral_red -170 500, coral_gold 170 500, pearl_lamp -200 590, pearl_lamp 200 590, pillar_sea -120 470, pillar_sea_broken 120 470, kelp -90 660, kelp_b 96 660, needle_pillar 64 462, porcelain_mourner -64 466, cut_threads_b 150 650, brain_coral -160 650
spire_violet 540 550, spire_cyan 370 540, mirror 455 510, crystal_violet 560 630, crystal_cyan 360 640, needle_pillar_b 450 520
marble_column -590 190, marble_column_broken -340 190, sun_lamp -560 300, sun_lamp -370 300, tree_dusk_a -600 270, sunflowers -400 110, sunflowers_b -540 110, porcelain_mourner -360 140, needle_pillar -465 120
willow_a 580 170, willow_b 350 170, wax_lamp 560 300, wax_lamp 370 300, mirror_mourner 590 250, ink_lily 420 110, drowned_root 540 110, porcelain_mourner_b 356 260, needle_pillar_b 465 116
porcelain_mourner -128 250, -porcelain_mourner_b 128 250, porcelain_headless -128 60, -porcelain_headless 128 60, vow_candles -132 160, vow_candles 132 160
torn_curtain -196 -160, torn_curtain_b 196 -160, vow_candles -120 -226, vow_candles 120 -226, mask_heap -170 -120, mask_heap 176 -116
kintsugi_column -130 -300, kintsugi_column 130 -300, kintsugi_column -130 -385, kintsugi_column 130 -385, vow_candles -76 -392, vow_candles 76 -392, porcelain_mourner -160 -340, -porcelain_mourner_b 160 -340
great_loom 0 -962, kintsugi_column -262 -890, kintsugi_column 262 -890, porcelain_mourner -338 -740, -porcelain_mourner_b 338 -740, kintsugi_column_broken -326 -640, kintsugi_column_broken 326 -640, vow_candles -246 -552, vow_candles 246 -552, vow_candles -300 -820, vow_candles 300 -820, mask_heap -96 -496, mask_heap 96 -496, porcelain_headless -190 -934, -porcelain_headless 190 -934''')[WHO]
MONOLITHS = dict(mire=(('monolith_names', -470, 146), ('monolith_names', 470, 146)), peaks=(('monolith_count', -450, 276), ('monolith_count', 470, 66)), court=(('monolith_vow', -465, 176), ('monolith_vow', 465, 176)))[WHO]
# lo que puebla lo que no se pisa: (objeto, alto), cada cuántos píxeles
WILD = dict(mire=((('willow_a', 170), ('willow_b', 170), ('willow_c', 170), ('drowned_root', 60), ('drowned_root_b', 60), ('ink_reeds', 50), ('ink_reeds_b', 50), ('stilt_hut_a', 140), ('mire_rock', 30), ('name_boat', 30), ('ink_lily', 14), ('ink_lily', 14), ('name_post', 70)), 98),
            peaks=((('snow_pine_a', 150), ('snow_pine_b', 150), ('snow_pine_a', 150), ('snow_rock', 46), ('snow_rock_b', 30), ('snow_pine_b', 150), ('rope_post', 66), ('frozen_hand', 30), ('ice_cluster', 60)), 74),
            court=((('needle_pillar', 170), ('needle_pillar_b', 170), ('kintsugi_column_broken', 60), ('porcelain_headless', 90)), 330))[WHO]


def place():
    out = [(k, x, y, False) for k, x, y in MONOLITHS]
    for entry in SETS.replace('\n', ',').split(','):
        if entry.strip():
            k, x, y = entry.split()
            out.append((k.lstrip('-'), int(x), int(y), k[0] == '-'))
    kinds, gap = WILD
    mine = []
    airy = (np.abs(Y - 615) < 235) | (Y < -360) if WHO == 'peaks' else np.zeros_like(inside)
    for _ in range(9000):
        k, tall = RND.choice(kinds)
        x, y = RND.randrange(24, W - 24), RND.randrange(tall + 4, H - 20)
        if dist[y, x] < SHALLOW + 20 or airy[y, x] or any(math.hypot(x - a, (y - b) * 1.5) < gap for a, b in mine):
            continue
        if WHO == 'court' and abs(x - OX) < 330 and y - OY < -820:
            continue
        if walk[max(0, y - tall):y, max(0, x - 46):x + 46].any() or (WHO == 'peaks' and walk[y:y + 62, max(0, x - 12):x + 12].any()):
            continue
        mine.append((x, y))
        out.append((k, x - OX, y - OY, RND.random() < .5))
    return out


def scene():
    M = dict(mire=('Color(1, 0.62, 0.82, 0.55)', 'Vector3(0.2, -1, 0)', 6, 20, ('Color(1, 0.5, 0.78, 0.9)', 'Color(0.6, 0.95, 0.85, 0.9)', 'Color(1, 0.5, 0.78, 0.9)')),
             peaks=('Color(0.92, 0.97, 1, 0.9)', 'Vector3(1, 0.35, 0)', 70, 150, ('Color(1, 0.6, 0.45, 0.9)', 'Color(0.7, 0.92, 1, 0.9)', 'Color(0.7, 0.92, 1, 0.9)')),
             court=('Color(1, 0.86, 0.6, 0.7)', 'Vector3(0.1, -1, 0)', 8, 26, ('Color(1, 0.8, 0.4, 0.9)', 'Color(1, 0.45, 0.4, 0.9)', 'Color(1, 0.8, 0.4, 0.9)')))[WHO]
    marks = dict(mire=dict(bell=(-430, 880), trees=(0, 610), west=(-470, 200), east=(470, 200), mirror=(0, -40)), peaks=dict(village=(0, 1000), ridge=(0, 615), west=(-450, 330), yard=(-10, 90), east=(470, 120), winches=(0, -150)),
                 court=dict(hub=(0, 560), west=(-465, 230), east=(465, 230), patchwork=(0, 120), spindles=(0, -170)))[WHO]
    lines = ['[gd_scene format=3]\n', '[ext_resource type="Script" path="res://world/maps/game_map.gd" id="1"]', '[ext_resource type="Texture2D" path="res://assets/world/%s_ground.png" id="2"]' % FILE]
    if WHO == 'mire':
        lines.append('[ext_resource type="Texture2D" path="res://assets/world/%s_hazard.png" id="3"]' % FILE)
    lines += ['[ext_resource type="Shape2D" path="res://world/maps/%s_walls.tres" id="5"]' % FILE, '[ext_resource type="Material" path="res://world/shaders/glow.tres" id="6"]', '[ext_resource type="Texture2D" path="res://assets/world/mote.png" id="7"]',
              '[ext_resource type="Texture2D" path="res://assets/weather/snow.png" id="8"]\n', '[sub_resource type="Curve" id="curve"]',
              '_data = [Vector2(0, 0), 0.0, 0.0, 0, 0, Vector2(0.3, 1), 0.0, 0.0, 0, 0, Vector2(0.7, 1), 0.0, 0.0, 0, 0, Vector2(1, 0), 0.0, 0.0, 0, 0]', 'point_count = 4\n', '[sub_resource type="CurveTexture" id="fade"]', 'curve = SubResource("curve")\n']
    air = '[sub_resource type="ParticleProcessMaterial" id="%s"]\nparticle_flag_disable_z = true\nemission_shape = 3\nemission_box_extents = Vector3(%s, 1)\ndirection = %s\nspread = %s\ninitial_velocity_min = %.1f\ninitial_velocity_max = %.1f\ngravity = Vector3(0, %s, 0)\n%scolor = %s\nalpha_curve = SubResource("fade")\n'
    lines.append(air % ('air', '330, 180', M[1], '24.0', M[2], M[3], '0', 'scale_min = 0.2\nscale_max = 0.55\nturbulence_enabled = true\nturbulence_noise_strength = 0.7\nturbulence_influence_min = 0.02\nturbulence_influence_max = 0.07\n', M[0]))
    for i in range(3):
        lines.append(air % ('m%d' % i, '190, 150', 'Vector3(0, -1, 0)', '50.0', 3, 12, '-2.5', '', M[4][i]))
    lines += ['[sub_resource type="RectangleShape2D" id="south"]\nsize = Vector2(1440, 24)\n', '[node name="%s" type="Node2D"]' % NAME, 'script = ExtResource("1")', 'bounds = Rect2(-720, -1180, 1440, 2534)', 'map_id = &"%s"' % WHO, 'music = &"explore_%s"' % WHO,
              'steps = &"%s"' % dict(mire='step_grass', peaks='step_sand', court='step')[WHO]]
    if WHO == 'mire':
        lines += ['hazard = &"water"', 'hazard_mask = ExtResource("3")']
    spots = dict(camp=(0, 1270), crossroads=(0, -335), sanctuary=LAIR, **marks)
    lines.append('landmarks = Dictionary[StringName, Vector2]({\n%s\n})\n' % ',\n'.join('&"%s": Vector2(%d, %d)' % (k, *v) for k, v in spots.items()))
    lines += ['[node name="Ground" type="Sprite2D" parent="."]\nposition = Vector2(-720, -1180)\ntexture = ExtResource("2")\ncentered = false\n', '[node name="Walls" type="StaticBody2D" parent="."]\ncollision_mask = 0\n',
              '[node name="Shape" type="CollisionShape2D" parent="Walls"]\nshape = ExtResource("5")\n', '[node name="South" type="CollisionShape2D" parent="Walls"]\nposition = Vector2(0, 1366)\nshape = SubResource("south")\n',
              '[node name="Air" type="GPUParticles2D" parent="."]\nz_index = 6\namount = %d\ntexture = ExtResource("8")\nlifetime = 4.5\npreprocess = 4.5\nvisibility_rect = Rect2(-420, -300, 840, 600)\nprocess_material = SubResource("air")\n' % (90 if WHO == 'peaks' else 46)]
    for i, at in enumerate((marks['west'], marks['east'], LAIR)):
        lines.append('[node name="Motes%d" type="GPUParticles2D" parent="."]\nz_index = 2\nmaterial = ExtResource("6")\nposition = Vector2(%d, %d)\namount = 34\ntexture = ExtResource("7")\nlifetime = 6.0\npreprocess = 6.0\nvisibility_rect = Rect2(-230, -210, 460, 420)\nprocess_material = SubResource("m%d")\n' % (i, *at, i))
    return '\n'.join(lines)


props = place()
if '--look' in sys.argv:                                                      # el mapa entero con sus objetos, para mirarlo de un vistazo
    look = Image.fromarray(img).convert('RGBA')
    for k, x, y, flip in sorted(props, key=lambda p: p[2]):
        p = Image.open(os.path.join(ROOT, 'assets', 'world', 'props', k + '.png')).convert('RGBA')
        p = p.transpose(Image.FLIP_LEFT_RIGHT) if flip else p
        look.alpha_composite(p, (max(0, x + OX - p.width // 2), max(0, y + OY + 26 - p.height)))
    look.convert('RGB').save(sys.argv[sys.argv.index('--look') + 1])
maps = os.path.join(ROOT, 'world', 'maps', FILE)
segments = contour(~reach)
with open(maps + '_walls.tres', 'w') as f:
    f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % ', '.join('%g, %g' % (round(x, 1), round(y, 1)) for x, y in segments))
with open(maps + '_props.tscn', 'w') as f:
    f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n\n[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
    for i, (k, x, y, flip) in enumerate(props):
        f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (k, i, x, y, k, 'flip = true\n' if flip else ''))
with open(maps + '.tscn', 'w') as f:
    f.write(scene())
Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', FILE + '_ground.png'), optimize=True)
if WHO == 'mire':
    pool = wade | (inside & (kind == 'espejo') & (rim < .9))
    hm = np.zeros((H // Q, W // Q, 4), np.uint8)
    hm[pool[Q // 2::Q, Q // 2::Q]] = 255
    Image.fromarray(hm).save(os.path.join(ROOT, 'assets', 'world', FILE + '_hazard.png'), optimize=True)
print(WHO, len(props), 'objetos', len(segments) // 2, 'segmentos de colisión')
