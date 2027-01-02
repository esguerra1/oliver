"""Armaduras por capas: lo que se ve puesto de verdad sobre cualquier raza.   python3 tools/characters/build_armor.py [--look out.png]

Una hoja por estilo (cuero, placas, regalía), con las mismas 360 poses que el cuerpo. Cada píxel guarda un número, no un color: la
pieza a la que pertenece (yelmo, hombreras, coraza, guantes, botas), su material (principal, segundo, remate, gema) y su tono. El juego pone los colores
de cada conjunto y deja transparente lo que no se lleva (entities/player/suit.gd), así que once conjuntos ocupan lo mismo que uno.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

import build_characters as B
import figure as F
from atlas import pack, trim
from build_characters import CELL, COLUMNS, FOOT, YAWS, Raster, add, mix

PIECES = ('helm', 'shoulders', 'chest', 'gloves', 'boots')
MATS, TONES, STEP = ('m', 's', 't', 'g'), 5, 21       # cada pieza ocupa 21 números: 4 materiales de 5 tonos y el contorno de fuera
for p, piece in enumerate(PIECES):
    for m, mat in enumerate(MATS):
        F.MAT[piece + mat] = [(200 + p, m * TONES + t, 9) for t in range(TONES)]
F.NAMES[:] = list(F.MAT)
TOP = 300                                             # las partes de una pieza p van de TOP + p * 40 en adelante


class Piece:
    """Pinta con los materiales y las partes de una sola pieza."""

    def __init__(self, R, J, y, p):
        self.R, self.J, self.y, self.name, self.base = R, J, y, PIECES[p], TOP + p * 40

    def ell(self, c, r, part, mat, bias=0., **k):
        mat = (self.name + mat[0], mat[1], self.name + mat[2]) if isinstance(mat, tuple) else self.name + mat
        self.R.ell(c, r, self.y, self.base + part, mat, bias, **k)

    def cap(self, a, b, ra, rb, part, mat, bias=0., **k):
        self.R.cap(a, b, ra, rb, self.y, self.base + part, self.name + mat, bias, **k)


SIDES = ((0, 1), (1, -1))                             # brazo y lado: el 0 es el izquierdo


def skirt(q, n, drop, flare, r0, r1, mat, bias, part, gap=0., wide=7.2):
    """Faldón de n tiras; gap deja el frente abierto."""
    hip, lean = mix(q.J['hip'], q.J['waist'], .4), math.sin(math.radians(q.J['lean'])) * 7
    for i in range(n):
        a = math.pi / 2 + gap + (i + .5) / n * (2 * math.pi - 2 * gap)
        x, z = wide * math.cos(a), (wide - .8) * math.sin(a)
        q.cap(add(hip, (x, 0, z)), add(hip, (x * flare, -drop * (1 - .16 * (i % 2)), z * flare - lean)), r0, r1, part + i % 2, mat, bias, n=8)


def belt(q, mat, gem, part, size=1.):
    c = mix(q.J['hip'], q.J['waist'], .5)
    for i in range(18):
        a = i / 18 * 2 * math.pi
        q.ell(add(c, (7.9 * math.cos(a), .8 * math.cos(a), 6.9 * math.sin(a))), (2.0, 1.7 * size, 2.0), part, mat, .8)
    q.ell(add(c, (0, 0, 8.3)), (2.6 * size, 2.5 * size, 1.5), part + 1, gem, 1.8)


# ---------------------------------------------------------------- cuero: viajeros, raíces, arena
def leather(R, J, y):
    h, c = J['head'], J['chest']
    q = Piece(R, J, y, 0)                             # capucha con antifaz de remate y broche
    face = lambda a, b, d: ~((d > .18) & (b < .42 - .22 * np.abs(a)) & (b > -.9) & (np.abs(a) < .82))
    q.ell(add(h, (0, .9, -.7)), (11.6, 11.0, 11.2), 0, 'm', .55, keep=face)
    rim = lambda a, b, d: (d > .05) & ((np.abs(b - (.44 - .22 * np.abs(a))) < .13) | ((np.abs(a) > .78) & (b < .4)))
    q.ell(add(h, (0, .9, -.5)), (12.0, 11.3, 11.6), 1, 't', .9, keep=rim)
    q.cap(add(h, (0, 6, -5)), add(h, (0, 2, -16)), 6.4, 1.2, 0, 'm', .3, n=10)
    q.ell(add(h, (0, 8.6, 9.0)), (2.1, 2.4, 1.6), 2, 'g', 2.)
    q = Piece(R, J, y, 1)
    for i, s in SIDES:                                # hombreras de cuero, en dos hojas
        sh = J['arm'][i][0]
        q.ell(add(sh, (s * 2.2, .6, 0)), (6.0, 4.4, 6.2), i * 4, 's', .5)
        q.ell(add(sh, (s * 1.6, 3.2, 0)), (6.4, 3.7, 6.6), i * 4 + 1, 'm', 1.)
        q.ell(add(sh, (s * 2.0, 1.5, 0)), (6.7, 1.1, 6.8), i * 4 + 2, 't', 1.)
        q.ell(add(sh, (s * 4.2, 4.6, 3.4)), (1.8, 1.8, 1.6), i * 4 + 3, 'g', 2.)
    q = Piece(R, J, y, 2)
    q.ell(add(c, (0, .8, .2)), (8.9, 7.0, 7.3), 0, 'm', .35)
    for s in (-1, 1):
        q.cap(add(c, (s * 6, 5.4, 4.6)), add(c, (-s * 4.6, -5.0, 6.4)), 1.25, 1.1, 2, 't', 1., n=14)
    q.ell(add(c, (0, .6, 7.9)), (2.1, 2.1, 1.3), 3, 'g', 2.)
    q.ell(J['waist'], (7.9, 5.0, 6.9), 9, 's', .4)
    skirt(q, 9, 9.5, 1.42, 3.5, 1.3, 's', .5, 4)
    q.cap(add(mix(J['hip'], J['waist'], .4), (0, 0, 7.2)), add(mix(J['hip'], J['waist'], .4), (0, -11.5, 9.4)), 2.9, 2.1, 6, 'm', .8, n=10)
    belt(q, 't', 'g', 8)
    q = Piece(R, J, y, 3)
    for i, s in SIDES:
        sh, e, w = J['arm'][i]
        q.cap(mix(e, w, .05), mix(e, w, .92), 3.7, 3.9, i * 4, 's', .7)
        for u in (.2, .62):
            q.ell(mix(e, w, u), (4.3, 1.0, 4.3), i * 4 + 1, 't', .9)
        q.ell(mix(e, w, 1.08), (3.7, 3.5, 3.7), i * 4 + 2, 'm', .9)
    q = Piece(R, J, y, 4)
    for i, (_, k, f, t) in enumerate(J['leg']):
        q.cap(mix(f, k, .72), f, 4.3, 3.6, i * 4, 's', .5)
        q.cap(f, add(t, (0, 0, 1.3)), 3.7, 3.3, i * 4 + 1, 'm', .6)
        q.ell(mix(f, k, .74), (4.9, 1.7, 4.9), i * 4 + 2, 't', .9)
        q.ell(mix(f, k, .22), (4.3, .9, 4.3), i * 4 + 2, 't', .8)


# ---------------------------------------------------------------- placas: fragua, sol, montaña
def plate(R, J, y):
    h, c = J['head'], J['chest']
    q = Piece(R, J, y, 0)                             # yelmo de media cara con cuernos y cresta
    gap = lambda a, b, d: ~((d > .2) & ((np.abs(a) < .78) & (b > -.42) & (b < .2) | (np.abs(a) < .2) & (b < -.2)))
    q.ell(add(h, (0, .8, -.3)), (11.4, 11.4, 11.0), 0, 'm', .7, keep=gap)
    brow = lambda a, b, d: (d > -.2) & (np.abs(b - .26) < .1)
    q.ell(add(h, (0, .8, -.2)), (12.0, 11.8, 11.6), 1, 't', 1.1, keep=brow)
    for s in (-1, 1):
        q.cap(add(h, (s * 9.4, 5.4, 0)), add(h, (s * 14.6, 9.5, -.5)), 2.9, 2.2, 3, 't', .9, n=8)
        q.cap(add(h, (s * 14.6, 9.5, -.5)), add(h, (s * 14.2, 17.5, -1)), 2.2, .6, 3, 't', 1.3, n=9)
    q.cap(add(h, (0, 10.4, 7)), add(h, (0, 12.2, -8)), 1.9, 1.6, 4, 't', 1., n=10)
    q.ell(add(h, (0, 7.2, 10.2)), (2.2, 2.4, 1.5), 5, 'g', 2.2)
    q = Piece(R, J, y, 1)
    for i, s in SIDES:                                # tres láminas y una punta
        sh = J['arm'][i][0]
        for n, (dx, dy, r) in enumerate(((3.9, -1.6, 6.4), (3.1, 1.2, 7.2), (2.2, 4.0, 7.4))):
            q.ell(add(sh, (s * dx, dy, 0)), (r, r * .58, r * .98), i * 8 + n, 's' if n == 0 else 'm', .5 + .3 * n)
            q.ell(add(sh, (s * (dx + .3), dy - 1.9, 0)), (r * 1.02, 1.0, r), i * 8 + 4, 't', .9)
        q.cap(add(sh, (s * 5, 6.4, 0)), add(sh, (s * 11.5, 13.5, -1)), 2.7, .6, i * 8 + 5, 't', 1.2, n=9)
        q.ell(add(sh, (s * 4.6, 4.0, 6.0)), (1.9, 1.9, 1.5), i * 8 + 6, 'g', 2.2)
    q = Piece(R, J, y, 2)
    q.ell(add(c, (0, .8, .2)), (9.4, 7.3, 7.7), 0, 'm', .5)
    for s in (-1, 1):                                 # peto partido, con su borde
        q.ell(add(c, (s * 4.0, 1.8, 4.4)), (4.5, 4.2, 4.2), 1 + (s > 0), 'm', .9)
    q.cap(add(c, (-6.2, 6.2, 4.6)), add(c, (6.2, 6.2, 4.6)), 1.3, 1.3, 3, 't', 1.1, n=14)
    q.ell(add(c, (0, -.2, 8.6)), (2.5, 2.8, 1.4), 4, 'g', 2.2)
    w = J['waist']
    for d in (1.2, -1.6):
        q.ell(add(w, (0, d, 0)), (7.9, 1.9, 7.0), 5, 's', .6)
    hip = mix(J['hip'], J['waist'], .4)
    for n, a in enumerate((28, 90, 152, 212, 270, 328)):                       # escarcelas
        a = math.radians(a)
        p = add(hip, (7.0 * math.cos(a), -.6, 6.3 * math.sin(a)))
        e = add(p, (2.9 * math.cos(a), -7.4, 2.6 * math.sin(a)))
        q.cap(p, e, 3.6, 3.1, 8 + n, 's' if n % 2 else 'm', .6, n=8)
        q.ell(add(e, (.3 * math.cos(a), -1.6, .3 * math.sin(a))), (3.2, 1.1, 3.2), 16, 't', .9)
    belt(q, 't', 'g', 18, 1.1)
    q = Piece(R, J, y, 3)
    for i, s in SIDES:
        sh, e, w = J['arm'][i]
        q.ell(e, (3.9, 3.6, 3.9), i * 6 + 3, 't', .8)
        q.cap(mix(e, w, .12), mix(e, w, .9), 3.9, 4.8, i * 6, 'm', .7)
        q.ell(mix(e, w, .74), (5.3, 1.2, 5.3), i * 6 + 1, 't', 1.)
        q.ell(mix(e, w, 1.1), (4.3, 4.0, 4.3), i * 6 + 2, 's', 1.)
        q.ell(add(mix(e, w, 1.05), (0, 1.0, 3.6)), (1.5, 1.5, 1.1), i * 6 + 4, 'g', 2.)
    q = Piece(R, J, y, 4)
    for i, (_, k, f, t) in enumerate(J['leg']):
        q.cap(mix(f, k, .8), f, 4.5, 3.9, i * 6, 'm', .5)
        q.ell(add(k, (0, .2, 1.7)), (4.3, 4.0, 3.8), i * 6 + 1, 't', .9)
        q.ell(add(k, (0, .6, 5.0)), (1.5, 1.5, 1.0), i * 6 + 2, 'g', 2.)
        q.cap(f, add(t, (0, 0, 1.8)), 4.0, 3.3, i * 6 + 3, 's', .7)
        q.ell(add(t, (0, -.2, 2.2)), (3.5, 2.5, 2.4), i * 6 + 4, 't', .7)
        q.ell(mix(f, k, .3), (4.6, 1.0, 4.6), i * 6 + 4, 't', .8)


# ---------------------------------------------------------------- regalía: cristal, mar, corte
def regal(R, J, y):
    h, c = J['head'], J['chest']
    q = Piece(R, J, y, 0)                             # diadema alta con alas y un aro de puntas tras la nuca
    q.ell(add(h, (0, 1.6, -1.2)), (11.0, 10.4, 10.8), 0, 'm', .6, keep=lambda a, b, d: (b > .34) | (d < -.12))
    q.ell(add(h, (0, 1.4, -.3)), (11.9, 11.0, 11.6), 1, 't', 1.2, keep=lambda a, b, d: (np.abs(b - .36) < .11) & (d > -.5))
    for s in (-1, 1):
        q.cap(add(h, (s * 10.2, 3, 2.4)), add(h, (s * 9.0, -6.5, 4.6)), 2.1, 1.0, 2, 't', .9, n=8)
        for a, b, r in (((9.6, 5, -1), (15.5, 14.5, -5), 2.5), ((9.8, 2.4, -2), (17.5, 7.5, -6), 2.1)):
            q.cap(add(h, (s * a[0], a[1], a[2])), add(h, (s * b[0], b[1], b[2])), r, .6, 3, 't', 1.2, n=9)
    for x, up in ((0, 18.5), (-4.6, 14.5), (4.6, 14.5)):
        q.cap(add(h, (x, 7.6, 6.8)), add(h, (x * 1.25, up, 4.4)), 1.9, .5, 4, 't', 1.3, n=8)
    q.ell(add(h, (0, 7.6, 10.0)), (2.4, 3.0, 1.6), 5, 'g', 2.4)
    q = Piece(R, J, y, 1)
    for i, s in SIDES:                                # alas de metal que suben del hombro
        sh = J['arm'][i][0]
        q.ell(add(sh, (s * 2.2, 1.8, 0)), (6.6, 4.6, 6.6), i * 8, 'm', .8)
        q.ell(add(sh, (s * 2.4, -.8, 0)), (6.9, 1.2, 6.8), i * 8 + 1, 't', 1.)
        for n, (x, up, z) in enumerate(((7.0, 14.5, -3.5), (10.5, 11.0, -2.5), (13.0, 6.6, -1.5))):
            q.cap(add(sh, (s * 3.2, 3.2, 0)), add(sh, (s * x, up, z)), 2.7, .5, i * 8 + 2 + n, 't' if n % 2 else 'm', 1.1, n=10)
        q.ell(add(sh, (s * 3.4, 3.4, 5.6)), (2.1, 2.3, 1.5), i * 8 + 6, 'g', 2.4)
    q = Piece(R, J, y, 2)
    q.ell(add(c, (0, .8, .2)), (8.9, 7.1, 7.3), 0, 'm', .45)
    for s in (-1, 1):
        q.cap(add(c, (s * 7.2, 5.6, 3.6)), add(c, (0, -3.0, 7.4)), 1.5, 1.2, 1, 't', 1.1, n=14)
    q.ell(add(c, (0, 1.2, 8.0)), (2.3, 3.4, 1.4), 2, 'g', 2.4)
    q.ell(J['waist'], (7.7, 5.0, 6.8), 9, 's', .5)
    skirt(q, 11, 14.5, 1.62, 3.3, 2.0, 's', .5, 4, gap=.42)                    # faldón largo, abierto delante
    hip = mix(J['hip'], J['waist'], .4)
    lean = math.sin(math.radians(J['lean'])) * 7
    for s in (-1, 1):
        q.cap(add(hip, (s * 3.2, 0, 6.6)), add(hip, (s * 6.4, -14.5, 10.0 - lean)), 1.5, 1.2, 6, 't', .9, n=12)
    belt(q, 't', 'g', 8)
    q = Piece(R, J, y, 3)
    for i, s in SIDES:
        sh, e, w = J['arm'][i]
        q.cap(mix(e, w, .0), mix(e, w, .92), 3.5, 4.0, i * 6, 's', .7)
        q.cap(mix(e, w, .55), add(mix(e, w, -.05), (s * 4.6, 2.0, -4.6)), 2.2, .5, i * 6 + 1, 't', 1.1, n=8)
        q.ell(mix(e, w, .84), (4.6, 1.1, 4.6), i * 6 + 2, 't', 1.)
        q.ell(mix(e, w, 1.1), (3.9, 3.7, 3.9), i * 6 + 3, 'm', 1.)
    q = Piece(R, J, y, 4)
    for i, (_, k, f, t) in enumerate(J['leg']):
        q.cap(mix(f, k, .95), f, 4.3, 3.5, i * 6, 's', .6)
        q.cap(f, add(t, (0, 0, 2.6)), 3.5, 2.6, i * 6 + 1, 'm', .7)
        q.cap(mix(f, k, .8), add(mix(f, k, 1.25), (0, 1, 3.4)), 2.6, .7, i * 6 + 2, 't', 1.1, n=7)
        q.cap(add(mix(f, k, .7), (0, 0, 3.6)), add(f, (0, 1, 3.4)), 1.0, .9, i * 6 + 3, 't', 1., n=8)


STYLES = dict(leather=leather, plate=plate, regal=regal)
# Cada conjunto: su estilo y sus cuatro colores (principal, segundo, remate, gema). La capa usa el principal y el remate.
LOOKS = dict(
    plain=('leather', '#7d7488', '#4b4252', '#b9a98c', '#d8d2e4'),
    bark=('leather', '#5c7a3a', '#6b4630', '#c49a5a', '#8ff5e4'),
    ash=('plate', '#4a3a42', '#2c2430', '#ff8a3d', '#ffe27a'),
    salt=('regal', '#2f7f9a', '#1d3e5e', '#e6f6f2', '#7ff2ea'),
    sand=('leather', '#c98a4a', '#5a3550', '#f2d9a0', '#4fd0c8'),
    quartz=('regal', '#7a55c8', '#2f2a5e', '#d8c8ff', '#ff9ae0'),
    dawn=('plate', '#e8dcc4', '#8a5a78', '#ffc84a', '#fff3b0'),
    veil=('leather', '#3a3f7e', '#201d40', '#9fb4e8', '#c084fc'),
    eclipse=('plate', '#8f2f2a', '#2a2034', '#f2b93a', '#fff0a0'),
    mire=('leather', '#4f6a68', '#3a3230', '#d9cfa4', '#9df06a'),
    peaks=('plate', '#8796ac', '#3a3f58', '#c0453f', '#dff4ff'),
    court=('regal', '#b0233f', '#34152e', '#f2c96a', '#ff6a7e'))


def cell(put, J, yaw):
    """Los números de la armadura que el cuerpo no tapa, con su contorno."""
    y = math.radians(yaw)
    R = Raster()
    F.body(R, J, yaw)
    put(R, J, y)
    B.grade(R)
    o, part, ring = R.draw()
    mine = part >= TOP
    out = np.zeros((CELL, CELL), np.uint8)
    rgb = o[..., :3].astype(int)
    mine &= rgb[..., 0] >= 200
    out[mine] = (1 + (rgb[..., 0] - 200) * STEP + rgb[..., 1])[mine]
    for d in F.NEAR4:                                                           # fuera de la silueta, un píxel de tinta
        near = F.roll(np.where(mine, (part - TOP) // 40 + 1, 0), d)
        edge = ring & (near > 0) & (out == 0)
        out[edge] = (near * STEP)[edge]
    return out


def sheet(name):
    put, cells, cut = STYLES[name], [], []
    for yaw in YAWS:
        poses = list(B.columns(yaw))
        assert len(poses) == COLUMNS
        for c, J in enumerate(poses):
            q = cell(put, J, yaw)
            (piece, x, y), edge = trim(np.stack([q * 0, q * 0, q, (q > 0) * 255], -1).astype(np.uint8), FOOT)
            cells.append((piece, x, y))
            cut += [(yaw, c)] * int(edge)
    if cut:
        print('  CORTADO', name, cut)
    sheet_, spots = pack([c[0] for c in cells], 1024)
    path = os.path.normpath(os.path.join(B.ASSETS, 'characters', 'armor', name + '.png'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(sheet_[..., 2], 'L').save(path, optimize=True)
    print(os.path.relpath(path), '%d x %d' % sheet_.shape[1::-1], '%d KB' % (os.path.getsize(path) / 1024))
    return name, [v for i, (q, x, y) in enumerate(cells) for v in (*spots[i], q.shape[1], q.shape[0], x, y)]


def ramp(h):
    """Como Appearance.ramp."""
    c = np.array(F.hx(h), float)
    dark, warm = np.array([42, 23, 70.]), np.array([255, 253, 240.])
    lerp = lambda a, b, t: a + (b - a) * t
    return [lerp(c * .66, dark, .22), lerp(c * .86, dark, .1), c, lerp(c, warm, .45), lerp(c * .45, dark, .35)]


def paint(q, colors):
    """Una casilla con sus colores, para mirarla aquí sin abrir el juego."""
    table = np.zeros((256, 4), np.uint8)
    for p in range(len(PIECES)):
        tones = [t for h in colors for t in ramp(h)] + [np.array(F.INK, float)]
        for i, t in enumerate(tones):
            table[1 + p * STEP + i] = [*np.clip(t, 0, 255), 255]
    return table[q]


def look(path):
    """Las cuatro razas con cada estilo, de frente, de lado y de espaldas."""
    colors = dict(leather=('#5c7a3a', '#6b4630', '#c49a5a', '#8ff5e4'), plate=('#8f2f2a', '#3b3446', '#efc55a', '#ffe27a'), regal=('#a3264c', '#3a1838', '#f2c96a', '#ff6a7e'))
    out = Image.new('RGBA', (1810, 1512), (70, 76, 84, 255))
    for r, race in enumerate(B.RACES):
        wear, skin, under, _ = B.RACES[race]
        F.MAT['skin'], F.MAT['teal'] = [F.hx(c) for c in skin.split()], F.MAT[under]
        for s, style in enumerate(STYLES):
            for k, (yaw, pose) in enumerate(((0, 8), (45, 11), (90, 2), (135, 8), (180, 8))):
                J = list(B.columns(yaw))[pose]
                im = Image.fromarray(B.race_cell(wear)(J, yaw))
                im.alpha_composite(Image.fromarray(paint(cell(STYLES[style], J, yaw), colors[style])))
                im = im.crop((32, 24, 92, 108)).resize((180, 252), Image.NEAREST)
                out.alpha_composite(im, (k * 180 + (r % 2) * 910, (s * 2 + r // 2) * 252))
    out.save(path)


if __name__ == '__main__':
    if '--look' in sys.argv:
        look(sys.argv[sys.argv.index('--look') + 1])
        sys.exit()
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor() as pool:
        tables = dict(pool.map(sheet, STYLES))
    body = '\n'.join('\t&"%s": PackedInt32Array([%s]),' % (n, ', '.join(map(str, t))) for n, t in tables.items())
    looks = '\n'.join('\t&"%s": [&"%s", "%s"],' % (k, v[0], '", "'.join(v[1:])) for k, v in LOOKS.items())
    open(os.path.join(B.ASSETS, '..', 'entities', 'player', 'armor_frames.gd'), 'w').write(f'''class_name ArmorFrames
## Lo escribe tools/characters/build_armor.py; no editar a mano. Dónde está cada dibujo de cada estilo de armadura en su hoja.
## Mismo orden y medidas que CharacterFrames.

## Cada conjunto: estilo y colores (principal, segundo, remate, gema).
const LOOKS: Dictionary[StringName, Array] = {{
{looks}
}}
static var AT: Dictionary[StringName, PackedInt32Array] = {{
{body}
}}
''')
