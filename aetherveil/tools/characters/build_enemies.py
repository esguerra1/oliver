"""Genera las hojas de los enemigos (los jefes, en build_bosses.py). Requiere: pip install pillow numpy

  python3 tools/characters/build_enemies.py [nombre ...]

Usa el mismo dibujante que build_characters.py (figure.py de nb3-pixel-craft): misma luz, paleta y contorno.
Filas: S, SE, E, NE, N (el oeste es el espejo). Animaciones: CLIPS y CURVES, en creature.py; las mismas que EnemyVisual.gd.
Cada criatura es una función (foes_*.py, una por zona) que recibe el clip y el avance de 0 a 1 y coloca sus piezas.
Salen la hoja recortada, lo que se rompe al morir (shatter) y entities/enemies/enemy_frames.gd, que dice dónde está cada dibujo.
Las mascotas solo andan y reposan: hoja en cuadrícula de 12 columnas.
"""
import base64
import math
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import build_characters as B
import figure as F
import ink
import regalia
from atlas import halves, pack, trim
from creature import CLIPS, Raster, dressed
from foes_court import FOES as COURT
from foes_crystal import glass_wasp, prism_golem, quartz_scorpion, sun_beetle
from foes_dunes import dune_scorpion, sand_djinn, sand_worm
from foes_grove import ether_moth, frost_golem, sapro_beast, sporeling, thorn_shaman
from foes_march import FOES as MARCH
from foes_moor import bronze_guard, ember_salamander, magma_golem
from foes_sanctuary import coral_sentinel, ether_medusa
from pets import drop_pet, flame_pet

YAWS = B.YAWS
COUNT = sum(n for _, n in CLIPS)
START = {c: sum(n for _, n in CLIPS[:i]) for i, (c, _) in enumerate(CLIPS)}
WIDE = 1024
# Las figuras grandes van en hojas de un solo canal (ink.py): cuatro veces menos memoria.
INKED = {**MARCH, **COURT}
INKS = {}

# nombre: (función, celda, fila del suelo, escala)
ENEMIES = dict(
    sporeling=(sporeling, 64, 52, .74), sapro_beast=(sapro_beast, 80, 62, .72), thorn_shaman=(thorn_shaman, 80, 68, .76),
    frost_golem=(frost_golem, 112, 88, .88), ether_moth=(ether_moth, 96, 70, .84),
    magma_golem=(magma_golem, 112, 88, .88), ember_salamander=(ember_salamander, 80, 60, .82),
    bronze_guard=(bronze_guard, 80, 69, .75),
    sand_worm=(sand_worm, 96, 74, .92), dune_scorpion=(dune_scorpion, 112, 74, .82), sand_djinn=(sand_djinn, 80, 66, .80),
    coral_sentinel=(coral_sentinel, 96, 76, .84), ether_medusa=(ether_medusa, 80, 66, .84),
    quartz_scorpion=(quartz_scorpion, 112, 76, .82), prism_golem=(prism_golem, 112, 88, .86), glass_wasp=(glass_wasp, 96, 70, .92), sun_beetle=(sun_beetle, 80, 60, .80),
    **MARCH, **COURT,
    pet_ember=(flame_pet, 48, 38, .62), pet_drop=(drop_pet, 48, 36, .56), pet_shade=(dressed(ether_moth, wing='night', fungus='shade', cream='shade', plum='night', mustard='night', glow='red', aqua='red'), 48, 38, .42),
    pet_moth=(ether_moth, 48, 38, .40), pet_spore=(sporeling, 48, 36, .42), pet_beast=(sapro_beast, 56, 42, .42))


def row(job):
    name, r = job
    draw, cell, foot, scale = ENEMIES[name]
    F.FOOT = float(foot)
    y = math.radians(YAWS[r])
    out, cut = [], []
    for clip, count in CLIPS[:2] if name.startswith('pet_') else CLIPS:
        for f in range(count):
            R = Raster(cell, scale)
            draw(R, y, clip, f / count)
            o = R.draw()[0]
            if getattr(R, 'face', None):
                regalia.finish(R, o, cell, foot)
            piece, edge = trim(o, foot)
            out.append(o if name.startswith('pet_') else piece)
            if edge:
                cut.append((r, clip, f))
    return out, cut


