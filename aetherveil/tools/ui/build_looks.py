"""Iconos dibujados aquí: huevos de mascota, golosina, capas, auras, tintes y estelas.   python3 tools/ui/build_looks.py"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui import ROOT, small

Y, X = np.mgrid[0:32, 0:32].astype(float)
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)
INK = hx('#17101f')


def paint(mask, ramp, lit):
    """Sombreado en 4 tonos con luz arriba a la izquierda y contorno de tinta."""
    out = np.zeros((32, 32, 4))
    tone = np.clip((lit * 4).astype(int), 0, 3)
    out[..., :3] = np.array([hx(c) for c in ramp])[tone]
    out[..., 3] = mask * 255
    ring = np.zeros_like(mask)
    for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ring |= np.roll(mask, (a, b), (0, 1))
    ring &= ~mask
    out[ring] = (*INK, 255)
    return out


def save(name, a):
    im = Image.fromarray(a.astype(np.uint8))
    im.save(os.path.join(ROOT, 'icons', name + '.png'), optimize=True)
    small(im, 20).save(os.path.join(ROOT, 'icons', 'small', name + '.png'), optimize=True)


def egg(name, ramp, spots, pattern):
    v = (Y - 17) / 12.5
    wide = 9.6 * np.sqrt(np.clip(1 - v * v, 0, 1)) * (1 + .16 * v)
    mask = np.abs(X - 15.5) <= wide
    mask &= np.abs(v) < 1
    a = paint(mask, ramp, .98 - np.hypot(X - 11, Y - 11) / 21)
    a[mask & pattern(X - 15.5, Y - 17), :3] = hx(spots)
    a[(np.hypot(X - 11.5, Y - 10.5) < 1.6) & mask, :3] = 255
    save(name, a)


egg('egg_spore', ('#8a3d55', '#c65f78', '#ef8fa0', '#ffc9cc'), '#fff2e0', lambda x, y: (np.hypot(x + 4, y + 1) < 2.4) | (np.hypot(x - 4, y - 5) < 2.8) | (np.hypot(x - 3, y + 6) < 1.9) | (np.hypot(x + 5, y - 7) < 1.6))
egg('egg_ember', ('#6b1f1a', '#b8401f', '#f07a2c', '#ffc05a'), '#fff0a0', lambda x, y: (np.abs(y - 3 - 2.2 * np.abs((x % 6) - 3)) < 1.1) | (np.abs(y + 5 - 1.6 * np.abs((x % 5) - 2.5)) < .8))
egg('egg_shade', ('#1a1433', '#33265e', '#5a4297', '#8f6fd6'), '#ff5a6e', lambda x, y: ((np.hypot(x, y - 1) < 4.6) & (np.hypot(x - 2.2, y + .6) > 4.2)) | (np.hypot(x - 3, y + 7) < .9) | (np.hypot(x + 5, y - 7) < .9))
egg('egg_drop', ('#1d4f7a', '#2f86b8', '#5fc4e0', '#b6f2f5'), '#f2ffff', lambda x, y: np.abs(((y + 1.6 * np.sin(x * .9)) % 6.5) - 2) < .8)

# golosina: baya envuelta en luz
b = np.hypot(X - 15.5, Y - 18)
a = paint(b < 8.6, ('#4a2a86', '#7a48c8', '#b07cf0', '#e6c8ff'), .98 - np.hypot(X - 12, Y - 13) / 17)
leaf = (np.hypot((X - 19.5) * .62 + (Y - 7) * .5, (Y - 7) * .9 - (X - 19.5) * .5) < 3.2)
a[leaf] = (*hx('#6fdc7a'), 255)
a[(np.abs(X - 15.5) < 1) & (Y > 6) & (Y < 11)] = (*hx('#3f7a46'), 255)
a[(np.abs(X - 12) + np.abs(Y - 15) < 2.4)] = (255, 255, 255, 255)
save('treat', a)

GREY = ('#5a5668', '#8d899c', '#c4c1d0', '#f4f2fa')                                                    # se tiñen al dibujarlos
u = (Y - 5) / 22
half = 4 + 8.5 * u
a = paint((np.abs(X - 15.5) < half) & (Y > 4) & (Y < 26 + 1.6 * np.sin(X * 1.1)), GREY, .55 + .33 * np.sin((X - 15.5) / (half + .1) * 6.0) - .1 * u)
a[(np.abs(X - 15.5) < 5) & (Y >= 4) & (Y < 7), :3] = 255
save('look_cape', a)
r = np.hypot(X - 15.5, Y - 16)
a = paint(((np.abs(r - 10.5) < 1.7) | (r < 4)), GREY, .95 - np.hypot(X - 11, Y - 11) / 26)
for q in range(4):
    c = q * np.pi / 2 + .6
    a[np.hypot(X - 15.5 - 10.5 * np.cos(c), Y - 16 - 10.5 * np.sin(c)) < 2.6] = 255
save('look_aura', a)
body = (np.hypot(X - 15.5, (Y - 11) * 1.02) < 6.4) | ((np.abs(X - 15.5) < 7.4 - np.abs(Y - 23) * .35) & (Y > 18) & (Y < 28))
save('look_skin', paint(body, GREY, .98 - np.hypot(X - 12, Y - 9) / 22))
t = np.clip((X - 5) / 21, 0, 1)
save('look_trail', paint((np.abs(Y - 20 + 9 * t + 2.4 * np.sin(X * .55)) < .6 + 3.6 * t) & (X > 4) & (X < 27), GREY, .25 + .75 * t))
print('iconos de apariencia listos')
