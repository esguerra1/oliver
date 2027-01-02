"""El jardín del crepúsculo: glicinias, sauces, farolas curvas, braseros, velas y flores que alumbran.

  python3 tools/world/dusk.py      assets/world/props/{wisteria, willow, street_lamp...}.png

La ciudad vive en un anochecer que no acaba: lo vegetal es violeta y azul, la luz es ámbar. El ámbar solo sale de un fuego o de una
ventana, y el cian solo del éter; así cada luz dice qué es.
"""
import math
import os
import sys

from garden import INK, LEAF, ROOT, WOOD, Pix, hx
from houses import GOLD, LIME, STONE, beam, chip, dim, put, slant
from town import MARBLE, NIGHT, VIOLET, band, done, pennon
from yard import FIRE, IRON, disc

BOUGH = hx('#1a1222 #2e1f38 #48304e #664666 #87607c')
WISTERIA = hx('#2c1a58 #4c2f8e #6f48bc #9468dc #b98cf4 #e0c2ff')
LILAC = hx('#4a1d5c #7c3488 #ac50a8 #d676c0 #f2a4d4 #ffd8ec')
WILLOW = hx('#12304e #1c4c72 #2a7090 #3f9aa8 #72c8c0 #baf2e0')
LILY = hx('#1c3a8c #2c6cd0 #4cb0f4 #a4ecff #f4ffff')


def trunk(p, cx, base, top, wide, lean=0, seed=1):
    """Tronco retorcido: dos cordones que se enroscan, con raíces al pie."""
    for y in range(int(top), base + 1):
        t = (base - y) / (base - top)
        mid = cx + lean * t * t + 3.2 * math.sin(t * 5.5 + seed)
        w = wide * (1 - .5 * t) + 9 * max(0, .14 - t) * 5
        for x in range(int(mid - w / 2), int(mid + w / 2) + 1):
            u = (x - mid) / (w / 2 + .01)
            groove = math.sin(u * 3.4 + t * 13 + seed)
            put(p, x, y, BOUGH, 2.6 - u * 1.3 + (groove > .6) - 1.6 * (abs(groove) < .18))
    return cx + lean + 3.2 * math.sin(5.5 + seed)


def bough(p, a, b, w0, sag=-8):
    for i in range(44):
        t = i / 43
        x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * math.sin(t * math.pi)
        w = w0 * (1 - .65 * t)
        for j in range(-int(w), int(w) + 1):
            put(p, x, y + j, BOUGH, 3 - (j > 0) - (j > w * .5))


def leaves(p, cx, cy, rx, ry, ramp, seed, size=4):
    """Copa por racimos: los de atrás oscuros, los de arriba a la izquierda claros."""
    spots = []
    for i in range(int(rx * ry / 5)):
        a, m = chip(i, seed) * math.tau, math.sqrt(chip(i, seed, 2))
        spots.append((m * math.cos(a), m * math.sin(a), chip(i, seed, 3)))
    spots.sort(key=lambda q: q[1] * .5 - q[2] * .55 - q[0] * .12, reverse=True)
    for n, (u, v, k) in enumerate(spots):
        x, y = cx + u * rx, cy + v * ry
        light = 2.0 - v * 1.5 - u * .7 + k * 1.1
        s = size * (.75 + .5 * k)
        for b in range(int(-s), int(s) + 1):
            for a in range(int(-s * 1.25), int(s * 1.25) + 1):
                d = math.hypot(a / 1.25, b) / s
                if d <= 1 and not (d > .78 and (a + b) % 2):
                    put(p, x + a, y + b, ramp, max(0, light - (b > s * .3) - (d > .8) + (b < -s * .35 and a < 0)))