def save(name, rows):
    cell, foot = ENEMIES[name][1:3]
    folder = os.path.join(B.ASSETS, 'enemies')
    cut = sum((q[1] for q in rows), [])
    flat = None
    if name.startswith('pet_'):
        sheet = np.concatenate([np.concatenate(q[0], 1) for q in rows], 0)
    else:
        cells = sum((q[0] for q in rows), [])
        sheet, spots = pack([c[0] for c in cells], WIDE * 2 if name in INKED else WIDE)
        flat = np.array([(*spots[i], o.shape[1], o.shape[0], ox, oy) for i, (o, ox, oy) in enumerate(cells)], '<i2')
        last = START['death'] + dict(CLIPS)['death'] - 1
        Image.fromarray(halves([q[0][last] for q in rows], cell, foot)).save(os.path.join(folder, 'shatter', name + '.png'), optimize=True)
    if name in INKED:
        sheet, INKS[name] = ink.split(sheet)
    Image.fromarray(sheet).save(os.path.join(folder, name + '.png'), optimize=True)
    print(name, sheet.shape[1::-1], '%.1f MB' % (sheet.size / 1e6), 'CORTADO %s' % cut[:8] if cut else '')
    return flat


def write(tables):
    """enemy_frames.gd. Conserva los enemigos que no se han vuelto a generar."""
    path = os.path.normpath(os.path.join(B.ASSETS, '..', 'entities', 'enemies', 'enemy_frames.gd'))
    lines = dict(re.findall(r'&"(\w+)": "([\w+/=]+)"', open(path).read().split('const INK')[0])) if os.path.exists(path) else {}
    lines.update({n: base64.b64encode(t.tobytes()).decode() for n, t in tables.items() if t is not None})
    tones = dict(re.findall(r'&"(\w+)": "([0-9a-f]+)",', open(path).read().split('const INK')[-1])) if os.path.exists(path) else {}
    tones.update(INKS)
    inks = '\n'.join('\t&"%s": "%s",' % (n, tones[n]) for n in INKED if n in tones)
    body = '\n'.join('\t&"%s": "%s",' % (n, lines[n]) for n in ENEMIES if n in lines)
    clips = ', '.join('&"%s": [%d, %d]' % (c, START[c], n) for c, n in CLIPS)
    open(path, 'w').write(f'''class_name EnemyFrames
## Lo escribe tools/characters/build_enemies.py; no editar a mano. Dónde está cada dibujo de cada enemigo en su hoja recortada.

## Dibujos por lado; hay cinco lados (S, SE, E, NE, N), uno detrás de otro.
const COUNT: int = {COUNT}
## animación -> [primer dibujo, cuántos]
const CLIPS: Dictionary[StringName, Array] = {{ {clips} }}
## Por dibujo, seis enteros de 16 bits: x, y, ancho y alto en la hoja; y desde los pies hasta su esquina.
const PACKED: Dictionary[StringName, String] = {{
{body}
}}
## Tonos de las hojas de un solo canal: el píxel dice cuál (ver ink.py).
const INK: Dictionary[StringName, String] = {{
{inks}
}}

static var _read: Dictionary[StringName, PackedInt32Array] = {{}}


static func of(id: StringName) -> PackedInt32Array:
	if not _read.has(id):
		var bytes := Marshalls.base64_to_raw(PACKED[id])
		var table := PackedInt32Array()
		table.resize(bytes.size() / 2)
		for i in table.size():
			table[i] = bytes.decode_s16(i * 2)
		_read[id] = table
	return _read[id]
''')


if __name__ == '__main__':
    names = sys.argv[1:] or list(ENEMIES)
    with ProcessPoolExecutor() as pool:
        rows = {n: [pool.submit(row, (n, r)) for r in range(len(YAWS))] for n in names}
        write({n: save(n, [q.result() for q in rows[n]]) for n in names})
