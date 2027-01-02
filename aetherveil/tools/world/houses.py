"""Casas de La Raíz Flotante: cabaña (3 niveles), establo (3) y molino, dibujadas como se construyen.

  python3 tools/world/houses.py      assets/world/props/{cabin_*, barn_*, mill}.png

Orden de obra, de abajo arriba: cimiento de piedra, tarima, pies derechos y carreras de madera, paño de cal, ventanas con su
alféizar, alero que da sombra, faldones de tejas sueltas, tablas de remate y cumbrera, y la chimenea al final. Un volumen grande
manda y los demás (porche, torre, ala) se le arriman; todo se apoya en algo. Luz arriba a la izquierda.
"""
import math
import os

import numpy as np
from PIL import Image

from garden import BELOW, GRASS, INK, LEAF, ROOT, WOOD, Pix, hx

SLATE = hx('#23202c #3a3a42 #55574f #6f7262 #8b8d76 #a8a98c')
CLAY = hx('#3a1a24 #6a2c30 #93443a #b55f45 #d2805a #ebaa7c')
DUSK = hx('#221c36 #3a3158 #534878 #6e6294 #8f82b0 #b7abce')
STRAW = hx('#4a2f20 #7a5228 #a87832 #cf9f46 #e8c468 #f8e49a')
BARN = hx('#341a20 #5c2a2c #80392f #a04e38 #bd6a48 #d8936a')
LIME = hx('#8c7462 #b79c80 #d8c19c #ecdab6 #f8ecd0')
STONE = hx('#2c2a36 #4b4954 #6c6a72 #8c8a8c #aeaba4 #cfcbbd')
SAND = hx('#4a4038 #7c6c58 #a8967a #cbb999 #e4d6b6 #f6ecd2')
GLASS = hx('#7a3c1c #e08a2c #ffc24c #ffe48a #fff8d4')
DARK = hx('#150e18 #251821 #36222a')
GOLD = hx('#7a4a18 #c8882c #ffd35c #fff2b0')
TRIM = list(LIME)                                                     # remates claros del establo: van con la madera
PLANK = list(WOOD)                                                    # paredes de tabla
ASHLAR = hx('#4a4664 #757094 #a09cbc #c6c2d8 #e4e0ee #faf8ff')
CAP = hx('#3e1428 #7a2236 #b23a3e #d85c48 #f08a62 #ffc08c')
FLESH = hx('#7c6456 #a88c72 #cfb594 #e8d6b2 #f8ecd0 #fffaea')
# Parte que se tiñe: 1 tejado, 2 paredes, 3 madera.
TAGS = {id(r): part for part, ramps in ((1, (SLATE, CLAY, DUSK, CAP)), (2, (LIME, BARN, PLANK, ASHLAR, FLESH)), (3, (WOOD, TRIM))) for r in ramps}


