"""Iconos del botín de la segunda parte, con el mismo dibujante que su escenario.   python3 tools/ui/build_icons4.py [--look out.png]"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, '..', 'world'), os.path.join(HERE, '..', 'characters')]
from math import cos, pi, sin  # noqa: E402
import creature as E  # noqa: E402
import figure as F  # noqa: E402
import props_eclipse as P  # noqa: E402
import props_torn  # noqa: E402,F401  (materiales)
from build_ui import ROOT, small  # noqa: E402
from PIL import Image  # noqa: E402

TAU = 2 * pi


def chest(R, body, trim, seam=None):
    """Coraza de frente: pecho, hombreras, cinturón y faldón."""
    R.ell((0, 17, 0), (12.5, 12, 8), 0, 1, body)
    for s in (-1, 1):
        R.ell((s * 12, 24, 1), (6.4, 5.4, 6), 0, 2 + s, trim, .2)
        R.cap((s * 3, 28, 2), (s * 8, 30, -1), 2, 1.4, 0, 5, trim, 1)
        R.cap((s * 5, 4, 2), (s * 8, -1, 2), 4.4, 3.2, 0, 7 + s, body, -.3)
    R.ell((0, 7, 2), (11, 2.2, 7.4), 0, 9, trim, 1)
    if seam:
        for i in range(6):
            R.cap((-2.4, 11 + i * 3, 8.4), (2.4, 12.4 + i * 3, 8.4), .8, .6, 0, 10, seam, 3)


def cape(R, cloth, trim, lining):
    """Capa colgada: cuello, caída con pliegues y borde."""
    for i in range(7):
        x = (i - 3) * 1.0
        R.cap((x * 1.6, 28, 0), (x * 4.3, 1 + (i % 2) * 2, 1 + (i % 2) * 2), 2.4, 3.3, 0, 1 + i % 2, cloth if i % 2 else lining, .3 * (i % 2))
        R.ell((x * 4.3, -1 + (i % 2) * 2, 2 + (i % 2) * 2), (3.2, 1.2, 2), 0, 4, trim, 1)
    for s in (-1, 1):
        R.ell((s * 5, 29, 2), (4.6, 2.6, 4), 0, 5, trim, .6)


def ring(R, x, y, r, w, mat, part=1, z=0.0, n=46):
    for i in range(n):
        t = i / n * TAU
        R.ell((x + r * cos(t), y + r * sin(t), z), (w, w, w), 0, part, mat)


# --- Ruinas del Eclipse
def chest_eclipse(R):
    chest(R, 'noche', 'oro')
    for p in range(9):
        t = p / 9 * TAU
        R.ell((6.4 * cos(t), 18 + 6.4 * sin(t), 9), (2.6, 2.6, 1.4), 0, 12, 'flor', 1)
    R.ell((0, 18, 10.5), (4.2, 4.2, 1.6), 0, 13, 'noche', 2)


def cape_eclipse(R):
    cape(R, 'vino', 'oro', 'noche')
    ring(R, 0, 13, 6, 1.1, 'sol', 9, 8)
    R.ell((1.6, 13, 7), (4.6, 4.6, 1.5), 0, 10, 'noche', 2)


def watch(R):
    P._re(R)


def needle(R):
    R.cap((-13, 0, 0), (3, 18, 0), 1.7, 1.5, 0, 1, 'noche', 1)
    R.cap((-9, 5, 1), (-7, 7, 1), 2.3, 2.3, 0, 2, 'oro', 1)
    R.cap((3, 18, 0), (15, 32, 0), 3.4, .4, 0, 3, 'oro', .6)
    ring(R, 4, 19, 6.4, 1.2, 'oro', 4, 2)
    R.ell((4, 19, 3), (3.6, 3.6, 2), 0, 5, 'sol', 2)


# --- Pantanos de Éter Negro
def chest_mire(R):
    chest(R, 'musgo', 'bronce')
    for i, (x, y) in enumerate(((-4, 20), (4, 18), (0, 12))):
        R.cap((x, y + 5, 8), (x, y + 2, 9), .6, .6, 0, 11, 'hilo', 1)
        for k in range(4):
            R.ell((x, y + 1.6 - k * 1.5, 9.5), (2.5, 1.1, 1), 0, 12 + i, 'tablilla', 1)


def cape_mire(R):
    cape(R, 'junco', 'barro', 'musgo')
    for x, y in ((-7, 6), (0, 3), (7, 7)):
        R.ell((x, y + 4, 8), (1.9, 2.4, 1.4), 0, 9, 'rosa', 2)


def bell(R):
    for j in range(17):
        R.ell((0, 5 + j * 1.15, 0), (12.5 - 8 * (j / 16) ** 2, 1.5, 9), 0, 1, 'bronce', 1 if j in (2, 3, 9) else 0)
    R.ell((0, 26, 0), (3, 3, 2), 0, 2, 'bronce', 1)
    R.ell((0, 2.6, 2), (3.2, 3.2, 3), 0, 3, 'rosa', 2)
    R.cap((-4, 16, 8), (-1, 9, 9), .8, .5, 0, 4, 'barro', -1)


def reaper(R):
    R.cap((-12, -1, 0), (4, 30, 0), 1.7, 1.6, 0, 1, 'rama', 1.5)
    E.tube(R, 0, ((4, 30, 0), (12, 29, 0), (17, 21, 0), (16, 12, 0)), (3.4, 3.2, 2.4, .4), 2, 'bronce', .6)
    R.cap((0, 20, 2), (-4, 12, 2), .7, .7, 0, 3, 'hilo', 2)
    R.ell((-5, 9.5, 3), (2.6, 3.4, 1.2), 0, 4, 'tablilla', 2)


# --- Cumbres Escarchadas
def chest_peaks(R):
    chest(R, 'hierro', 'filo', 'hilo')


def cape_peaks(R):
    cape(R, 'lona', 'nieve', 'tabla')
    for i in range(8):
        R.cap((-8 + i * 2.2, 16 + 2 * (i % 2), 7), (-6.4 + i * 2.2, 18 - 2 * (i % 2), 7), 1, 1, 0, 9, 'hilo', 2)


def heart(R):
    R.ell((-4, 17, 0), (7, 7, 6), 0, 1, 'carne', .6)
    R.ell((4, 17, 0), (7, 7, 6), 0, 1, 'carne', .3)
    R.cap((0, 14, 0), (0, 3, 0), 8, 1.6, 0, 1, 'carne', .2)
    for s in (-1, 1):
        R.cap((s * 3, 23, 0), (s * 5, 30, 0), 2, 1.6, 0, 2, 'hierro', 1)
    for a, b, c, d in ((-9, 20, 9, 9), (-9, 10, 8, 20)):
        R.cap((a, b, 7), (c, d, 7), 1.1, 1.1, 0, 3, 'filo', 1)
    R.ell((0, 14.6, 9), (2.6, 3, 1.2), 0, 4, 'brasa', 2)


def axe(R):
    R.cap((-11, -1, 0), (5, 27, 0), 2, 1.8, 0, 1, 'tabla', 1.5)
    for k in range(6):
        R.cap((3 + k * .6, 25 - k * .7, 0), (16 - k * 2.6, 27 - k * 4.4, 0), 2.6, 1.4, 0, 2, 'hierro' if k % 2 else 'filo', .6)
    ring(R, 2, 22, 3.6, 1.1, 'oxido', 3, 4, 24)
    for k in range(3):
        R.cap((-8 + k * 2.4, 6 + k * 4, 2), (-5.6 + k * 2.4, 5.4 + k * 4, 2), .9, .9, 0, 4, 'hilo', 2)


# --- La Corte del Caos
def chest_court(R):
    chest(R, 'loza', 'orla')
    for a, b, c, d in ((-2, 28, 3, 20), (3, 20, -4, 13), (-4, 13, 1, 8), (3, 20, 9, 17)):
        R.cap((a, b, 8.6), (c, d, 8.6), .8, .8, 0, 12, 'orla', 2)


def cape_court(R):
    cape(R, 'velo', 'orla', 'velo')
    for s in (-1, 1):
        for k in range(4):
            E.tube(R, 0, ((s * 2, 15, 7), (s * (7 + k), 20 - k * 4, 8), (s * (10 + k * .6), 21 - k * 6, 8)), (1.6, 2, .5), 9 + s, 'loza', .6)


def eye(R):
    R.ell((0, 15, 0), (13, 8.4, 6), 0, 1, 'loza', .4)
    R.ell((0, 15, 5), (6, 6, 3), 0, 2, 'velo', 1)
    R.ell((0, 15, 8), (2.4, 4.6, 1), 0, 3, 'telar', -1)
    for k in range(7):
        x = (k - 3) * 4
        R.cap((x, 21 - abs(k - 3) * .9, 3), (x * 1.3, 28 - abs(k - 3) * 1.4, 3), 1, .4, 0, 4, 'orla', 1)
    R.cap((0, 8, 4), (2, 0, 4), .9, .6, 0, 5, 'hilo', 2)


def thimble(R):
    for s in (-1, 1):
        R.cap((s * 9, 0, 0), (s * 9, 12, 0), 6, 6.4, 0, 2 + s, 'orla', .2)
        for f in range(4):
            x = s * 9 + (f - 1.5) * 3.4
            R.cap((x, 14, 2), (x * 1.06, 24 - abs(f - 1.5) * 1.6, 3), 1.9, 1.5, 0, 5 + s, 'loza', .5)
            R.cap((x * 1.06, 24 - abs(f - 1.5) * 1.6, 4), (x * 1.1, 32 - abs(f - 1.5) * 2, 3), 1.1, .2, 0, 7 + s, 'filo', 1.5)
        R.ell((s * 9, 3, 2), (6.8, 1.6, 6), 0, 9, 'hilo', 2)


ICONS = dict(chest_eclipse=chest_eclipse, cape_eclipse=cape_eclipse, nexus_eclipse=watch, needle_eclipse=needle, chest_mire=chest_mire, cape_mire=cape_mire, nexus_mire=bell, sickle_mire=reaper,
             chest_peaks=chest_peaks, cape_peaks=cape_peaks, nexus_peaks=heart, axe_peaks=axe, chest_court=chest_court, cape_court=cape_court, nexus_court=eye, thimble_court=thimble)
if __name__ == '__main__':
    sheet = Image.new('RGBA', (8 * 132, 2 * 132), (40, 34, 56, 255))
    for i, (name, draw) in enumerate(ICONS.items()):
        im = P.icono(draw)
        im = im if isinstance(im, Image.Image) else Image.fromarray(im)
        im = im.crop(im.getbbox())
        side = max(im.size)
        if side > 32:
            im = im.resize((max(1, im.width * 32 // side), max(1, im.height * 32 // side)), Image.NEAREST)
        cell = Image.new('RGBA', (32, 32))
        cell.paste(im, ((32 - im.width) // 2, (32 - im.height) // 2))
        cell.save(os.path.join(ROOT, 'icons', name + '.png'))
        small(cell, 20).save(os.path.join(ROOT, 'icons/small', name + '.png'))
        big = cell.resize((128, 128), Image.NEAREST)
        sheet.paste(big, (i % 8 * 132, i // 8 * 132), big)
    if '--look' in sys.argv:
        sheet.save(sys.argv[sys.argv.index('--look') + 1])
