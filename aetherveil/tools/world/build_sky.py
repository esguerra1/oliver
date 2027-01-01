"""Dibuja lo que flota en el aire: el ruido de nubes y bruma, la red de luz del agua, las ondas de la lluvia y lo que arrastra el viento.

  python3 tools/world/build_sky.py

sky.png      128x128, se repite sin costura. Rojo: nubes. Verde: bruma. Azul: red de luz del agua.
splash.png   6 cuadros de 15x9: la gota rompe y abre una onda.
drift.png    filas de 8 cuadros de 9x9: hoja, pétalo, pavesa, brizna, burbuja, esquirla.
Requiere: pip install pillow numpy
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'weather')
N = 128
Y, X = np.mgrid[0:N, 0:N].astype(float)


def soft(cells, seed):
    """Ruido suave que se repite cada N píxeles."""
    g = np.random.default_rng(seed).uniform(0, 1, (cells, cells))
    y, x = Y / N * cells, X / N * cells
    i, j = y.astype(int), x.astype(int)
    v, u = y - i, x - j
    v, u = v * v * (3 - 2 * v), u * u * (3 - 2 * u)
    at = lambda a, b: g[a % cells, b % cells]
    return (at(i, j) * (1 - u) + at(i, j + 1) * u) * (1 - v) + (at(i + 1, j) * (1 - u) + at(i + 1, j + 1) * u) * v


def level(a):
    """Reparte los valores por igual: un corte a 0.6 deja siempre el 40 %."""
    return (np.argsort(np.argsort(a.ravel())) / (a.size - 1)).reshape(a.shape)


clouds = level(soft(4, 1) + .5 * soft(8, 2) + .25 * soft(16, 3) + .1 * soft(32, 4))
mist = level(soft(5, 5) + .6 * soft(10, 6) + .35 * soft(20, 7))
# Red de luz: la frontera entre celdas (distancia al 2.º punto menos al 1.º).
pts = np.random.default_rng(12).uniform(0, N, (26, 2))
bend = 5 * np.sin((Y + 9 * np.sin(X * 2 * np.pi / N)) * 4 * np.pi / N), 5 * np.sin((X + 9 * np.sin(Y * 2 * np.pi / N)) * 4 * np.pi / N)
gap = lambda a, b: np.minimum(np.abs(a - b) % N, N - np.abs(a - b) % N)
near = np.sort(np.stack([np.hypot(gap(X + bend[0], p[0]), gap(Y + bend[1], p[1])) for p in pts]), 0)
net = np.clip(1 - (near[1] - near[0]) / 9, 0, 1)
Image.fromarray((np.dstack([clouds, mist, net]) * 255).astype(np.uint8)).save(os.path.join(OUT, 'sky.png'), optimize=True)


def sheet(rows, wide, tall, name):
    """Cada cuadro es una lista de filas de texto: # lleno, + medio, . tenue, o claro."""
    tone = {'#': (226, 226, 226, 255), '+': (255, 255, 255, 190), '.': (255, 255, 255, 90), 'o': (255, 255, 255, 255), 'x': (150, 150, 150, 255)}
    img = Image.new('RGBA', (wide * max(map(len, rows)), tall * len(rows)))
    for r, frames in enumerate(rows):
        for c, frame in enumerate(frames):
            for y, line in enumerate(frame.split('/')):
                for x, mark in enumerate(line):
                    if mark in tone:
                        img.putpixel((c * wide + x + (wide - max(map(len, frame.split('/')))) // 2, r * tall + y + (tall - frame.count('/') - 1) // 2), tone[mark])
    img.save(os.path.join(OUT, name), optimize=True)


sheet([[
    '  o  /  o  /  o  /     ',
    '  +  / + + /  o  /+   +',
    '+   +/  o  / +++ /+   +/ +++ ',
    '  +++++  / +     + /  +++++  ',
    '   .....   / .       . /.         ./ .       . /   .....   ',
    '    .   .    /  .         .  /.           ./  .         .  /    .   .    ',
]], 15, 9, 'splash.png')
# Giran: de frente, de canto, del revés. «x» es el lado en sombra.
LEAF = [' ##  /####x/ ###x/   x', '  ## / ###x/###x /x    ', ' ### /##x##/ ###x', '#### / xxxx', '  #x / ##x / #x  ', ' #x  / ##x / ###x/  x ', ' ##x /#o##x/ ##x ', ' xxxx/#### ']
PETAL = [' ## /###x/ #x ', ' #x /##x ', '###x/ xx ', ' ## /#x  ', '#x /##x/ #x', ' #x/##x', ' ###/##x ', ' xx /###x']
ASH = ['#x/##', '##/ x', '#/#', '#x', '##/#x', 'x#/##', '#', '#/x']
GRASS = ['    #/  ## /#x   ', '   ##/ ##x /x    ', '##   / x## /   ##', '#    / ##  /  x##', '  #/ # /#x ', ' #/ #/# ', '####x', 'x####']
BUBBLE = [' ## /o  #/#  #/ ## '] * 4 + [' # /o #/ # '] * 4
SHARD = ['  #  / #o# /##ox#/ #x# /  x  ', '  #  / #o /#ox / #x /  x  ', ' # / o / # / x ', '  # / o# / xo#/ x# /  x ', '  #  / #o# /#xo##/ #x# /  x  ', ' #  /#o  /#ox /#x  / x  ', '#/o/#/x', ' #/#o/xo/x#/ x']
sheet([LEAF, PETAL, ASH, GRASS, BUBBLE, SHARD], 9, 9, 'drift.png')