def chip(*n):
    """Azar fijo por pieza: misma teja, mismo tono."""
    h = 2166136261
    for v in n:
        h = ((h ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    return (h >> 9) % 97 / 97


class Build(Pix):
    """Lienzo que recuerda de qué está hecho cada píxel (TAGS), para que el juego pueda teñir tejado, paredes y madera (HomePaint)."""
    def __init__(s, w, h, seed=1):
        super().__init__(w, h, seed)
        s.tag = np.zeros((h, w), np.uint8)

    def dot(s, x, y, c, tag=0):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < s.w and 0 <= y < s.h:
            s.a[y, x], s.tag[y, x] = (*c, 255), tag

    def mask(s, below=BELOW):
        """Dos bits para la parte (1 tejado, 2 paredes, 3 madera) y seis para lo claro que es."""
        light = s.a[..., :3] @ np.array((.3, .59, .11))
        out = np.zeros((s.h + below - 1, s.w), np.uint8)
        for part in (1, 2, 3):
            on = s.tag == part
            if on.any():
                lo, hi = np.percentile(light[on], (1, 99))
                out[:s.h][on] = part * 64 + np.clip((light[on] - lo) / max(1, hi - lo) * 63, 0, 63).astype(np.uint8)
        return Image.fromarray(out)


def put(p, x, y, ramp, t):
    c = ramp[max(0, min(len(ramp) - 1, int(t)))]
    p.dot(x, y, c, TAGS.get(id(ramp), 0)) if isinstance(p, Build) else p.dot(x, y, c)


def box(p, x0, y0, x1, y1, c):
    for y in range(int(y0), int(y1)):
        for x in range(int(x0), int(x1)):
            p.dot(x, y, c)


def dim(p, x0, y0, x1, y1, k=.68):
    """Sombra arrojada sobre lo que ya está pintado."""
    for y in range(max(0, int(y0)), min(p.h, int(y1))):
        for x in range(max(0, int(x0)), min(p.w, int(x1))):
            if p.a[y, x, 3]:
                r, g, b = (int(v) for v in p.a[y, x, :3])
                p.a[y, x, :3] = (r * k, g * k, min(255, b * (k + .07)))


# ---------------------------------------------------------------- piezas de obra
def beam(p, x0, y0, x1, y1, ramp=WOOD, lit=0):
    """Viga o pie derecho: canto perfilado, arista clara, veta y clavos en los extremos."""
    x0, y0, x1, y1 = (int(v) for v in (x0, y0, x1, y1))
    lying = x1 - x0 > y1 - y0
    for y in range(y0, y1):
        for x in range(x0, x1):
            edge = x in (x0, x1 - 1) or y in (y0, y1 - 1)
            a, b = (y - y0, x) if lying else (x - x0, y)
            deep = (y1 - y0) if lying else (x1 - x0)
            t = 3 + lit + (a == 1) - (a >= deep - 2) - ((b * 3 + a * 11) % 23 < 2)
            p.dot(x, y, INK) if edge else put(p, x, y, ramp, t)


def slant(p, a, b, wide, ramp=WOOD, lit=0):
    """Tabla inclinada."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = math.hypot(dx, dy)
    for y in range(int(min(a[1], b[1]) - wide), int(max(a[1], b[1]) + wide) + 1):
        for x in range(int(min(a[0], b[0]) - wide), int(max(a[0], b[0]) + wide) + 1):
            u, v = ((x - a[0]) * dx + (y - a[1]) * dy) / long, (-(x - a[0]) * dy + (y - a[1]) * dx) / long
            if dx < 0:
                v = -v
            if -.5 <= u <= long + .5 and abs(v) <= wide / 2 + .9:
                if abs(v) > wide / 2 - .1:
                    p.dot(x, y, INK)
                else:
                    put(p, x, y, ramp, 3 + lit + (v < -wide * .16) - (v > wide * .24) - (int(u * 1.3) % 13 == 0))


def lime(p, x0, y0, x1, y1, shade=5):
    """Paño de cal: sombra del alero arriba, roces y una grieta aquí y allá."""
    for y in range(int(y0), int(y1)):
        for x in range(int(x0), int(x1)):
            t = 3 + (chip(x // 7, y // 4, 3) > .7) - (chip(x // 5, y // 3, 9) > .84) - (y > y1 - 4)
            put(p, x, y, LIME, 0 if y - y0 < 2 else 1 if y - y0 < shade else t)


def boards(p, x0, y0, x1, y1, ramp=WOOD, wide=6, shade=4, top=None):
    """Tablazón vertical; `top(x)` recorta por arriba si la pared acaba en pico."""
    for x in range(int(x0), int(x1)):
        k = int(x - x0) // wide
        for y in range(int(max(y0, top(x)) if top else y0), int(y1)):
            i = int(x - x0) % wide
            t = 3 - (chip(k, 1) > .6) + (i == 1) - 2 * (i == 0) - ((y * 5 + k * 17) % 29 < 2) - (y > y1 - 5)
            head = max(y0, top(x)) if top else y0
            put(p, x, y, ramp, t - 2 * (y - head < shade))


def stones(p, x0, y0, x1, y1, ramp=STONE, tall=7, seed=0, inside=None):
    """Mampostería: hiladas desiguales de piedras redondeadas, cada una con su luz, y musgo al pie."""
    row, y = 0, int(y1)
    while y > y0:
        h = tall - (row % 2)
        x = int(x0) - int(chip(row, seed) * 6)
        k = 0
        while x < x1:
            w = 7 + int(chip(row, k, seed) * 7)
            tone = 3 + (chip(row, k, seed + 5) > .62) - (chip(row, k, seed + 8) > .68)
            for j in range(h):
                for i in range(w):
                    px, py = x + i, y - h + j
                    if not (x0 <= px < x1 and py >= y0) or (inside and not inside(px, py)):
                        continue
                    gap = i == 0 or j == 0 or (i, j) in ((1, 1), (w - 1, 1), (1, h - 1), (w - 1, h - 1))
                    put(p, px, py, ramp, 0 if gap else tone + (j == 1 or i == 1) - (j == h - 1) - (i == w - 1))
            x, k = x + w, k + 1
        y, row = y - h, row + 1


def tile(ramp, course, slot, down, across, size, lit):
    """Una teja: sombra de la de encima, cuerpo con su tono y canto redondo que pisa la de abajo."""
    wide, deep = size
    k = chip(course, slot, 7)
    t = 3 + lit + (k > .76) - (k < .22)
    if across == 0 or down == deep - 1 or down == deep - 2 and across in (1, wide - 1):
        return 0 if down > 1 else 1
    return t - 2 * (down == 0) - (down == 1) + (down == deep - 3) * (across < wide * .6)


def front_roof(p, x0, x1, top, eave, ramp, size=(9, 8), flare=0):
    """Faldón que mira al frente: hiladas a lo ancho, cumbrera y tablas de remate a los lados."""
    wide, deep = size
    for y in range(int(top), int(eave)):
        grow = flare * (y - top) / (eave - top)
        course = int(eave - 1 - y) // deep
        down = deep - 1 - int(eave - 1 - y) % deep
        for x in range(int(x0 - grow), int(x1 + grow)):
            u = x - int(x0) + 90 + (course % 2) * (wide // 2)
            put(p, x, y, ramp, tile(ramp, course, u // wide, down, u % wide, size, int((eave - y) < deep) * -1 + (x < x0 + (x1 - x0) * .3) * (chip(course, u // wide, 2) > .6)))


def gable_roof(p, cx, hw, profile, deep, ramp, size=(9, 7)):
    """Tejado a dos aguas visto de frente: el perfil de la fachada se aleja hacia arriba. `profile(d)` da la altura a d píxeles del
    centro y `deep(d)` cuánto se ve hacia atrás. Las hiladas bajan hacia los lados."""
    wide, tall = size
    arc = [0.]
    for d in range(1, int(hw) + 2):
        arc.append(arc[-1] + math.hypot(1, profile(d) - profile(d - 1)))
    for side in (-1, 1):
        for d in range(0, int(hw) + 1):
            for j in range(int(deep(d))):
                course, down = int(arc[d]) // tall, int(arc[d]) % tall
                u = j + (course % 2) * (wide // 2)
                put(p, cx + side * d, profile(d) - j, ramp, tile(ramp, course + 40 * (side > 0), u // wide, down, u % wide, size, 1 if side < 0 else -1))


def barge(p, cx, hw, profile, wide=5, ramp=WOOD):
    """Tablas de remate por el borde de la fachada."""
    for side in (-1, 1):
        for d in range(0, int(hw) + 1):
            y = profile(d)
            steep = abs(profile(d) - profile(max(0, d - 1)))
            thick = int(wide + min(6, steep * 2.2))
            for j in range(-1, thick + 1):
                edge = j in (-1, thick) or d == int(hw)
                c = 3 + (j == 0) - (j > thick - 3) - (side > 0) - ((d * 7 + j) % 17 == 0)
                p.dot(cx + side * d, y + j, INK) if edge else put(p, cx + side * d, y + j, ramp, c)


def window(p, cx, y0, w, h, lit=True, box_=True, cross=True):
    """Marco, hojas de luz cálida, alféizar y macetero."""
    x0 = int(cx - w / 2)
    box(p, x0 - 3, y0 - 3, x0 + w + 3, y0 + h + 3, INK)
    for y in range(y0 - 2, y0 + h + 2):
        for x in range(x0 - 2, x0 + w + 2):
            put(p, x, y, WOOD, 4 if y == y0 - 2 or x == x0 - 2 else 3 if y < y0 else 2)
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            glass = cross and (x - x0 == w // 2 or y - y0 == h // 2)
            edge = y == y0 or x == x0
            k = 3 - (y - y0) * 2 // h + ((x - x0 + y - y0) % 7 < 2)
            put(p, x, y, GLASS if lit else STONE, 0 if glass or edge else k)
    beam(p, x0 - 4, y0 + h + 1, x0 + w + 4, y0 + h + 5, lit=1)
    if box_:
        planter(p, x0 - 3, y0 + h + 3, w + 6)


PETALS = hx('#ff8f9c #ffd35c #c6a2ff #ffffff #ff7a5a')


def planter(p, x0, y0, w, tall=5, lush=1.):
    beam(p, x0, y0, x0 + w, y0 + tall + 1)
    bloom(p, x0 + 1, y0 - 1, w - 2, lush)


def bloom(p, x0, y0, w, lush=1.):
    """Mata de flores apoyada en y0."""
    for i in range(int(w * 1.6 * lush)):
        x, up = x0 + chip(i, x0, 4) * w, chip(i, y0, 6) * 5 * lush
        put(p, x, y0 - up, LEAF, 2 + up / 2), put(p, x + 1, y0 - up, LEAF, 1 + up / 2)
    for i in range(int(w / 3.2 * lush) + 1):
        x, y = x0 + 1 + i * 3.2 / lush, y0 - 2 - chip(i, x0, y0) * 4 * lush
        c = PETALS[int(chip(i, y0, 8) * 5)]
        for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)):
            p.dot(x + a, y + b, c)
        p.dot(x + 1, y + 1, tuple(int(v * .76) for v in c))


def door(p, cx, y1, w=18, h=29, ramp=WOOD, arch=True, glow=True):
    x0, y0 = int(cx - w / 2), int(y1 - h)
    for y in range(y0 - 3, y1):
        for x in range(x0 - 3, x0 + w + 3):
            cut = lambda m: arch and math.hypot((x - cx + .5) / (w / 2 + m), (min(0, y - y0 - 6)) / (6. + m)) > 1
            if cut(3):
                continue
            inner = x0 <= x < x0 + w and y >= y0 and not cut(0)
            if inner:
                i = (x - x0) % 5
                put(p, x, y, ramp, 2 + (i == 1) - 2 * (i == 0) - (y - y0 < 4))
            else:
                put(p, x, y, STONE if arch else WOOD, 4 - (x > cx) - 3 * (x in (x0 - 3, x0 + w + 2) or y == y0 - 3))
    for y in (y0 + 9, y1 - 7):
        box(p, x0 + 1, y, x0 + w - 2, y + 2, STONE[1])
        box(p, x0 + 1, y, x0 + w - 2, y + 1, STONE[3])
    if glow:
        window(p, cx, y0 + 5 if arch else y0 + 4, 6, 5, box_=False, cross=False) if w > 20 else None
    box(p, x0 + w - 5, y1 - 15, x0 + w - 3, y1 - 12, GOLD[2])


def deck(p, x0, x1, y, drop=9, step=None):
    """Tarima sobre pies de piedra con aspas; `step` abre la escalera."""
    for x in range(x0, x1):
        for j in range(7):
            k = (x - x0) % 7
            put(p, x, y - 7 + j, WOOD, 1 if k == 0 else 4 - (j > 4) - (chip((x - x0) // 7, x0) > .6))
    beam(p, x0 - 1, y - 1, x1 + 1, y + 4, lit=1)
    box(p, x0 + 1, y + 4, x1 - 1, y + drop, DARK[1])
    n = max(2, round((x1 - x0) / 30))
    for i in range(n):
        a, b = x0 + 4 + (x1 - x0 - 8) * i / n, x0 + 4 + (x1 - x0 - 8) * (i + 1) / n
        p.line((a, y + 4), (b, y + drop - 1), WOOD[2], 2), p.line((b, y + 4), (a, y + drop - 1), WOOD[1], 2)
    for i in range(n + 1):
        x = x0 + (x1 - x0 - 8) * i / n
        stones(p, x, y + 3, x + 8, y + drop + 1, tall=6, seed=i)
    if step:
        for j in range(3):
            beam(p, step - 13 - j, y + 1 + j * 4, step + 14 + j, y + 6 + j * 4, lit=1 - (j == 2))


def rail(p, x0, x1, y, tall=13):
    """Barandilla de aspas."""
    n = max(1, round((x1 - x0) / 18))
    for i in range(n):
        a, b = x0 + 2 + (x1 - x0 - 4) * i / n, x0 + 2 + (x1 - x0 - 4) * (i + 1) / n
        p.line((a, y - tall + 4), (b, y - 2), INK, 3), p.line((b, y - tall + 4), (a, y - 2), INK, 3)
        p.line((a, y - tall + 4), (b, y - 2), WOOD[3]), p.line((b, y - tall + 4), (a, y - 2), WOOD[2])
    beam(p, x0, y - tall, x1, y - tall + 5, lit=1)


def chimney(p, cx, base, top, w, seed=3):
    """Maciza, con hombro, corona volada y boca negra."""
    stones(p, cx - w // 2, top + 6, cx + w // 2 + 1, base, tall=7, seed=seed)
    for y in range(top + 6, base):
        p.dot(cx - w // 2, y, INK), p.dot(cx + w // 2, y, INK)
    dim(p, cx + w // 4, top + 6, cx + w // 2, base, .78)
    beam(p, cx - w // 2 - 3, top, cx + w // 2 + 4, top + 8, STONE, 1)
    box(p, cx - w // 2 + 2, top + 1, cx + w // 2 - 1, top + 4, DARK[0])


def ivy(p, x, y, long, seed=0, lean=0):
    for i in range(long):
        cx = x + math.sin(i * .5 + seed) * 2 + lean * i
        for q in range(4):
            a, b = chip(i, q, seed) * 8 - 4, chip(q, i, seed + 3) * 4
            put(p, cx + a, y - i + b, LEAF, 1 + 4 * chip(i, q, 5) - (a > 1)), put(p, cx + a + 1, y - i + b, LEAF, 1 + 3 * chip(i, q, 5))


def lamp(p, x, y):
    """Farol colgado."""
    p.line((x, y - 4), (x, y), INK)
    box(p, x - 3, y, x + 4, y + 8, INK)
    box(p, x - 2, y + 1, x + 3, y + 7, GLASS[2]), box(p, x - 1, y + 2, x + 1, y + 5, GLASS[4])
    box(p, x - 4, y - 1, x + 5, y + 1, STONE[1])


def grass(p, x0, x1, y):
    """Hierba al pie: la casa nace del suelo, no está puesta encima."""
    for i in range(int((x1 - x0) / 2)):
        x = x0 + chip(i, x0, y) * (x1 - x0)
        p.blade(x, y, 3 + int(chip(i, 2, y) * 5), chip(i, 4, y) * 4 - 2, GRASS[1:5])


def round_wall(p, cx, base, top, r0, r1, ramp=STONE, seed=0):
    """Muro redondo, más estrecho arriba: sillares que se cierran hacia los bordes."""
    for y in range(int(top), int(base)):
        t = (base - y) / (base - top)
        r = r0 + (r1 - r0) * t
        for x in range(int(cx - r), int(cx + r) + 1):
            u = (x - cx) / (r + .6)
            sag = math.sqrt(max(0, 1 - u * u)) * 3
            v = base + 4 - y + sag
            row = int(v) // 8
            a = (math.asin(max(-1, min(1, u))) / math.pi + .5) * 7 + (row % 2) * .5 + chip(row, seed) * .3
            edge = int(v) % 8 == 0 or a % 1 < .09
            tone = 3.6 - 2.2 * max(0, u + .05) + (chip(row, int(a), seed) > .7) - (chip(row, int(a), seed + 2) > .75) + (int(v) % 8 == 7)
            put(p, x, y, ramp, 1 if edge else max(1, tone))


def cone(p, cx, top, eave, r, ramp, size=(9, 8)):
    """Chapitel: hiladas curvas que se abren hacia el alero."""
    for y in range(int(top), int(eave) + 7):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            for_r = (y - top) / (eave - top) * r
            u = (x - cx) / max(1., min(r, for_r) + .5)
            if abs(u) > 1 or y > eave + 6 * math.sqrt(max(0, 1 - ((x - cx) / (r + .5)) ** 2)):
                continue
            v = eave + 6 * math.sqrt(1 - u * u) * min(1, for_r / r) - y
            course, down = int(v) // size[1], size[1] - 1 - int(v) % size[1]
            n = max(4, int(min(r, for_r) * math.pi / size[0]))
            a = (math.asin(u) / math.pi + .5) * n + (course % 2) * .5
            put(p, x, y, ramp, tile(ramp, course, int(a), down, int(a % 1 * size[0]), size, 1 if u < -.35 else -1 if u > .45 else 0))


def finial(p, cx, top):
    for j, w in enumerate((0, 0, 1, 2, 3, 2, 1, 1, 2)):
        for x in range(-w, w + 1):
            put(p, cx + x, top - 9 + j, GOLD, 3 if x < 0 else 2 if x < 2 else 1)


# ---------------------------------------------------------------- el cuerpo de una casa
def body(p, x0, x1, base, wall, roof, ramp, over=7, plinth=11, bays=2, windows=(), skin=None):
    """Cuerpo con el tejado mirando al frente. Devuelve la altura del alero."""
    top = base - plinth - wall
    (skin or lime)(p, x0, top, x1, base - plinth)
    stones(p, x0 - 2, base - plinth, x1 + 2, base, tall=6, seed=x0)
    beam(p, x0 - 2, base - plinth - 2, x1 + 2, base - plinth + 3)
    for i in range(bays + 1):
        x = x0 + (x1 - x0 - 7) * i / bays
        beam(p, x, top, x + 7, base - plinth)
    for x, w, h in windows:
        window(p, x, top + 9, w, h)
    dim(p, x0, top, x1, top + 6, .6)
    front_roof(p, x0 - over, x1 + over, top - roof, top + 4, ramp, flare=2)
    for x in (x0 - over - 3, x1 + over - 2):
        beam(p, x, top - roof + 2, x + 6, top + 8)
    beam(p, x0 - over - 5, top - roof - 7, x1 + over + 5, top - roof + 1, lit=1)
    beam(p, x0 - over - 2, top - roof, x1 + over + 2, top - roof + 6, lit=-1)
    return top


def porch(p, cx, hw, base, eave, rise, back, ramp, face='lime', attic=True):
    """Tejadillo a dos aguas que sale del faldón, con sus tablas, tirante y pies derechos."""
    f = lambda d: eave - rise + d * rise / hw
    gable_roof(p, cx, hw, f, lambda d: max(5, back * (1 - d / hw) + 7), ramp)
    for d in range(-hw + 6, hw - 5):                                                     # el pico
        for y in range(int(f(abs(d))) + 4, eave - 1):
            put(p, cx + d, y, LIME if face == 'lime' else DARK, (1 if y - f(abs(d)) < 10 else 3 - (d > 4)) if face == 'lime' else 1)
    beam(p, cx - 2, eave - rise - back - 5, cx + 4, eave - rise + 3, lit=1)              # cumbrera que entra en el tejado
    beam(p, cx - 3, eave - rise + 7, cx + 4, eave - 2, lit=-1)
    if attic and rise > 26:
        window(p, cx + .5, eave - rise // 2 - 3, 7, 7, box_=False)
    barge(p, cx, hw, f)
    beam(p, cx - hw + 7, eave - 5, cx + hw - 6, eave + 1, lit=1)
    for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)):
        p.dot(cx + a, eave - rise + 2 + b, GOLD[1 + (a == b == 0)])


def posts(p, xs, y0, y1, wide=6):
    for x in xs:
        beam(p, x - wide // 2, y0, x + wide - wide // 2, y1, lit=1)


def nook(p, x0, x1, y0, y1):
    """Hueco en sombra bajo el porche: la tablazón del fondo."""
    boards(p, x0, y0, x1, y1, WOOD, 5, 9)
    dim(p, x0, y0, x1, y1, .62)


# ---------------------------------------------------------------- las casas
def cabin_1():
    """Refugio: una pieza, tejado de pizarra gastada y su porche."""
    p = Build(168, 142, 2)
    base = 128
    top = body(p, 28, 138, base, 27, 50, SLATE, windows=((50, 13, 9), (118, 13, 9)), bays=1)
    chimney(p, 130, 66, 14, 15)
    nook(p, 64, 104, top + 4, base - 1)
    door(p, 84, base - 2)
    porch(p, 84, 31, base, top + 4, 27, 26, SLATE)
    posts(p, (62, 106), top + 4, base + 1)
    lamp(p, 98, top + 9)
    deck(p, 54, 114, base, 9, 84)
    rail(p, 54, 68, base), rail(p, 101, 115, base)
    barrel(p, 41, base + 4)
    grass(p, 26, 54, base + 4), grass(p, 114, 142, base + 4)
    bloom(p, 118, base + 4, 20, 1.3)
    ivy(p, 31, base - 2, 26, 2)
    return p


def cabin_2():
    """Casa: dos ventanas por lado, buhardilla en el porche, chimenea de piedra hasta el suelo y jardinera."""
    p = Build(216, 172, 3)
    base = 158
    top = body(p, 28, 176, base, 30, 62, CLAY, bays=4, windows=((48, 12, 11), (157, 12, 11)))
    stones(p, 174, 92, 192, base, tall=8, seed=8), stones(p, 176, 82, 189, 92, tall=8, seed=8)
    for y in range(86, base):
        p.dot(192 if y > 91 else 189, y, INK)
    dim(p, 185, 82, 192, base, .76)
    chimney(p, 181, 90, 26, 17)
    nook(p, 76, 128, top + 4, base - 1)
    door(p, 102, base - 2, 20, 31)
    window(p, 84, top + 14, 6, 9, box_=False), window(p, 121, top + 14, 6, 9, box_=False)
    porch(p, 102, 40, base, top + 4, 37, 30, CLAY)
    posts(p, (73, 131), top + 4, base + 1)
    lamp(p, 79, top + 9), lamp(p, 125, top + 9)
    deck(p, 62, 142, base, 10, 102)
    rail(p, 62, 84, base), rail(p, 121, 143, base)
    planter(p, 148, base + 4, 52, 7, 1.7)
    barrel(p, 20, base + 6), barrel(p, 34, base + 8)
    grass(p, 44, 62, base + 8), grass(p, 142, 204, base + 12)
    ivy(p, 31, base - 4, 34, 2), ivy(p, 186, base - 6, 44, 5)
    return p


def cabin_3():
    """Casona: cuerpo grande, torre redonda de sillares con chapitel y un ala más baja. La torre sube; todo lo demás la acompaña."""
    p = Build(276, 214, 4)
    base = 200
    # ala derecha, por detrás y más baja
    body(p, 192, 250, base - 3, 26, 40, DUSK, bays=2, windows=((221, 20, 9),))
    top = body(p, 58, 196, base, 33, 68, DUSK, bays=4, windows=((84, 12, 12), (172, 12, 12)))
    chimney(p, 176, 92, 42, 17)
    # buhardillas
    for x in (88, 164):
        f = lambda d: 106 + d * 1.1
        gable_roof(p, x, 15, f, lambda d: max(4, 17 * (1 - d / 15) + 5), DUSK)
        box(p, x - 9, 118, x + 10, 134, INK), lime(p, x - 8, 116, x + 9, 133, 3)
        window(p, x + .5, 120, 8, 8, box_=False)
        barge(p, x, 15, f, 3)
    nook(p, 99, 157, top + 4, base - 1)
    door(p, 128, base - 2, 22, 33)
    window(p, 108, top + 15, 6, 10, box_=False), window(p, 149, top + 15, 6, 10, box_=False)
    porch(p, 128, 45, base, top + 4, 43, 34, DUSK)
    posts(p, (95, 161), top + 4, base + 1)
    lamp(p, 101, top + 9), lamp(p, 155, top + 9)
    # torre
    round_wall(p, 34, base + 3, 74, 25, 22, STONE, 4)
    for x0, y in ((9, base + 3), (11, 130)):
        for x in range(x0, 69 - x0):
            sag = math.sqrt(max(0, 1 - ((x - 34) / 25.5) ** 2)) * 3
            for j, t in enumerate((0, 5, 4, 2, 0)):
                put(p, x, y - 4 + j + sag, STONE, t - (x > 46) * (t > 1))
    window(p, 34, 92, 11, 14), window(p, 34, 144, 11, 14)
    dim(p, 8, 74, 60, 84, .62)
    cone(p, 34, 18, 72, 32, DUSK)
    finial(p, 34, 20)
    deck(p, 82, 174, base, 11, 128)
    rail(p, 82, 107, base), rail(p, 150, 175, base)
    planter(p, 196, base + 5, 50, 7, 1.7)
    barrel(p, 70, base + 8)
    grass(p, 8, 62, base + 8), grass(p, 176, 252, base + 12)
    ivy(p, 16, base, 58, 2), ivy(p, 247, base - 6, 34, 7), ivy(p, 52, base, 30, 9)
    return p


def barrel(p, cx, y):
    for j in range(17):
        w = 6 + (4 < j < 13)
        for i in range(-w, w + 1):
            t = 3 - (i > 2) - (i > 5) + (i < -2) - ((i + 20) % 4 == 0)
            hoop = j in (3, 4, 13, 14)
            p.dot(cx + i, y - j, INK) if abs(i) == w else put(p, cx + i, y - j, STONE if hoop else WOOD, t)
    for i in range(-6, 7):
        for j in range(-2, 3):
            if (i / 6.5) ** 2 + (j / 2.6) ** 2 <= 1:
                put(p, cx + i, y - 17 + j, WOOD, 1 if abs(i) > 4 or abs(j) > 1 else 0)


def gambrel(hw, top, eave):
    """Perfil de granero: suave arriba, casi a plomo abajo."""
    knee, drop = hw * .58, (eave - top) * .42
    return lambda d: top + d * drop / knee if d <= knee else top + drop + (d - knee) * (eave - top - drop) / (hw - knee)


def barn(level):
    """Establo: fachada de tablas bajo tejado quebrado, portón de dos hojas con la paja dentro y henil arriba."""
    hw, wall, deep = ((40, 30, 32), (52, 36, 42), (62, 42, 50))[level - 1]
    rise = int(hw * .92)
    wing = (0, 0, 30)[level - 1]
    w, h = hw * 2 + 34 + wing * 2, rise + wall + deep + 34
    p = Build(w, h, 7 + level)
    cx, base = w // 2, h - 8
    eave = base - wall + 6
    f = gambrel(hw, eave - rise, eave)
    roof = (SLATE, SLATE, CLAY)[level - 1]
    skin = (PLANK, BARN, BARN)[level - 1]
    for side in ((-1, 1) if wing else ()):                                                # cobertizos a los lados
        a = cx + side * (hw + wing // 2 + 2)
        boards(p, a - wing // 2 - 2, base - 26, a + wing // 2 + 2, base - 4, skin)
        stones(p, a - wing // 2 - 3, base - 5, a + wing // 2 + 3, base + 1, tall=6, seed=a)
        window(p, a, base - 19, 9, 7, box_=False)
        front_roof(p, a - wing // 2 - 5, a + wing // 2 + 5, base - 58, base - 24, roof, flare=2)
        beam(p, a - wing // 2 - 7, base - 61, a + wing // 2 + 7, base - 55, lit=1)
    boards(p, cx - hw + 5, 0, cx + hw - 4, base - 4, skin, 6, 11, lambda x: f(abs(x - cx)) + 2)
    gable_roof(p, cx, hw, f, lambda d: deep, roof)
    for side in (-1, 1):                                                                  # testero del fondo
        for d in range(hw + 1):
            p.dot(cx + side * d, f(d) - deep, INK), put(p, cx + side * d, f(d) - deep + 1, WOOD, 4), put(p, cx + side * d, f(d) - deep + 2, WOOD, 3)
    beam(p, cx - 2, eave - rise - deep - 1, cx + 4, eave - rise + 2, lit=1)
    stones(p, cx - hw + 3, base - 6, cx + hw - 2, base + 1, tall=6, seed=level)
    for x in (cx - hw + 5, cx + hw - 11):
        beam(p, x, eave + 2, x + 7, base - 5, lit=1)
    gate, tall = ((13, 25), (17, 30), (20, 35))[level - 1]
    for y in range(base - tall, base + 1):                                                # portón abierto, paja y penumbra
        for x in range(cx - gate, cx + gate + 1):
            deepness = (y - base + tall) / tall
            put(p, x, y, DARK, deepness * 2.4)
            if y > base - 5 - 5 * math.sqrt(max(0, 1 - ((x - cx + 3) / gate) ** 2)) - 3 * chip(x, 3):
                put(p, x, y, STRAW, 1 + 3 * chip(x // 2, y, 5) + (y < base - 8))
    beam(p, cx - gate - 5, base - tall - 5, cx + gate + 6, base - tall + 1, lit=1)
    for side in (-1, 1):
        x = cx + side * (gate + gate // 2 + 2)
        a, b = x - gate // 2 - 2, x + gate // 2 + 2
        boards(p, a, base - tall, b, base, skin, 5, 0)
        slant(p, (a + 1, base - 3), (b - 2, base - tall + 3), 4, TRIM), slant(p, (b - 2, base - 3), (a + 1, base - tall + 3), 4, TRIM)
        for c in ((a, base - tall, b, base - tall + 4), (a, base - 4, b, base), (a, base - tall, a + 4, base), (b - 4, base - tall, b, base)):
            beam(p, *c, TRIM)
    loft = eave - rise // 2 + 2                                                           # henil, con su viga de polea
    lw = (6, 8, 10)[level - 1]
    box(p, cx - lw - 1, loft - 9, cx + lw + 2, loft + 7, INK), box(p, cx - lw + 1, loft - 7, cx + lw, loft + 5, DARK[1])
    for x in range(cx - lw + 1, cx + lw):
        for y in range(loft - int(2 + 4 * chip(x, 8)), loft + 6):
            put(p, x, y, STRAW, 2 + 3 * chip(x, y))
    beam(p, cx - lw - 3, loft + 4, cx + lw + 4, loft + 9, TRIM)
    barge(p, cx, hw, f, 5, TRIM if level > 1 else WOOD)
    if level > 1:
        lamp(p, cx - gate - 8, base - tall + 2 - 10), lamp(p, cx + gate + 8, base - tall + 2 - 10)
    if level > 2:                                                                         # linterna con veleta
        y = eave - rise - deep // 2
        boards(p, cx - 7, y - 13, cx + 9, y + 4, TRIM, 4, 2), box(p, cx - 7, y - 13, cx - 6, y + 4, INK), box(p, cx + 8, y - 13, cx + 9, y + 4, INK)
        cone(p, cx + 1, y - 27, y - 14, 12, roof, (6, 5)), finial(p, cx + 1, y - 26)
    grass(p, cx - hw - wing, cx - gate * 2 - 4, base + 2), grass(p, cx + gate * 2 + 4, cx + hw + wing, base + 2)
    return p


def mill():
    """Molino: cuerpo de sillares claros que se estrecha, balconada y caperuza. Las aspas las mueve MillSails."""
    p = Build(104, 150, 9)
    cx, base = 52, 138
    round_wall(p, cx, base, 46, 32, 20, SAND, 6)
    for x in range(cx - 33, cx + 34):
        sag = math.sqrt(max(0, 1 - ((x - cx) / 33.5) ** 2)) * 5
        for j in range(9):
            k = (x + (j // 5) * 5) % 10
            put(p, x, base - 5 + j + sag, STONE, 0 if k == 0 or j in (0, 4, 8) else 3 + (j in (1, 5)) - (x > cx + 12))
    door(p, cx, base + 3, 18, 28)
    window(p, cx - 17, 84, 7, 9, box_=False), window(p, cx + 17, 84, 7, 9, box_=False)
    for x in range(cx - 27, cx + 28):                                                     # balconada sobre canes
        sag = math.sqrt(max(0, 1 - ((x - cx) / 27.5) ** 2)) * 4
        for j, t in enumerate((0, 5, 4, 3, 2, 0)):
            put(p, x, 74 + j + sag, WOOD, t - (x > cx + 12))
        if (x - cx) % 9 == 0:
            for j in range(5):
                put(p, x, 80 + j + sag, WOOD, 2 - (j > 3)), put(p, x + 1, 80 + j + sag, WOOD, 1)
            for j in range(9):
                put(p, x, 65 + j + sag, WOOD, 4), put(p, x + 1, 65 + j + sag, WOOD, 1)
        put(p, x, 64 + sag, WOOD, 5), put(p, x, 65 + sag, WOOD, 2)
    dim(p, cx - 24, 46, cx + 25, 54, .62)
    cone(p, cx, 8, 44, 28, CLAY)
    finial(p, cx, 10)
    grass(p, cx - 32, cx - 12, base + 8), grass(p, cx + 12, cx + 32, base + 8)
    bloom(p, cx - 34, base + 7, 16, 1.2), bloom(p, cx + 18, base + 7, 16, 1.2)
    return p


ALL = dict(cabin_1=cabin_1, cabin_2=cabin_2, cabin_3=cabin_3, barn_1=lambda: barn(1), barn_2=lambda: barn(2), mill=mill)


def save(names):
    """El dibujo y, al lado, su máscara para teñir (assets/world/masks)."""
    for name, draw in names.items():
        p = draw()
        im = p.image()
        im.save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
        p.mask().save(os.path.join(ROOT, 'assets', 'world', 'masks', name + '.png'), optimize=True)
        print(name, im.size)


if __name__ == '__main__':
    save(ALL)
