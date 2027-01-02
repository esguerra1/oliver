"""Lo que se mueve: llamas, el Velo de la puerta, el agua de la fuente.

  python3 tools/world/live.py      assets/world/live/{fire_s, fire_m, fire_l, veil, fountain}.png

Tiras horizontales que se repiten sin salto: todo sale de senos con vueltas enteras. Las reproduce LiveArt (world/props/live_art.gd).
"""
import math
import os

import numpy as np
from PIL import Image

from garden import ROOT, hx
from houses import DARK, GOLD, chip
from town import TEAL, into_gate
from yard import FIRE, PLUM

N = 10
AIR = hx('#1c1244 #37248a #6a45c8 #a47ef0 #8ff5e4 #e6fff6')
TAU = math.tau


def flame(w, h):
    """Lenguas que nacen en la brasa, suben y se sueltan. Cada una lleva su compás."""
    cw, ch = w * 2 + 7, h + 10
    out = np.zeros((ch, cw * N, 4), np.uint8)
    for f in range(N):
        t = f / N * TAU
        for x in range(-w - 2, w + 3):
            u = x / (w + .5)
            if abs(u) > 1:
                continue
            reach = (1 - abs(u) ** 1.7) * (.66 + .2 * math.cos(u * 6 - math.sin(t) * 1.1) + .16 * math.sin(t * 2 + u * 9) + .1 * math.sin(t * 3 + 2 - u * 5))
            tall = h * max(0, reach)
            for j in range(int(tall) + 1):
                v = j / max(1, tall)
                sway = v * v * 2.2 * math.sin(t + j * .3)
                hot = (1 - v) * (1 - abs(u) * .62)
                c = 5 if hot > .86 and h > 12 else 4 if hot > .66 else 3 if hot > .44 else 2 if hot > .2 else 1
                a = (ch - 2 - j, int(round(x + w + 3 + sway)) + f * cw)
                out[a] = (*FIRE[min(c, len(FIRE) - 1)], 255)
        for i in range(2 + h // 9):                                                       # chispas
            life = (f / N + chip(i, h) + 0.0) % 1
            x, y = w + 3 + (chip(i, 2) - .5) * w * 1.3 + 2 * math.sin(life * 7 + i), ch - 4 - h * .5 - life * (h * .5 + 5)
            if 0 <= y and life < .85:
                out[int(y), int(np.clip(x, 0, cw - 1)) + f * cw] = (*FIRE[3 if life < .5 else 2], 255)
    return out


def veil():
    """El Velo dentro del arco: remolino que gira, con jirones claros y estrellas que caen al centro."""
    w, h, n = 60, 112, 16
    out = np.zeros((h, w * n, 4), np.uint8)
    cx, cy = w // 2, h * .52
    for f in range(n):
        t = f / n * TAU
        for y in range(h):
            for x in range(w):
                if not into_gate(x, y, 29, cx, h):
                    continue
                dx, dy = (x - cx) / 29, (y - cy) / 54
                r, a = math.hypot(dx, dy) + .02, math.atan2(dy, dx)
                arm = math.sin(a * 3 + 5.2 * math.log(r + .12) + t) + .5 * math.sin(a * 2 - 3.4 * math.log(r + .2) + t + 1) + .28 * math.sin(a * 5 + 9 * r - t * 2)
                k = 1.9 + 1.25 * arm + 1.1 * max(0, .32 - r) * 3 - .7 * max(0, r - .8) * 3
                out[y, x + f * w] = (*AIR[int(np.clip(k, 0, 5))], 255)
        for i in range(26):
            life = (f / n + chip(i, 1)) % 1
            r, a = 1 - life * .92, chip(i, 2) * TAU + life * 2.2
            x, y = int(cx + 27 * r * math.cos(a)), int(cy + 52 * r * math.sin(a))
            if 0 <= y < h and into_gate(x, y, 27, cx, h):
                out[y, x + f * w] = (*AIR[5 if life > .25 else 4], 255)
    return out


def fountain():
    """Chorros que caen de la taza alta y ondas en la grande."""
    w, h = 120, 52
    out = np.zeros((h, w * N, 4), np.uint8)
    for f in range(N):
        def spot(x, y, t):
            if 0 <= int(y) < h and 0 <= int(x) < w:
                out[int(y), int(x) + f * w] = (*TEAL[min(len(TEAL) - 1, t)], 255)
        for i in range(7):                                                                # hilos de agua
            a = math.pi * (.08 + .84 * i / 6)
            x0, y0, x1, y1 = 60 + 31 * math.cos(a), 8 + 8 * math.sin(a), 60 + 43 * math.cos(a), 27 + 11 * math.sin(a)
            for j in range(26):
                u = j / 25
                x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u * u
                if (j - f * 1.0 * 26 / N / 2 * 2 + i * 5) % 13 < 8:
                    spot(x, y, 4 if j % 3 else 5), spot(x + 1, y, 3)
            for k in range(3):                                                            # salpicadura en corro
                r = ((f / N + k / 3) % 1)
                for q in range(0, 360, 24):
                    x, y = x1 + 7 * r * math.cos(math.radians(q)), y1 + 1 + 3 * r * math.sin(math.radians(q))
                    if ((x - 60) / 51) ** 2 + ((y - 28) / 12) ** 2 < 1 and r < .8:
                        spot(x, y, 4 if r < .4 else 3)
    return out


def fish():
    """Tres peces que van y vienen cada uno por su vuelta, y burbujas que suben."""
    w, h, n = 50, 24, 24
    out = np.zeros((h, w * n, 4), np.uint8)
    SCHOOL = ((FIRE, 24, 7, 19, 3, 0., 5), (GOLD, 26, 15, 16, 3, 2.4, 4), (PLUM, 22, 11, 13, 5, 4.4, 4))
    for f in range(n):
        t = f / n * TAU
        def spot(x, y, c):
            if 0 <= int(y) < h and 0 <= int(x) < w:
                out[int(y), int(x) + f * w] = (*c, 255)
        for i in range(3):
            life = (f / n + i / 3) % 1
            spot(41 + 1.6 * math.sin(life * 9 + i), h - 1 - life * (h - 2), TEAL[4])
        for ramp, cx, cy, rx, ry, at, size in SCHOOL:
            x, y, way = cx + rx * math.sin(t + at), cy + ry * math.cos(t + at), 1 if math.cos(t + at) > 0 else -1
            wag = math.sin(t * 6 + at)
            long = size * max(.45, min(1, abs(math.cos(t + at)) * 2.4))                    # al girar se ve de frente
            for a in range(-int(long), int(long) + 1):
                u = a / max(1, long)
                for b in range(-2, 3):
                    if u * u + (b / 2.3) ** 2 <= 1:
                        spot(x + a, y + b, ramp[3 - (b > 0) - (abs(a) % 3 == 1)])
            for a in range(3):
                for b in range(-a, a + 1):
                    spot(x - way * (long + a), y + b + wag * .8, ramp[1 + (b < 0)])
            spot(x + way * (long - 1.5), y - .6, DARK[0])
    return out


os.makedirs(os.path.join(ROOT, 'assets', 'world', 'live'), exist_ok=True)
for name, a in (('fire_s', flame(5, 9)), ('fire_m', flame(9, 16)), ('fire_l', flame(13, 25)), ('veil', veil()), ('fountain', fountain()), ('fish', fish())):
    Image.fromarray(a).save(os.path.join(ROOT, 'assets', 'world', 'live', name + '.png'), optimize=True)
    print(name, a.shape[1], a.shape[0])