def strands(p, cx, y0, half, lo, hi, ramp, gap=4, seed=0, tip=None):
    """Racimos que cuelgan: largos al borde de la copa, con la punta clara."""
    for i in range(int(half * 2 / gap)):
        u = (i + .5) / (half * 2 / gap) * 2 - 1
        x = cx + u * half
        long = int(lo + (hi - lo) * (.35 + .65 * chip(i, seed)) * (.55 + .45 * abs(u)))
        top = y0 - math.sqrt(max(0, 1 - u * u)) * 7
        for j in range(long):
            t = j / long
            w = 2.1 * (1 - t) ** .6
            sway = math.sin(j * .13 + i) * 1.5 * t
            for k in range(-int(w), int(w) + 1):
                if (j + k + i) % 4 != 3 or j < 4:
                    put(p, x + sway + k, top + j, ramp, 1.4 + 2.6 * t + (k < 0) * .8 - (j < 5))
        if tip and chip(i, seed, 5) > .45:
            put(p, x + math.sin(long * .13 + i) * 1.5, top + long, tip, 3), put(p, x + math.sin(long * .13 + i) * 1.5, top + long + 1, tip, 4)


def wisteria(ramp, seed):
    """Glicinia: copa ancha y plana, de la que cuelgan racimos."""
    p = Pix(140, 138, seed)
    base = 134
    top = trunk(p, 70, base, 62, 15, 4 if seed % 2 else -4, seed)
    for x, y, w in ((22, 50, 4), (118, 46, 4), (48, 34, 3.4), (94, 32, 3.4)):
        bough(p, (top, 68), (x, y), w)
    strands(p, 70, 64, 60, 12, 36, ramp, 4, seed + 4)
    for x, y, rx, ry in ((30, 50, 28, 15), (111, 48, 27, 15), (70, 50, 36, 17), (52, 31, 30, 18), (90, 30, 29, 18), (70, 22, 28, 15)):
        leaves(p, x, y, rx, ry, ramp, seed + x, 4)
    strands(p, 70, 62, 52, 6, 22, ramp, 7, seed + 9)
    return done(p, base)


def willow():
    """Sauce azul: cortinas de ramas casi hasta el suelo, con gotas de éter en la punta."""
    p = Pix(124, 136, 5)
    base = 132
    trunk(p, 62, base, 48, 14, 0, 2)
    for k, (half, y, lo, hi) in enumerate(((52, 48, 38, 72), (40, 42, 30, 58))):
        strands(p, 62, y, half, lo, hi, WILLOW, 5 if k == 0 else 7, 3 + k * 7, LILY)
    for x, y, rx, ry in ((34, 38, 24, 16), (90, 38, 24, 16), (62, 28, 34, 20), (62, 18, 24, 13)):
        leaves(p, x, y, rx, ry, WILLOW, 9 + x, 4)
    strands(p, 62, 44, 34, 10, 30, WILLOW, 9, 31)
    return done(p, base)


def street_lamp():
    """Farola: tallo de bronce que se curva como un helecho y deja colgar el farol."""
    p = Pix(56, 104, 6)
    base = 100
    for j, w in enumerate((8, 8, 7, 5, 4, 4)):
        for x in range(-w, w + 1):
            put(p, 16 + x, base - j, STONE, 4 - (x > 2) - (j == 0) * 2)
    path = [(16, base - 6 - i) for i in range(62)]
    path += [(16 + 14 - 14 * math.cos(a), base - 67 - 22 * math.sin(a)) for a in [i / 50 * 2.9 for i in range(51)]]
    for i, (x, y) in enumerate(path):
        for k in range(-2, 3):
            put(p, x + k * (1 if i < 62 else .7), y + (0 if i < 62 else k * .5), IRON, 0 if abs(k) == 2 else 4 - (k > 0) - (i % 15 == 0))
    for y in (base - 30, base - 62):
        for x in range(13, 20):
            for j in range(3):
                put(p, x, y + j, GOLD, 2 - (x > 16) - (j == 2))
    ex, ey = path[-1]
    for j in range(5):
        put(p, ex, ey + j, IRON, 3)
    y = ey + 5
    for j, w in enumerate((2, 4, 6, 7)):                                                  # farol
        for x in range(-w, w + 1):
            put(p, ex + x, y + j, IRON, 3 - (x > 2) + (j == 0))
    for j in range(4, 16):
        w = 6 - (j - 4) * .18
        for x in range(-int(w), int(w) + 1):
            put(p, ex + x, y + j, FIRE if abs(x) != 2 and abs(x) < int(w) else IRON, (4 if abs(x) < 2 and j > 7 else 3 if j > 6 else 2) if abs(x) != 2 and abs(x) < int(w) else 2)
    for j, w in enumerate((6, 4, 2, 1)):
        for x in range(-w, w + 1):
            put(p, ex + x, y + 16 + j, IRON, 3 - (x > 1))
    return done(p, base)


