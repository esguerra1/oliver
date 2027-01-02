"""Hojas de las mascotas (las criaturas están en pets.py). Requiere: pip install pillow numpy

  python3 tools/characters/build_pets.py [nombre ...]      assets/enemies/pets/<mascota>_<forma>.png

Rejilla de 12 columnas y 6 filas, celda de 80 con el suelo en la fila 62: S, SE, E, NE, N (andar 8, reposar 4) y una fila a tres
cuartos: comer 4, dormir 4, alegrarse 4. Cada forma es un dibujo propio y más grande; nunca se estira una imagen.
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import build_characters as B
import figure as F
from creature import Raster
from pets import PETS, Life

CELL, FOOT, SCALE = 80, 62, .82


def frame(name, n, yaw, clip, u):
    F.FOOT = float(FOOT)
    R = Raster(CELL, SCALE)
    PETS[name](R, yaw, Life(clip, u), n)
    return R.draw()[0]


def sheet(job):
    name, n = job
    rows = [np.concatenate([frame(name, n, math.radians(d), c, f / k) for c, k in (('walk', 8), ('idle', 4)) for f in range(k)], 1) for d in B.YAWS]
    rows.append(np.concatenate([frame(name, n, math.radians(B.YAWS[1]), c, f / 4) for c in ('eat', 'sleep', 'joy') for f in range(4)], 1))
    o = np.concatenate(rows, 0)
    im = Image.fromarray(o)
    im.save(os.path.join(B.ASSETS, 'enemies', 'pets', '%s_%d.png' % job), optimize=True)
    edge = [s for s, e in (('izq', o[:, ::CELL, 3]), ('der', o[:, CELL - 1::CELL, 3]), ('arriba', o[::CELL, :, 3]), ('abajo', o[CELL - 1::CELL, :, 3])) if e.any()]
    return '%s_%d %s' % (name, n, 'CORTADO %s' % edge if edge else 'bien')


if __name__ == '__main__':
    os.makedirs(os.path.join(B.ASSETS, 'enemies', 'pets'), exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(sheet, [(p, n) for p in sys.argv[1:] or PETS for n in range(3)]):
            print(line)
