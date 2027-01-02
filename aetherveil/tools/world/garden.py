"""Jardín a mano: vallas, cultivos planta por planta, árboles redondos de hojas, flores y matas de La Raíz Flotante.

  python3 tools/world/garden.py      assets/world/props/{crop_*, tree_*, rail_*...}.png

Aquí no hay volumen calculado como en build_props.py: son píxeles puestos uno a uno con rampas cortas, luz arriba a la izquierda y
contorno oscuro. build_island.py usa las mismas piezas para pintar el suelo.
"""
import math
import os
import random

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
BELOW = 26                                                            # píxeles vacíos bajo la base, como WorldProp.BELOW
hx = lambda s: [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in s.split()]
INK = hx('#1d1420')[0]
GRASS = hx('#24503a #33693a #4a8240 #689f48 #93c25a #c4e07c')
WOOD = hx('#3a2426 #5e3a2e #84543a #ab7648 #d3a468 #f0cf94')
LEAF = hx('#163a34 #235440 #357544 #55994a #86c25a #c0e67e')


class Pix:
    """Lienzo pequeño: se pinta encima, y al final se perfila."""
    def __init__(s, w, h, seed=1):
        s.w, s.h, s.a = w, h, np.zeros((h, w, 4), np.uint8)
        s.rng = random.Random(seed)

    def dot(s, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < s.w and 0 <= y < s.h:
            s.a[y, x] = (*c, 255)

    def line(s, a, b, c, wide=1):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)) * 2
        for i in range(n + 1):
            t = i / n
            for k in range(wide):
                s.dot(a[0] + (b[0] - a[0]) * t + k, a[1] + (b[1] - a[1]) * t, c)

    def blade(s, x, y, tall, lean, ramp, wide=1):
        """Hoja que sube y se dobla: oscura abajo, clara en la punta."""
        for i in range(tall):
            t = i / max(1, tall - 1)
            c = ramp[min(len(ramp) - 1, int(t * len(ramp)))]
            for k in range(wide if t < .7 else 1):
                s.dot(x + lean * t * t + k, y - i, c)

    def ball(s, cx, cy, rx, ry, ramp, top=1.):
        """Bola con cuatro o cinco tonos y luz arriba a la izquierda."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                u, v = (x - cx) / rx, (y - cy) / ry
                if u * u + v * v <= 1:
                    z = math.sqrt(max(0, 1 - u * u - v * v))
                    k = (-.5 * u - .62 * v + .6 * z) * top
                    s.dot(x, y, ramp[max(0, min(len(ramp) - 1, int((k + .55) / 1.5 * len(ramp))))])

    def image(s, below=BELOW, ink=INK):
        """Contorno por fuera y margen bajo la base."""
        on = s.a[..., 3] > 0
        near = np.zeros_like(on)
        near[1:] |= on[:-1]; near[:-1] |= on[1:]; near[:, 1:] |= on[:, :-1]; near[:, :-1] |= on[:, 1:]
        s.a[near & ~on] = (*ink, 255)
        out = np.zeros((s.h + below - 1, s.w, 4), np.uint8)
        out[:s.h] = s.a
        return Image.fromarray(out)


# ---------------------------------------------------------------- vallas
POST = 24                                                             # cada cuánto hay un poste


def post(p, x, y, tall=21):
    """Poste redondo con la testa clara."""
    for j in range(tall):
        for i, t in enumerate((1, 3, 3, 2, 2, 1, 1)):
            p.dot(x + i, y - j, WOOD[max(0, t - (j < 2) + (i in (1, 2) and (j * 5 + x) % 11 == 0))])
    for i in range(7):
        for j in range(3):
            if (i, j) not in ((0, 0), (6, 0), (0, 2), (6, 2)):
                p.dot(x + i, y - tall - 1 + j, WOOD[5 if j < 2 else 4])
    p.dot(x + 3, y - tall, WOOD[3])


def rail(p, x0, x1, y):
    for x in range(x0, x1):
        for j, t in enumerate((3, 3, 2, 1)):
            p.dot(x, y + j, WOOD[t - ((x * 7 + y) % 19 == 0)])


def rail_fence():
    """Un tramo: poste y dos travesaños hasta el siguiente. FenceRun lo repite; el último poste es rail_post."""
    p = Pix(POST, 27)
    for y in (7, 17):
        rail(p, 0, POST, y)
    post(p, 1, 25)
    return p.image()


def rail_post():
    p = Pix(9, 27)
    post(p, 1, 25)
    return p.image()


def rail_side():
    """Valla que se aleja: postes en fila y el travesaño visto desde arriba."""
    p = Pix(9, POST + 3)
    for y in range(0, POST + 2):
        for i, t in enumerate((2, 3, 2, 1)):
            p.dot(3 + i - 1, y, WOOD[t + ((y * 3) % 17 == 0)])
    return p.image()


# ---------------------------------------------------------------- cultivos: una planta
C = {k: hx(v) for k, v in dict(
    wheat='#8a5a24 #c88f34 #efc455 #fff0a4', glow='#4a3a9a #6f6be0 #8fb4f6 #d8f6ff', glowstem='#8f86b0 #d8d0ea #ffffff', ember='#b02c20 #ee5a22 #ffa436 #ffe98a', salt='#a83c58 #e0647a #ff9c94 #ffe0cc', ice='#4a78b8 #86b4ea #d4eeff',
    cactus='#1f5a3c #2f8048 #56ab50 #9ad468', bloom='#c83a70 #ff7c9c #ffd0d8', moon='#4c5cae #8fa2ea #d4dcff #ffffff', storm='#22508c #3a86cc #74c6f2 #e6faff', bolt='#e8a428 #ffe45a #fffbd0', sun='#b4561c #f09a28 #ffd44a #fff6b4', rays='#a82c34 #e8563c #ff9a4a').items()}


def crop(kind, stage):
    p = Pix(24, 36, seed=stage + 3)
    x, y = 12, 34
    L = LEAF
    if stage == 0:                                                            # brote: dos hojas, del color de lo que será
        tip = {'moonroot': C['moon'], 'stormbloom': C['storm'], 'glow': C['glow'], 'salt': C['salt']}.get(kind, L[2:])
        p.blade(x, y, 6, 0, L[1:4])
        for s in (-1, 1):
            for i in range(4):
                p.dot(x + s * (i + 1), y - 4 - i * .7, tip[min(len(tip) - 1, 1 + i // 2)])
                p.dot(x + s * (i + 1), y - 3 - i * .7, tip[0])
        return p.image()
    big = stage == 2
    if kind == 'wheat':
        for i, (dx, lean) in enumerate(((-4, -3), (4, 3), (-1, -1), (2, 1))):
            tall = (26 if big else 17) - abs(dx)
            p.blade(x + dx * .6, y, tall, lean, [L[1], L[2], L[3], C['wheat'][1] if big else L[4]])
            if big:
                for j in range(9):
                    for s in (-1, 0, 1):
                        p.dot(x + dx * .6 + lean + s * (1 + (j % 2)) * (j < 8), y - tall + 1 + j, C['wheat'][(2 if s < 1 else 1) + (j % 3 == 0)])
        for s in (-1, 1):
            p.blade(x + s, y, 9, s * 6, L[1:4])
    elif kind == 'glow':
        for dx, tall, r in ((0, 15, 8), (-6, 7, 4.4), (7, 8, 4)) if big else ((0, 9, 5), (5, 5, 3)):
            for j in range(tall):
                for k in (-1, 0, 1):
                    p.dot(x + dx + k, y - j, C['glowstem'][1 - k if k < 1 else 0])
            for v in range(int(r)):
                half = r * math.sqrt(max(0, 1 - ((int(r) - 1 - v) / r) ** 2))
                for u in range(-int(half), int(half) + 1):
                    k = 1 + (u < half * .1) + (v < r * .45) * (u < half * .4)
                    p.dot(x + dx + u, y - tall - int(r) + 2 + v, C['glow'][k if v < int(r) - 1 else 0])
            for u, v in ((-.45, .55), (.35, .35), (.1, .75)):
                p.dot(x + dx + u * r, y - tall - int(r) + 2 + v * r, C['glow'][3])
    elif kind == 'ember':
        for s in (-1, 1):
            for w in (5, 8):
                p.blade(x + s, y, 7 if w > 5 else 10, s * w, L[1:5], 2)
        h = 24 if big else 13
        for j in range(h - 8):
            p.dot(x, y - j, L[2])
        for v in range(16 if big else 8):                                     # llama: gota que se afila
            t = v / (16 if big else 8)
            half = (5.4 if big else 2.8) * math.sin(math.pi * min(1, .25 + t * .75)) ** .8 * (1 if t < .5 else 1.15 - t * .6)
            for u in range(-int(half + .5), int(half + .5) + 1):
                k = 0 if abs(u) > half - .7 else 1 if t > .6 or abs(u) > half * .55 else 2 if t > .28 else 3
                p.dot(x + u + math.sin(t * 5) * 1.2, y - h + 9 - v + (0 if big else -2), C['ember'][k])
    elif kind == 'salt':
        def limb(a, b, lv):
            p.line(a, b, C['salt'][1 if lv < 2 else 2], 2 if lv < 2 else 1)
            if lv < (3 if big else 2):
                d = (b[0] - a[0], b[1] - a[1])
                for s in (-1, 1):
                    c, q = math.cos(s * .62), math.sin(s * .62)
                    limb(b, (b[0] + (d[0] * c - d[1] * q) * .74, b[1] + (d[0] * q + d[1] * c) * .74), lv + 1)
            else:
                p.dot(*b, C['salt'][3])
        limb((x, y), (x, y - (10 if big else 7)), 0)
        for s in (-1, 1):
            p.blade(x + s * 3, y, 5, s * 4, C['ice'], 2)
    elif kind == 'cactus':
        r = (8.5, 9) if big else (5.5, 5.5)
        p.ball(x, y - r[1] + 1, *r, C['cactus'])
        for u in (-.6, -.15, .35, .75):
            for v in np.linspace(-.8, .8, 9):
                if abs(v) < .9 - abs(u) * .5:
                    p.dot(x + u * r[0] * math.sqrt(1 - v * v * .7), y - r[1] + 1 + v * r[1], C['cactus'][0] if int(v * 9) % 2 else hx('#f4f0c8')[0])
        if big:
            for a in range(5):
                p.ball(x + math.cos(a * 1.257 - .3) * 3.4, y - 19 + math.sin(a * 1.257 - .3) * 2.2, 2.3, 2.3, C['bloom'])
            p.dot(x, y - 19, C['bolt'][1])
    elif kind == 'moonroot':
        for i in range(7):
            s = (i - 3) / 3
            p.blade(x + s * 2, y, int((16 if big else 11) - abs(s) * 5), s * (11 if big else 7), C['moon'][:3], 2)
        p.ball(x, y - 3, *((6, 5.5) if big else (4, 3.6)), C['moon'])
        if big:                                                               # media luna que flota
            for v in range(-6, 7):
                for u in range(-6, 7):
                    if u * u + v * v <= 36 and (u - 3) ** 2 + (v + 1) ** 2 > 27:
                        p.dot(x + u, y - 24 + v, C['moon'][3 if u + v < -3 else 2])
    elif kind == 'stormbloom':
        h = 22 if big else 13
        for j in range(h):
            p.dot(x + math.sin(j * .3), y - j, L[2]), p.dot(x + 1 + math.sin(j * .3), y - j, L[1])
        for s in (-1, 1):
            p.blade(x, y - 2, 8, s * 7, L[1:5], 2)
        r = 5.4 if big else 3
        for a in range(6):
            t = a * math.tau / 6 + .5
            p.ball(x + math.cos(t) * r, y - h - 1 + math.sin(t) * r * .8, r * .62, r * .58, C['storm'])
        p.ball(x, y - h - 1, r * .5, r * .5, C['bolt'])
        if big:
            p.line((x + 9, y - 33), (x + 6, y - 28), C['bolt'][1]), p.line((x + 6, y - 28), (x + 10, y - 28), C['bolt'][1]), p.line((x + 10, y - 28), (x + 7, y - 22), C['bolt'][2])
    else:                                                                     # corazón de sol
        h = 20 if big else 11
        for j in range(h):
            p.dot(x, y - j, L[3]), p.dot(x + 1, y - j, L[1])
        for s in (-1, 1):
            for q in (2, 7):
                p.blade(x, y - q, 7, s * 8, L[1:5], 2)
        r = 5 if big else 3
        for a in range(12 if big else 8):
            t = a * math.tau / (12 if big else 8)
            p.line((x + math.cos(t) * r, y - h - 1 + math.sin(t) * r), (x + math.cos(t) * r * 1.9, y - h - 1 + math.sin(t) * r * 1.9), C['rays'][1 + a % 2])
        p.ball(x, y - h - 1, r, r, C['sun'])
    return p.image()


def weed(seed):
    """Lo que crece en un bancal sin trabajar."""
    p = Pix(24, 24, seed)
    for i in range(7):
        p.blade(12 + p.rng.randint(-4, 4), 22, p.rng.randint(5, 13), p.rng.randint(-6, 6), GRASS[1:5])
    return p.image()


# ---------------------------------------------------------------- árboles redondos, hoja a hoja
def canopy(p, cx, cy, rx, ry, ramp, seed=1, size=5):
    """Copa: hojas en filas que se montan, de arriba abajo; la luz entra por arriba a la izquierda."""
    rng = random.Random(seed)
    for v in np.arange(-1, 1.02, size * .62 / ry):
        row = int((v + 1) * ry / (size * .62))
        half = math.sqrt(max(0, 1 - v * v))
        n = int(half * rx * 2 / (size * .98)) + 1
        for i in range(n + 1):
            u = (-half + 2 * half * (i + .5 * (row % 2)) / max(1, n)) if n else 0
            if abs(u) > half + .03:
                continue
            x, y = cx + u * rx + rng.uniform(-.8, .8), cy + v * ry + rng.uniform(-.7, .7)
            z = math.sqrt(max(0, 1 - u * u - v * v))
            k = (-.45 * u - .66 * v + .5 * z + .35) / 1.35 * 4.4 + rng.uniform(-.35, .55)
            t = max(0, min(4, int(k)))
            for j in range(size):                                             # hoja: punta hacia abajo
                w = (size - abs(j - size * .35)) * .52
                for q in range(-int(w), int(w) + 1):
                    p.dot(x + q, y + j - size / 2, ramp[max(0, t - (q > w * .4) - (j == size - 1))] if j else ramp[min(5, t + 1)])


def round_tree(ramp, fruit=None, rx=27, ry=25, trunk=24, seed=1):
    wide = rx * 2 + 12
    p = Pix(wide, int(ry * 2 + trunk + 6), seed)
    cx, base = wide // 2, p.h - 2
    for j in range(trunk + 10):                                               # tronco con raíces
        t = j / (trunk + 10)
        half = 4 + 6 * max(0, 1 - j / 5) ** 2
        for q in range(-int(half), int(half) + 1):
            k = 3 if q < -half * .3 else 2 if q < half * .35 else 1
            p.dot(cx + q, base - j, WOOD[max(0, k - ((q * 3 + j * 2) % 7 == 0) - (t > .62))])
    for s in (-1, 1):
        p.line((cx + s * 2, base - trunk + 3), (cx + s * 11, base - trunk - 7), WOOD[1], 3)
    canopy(p, cx, ry + 3, rx, ry, ramp, seed)
    if fruit:
        for i, (u, v) in enumerate(((-.5, -.3), (.1, -.58), (.55, -.2), (-.12, .02), (-.6, .32), (.34, .38), (-.1, .62))):
            x, y = cx + u * rx, ry + 3 + v * ry
            p.ball(x, y, 4, 4, [INK, INK])
            p.ball(x, y, 3.2, 3.2, fruit)
            p.dot(x, y - 4, WOOD[1]), p.dot(x + 1, y - 5, LEAF[4]), p.dot(x + 2, y - 5, LEAF[4])
    return p.image()


def round_bush(ramp, rx=18, ry=13, dots=None, seed=2):
    p = Pix(rx * 2 + 10, ry * 2 + 8, seed)
    canopy(p, p.w // 2, p.h - ry - 3, rx, ry, ramp, seed)
    for i in range(9 if dots else 0):
        a = i * 2.4
        d = math.sqrt((i + .5) / 9) * .8
        x, y = p.w // 2 + math.cos(a) * d * rx, p.h - ry - 3 + math.sin(a) * d * ry
        for q, r in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            p.dot(x + q, y + r, dots[i % 2])
        p.dot(x, y, dots[2])
    return p.image()


def sunflower_row():
    """Tres girasoles altos."""
    p = Pix(58, 52, 4)
    for x, h, r in ((10, 30, 6), (29, 38, 7), (48, 32, 6)):
        for j in range(h):
            p.dot(x, 50 - j, LEAF[3]), p.dot(x + 1, 50 - j, LEAF[1])
        for s in (-1, 1):
            for q in (5, 15):
                p.blade(x, 50 - q, 7, s * 8, LEAF[1:5], 2)
        for a in range(12):
            t = a * math.tau / 12
            p.line((x + math.cos(t) * 3, 50 - h + math.sin(t) * 3), (x + math.cos(t) * r, 50 - h + math.sin(t) * r), C['sun'][1 + a % 2], 2)
        p.ball(x + .5, 50 - h, 3.4, 3.2, WOOD[:3])
    return p.image()


def tool_rack():
    """Herramientas colgadas y cajones de semillas."""
    p = Pix(60, 40, 2)
    for x in (3, 52):
        post(p, x - 2, 38, 30)
    rail(p, 2, 57, 10)
    steel = hx('#4a5468 #8a96a8 #d4dce4')
    for x, k in ((12, 0), (23, 1), (34, 2), (45, 3)):
        p.line((x, 14), (x, 33), WOOD[3], 2)
        if k == 0:
            p.ball(x + 1, 34, 4, 4, steel)
        elif k == 1:
            for q in range(-4, 6, 3):
                p.line((x + q, 30), (x + q, 36), steel[1])
            p.line((x - 4, 30), (x + 5, 30), steel[2])
        elif k == 2:
            p.line((x, 32), (x + 7, 30), steel[1], 2), p.line((x + 7, 30), (x + 8, 35), steel[2])
        else:
            p.ball(x + 1, 32, 5, 3, WOOD)
    return p.image()


def seed_boxes():
    p = Pix(66, 26, 2)
    for i, c in enumerate((C['wheat'], WOOD[:4], LEAF[2:])):
        x0 = 2 + i * 21
        for y in range(8, 24):
            for x in range(x0, x0 + 19):
                p.dot(x, y, WOOD[3 - ((y - 8) % 5 == 4) * 2 - (x > x0 + 15)])
        for k in range(26):
            p.ball(x0 + 2 + k * 5 % 15 + 1, 7 - k % 3, 2, 1.8, c)
    return p.image()


def chop_block():
    """Tocón con el hacha, y leña apilada."""
    p = Pix(62, 36, 5)
    def log(x, y, r=6):
        p.ball(x, y, r + 1, r + 1, [INK])
        p.ball(x, y, r, r, WOOD[1:3])
        p.ball(x, y, r - 1.6, r - 1.6, WOOD[3:6])
        p.dot(x, y, WOOD[2])
    for x, y in ((30, 28), (43, 28), (55, 28), (37, 18), (49, 18), (43, 8)):
        log(x, y)
    for y in range(20, 34):
        for x in range(4, 20):
            p.dot(x, y, WOOD[3 - (x > 10) - (x > 16) - (x % 5 == 0)])
    p.ball(12, 20, 8, 3, WOOD[3:6])
    p.line((12, 18), (21, 5), WOOD[3], 2)
    for k in range(4):
        p.line((9 + k, 13 + k), (13, 19), hx('#aab4c4')[0])
    return p.image()


def hay_stack():
    p = Pix(56, 36, 6)
    hay = hx('#8a5a24 #b98432 #dcae48 #f4d574 #fff0ac')
    for i in range(700):
        u, v = p.rng.uniform(-1, 1), p.rng.random()
        if abs(u) < 1 - v ** 1.7:
            x, y = 28 + u * 25, 34 - v * 30
            p.blade(x, y, 4, p.rng.choice((-3, 3, 2)), [hay[max(0, min(4, int(1 + v * 2.6 - u * 1.2 + p.rng.random())))]])
    return p.image()


def flowers(kind, seed):
    """Macizo: un cojín cerrado de hojas pegado al suelo y las flores abiertas encima, sin tallos sueltos."""
    p = Pix(30, 22, seed)
    tone = {'pink': hx('#b8407c #f07cb0 #ffc0da #ffe08a'), 'gold': hx('#c07818 #f4b83a #ffe48a #a8542a'), 'blue': hx('#5a4ac0 #8f80f0 #c8bcff #fff0c0'), 'white': hx('#9aa6cc #e4eafa #ffffff #ffd84a'),
            'red': hx('#a02a28 #e8503a #ff9468 #ffe08a')}[kind]
    for y in range(9, 21):
        half = 13 * math.sqrt(max(0, 1 - ((y - 19) / 10.5) ** 2)) + p.rng.uniform(-1, 1)
        for x in range(int(15 - half), int(15 + half) + 1):
            p.dot(x, y, LEAF[1 if y > 18 else 2])
    for _ in range(46):
        x, y = 15 + p.rng.uniform(-11, 11), p.rng.uniform(10, 20)
        if p.a[int(y), int(x), 3]:
            c = LEAF[min(4, 2 + int((20 - y) / 4))]
            p.dot(x, y, c), p.dot(x + 1, y - 1, c), p.dot(x - 1, y - 1, c)
    for x, y in ((6, 15), (12, 10), (20, 9), (25, 14), (15, 15), (10, 19), (20, 18)):
        x, y = x + p.rng.randint(-1, 1), y + p.rng.randint(-1, 1)
        for i in range(-2, 3):
            for j in range(-2, 3):
                if abs(i) + abs(j) < 4 and not (abs(i) == 2 and j == 0 and False):
                    p.dot(x + i, y + j, tone[0] if i + j > 1 else tone[2] if i + j < -1 else tone[1])
        p.dot(x, y, tone[3])
        for i, j in ((-2, 0), (2, 0), (0, 2)):
            p.dot(x + i, y + j, tone[0])
    return p.image()


APPLE, PLUM = hx('#8a1f2c #d23a34 #ff7a58 #ffe0c0'), hx('#3c2a8c #6a4cd0 #a48cff #f0e8ff')
BLUE = hx('#12303c #1b4a54 #2a6c66 #469474 #78c08a #b8ecb0')
ALL = {'rail_fence': rail_fence, 'rail_post': rail_post, 'rail_side': rail_side, 'tree_apple': lambda: round_tree(LEAF, APPLE), 'tree_plum': lambda: round_tree(BLUE, PLUM, seed=3),
       'tree_round': lambda: round_tree(LEAF, None, 31, 30, 26, 5), 'bush_round': lambda: round_bush(LEAF), 'bush_berry': lambda: round_bush(BLUE, 20, 15, hx('#d84a6a #ff8aa4 #fff0e0'), 4),
       'sunflower_row': sunflower_row, 'tool_rack': tool_rack, 'seed_boxes': seed_boxes, 'chop_block': chop_block, 'hay_stack': hay_stack,
       **{'flowers_%s' % k: (lambda k=k, i=i: flowers(k, 11 + i)) for i, k in enumerate(('pink', 'gold', 'blue', 'white', 'red'))}, **{'weed_%d' % i: (lambda i=i: weed(i + 2)) for i in range(2)},
       **{'crop_%s_%d' % (k, n): (lambda k=k, n=n: crop(k, n)) for k in ('wheat', 'glow', 'ember', 'salt', 'cactus', 'moonroot', 'stormbloom', 'sunheart') for n in range(3)}}

if __name__ == '__main__':
    for name, draw in ALL.items():
        draw().save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
    print('jardín', len(ALL))