def brazier():
    """Pebetero: columna corta y taza de bronce. La llama es de LiveArt."""
    p = Pix(46, 62, 7)
    base = 58
    band(p, 9, base - 7, 37, MARBLE, 8, False), band(p, 12, base - 13, 34, MARBLE, 6, False)
    for y in range(base - 33, base - 13):
        for x in range(15, 31):
            put(p, x, y, MARBLE, 0 if x in (15, 30) else 4 - (x > 24) - ((x - 15) % 5 == 0))
    band(p, 12, base - 37, 34, MARBLE, 5)
    for j in range(13):
        w = 19 * math.sqrt(max(0, 1 - (j / 13.5) ** 2))
        for x in range(-int(w), int(w) + 1):
            put(p, 23 + x, base - 49 + j, GOLD, 2.3 - x / 13 - (j > 8) + (j == 2) - 1.6 * (j == 4))
    disc(p, 23, base - 49, 19, 4, GOLD, 2)
    for x in range(-15, 16):
        for y in (-1, 0, 1, 2):
            if abs(x) < 16 - abs(y) * 3:
                put(p, 23 + x, base - 49 + y, FIRE, 1 + 3 * chip(x // 2, y, 7))
    return done(p, base)


def candles(seed):
    """Velas derretidas de varias alturas; cada una con su llama pintada mínima (la viva va encima)."""
    p = Pix(40, 40, seed)
    base = 36
    row = ((8, 12, 3), (31, 10, 3), (20, 24, 4), (13, 17, 3), (27, 16, 3)) if seed % 2 else ((9, 15, 3), (20, 11, 3), (29, 21, 4), (35, 9, 3))
    for x, tall, w in row:
        for y in range(base - tall, base):
            for i in range(-w, w + 1):
                put(p, x + i, y, LIME, (4 if i < 0 else 3) - (i == w) - (y > base - 4) * (i > 0) + (y < base - tall + 3))
        for i in range(-w - 1, w + 2):
            for j in range(3 if abs(i) <= w else 2):
                put(p, x + i, base - j, LIME, 3 - (i > 0))
        for d in range(3):
            put(p, x - w + d * w, base - tall + 3 + 3 * chip(d, x), LIME, 2)
        for j, c in enumerate((2, 3, 4, 5, 4, 2)):
            put(p, x + (j == 5), base - tall - 1 - j, FIRE, c)
            if j in (1, 2, 3):
                put(p, x - 1, base - tall - 1 - j, FIRE, 3), put(p, x + 1, base - tall - 1 - j, FIRE, 3)
    return done(p, base)


def glow_lily(seed):
    """Lirio de éter: bulbo encendido sobre un corro de hojas, con zarcillos."""
    p = Pix(46, 50, seed)
    base = 46
    for i in range(15):
        u = i / 14 * 2 - 1
        p.blade(23 + u * 9, base - 1 + (1 - abs(u)) * 2, int(11 + 7 * chip(i, seed)), u * 13, WILLOW[:5] if i % 3 else LEAF[1:5], 2)
    for x, tall, r in ((23, 25, 6), (11, 15, 4.4), (35, 17, 4.8)) if seed % 2 else ((18, 22, 5.6), (32, 15, 4.6)):
        for j in range(tall - 4):
            put(p, x + math.sin(j * .3) * .8, base - j, WILLOW, 2)
        for j in range(-int(r * 1.7), int(r) + 1):
            w = r * math.sqrt(max(0, 1 - (j / (r + .2)) ** 2)) if j > 0 else r * (1 + j / (r * 1.75)) ** .8
            for i in range(-int(w), int(w) + 1):
                d = abs(i) / (w + .5)
                put(p, x + i, base - tall + j, LILY, 4.6 - d * 2.6 - (j > r * .4) + (i < 0) * .4)
        for s in (-1, 1):
            for j in range(9):
                put(p, x + s * (1 + j * .8), base - tall - r - 2 - 4 * math.sin(j / 4.5), LILY, 2 + (j > 6) * 2)
    return done(p, base)


def topiary():
    """Ciprés en maceta de piedra, con florecillas de luz."""
    p = Pix(48, 84, 9)
    base = 80
    for y in range(base - 20, base):
        t = (y - base + 20) / 20
        w = 13 - 5 * t + 3 * (t > .84)
        for x in range(-int(w), int(w) + 1):
            put(p, 24 + x, y, NIGHT if .25 < t < .5 else MARBLE, (1 + (x % 4 == 0)) if .25 < t < .5 else 4 - (x > 3) - (t > .8))
    band(p, 9, base - 23, 39, MARBLE, 5)
    for k in range(9):                                                                    # pisos de hojas, de abajo arriba
        w, y = 15 * (1 - k / 9) ** .7 + 2, base - 26 - k * 5.6
        leaves(p, 24, y, w, 5, WILLOW, 40 + k, 2.6)
    for i in range(15):
        t = chip(i, 7)
        x, y = 24 + (chip(i, 8) * 2 - 1) * 12 * (1 - t) ** .75, base - 28 - t * 42
        put(p, x, y, LILY, 4), put(p, x + 1, y, LILY, 3), put(p, x, y + 1, LILY, 2)
    return done(p, base)


def violet_bush(ramp, seed):
    """Mata de hojas largas, clara en las puntas."""
    p = Pix(62, 46, seed)
    base = 42
    for i in range(46):
        u = chip(i, seed) * 2 - 1
        deep = chip(i, seed, 2)
        x0, tall, lean = 31 + u * 13, 15 + 17 * (1 - abs(u)) * chip(i, 4), u * 15
        for j in range(int(tall)):
            t = j / tall
            x, y = x0 + lean * t * t, base - deep * 4 - j
            put(p, x, y, BOUGH, 2)
            if j > 4 and j % 4 < 3:
                for s in (-1, 1):
                    for k in range(1, 4 - (t > .8)):
                        put(p, x + s * k, y - k * .7 + 1, ramp, .8 + 3 * t + (s < 0) * .8 + (k == 3) * .5)
        put(p, x0 + lean, base - deep * 4 - tall, ramp, 5)
    return done(p, base)


def ruin_arch():
    """Arco ojival roto, con hiedra violeta: lo que queda de la ciudad de antes."""
    p = Pix(128, 146, 12)
    base = 142
    cx = 64
    for y in range(6, base):
        for x in range(4, 124):
            a = abs(x - cx)
            def into(r):
                return a <= r and (y >= 74 or math.hypot(a + r * .5, y - 74) <= r * 1.5)
            whole = y > 16 + 14 * chip(x // 9, 2) + max(0, x - 78) * .9 and not (x > 92 and y < 50 + chip(x // 6, 5) * 12)
            if into(50) and not into(33) and whole:
                k = math.atan2(min(0, y - 74), x - cx) * 7 if y < 74 else y / 12
                edge = not into(48.6) or into(34)
                put(p, x, y, MARBLE, 0 if edge or k % 1 < .09 else 3 + (k % 1 < .22) + (chip(int(k * 1), x > cx) > .6) - (x > cx) - (into(38)))
    for s in (-1, 1):
        band(p, cx + s * 42 - 13, 72, cx + s * 42 + 14, MARBLE, 6), band(p, cx + s * 42 - 14, base - 9, cx + s * 42 + 15, MARBLE, 10, False)
    for i in range(70):
        t = chip(i, 3)
        x, y = 17 + 7 * math.sin(t * 9) + chip(i, 4) * 9, base - 6 - t * 78
        for a in range(-2, 3):
            put(p, x + a, y + abs(a) // 2, WISTERIA, 1 + 3.4 * chip(i, a) - (a > 0))
    return done(p, base)


def statue():
    """La primera Guardiana: figura encapuchada que sostiene una esfera de éter, sobre pedestal."""
    p = Pix(50, 104, 13)
    base = 100
    band(p, 6, base - 8, 44, MARBLE, 9, False)
    for y in range(base - 30, base - 8):
        for x in range(10, 40):
            put(p, x, y, MARBLE, 0 if x in (10, 39) else 4 - (x > 27) - (y > base - 12))
    band(p, 7, base - 34, 43, MARBLE, 6)
    for y in range(base - 90, base - 33):
        t = (y - base + 90) / 57
        w = 6.5 * math.sin(min(1, t * 4.2) * math.pi / 2) if t < .22 else 6 + 8 * ((t - .22) / .78) ** .8
        w = max(1, w)
        for x in range(-int(w), int(w) + 1):
            fold = math.sin(x * 1.25 + t * 3)
            put(p, 25 + x, y, MARBLE, 3.6 - x / w * 1.2 + (fold > .7) * .9 - (fold < -.6) * 1.2 - (t < .22) * .2)
    for j in range(8):                                                                    # rostro en sombra
        for i in range(-3, 4):
            if abs(i) < 4 - (j > 5) * 2 - (j == 0):
                put(p, 25 + i, base - 85 + j, MARBLE, 1)
    for s in (-1, 1):
        slant(p, (25 + s * 9, base - 62), (25 + s * 2, base - 54), 5, MARBLE)
    p.ball(25, base - 57, 5, 5, LILY)
    return done(p, base)


def planter_bed(w=92):
    """Arriate con bordillo de mármol: flores violetas y azules, y dos lirios."""
    p = Pix(w, 40, 14)
    base = 36
    for i in range(w // 2):
        x = 7 + chip(i, 1) * (w - 14)
        p.blade(x, base - 9 + chip(i, 2) * 3, int(8 + 9 * chip(i, 3)), (chip(i, 4) - .5) * 7, LEAF[:5] if i % 3 else WILLOW[:5], 2)
    for i in range(w // 3):
        x, y = 7 + chip(i, 5) * (w - 14), base - 14 - chip(i, 6) * 11
        c = (WISTERIA, LILAC, LILY)[int(chip(i, 7) * 3) % 3]
        for a, b in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)):
            put(p, x + a, y + b, c, 3 + (b < 0) - (b > 0))
        put(p, x, y, GOLD, 3)
    band(p, 2, base - 9, w - 2, MARBLE, 10, False)
    for x in range(6, w - 6, 3):
        put(p, x, base - 5, GOLD, 2)
    return done(p, base)


ALL = dict(wisteria=lambda: wisteria(WISTERIA, 3), wisteria_rose=lambda: wisteria(LILAC, 6), willow=willow, street_lamp=street_lamp, brazier_tall=brazier, candles_a=lambda: candles(1), candles_b=lambda: candles(2),
           glow_lily=lambda: glow_lily(1), glow_lily_b=lambda: glow_lily(2), topiary=topiary, bush_wisteria=lambda: violet_bush(WISTERIA, 3), bush_lilac=lambda: violet_bush(LILAC, 8), ruin_arch=ruin_arch, statue=statue, planter_bed=planter_bed)
if __name__ == '__main__':
    for name in sys.argv[1:] or ALL:
        im = ALL[name]()
        im.save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
        print(name, im.size)
