"""Iconos de las piezas pequeñas (yelmos, hombreras, guantes, botas, amuletos y anillos).   python3 tools/ui/build_icons5.py [--look out.png]
Las de conjunto salen de la misma armadura que se ve puesta (tools/characters/build_armor.py), con sus colores."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, '..', 'characters')]
import numpy as np  # noqa: E402
import build_armor as A  # noqa: E402
import build_characters as B  # noqa: E402
import figure as F  # noqa: E402
from build_ui import ROOT, small  # noqa: E402
from PIL import Image  # noqa: E402

TAU = 2 * math.pi


def piece(name, look):
    """Una pieza sola, del muñeco en reposo."""
    style, *colors = A.LOOKS[look]
    p = A.PIECES.index(name)
    yaw, scale = dict(helm=(28, 1.3), shoulders=(20, 2.1), gloves=(20, 2.3), boots=(38, 1.75))[name]
    down = ((9.5, 15, 4), (-9.5, 15, 4))                                        # brazos caídos: el guante se ve entero
    J = B.joints(hands=down if name == 'gloves' else None, lean=0, feet=((5.0, 3.1, 2.5), (-5.0, 3.1, -1.5)) if name == 'boots' else None)
    B.SCALE, old = scale, B.SCALE
    R = B.Raster()
    R.__init__()
    A.STYLES[style](R, J, math.radians(yaw))
    if name == 'gloves':                                                        # dedos: solo en el icono, puesto no caben
        w, q = J['arm'][0][2], A.Piece(R, J, math.radians(yaw), p)
        for k, long in ((-2.4, 4.2), (-.6, 5.4), (1.2, 5.2), (3.0, 4.0)):
            q.cap(B.add(w, (k, -2.5, 2)), B.add(w, (k * 1.15, -2.5 - long, 3)), 1.15, .9, 2, 's' if style != 'leather' else 'm', .8, n=6)
        q.cap(B.add(w, (-3.4, 0, 2)), B.add(w, (-5.6, -3.6, 3)), 1.2, .9, 2, 's' if style != 'leather' else 'm', .9, n=6)
    B.SCALE = old
    first = A.TOP + p * 40
    keep = (R.part >= first) & (R.part < first + (40 if name in ('helm', 'boots') else 8 if name == 'shoulders' and style != 'leather' else 6 if style != 'leather' else 4))
    R.part[~keep] = 0
    o, part, ring = R.draw()
    if name == 'gloves':                                                            # con los dedos hacia arriba, como un trofeo
        o, part, ring = o[::-1], part[::-1], ring[::-1]
    q = np.zeros(part.shape, np.uint8)
    on = part > 0
    q[on] = (1 + p * A.STEP + o[..., 1].astype(int))[on]
    q[ring & ~on] = (p + 1) * A.STEP
    return Image.fromarray(A.paint(q, colors))


def gem_ring(metal, gem, kind):
    """Anillo de frente y algo girado, con su piedra."""
    F.MAT['metal'] = [tuple(int(max(0, min(255, v))) for v in t) for t in A.ramp(metal)]
    F.MAT['gem'] = [tuple(int(max(0, min(255, v))) for v in t) for t in A.ramp(gem)]
    F.NAMES[:] = list(F.MAT)
    F.FOOT = 40.
    R = F.Raster(56)
    for i in range(60):
        t = i / 60 * TAU
        R.ell((11.5 * math.cos(t), 13 + 10.5 * math.sin(t), 3.0 * math.sin(t)), (2.5, 2.5, 3.2), 0, 1, 'metal', .4 + .5 * (math.sin(t) > 0))
    if kind == 0:                                    # piedra redonda
        R.ell((0, 25.5, 3), (7.2, 5.6, 5), 0, 2, 'metal', .6)
        R.ell((0, 26.5, 7), (5.0, 4.6, 3), 0, 3, 'gem', 1.4)
    elif kind == 1:                                  # sello
        R.cap((-5, 25, 3), (5, 25, 3), 4.8, 4.8, 0, 2, 'metal', .8)
        R.cap((-2.6, 25.5, 8), (2.6, 25.5, 8), 2.5, 2.5, 0, 3, 'gem', 1.6)
    elif kind == 2:                                  # punta de cristal
        R.cap((-5.5, 24, 3), (5.5, 24, 3), 2.6, 2.6, 0, 2, 'metal', .8)
        for x, up, r in ((0, 36, 3.6), (-4.6, 31, 2.5), (4.6, 31, 2.5)):
            R.cap((x * .7, 24.5, 5), (x * 1.4, up, 5), r, .6, 0, 3, 'gem', 1.2)
    return Image.fromarray(R.draw()[0])


def amulet(metal, gem, kind):
    F.MAT['metal'] = [tuple(int(max(0, min(255, v))) for v in t) for t in A.ramp(metal)]
    F.MAT['gem'] = [tuple(int(max(0, min(255, v))) for v in t) for t in A.ramp(gem)]
    F.NAMES[:] = list(F.MAT)
    F.FOOT = 44.
    R = F.Raster(56)
    for s in (-1, 1):                                # cadena a eslabones
        for i in range(8):
            u = i / 7
            R.ell((s * (1.5 + 11.5 * math.sin(u * 2.3)), 17 + 21 * u, 0), (1.6, 2.0, 1.4), 0, 1 + i % 2, 'metal', .3 + .5 * (i % 2))
    if kind == 0:
        R.ell((0, 9.5, 2), (8.4, 8.4, 4), 0, 3, 'metal', .5)
        R.ell((0, 9.5, 6), (5.6, 5.6, 3), 0, 4, 'gem', 1.1)
    elif kind == 1:                                  # lágrima
        R.cap((0, 7.5, 3), (0, 18, 3), 7.0, 1.6, 0, 3, 'metal', .5)
        R.cap((0, 7.5, 7), (0, 13.5, 7), 4.6, 1.2, 0, 4, 'gem', 1.2)
    elif kind == 2:                                  # colmillo
        R.ell((0, 16, 2), (5.6, 3.0, 3.4), 0, 3, 'metal', .9)
        R.cap((-.5, 14, 4), (2.6, .5, 4), 4.2, .7, 0, 4, 'gem', .9)
    elif kind == 3:                                  # sol
        for i in range(8):
            a = i / 8 * TAU
            R.cap((6 * math.cos(a), 9.5 + 6 * math.sin(a), 2), (11 * math.cos(a), 9.5 + 11 * math.sin(a), 2), 2.1, .5, 0, 3, 'metal', .9)
        R.ell((0, 9.5, 5), (6.0, 6.0, 3), 0, 4, 'gem', 1.1)
    return Image.fromarray(R.draw()[0])


JEWELS = {
    'ring_plain': (gem_ring, '#9a8f86', '#c9c2d4', 1), 'ring_grove': (gem_ring, '#8a6238', '#8fe05a', 0), 'ring_cinder': (gem_ring, '#5a4a52', '#ff7a2e', 1),
    'ring_dunes': (gem_ring, '#e0a94a', '#4fd0c8', 0), 'ring_sunken': (gem_ring, '#b9d3dc', '#3f9fe0', 2), 'ring_quartz': (gem_ring, '#c9b6f2', '#e07af0', 2),
    'ring_eclipse': (gem_ring, '#f2b93a', '#2a2034', 0), 'ring_mire': (gem_ring, '#6d6a4a', '#9df06a', 1), 'ring_peaks': (gem_ring, '#9fb0c8', '#d0443f', 1),
    'ring_court': (gem_ring, '#f2c96a', '#e0254a', 0),
    'amulet_plain': (amulet, '#9a8f86', '#b8b2c6', 0), 'amulet_seed': (amulet, '#a5793f', '#7fd65a', 1), 'amulet_fang': (amulet, '#8b8496', '#f0e6d0', 2),
    'amulet_tide': (amulet, '#c6dbe4', '#4aa8f0', 1), 'amulet_sun': (amulet, '#f2b93a', '#ff6a3a', 3), 'amulet_veil': (amulet, '#b9a6f0', '#8a4af0', 0),
}


def fit(im, side):
    im = im.crop(im.getbbox())
    k = max(im.size)
    if k > side:
        im = im.resize((max(1, round(im.width * side / k)), max(1, round(im.height * side / k))), Image.NEAREST)
    out = Image.new('RGBA', (side, side))
    out.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return out


if __name__ == '__main__':
    done = {'%s_%s' % (n, k): piece(n, k) for k in A.LOOKS for n in ('helm', 'shoulders', 'gloves', 'boots')}
    done.update({n: f(*a) for n, (f, *a) in JEWELS.items()})
    sheet = Image.new('RGBA', (16 * 70, 4 * 70), (40, 34, 56, 255))
    for i, (name, im) in enumerate(done.items()):
        cell = fit(im, 32)
        cell.save(os.path.join(ROOT, 'icons', name + '.png'))
        small(cell, 20).save(os.path.join(ROOT, 'icons/small', name + '.png'))
        big = cell.resize((64, 64), Image.NEAREST)
        sheet.paste(big, (i % 16 * 70, i // 16 * 70), big)
    if '--look' in sys.argv:
        sheet.save(sys.argv[sys.argv.index('--look') + 1])
