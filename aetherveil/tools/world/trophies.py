"""Los nueve trofeos: la cabeza de cada guardián, sacada de su propio dibujo, sobre un pedestal hecho con lo que había en su guarida.

  python3 tools/world/trophies.py      assets/world/props/{trophy_*, trophy_empty}.png

La cabeza se recorta del jefe (CUT, en píxeles de su primer dibujo), se reduce por mayoría de color, no mezclando, y se vuelve a perfilar.
Si un jefe cambia de dibujo: antes tools/review/build_review.py (de ahí salen los recortes) y después este.
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

from garden import INK, LEAF, ROOT, WOOD, Pix, hx
from houses import CLAY, DARK, GOLD, SAND, STONE, beam, box, chip, put
from parlor import LINEN, OAK, PAPER, WINE, candle
from town import MARBLE, NIGHT, VIOLET, done
from yard import BRICK, COPPER, FIRE, IRON, PLUM, ROSE, TEAL, disc

GAME = json.load(open(os.path.join(ROOT, '..', 'revisar', 'dibujos.json')))
ICE = hx('#28405c #4a6c90 #7aa4c4 #acd0e0 #d8f0f4 #ffffff')
SEA = hx('#0e2a44 #1a4c6c #2c7890 #4ca8ac #90dccc #e0fff0')
DUSKY = hx('#1c1028 #3a2048 #5c3468 #844c88 #b878b0 #e8b4d8')
COAL = hx('#16101a #2c222c #483a44 #6a5a62 #8e7e82 #b8a8a4')

# jefe, recorte, ancho, tonos que sobran (los de lo que tiene detrás)
CUT = {
    'grove': ('moss_colossus', [(34, 44), (60, 44), (66, 72), (80, 76), (92, 76), (104, 70), (110, 44), (134, 46), (134, 76), (110, 84), (104, 90), (112, 96), (104, 110), (90, 120), (78, 120), (66, 108), (54, 90), (66, 90), (60, 82), (34, 74)], 64, lambda r, g, b: (g > r + 6) | (b > r + 2) & (r > 40)),
    'cinder': ('vulcanor', [(50, 0), (126, 0), (132, 44), (122, 62), (106, 66), (108, 88), (98, 101), (84, 101), (76, 90), (76, 66), (60, 62), (46, 44)], 50, None),
    'dunes': ('dune_devourer', [(0, 0), (98, 0), (98, 76), (76, 84), (66, 92), (36, 92), (24, 84), (0, 76)], 54, None),
    'sunken': ('salt_leviathan', [(8, 10), (30, 0), (84, 0), (106, 12), (106, 66), (80, 66), (80, 92), (54, 97), (44, 92), (42, 66), (8, 66)], 56, None),
    'quartz': ('crystal_oracle', [(46, 0), (92, 0), (92, 42), (88, 74), (70, 78), (52, 74), (46, 42)], 35, lambda r, g, b: (r < 100) & (b > 90) & (g < 90)),
    'eclipse': ('ekkarion', [(50, 0), (142, 0), (142, 52), (122, 66), (110, 76), (108, 92), (94, 100), (82, 92), (78, 76), (68, 66), (50, 52)], 54, lambda r, g, b: (r > 235) & (g > 190) & (b < 130) & 0),
    'mire': ('naerun', [(61, 37), (86, 36), (97, 52), (102, 55), (107, 52), (118, 36), (143, 37), (153, 56), (151, 72), (141, 82), (128, 81), (120, 92), (102, 101), (84, 92), (76, 81), (63, 82), (51, 72), (50, 56)], 58, lambda r, g, b: (b > r + 8) & (r > 62) & (g < 150)),
    'peaks': ('morvath', [(66, 85), (97, 85), (108, 95), (106, 110), (98, 112), (97, 130), (88, 142), (78, 142), (70, 130), (68, 112), (58, 110), (56, 94)], 50, None),
    'court': ('maitehk', [(44, 0), (112, 0), (126, 34), (126, 50), (106, 58), (104, 78), (84, 86), (66, 78), (60, 60), (36, 52)], 60, None),
}


def frame(key):
    """Primer dibujo del jefe, quieto y de frente, con sus colores."""
    x, y, w, h = GAME['cells']['at'][key][:4]
    im = np.array(Image.open(os.path.join(ROOT, 'assets', 'enemies', key + '.png')).convert('RGBA'))[y:y + h, x:x + w]
    ink = GAME['inks'].get(key)
    if ink:                                                                              # la hoja guarda el número de cada tono en el rojo
        tones = np.array([[0, 0, 0]] + [[int(ink[i + j:i + j + 2], 16) for j in (0, 2, 4)] for i in range(0, len(ink), 6)], np.uint8)
        k = np.where(im[..., 3] > 0, im[..., 0], 0).astype(int)
        im = np.dstack([tones[np.clip(k, 0, len(tones) - 1)], np.uint8(k > 0) * 255])
    return im


def largest(on):
    """Solo la pieza mayor: sin motas sueltas."""
    left, best = {(y, x) for y, x in zip(*np.nonzero(on))}, set()
    while left:
        stack, seen = [left.pop()], set()
        while stack:
            y, x = stack.pop()
            seen.add((y, x))
            for q in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1), (y + 1, x + 1), (y - 1, x - 1), (y + 1, x - 1), (y - 1, x + 1)):
                if q in left:
                    left.remove(q), stack.append(q)
        best = max(best, seen, key=len)
    out = np.zeros_like(on)
    for q in best:
        out[q] = True
    return out


def head(zone):
    key, cut, wide, drop = CUT[zone]
    a = frame(key).copy()
    mask = Image.new('1', (a.shape[1], a.shape[0]), 0)
    ImageDraw.Draw(mask).polygon(cut, fill=1)
    a[~np.array(mask)] = 0
    if drop:
        r, g, b = (a[..., i].astype(int) for i in range(3))
        a[(a[..., 3] > 0) & (drop(r, g, b) > 0)] = 0
    a[~largest(a[..., 3] > 0)] = 0
    ys, xs = np.nonzero(a[..., 3])
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    s = wide / a.shape[1]
    h, w = round(a.shape[0] * s), wide
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            cy, cx, votes = (y + .5) / s, (x + .5) / s, {}
            for j in range(max(0, int(cy - .5 / s)), min(a.shape[0], math.ceil(cy + .5 / s))):
                for i in range(max(0, int(cx - .5 / s)), min(a.shape[1], math.ceil(cx + .5 / s))):
                    c = tuple(int(v) for v in a[j, i])
                    lum = sum(c[:3])
                    votes[c] = votes.get(c, 0) + (1 + .35 * (lum > 420) - .45 * (lum < 130 and c[3] > 0)) / (1 + abs(j + .5 - cy) + abs(i + .5 - cx))
            out[y, x] = max(votes, key=votes.get) if votes else 0
    return out


def plinth(p, cx, top, half, tall, stone, trim, velvet=None, seed=0):
    """Pedestal redondo: cornisa, fuste de sillares, basa y placa. Devuelve dónde pisa."""
    ry = half * .34
    base = int(top + tall + ry)
    for x in range(int(cx - half + 3), int(cx + half - 2)):                                # fuste
        u = (x - cx) / (half - 3)
        sag = ry * math.sqrt(max(0, 1 - u * u))
        for y in range(int(top + sag), int(top + tall + sag)):
            row = int(y - sag - top) // 7
            joint = int(y - sag - top) % 7 == 0 or int((math.asin(max(-1, min(1, u))) + 2 + row * .5) * 5) % 5 == 0 and chip(x, row) > 1
            put(p, x, y, stone, 3.8 - 1.9 * max(0, u + .2) - 1.2 * (u < -.82) - 1.4 * joint - 1.3 * (y - sag - top < 6))
    for y0, r, deep in ((top + tall - 4, half, 5), (top - 1, half, 5)):                   # basa y cornisa
        for x in range(int(cx - r), int(cx + r) + 1):
            u = (x - cx) / (r + .5)
            sag = ry * math.sqrt(max(0, 1 - u * u))
            for j in range(deep):
                put(p, x, y0 + sag + j, stone, (5, 4, 3, 2, 1)[j] - (u > .35))
            put(p, x, y0 + sag + 2, trim, 3 - (u > .1) - (x % 4 == 0))
    disc(p, cx, top, half, ry, stone, 4)
    disc(p, cx, top, half - 3, ry - 1.4, velvet or stone, 2 if velvet else 3)
    if velvet:
        disc(p, cx, top - 1, half - 7, ry - 3, velvet, 3)
    return base


def plate(p, cx, y, w=17):
    beam(p, cx - w // 2, y, cx + w // 2 + 1, y + 7, GOLD, -1)
    for x in range(int(cx - w // 2) + 3, int(cx + w // 2) - 1, 2):
        p.dot(x, y + 3, GOLD[0])


STYLE = {
    'grove': (STONE, LEAF, LEAF), 'cinder': (COAL, FIRE, BRICK), 'dunes': (SAND, GOLD, CLAY), 'sunken': (SEA, GOLD, TEAL), 'quartz': (DUSKY, GOLD, VIOLET),
    'eclipse': (COAL, GOLD, WINE), 'mire': (STONE, DUSKY, PLUM), 'peaks': (ICE, IRON, NIGHT), 'court': (MARBLE, GOLD, WINE), 'empty': (STONE, IRON, None),
}


def dress(p, zone, cx, top, tall, half):
    """Lo que se trajo de cada sitio, alrededor del pedestal."""
    low = top + tall
    if zone == 'grove':                                                                   # musgo que gotea y dos setas
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / (half + .5)
            for j in range(int(2 + 7 * chip(x // 3, 5) * (1 - .3 * abs(u)))):
                put(p, x, top + 1 + half * .34 * math.sqrt(max(0, 1 - u * u)) + j, LEAF, 4 - j // 2 - (u > .4))
        for x, r in ((cx - half + 1, 4), (cx - half + 7, 3)):
            box(p, x - 1, low + 3, x + 1, low + 9, LINEN[3]), p.ball(x, low + 3, r, r * .7, ROSE)
    elif zone == 'cinder':                                                                # grietas encendidas
        for x0, seed in ((-11, 1), (-3, 2), (8, 3), (13, 4)):
            x = cx + x0
            for j in range(4, int(tall) + 1):
                x += (chip(j, seed) - .5) * 2.2
                put(p, x, top + half * .3 + j, FIRE, 1 + 2.6 * chip(j, seed, 2))
    elif zone == 'dunes':                                                                 # arena al pie y una costilla
        for x in range(int(cx - half - 4), int(cx + half + 5)):
            u = (x - cx) / (half + 5)
            for j in range(int(5 * (1 - u * u) ** .5 + 3 * chip(x // 4, 2))):
                put(p, x, low + 4 + half * .34 * math.sqrt(max(0, 1 - u * u)) - j, SAND, 4 - (j < 2) + (j > 4))
    elif zone == 'sunken':                                                                # corales y una perla
        for x0, c, n in ((-half + 1, ROSE, 5), (half - 2, PLUM, 4)):
            for a in range(-n // 2, n // 2 + 1):
                p.line((cx + x0, low + 8), (cx + x0 + a * 2.4, low - 3 + abs(a) * 2), c[3 + a % 2], 2)
        p.ball(cx + half - 9, low + 8, 2.6, 2.4, LINEN)
    elif zone == 'quartz':                                                                # agujas
        for x0, h, c in ((-half - 1, 17, VIOLET), (-half + 6, 10, TEAL), (half - 6, 9, VIOLET), (half + 1, 15, VIOLET)):
            for j in range(h):
                w = min(2.4, (h - j) * .55)
                for i in range(-int(w), int(w) + 1):
                    put(p, int(cx) + int(x0) + i, int(low) + 8 - j, c, 4 - (i >= 0) - (i > 0) * 1)
    elif zone == 'eclipse':                                                               # corona de rayos
        for i in range(9):
            a = math.pi * (i + .5) / 9
            x, y = cx + half * math.cos(a), top + 2 + half * .34 * math.sin(a)
            for j in range(5):
                for q in range(-(2 - j // 2), 3 - j // 2):
                    put(p, x + q, y + 4 + j, GOLD, 3 - (q > 0) - j // 3)
    elif zone == 'mire':                                                                  # velas de los nombres
        for x0, h in ((-half, 9), (-half + 5, 6), (half - 4, 8), (half + 1, 5)):
            candle(p, int(cx + x0 - 1), low + 8, h)
    elif zone == 'peaks':                                                                 # carámbanos y cadena
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / (half + .5)
            y = top + 3 + half * .34 * math.sqrt(max(0, 1 - u * u))
            for j in range(int(1 + 9 * max(0, math.cos(x * 1.05)) ** 2)):
                put(p, x, y + j, ICE, 5 - j // 3)
        for i in range(13):
            u = i / 12 * 2 - 1
            disc(p, cx + u * half, low - 2 + 8 * (1 - u * u) + half * .1, 1.9, 1.5, IRON, 4 if i % 2 else 2)
    elif zone == 'court':                                                                 # hilo rojo y pétalos
        for i in range(90):
            u = i / 89 * 2 - 1
            put(p, cx + u * (half - 2), top + 7 + 5 * (1 - u * u) + 3.4 * math.sin(i * .21), WINE, 4), put(p, cx + u * (half - 2), top + 8 + 5 * (1 - u * u) + 3.4 * math.sin(i * .21), WINE, 2)
        for s in (-1, 1):                                                                 # laurel de oro a cada lado
            for i in range(7):
                x, y = cx + s * (half + 1 - .16 * i * i), low + 7 - i * 3
                p.ball(x, y, 2.2, 1.7, GOLD)


def trophy(zone):
    bust = head(zone) if zone != 'empty' else np.zeros((4, 30, 4), np.uint8)
    proud = zone == 'court'                                                               # la última va en un pedestal más alto
    half, tall = (21, 25) if proud else (18, 17)
    h, w = bust.shape[:2]
    wide = max(w, half * 2 + 12) + 6
    sink = 4
    top = h + 2 - sink if zone != 'empty' else 9
    p = Pix(wide, int(top + tall + half * .34) + 10, 7)
    cx = wide / 2 - .5
    stone, trim, velvet = STYLE[zone]
    base = plinth(p, cx, top, half, tall, stone, trim, velvet)
    dress(p, zone, cx, top, tall, half)
    if zone != 'empty':
        plate(p, int(cx), int(top + tall * .5 + half * .34) + 1)
        x0 = int(round(cx - w / 2 + .5))
        ys, xs = np.nonzero(bust[..., 3])                                                # sombra de contacto y la cabeza encima
        disc(p, cx, top + 1, 11, 3.4, velvet[:1] * 3, 0, False)
        on = bust[..., 3] > 0
        for y in range(-1, h + 1):
            for x in range(-1, w + 1):
                if not (0 <= y < h and 0 <= x < w and on[y, x]) and any(0 <= y + b < h and 0 <= x + a < w and on[y + b, x + a] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    p.dot(x0 + x, y + 2, INK)
        for y, x in zip(ys, xs):
            p.dot(x0 + x, y + 2, tuple(int(v) for v in bust[y, x, :3]))
    else:
        beam(p, cx - 8, top + 15, cx + 9, top + 22, IRON, -1)
    return done(p, base + 2)


if __name__ == '__main__':
    for zone in (*CUT, 'empty'):
        trophy(zone).save(os.path.join(ROOT, 'assets', 'world', 'props', 'trophy_%s.png' % zone), optimize=True)
    print('trofeos', len(CUT))
