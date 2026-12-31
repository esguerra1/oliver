"""Genera las hojas de los enemigos (los jefes, en build_bosses.py). Requiere: pip install pillow numpy

  python3 tools/characters/build_enemies.py [nombre ...] [--out CARPETA]

Usa el mismo dibujante que build_characters.py (figure.py de nb3-pixel-craft): misma luz, paleta y contorno.
Filas: S, SE, E, NE, N (el oeste es el espejo). Columnas: CLIPS, iguales a las de EnemyVisual.gd.
Cada criatura es una función (foes_*.py, una por zona) que recibe el clip y el avance de 0 a 1 y coloca sus piezas.
Con --out las deja en otra carpeta, para enseñar una propuesta sin tocar el juego.
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import build_characters as B
import figure as F
from creature import Raster, dissolve, dressed
from foes_crystal import glass_wasp, prism_golem, quartz_scorpion, sun_beetle
from foes_dunes import dune_scorpion, sand_djinn, sand_worm
from foes_grove import ether_moth, frost_golem, sapro_beast, sporeling, thorn_shaman
from foes_moor import bronze_guard, ember_salamander, magma_golem
from foes_sanctuary import coral_sentinel, ether_medusa
from pets import drop_pet, flame_pet

CLIPS = (('walk', 8), ('idle', 4), ('windup', 3), ('strike', 3), ('hurt', 1), ('death', 5), ('roar', 4))
YAWS = B.YAWS

# nombre: (función, celda, fila del suelo, escala)
ENEMIES = dict(
    sporeling=(sporeling, 64, 52, .74), sapro_beast=(sapro_beast, 80, 62, .72), thorn_shaman=(thorn_shaman, 80, 68, .76),
    frost_golem=(frost_golem, 112, 88, .88), ether_moth=(ether_moth, 80, 62, .84),
    magma_golem=(magma_golem, 112, 88, .88), ember_salamander=(ember_salamander, 80, 60, .82),
    bronze_guard=(bronze_guard, 80, 69, .75),
    sand_worm=(sand_worm, 96, 74, .92), dune_scorpion=(dune_scorpion, 96, 66, .82), sand_djinn=(sand_djinn, 80, 66, .80),
    coral_sentinel=(coral_sentinel, 96, 76, .84), ether_medusa=(ether_medusa, 80, 66, .84),
    quartz_scorpion=(quartz_scorpion, 112, 76, .82), prism_golem=(prism_golem, 112, 88, .86), glass_wasp=(glass_wasp, 96, 70, .92), sun_beetle=(sun_beetle, 80, 60, .80),
    pet_ember=(flame_pet, 48, 38, .62), pet_drop=(drop_pet, 48, 36, .56), pet_shade=(dressed(ether_moth, wing='night', fungus='shade', cream='shade', plum='night', mustard='night', glow='red', aqua='red'), 48, 38, .42),
    pet_moth=(ether_moth, 48, 38, .40), pet_spore=(sporeling, 48, 36, .42), pet_beast=(sapro_beast, 56, 42, .42))


def row(job):
    name, r = job
    draw, cell, foot, scale = ENEMIES[name]
    F.FOOT = float(foot)
    y = math.radians(YAWS[r])
    out = []
    for clip, count in CLIPS:
        for f in range(count):
            R = Raster(cell, scale)
            draw(R, y, clip, f / count)
            o = R.draw()[0]
            if clip == 'death' and f >= 3:
                dissolve(o, (.35, .75)[f - 3], 7)
            out.append(o)
    return np.concatenate(out, 1)


if __name__ == '__main__':
    args = sys.argv[1:]
    out = os.path.join(B.ASSETS, 'enemies')
    if '--out' in args:
        i = args.index('--out')
        out = args[i + 1]
        del args[i:i + 2]
    names = args or list(ENEMIES)
    with ProcessPoolExecutor() as pool:
        rows = {n: [pool.submit(row, (n, r)) for r in range(len(YAWS))] for n in names}
        for n in names:
            o = np.concatenate([q.result() for q in rows[n]], 0)
            c = ENEMIES[n][1]
            a = o[..., 3].reshape(len(YAWS), c, -1, c).transpose(0, 2, 1, 3) > 0
            cut = a[..., 0, :].any(-1) | a[..., -1, :].any(-1) | a[..., 0].any(-1) | a[..., -1].any(-1)
            path = os.path.normpath(os.path.join(out, n + '.png'))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            Image.fromarray(o).save(path, optimize=True)
            print(n, o.shape[1::-1], 'CORTADO %s' % [tuple(map(int, q)) for q in np.argwhere(cut)][:8] if cut.any() else '')
