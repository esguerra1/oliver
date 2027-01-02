"""Mide el arte del juego y deja una lámina para mirarlo:   python3 .claude/skills/identidad-visual/medir_arte.py SALIDA.png
Solo lee assets/. La lámina trae cada criatura en color, en gris y en negro (los jefes se miran en revisar/)."""
import base64, colorsys, itertools, os, re, sys
from glob import glob
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../aetherveil/')
BOSSES = ('crystal_oracle', 'dune_devourer', 'moss_colossus', 'salt_leviathan', 'vulcanor', 'ekkarion', 'naerun', 'morvath', 'maitehk')
CELL, SIDE = 112, 32
name = lambda f: os.path.basename(f)[:-4]
light = lambda c: (np.asarray(c, float) @ [.2126, .7152, .0722]) / 255


RACES = ('mycelid', 'cinderforged', 'noctalid', 'galid')          # el orden de Appearance.RACE_ORDER
TRAIT = dict(zip(RACES, ('7a1f3d b0304a dd5250 ff8f6b 4d1430', 'd8431f f4752a ffab3d ffe27a 8a2018', '5b2a86 8a3fc0 b968ec e6a8ff 38195a', '1c8fa8 2fc6d2 7ff2ea e0fffa 125a78')))
HEAD = [int(v) for v in re.search(r'AT[^(]*\(\[(\d+), (\d+)', open(ROOT + 'entities/player/head_anchors.gd').read()).groups()]
PACKED = dict(re.findall(r'&"(\w+)": "([\w+/=]+)"', open(ROOT + 'entities/enemies/enemy_frames.gd').read().split('const PACKED')[1].split('\n}')[0]))
INK = dict(re.findall(r'&"(\w+)": "([0-9a-f]+)"', open(ROOT + 'entities/enemies/enemy_frames.gd').read()))        # hojas de un solo canal: sus tonos van aparte
sys.path.append(ROOT + 'tools/characters')
from ink import join

BODY = dict(re.findall(r'&"(\w+)": PackedInt32Array\(\[([\d, -]+)\]', open(ROOT + 'entities/player/character_frames.gd').read()))


def first(f):
    """el primer dibujo, de frente. A las razas les pone su cabeza de siempre (sombrero, llamas, orejas o corona), sin ojos"""
    im = Image.open(f)
    im = Image.fromarray(join(np.array(im), INK[name(f)])) if im.mode == 'L' and name(f) in INK else im.convert('RGBA')
    if name(f) in PACKED:
        x, y, w, h = np.frombuffer(base64.b64decode(PACKED[name(f)]), '<i2')[8 * 6:8 * 6 + 4].tolist()              # hoja recortada: el primero en reposo
        return im.crop((x, y, x + w, y + h))
    if name(f) in RACES:
        x, y, w, h, ox, oy = [int(v) for v in BODY[name(f)].split(',')[:6]]                                  # recortada: a su casilla de 120, pies en 96
        whole = Image.new('RGBA', (120, 120)); whole.paste(im.crop((x, y, x + w, y + h)), (60 + ox, 96 + oy)); im = whole
        x = RACES.index(name(f)) * 9 * 48
        hat = np.array(Image.open(ROOT + 'assets/characters/appearance.png').convert('RGBA').crop((x, 0, x + 48, 48)))
        for i, c in enumerate(TRAIT[name(f)].split()):
            hat[(hat == (255, 0, i, 255)).all(2)] = (*bytes.fromhex(c), 255)
        hat = Image.fromarray(hat); im.alpha_composite(hat, (HEAD[0] - 24, HEAD[1] - 30))                     # Appearance.ANCHOR
    else:
        k = im.height // 5; im = im.crop((0, 0, k, k))
    return im


def shape(im):
    """la silueta, encajada en un cuadrado sin deformarla"""
    a = im.getchannel('A').point(lambda v: 255 * (v > 128)).crop(im.getchannel('A').getbbox())
    a.thumbnail((SIDE, SIDE), Image.NEAREST)
    if max(a.size) < SIDE:
        k = SIDE / max(a.size); a = a.resize((max(1, round(a.width * k)), max(1, round(a.height * k))), Image.NEAREST)
    o = Image.new('L', (SIDE, SIDE)); o.paste(a, ((SIDE - a.width) // 2, SIDE - a.height))
    return np.array(o) > 128


def alike(files, limit):
    s = {name(f): shape(first(f)) for f in files}
    return sorted(((np.logical_and(s[a], s[b]).sum() / np.logical_or(s[a], s[b]).sum(), a, b) for a, b in itertools.combinations(s, 2)), reverse=True), limit


foes = [f for f in sorted(glob(ROOT + 'assets/enemies/*.png')) if not name(f).startswith(BOSSES) and 'pet_' not in f]
races = [f for f in sorted(glob(ROOT + 'assets/characters/*.png')) if name(f) != 'appearance']

for title, files in (('RAZAS', races), ('ENEMIGOS', foes)):
    pairs, limit = alike(files, .8)
    print(f'\n{title}: siluetas que se parecen (1 = idénticas; por encima de {limit} se confunden)')
    for v, a, b in pairs[:6]:
        print(f'  {v:.2f}{" <<" if v > limit else ""}  {a} / {b}')

print('\nSUELOS: tono claro-oscuro de 0 a 1. Ancho: del 5 % más oscuro al 5 % más claro; por encima de 0.35 compite con quien pelea')
for f in sorted(glob(ROOT + 'assets/world/*_ground.png')):
    a = np.array(Image.open(f).convert('RGBA')).reshape(-1, 4); a = a[a[:, 3] > 200][:, :3]
    lo, mid, hi = np.percentile(light(a), [5, 50, 95]); mx = np.maximum(a.max(1), 1).astype(float)
    print(f'  {name(f)[:-7]:18} medio {mid:.2f}  ancho {hi - lo:.2f}{" <<" if hi - lo > .35 else ""}  color {((mx - a.min(1)) / mx).mean():.2f}')

print('\nRAMPAS: el color casi no gira de la sombra a la luz (menos de 12 grados en total)')
src = ''.join(open(f).read() for f in glob(ROOT + 'tools/characters/build_*.py') + glob(ROOT + 'tools/characters/creature.py') + glob(ROOT + 'tools/world/build_*.py') + [ROOT + 'tools/characters/figure.py'])
flat = {}
for k, v in re.findall(r"(\w+)='((?:#[0-9a-f]{6} ?){5})'", src):
    h = [colorsys.rgb_to_hsv(*(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))) for c in v.split()[:4]]
    if len(set(v.split()[:4])) == 4 and all(c[1] > .1 for c in h) and sum(abs((b[0] - a[0] + .5) % 1 - .5) * 360 for a, b in zip(h, h[1:])) < 12:
        flat[k] = v
print('  ' + ', '.join(sorted(flat)))

if len(sys.argv) > 1:
    files, n = foes + races, 11
    out = Image.new('RGB', (n * CELL, -(-len(files) // n) * 3 * CELL), (118, 118, 118))
    for i, f in enumerate(files):
        c = first(f); a = c.getchannel('A'); x, y = i % n * CELL + (CELL - c.width) // 2, i // n * 3 * CELL
        for j, im in enumerate((c, c.convert('L').convert('RGB'), Image.new('RGB', c.size))):
            out.paste(im.convert('RGB'), (x, y + j * CELL), a)
    out.save(sys.argv[1])
