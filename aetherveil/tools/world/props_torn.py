"""Objetos de los Pantanos de Éter Negro, las Cumbres Escarchadas y la Corte del Caos. Mismo dibujante que build_props.py.
Cada zona tiene su familia: agua negra, cera y rosa de tinta; hierro, nieve y cuerda roja; porcelana cosida con oro y un solo rojo, el hilo."""
import math
import numpy as np
import build_props as W
import figure as F
from props_eclipse import aro, bloque

S, TAU, sin, cos, pi = W.Scene, math.tau, math.sin, math.cos, math.pi
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    rama='#131824 #222a3a #3a4354 #66707c #0a0d16', musgo='#14302e #1f4a42 #356a58 #7fae86 #0c201f', junco='#33505a #55808a #8fb8b4 #dcefe0 #1c303a', cera='#8a7a6a #c4b498 #eee0c0 #fffaf0 #4c4038',
    bronce='#3a3a34 #5c6050 #888c6c #c8c89a #22221e', tablilla='#4a3a38 #7a5e4c #b08e68 #e4cc9c #2a2024', barro='#1a1420 #2c2230 #443644 #6c5a62 #0e0a14', rosa='#a82c68 #f0559a #ff9cc4 #fff0f6 #5c1444', limo='#0f2230 #1d3c48 #33606a #7fb0a8 #091522',
    hierro='#1a2030 #2c3448 #4a566e #8e9cb4 #0c101c', filo='#4a4e5c #78808e #b0b8c2 #f0f4f6 #23262f', oxido='#3a1a1a #5c2a24 #84443a #b87458 #200e10', carne='#4a0c1a #7c1626 #b02c38 #e06a60 #26060e', fauce='#0c0814 #1a1020 #2c1828 #4c2434 #06040a',
    nieve='#6a7ea4 #9cb4d0 #d6e4f2 #ffffff #42547a', hielo='#3a6a98 #6aa6cc #aadcee #f4ffff #1e3c64', tabla='#1e1c28 #342e3c #524650 #7e6e74 #110f18', pino='#0e1c2a #18303e #2a4c5a #527c88 #080f1a', lona='#3a3440 #5c525c #867680 #b8a8a8 #221e28', piel='#5a6070 #8a92a0 #bac0c6 #e6ece8 #323644',
    hilo='#8c1424 #d83a38 #ff6a52 #ffb090 #4c0a1c', brasa='#d0481c #ff8c2c #ffd05c #fff6c8 #7c1e14',
    loza='#7c6888 #b8a6b8 #e8dcdc #fffaf2 #483850', loza2='#54445e #806e88 #ac98a8 #d8c8cc #30263a', orla='#6e3a1e #b06f2c #eab04a #fff0ae #3c1c1c', velo='#4c0e24 #861a30 #be3038 #f0604c #2c0818', telar='#241a34 #3c2e52 #5c4a76 #8c78a4 #140e20', vacio='#0c0816 #171024 #261a38 #44305c #06040c').items()})
F.NAMES[:] = list(F.MAT)


def cord(s, pts, part, mat='hilo', n=26, fall=5, front=6, r=1.1):
    """Cuerda que cuelga entre puntos."""
    for a, b in zip(pts, pts[1:]):
        for i in range(n): u = i / (n - 1); s.ball(*[a[k] + (b[k] - a[k]) * u - (fall * sin(pi * u) if k == 1 else 0) for k in range(3)], r, mat, part, front)


def tag(s, x, y, z, part, lit=True):
    """Tablilla con un nombre; encendida si alguien aún lo dice."""
    s.rod((x, y, z), (x, y - 7, z), 3., 3., 'tablilla', part, 3, n=7)
    for i, d in enumerate((-1, -3.6, -6)): s.rod((x - 1.4, y + d, z + 3), (x + (1.4, .4, 1)[i], y + d, z + 3), .75, .75, 'rosa' if lit and i == 0 else 'barro', part + 1, 6, n=3)


def flame(s, x, y, z, h=5., part=80, mat='brasa', front=8):
    s.rod((x, y, z), (x, y + h, z), h * .36, .4, mat, part, front, n=7)


# ------------------------------------------------------------------------------------------------ Pantanos de Éter Negro
def willow(seed, n=5, big=1.):
    def f():
        s = S(int(250 * big), foot=int(224 * big), seed=seed); r = s.rng; g = 1 if seed % 2 else -1; q = big
        for a in range(8): t = a / 8 * TAU; s.rod((0, 18 * q, 0), (cos(t) * 30 * q, -1, sin(t) * 19 * q), 6.5 * q, 1.6, 'rama', 1, n=18)
        s.rod((0, 4, 0), (g * 8 * q, 60 * q, 0), 11 * q, 7.5 * q, 'rama', 1, n=50); s.rod((g * 8 * q, 60 * q, 0), (g * -4 * q, 112 * q, 0), 7.5 * q, 4.4 * q, 'rama', 1, n=50); k = 0
        for (x, y), (ex, ey) in (((g * 6, 66), (g * 62, 100)), ((g * 2, 84), (g * -56, 118)), ((g * -3, 104), (g * 30, 148)), ((g * -4, 112), (g * -28, 158)), ((g * 2, 96), (g * 54, 128))):
            x, y, ex, ey = (v * q for v in (x, y, ex, ey)); s.rod((x, y, 0), ((x + ex) / 2, (y + ey) / 2 + 5, 2), 5 * q, 3.2 * q, 'rama', 2, n=30); s.rod(((x + ex) / 2, (y + ey) / 2 + 5, 2), (ex, ey, 0), 3.2 * q, 1., 'rama', 2, n=30)
            for i in range(9):                                                  # melena de musgo, en hebras largas
                u = .2 + i * .1; px, py = x + (ex - x) * u, y + (ey - y) * u + 4 * (1 - abs(2 * u - 1)); L = (22 + r.random() * 30) * q; s.rod((px, py, 1), (px + r.uniform(-2, 2), py - L, 1), 2.1, .7, 'musgo' if i % 3 else 'junco', 3 + i % 2, -1, n=int(L))
            for u in (.45, .72, .97)[:n]: px, py = x + (ex - x) * u, y + (ey - y) * u + 4 * (1 - abs(2 * u - 1)); L = 18 + r.random() * 20; s.rod((px, py, 3), (px, py - L, 3), .8, .8, 'junco', 5, 4, n=int(L)); tag(s, px, py - L, 3, 6 + k, k % 3 != 1); k += 2
        for i in range(5): s.ball(r.uniform(-9, 9) * q, 10 + i * 13, 8, (5, 4, 3), 'musgo', 40, 4)
        return s.image()
    return f


def name_boat():
    s = S(130)
    for i in range(61): u = (i - 30) / 30; w = 13 * max(0, 1 - u * u) ** .5 + 1; y = 5 + 9 * u * u; s.ball(u * 44, y - 3, 0, (1.8, 5, w), 'rama', 1); s.ball(u * 44, y + 2, 0, (1.8, 1.4, w + .8), 'tablilla', 2, 1); s.ball(u * 40, y + 2.4, 0, (1.8, 1, max(.5, w - 2)), 'barro', 3, 3)
    for x, h in ((-22, 10), (-10, 15), (2, 8), (14, 13), (24, 9)): s.rod((x, 6, 2), (x, 6 + h, 2), 2.6, 2.4, 'cera', 4, 9, n=12); flame(s, x, 7 + h, 2, 5, 5, 'rosa', 12)
    return s.image()


def ink_reeds(seed):
    def f():
        s = S(90, seed=seed)
        for i in range(12): x = (i - 5.5) * 3.8 + s.rng.uniform(-2, 2); h = s.rng.uniform(20, 46); s.rod((x, 0, i % 3 * 3), (x + s.rng.uniform(-7, 7), h, i % 3 * 3), 1.6, .8, 'junco' if i % 4 else 'musgo', 1 + i % 3, n=30); (i % 3 == 0) and s.rod((x, h - 6, i % 3 * 3 + 1), (x, h + 4, i % 3 * 3 + 1), 2.5, 2.2, 'tablilla', 5, 2, n=9)
        return s.image()
    return f


def name_post():
    s = S(110); s.rod((0, 0, 0), (0, 58, 0), 3.8, 3., 'rama', 1, n=42); s.rod((-20, 50, 0), (20, 54, 0), 2.8, 2.2, 'rama', 2, 1, n=32); s.ball(0, 60, 0, (4, 2, 4), 'musgo', 3, 2)
    for i in range(4): x = -16 + i * 10.6; s.rod((x, 50, 3), (x, 41 - 5 * (i % 2), 3), .8, .8, 'junco', 3, 3, n=8); tag(s, x, 40 - 5 * (i % 2), 3, 4 + i * 2, i != 1)
    return s.image()


def mire_bell():
    s = S(170)
    for x in (-1, 1): s.rod((x * 34, 0, 0), (x * 24, 96, 0), 5, 4, 'rama', 1, n=54); s.rod((x * 33, 12, 4), (x * 12, 2, 8), 3, 2.4, 'rama', 1, 2, n=20)
    s.rod((-34, 94, 0), (34, 94, 0), 5, 5, 'rama', 2, 2, n=46); s.ball(-16, 99, 0, (12, 3, 5), 'musgo', 9, 4)
    for i in range(46): u = i / 45; r = 5 + 13 * u ** .55 + 5 * max(0, u - .8) * 5 * .6; s.ball(0, 86 - 48 * u, 3, (r, 1.9, r), 'bronce', 3 + (1 if .72 < u < .8 or .1 < u < .16 else 0), 4)
    s.ball(0, 34, 7, (4.4, 5, 4.4), 'barro', 6, 6); s.ball(-10, 60, 18, (6, 10, 2), 'musgo', 7, 9); cord(s, ((2, 30, 10), (6, 8, 14)), 8, 'junco', 20, 0, 12)
    for i, d in enumerate((66, 61, 56)): s.rod((-4, d, 21), (5 - 2 * (i % 2), d, 21), .8, .8, 'rosa', 10, 14, n=8)
    return s.image()


def ink_lily():
    s = S(60)
    for x, z, r in ((-9, 0, 10), (8, 5, 8), (4, -7, 6)): s.ball(x, 0, z, (r, 1.2, r), 'musgo', 1 + int(x), 0)
    for p in range(8): t = p / 8 * TAU; s.ball(-9 + 4 * cos(t), 4, 4 * sin(t), (3, 3.6, 3), 'rosa', 9, 1)
    s.ball(-9, 7, 1, (2.2, 2.6, 2.2), 'cera', 10, 5); return s.image()


def stilt_hut(seed):
    def f():
        s = S(230, foot=204, seed=seed); a = 40
        for x in (-34, -12, 12, 34): s.rod((x * 1.06, 0, 6), (x, 34, 2), 3.6, 3., 'rama', 1, n=26)
        bloque(s, -a - 8, a + 8, 30, 35, 12, 'tablilla', 2, 3)
        for i in range(6): bloque(s, -a, a, 35 + i * 8, 43 + i * 8, 3, 'barro' if (i + seed) % 3 else 'tablilla', 4 + i, i + seed)
        for i in range(46): u = i / 45; w = (a + 15) * (1 - u ** 1.25); s.rod((-w, 82 + i * .95, 4 - 4 * u), (w, 82 + i * .95, 4 - 4 * u), 2.2, 2.2, 'junco' if (i // 5) % 2 else 'musgo', 12 + (i // 5) % 2, 70, n=int(w) + 4)
        bloque(s, -10, 10, 35, 68, 1, 'fauce', 20); bloque(s, 20, 31, 48, 60, 1, 'rosa', 21); bloque(s, 25, 26, 48, 60, 1, 'rama', 22)
        for i in range(4): x = -34 + i * 7; s.rod((x, 82, 12), (x, 70 - 5 * (i % 2), 12), .8, .8, 'junco', 23, 90, n=8); tag(s, x, 69 - 5 * (i % 2), 12, 30 + i * 2, i % 2 == 0)
        for i in range(7): s.rod((-4 + i * .2, 34 - i * 5, 14 + i * 2), (6 + i * .2, 34 - i * 5, 14 + i * 2), 1.5, 1.5, 'tablilla', 25, 90, n=8)
        return s.image()
    return f


def mirror_mourner():
    """Quien mira el agua para ver a quien ya no está."""
    s = S(140); s.ball(0, 2, 0, (26, 3.4, 18), 'barro', 1)
    for i in range(13): t = i / 13 * TAU; s.rod((5 * cos(t), 48, 4 * sin(t) - 2), (17 * cos(t), 3, 13 * sin(t) + 4), 5.4, 4.6, 'limo' if i % 2 else 'rama', 2 + i % 2, n=26)
    s.ball(0, 50, 0, (12, 10, 9), 'limo', 5, 1); s.ball(0, 66, 6, (8.6, 9.4, 8.8), 'limo', 6, 2); s.ball(0, 63, 12, (5.4, 7, 4), 'fauce', 7, 4)
    for x in (-1, 1): s.rod((x * 10, 50, 3), (x * 8, 34, 15), 3.8, 3, 'limo', 8, 4, n=14); s.rod((x * 8, 34, 15), (x * 2, 38, 20), 2.6, 2.2, 'piel', 9, 8, n=8); s.ball(x * 2, 64, 15, (1.1, .8, .8), 'rosa', 10, 12)
    flame(s, 0, 40, 21, 9, 11, 'rosa', 14); return s.image()


def wax_lamp():
    s = S(110); s.rod((0, 0, 0), (0, 44, 0), 3.2, 2.6, 'rama', 1, n=32); s.ball(0, 46, 0, (9, 2.6, 8), 'rama', 2, 1)
    for x, z, h in ((-4, 2, 12), (3, 3, 17), (0, -3, 9)): s.rod((x, 47, z), (x, 47 + h, z), 2.8, 2.4, 'cera', 3, 2, n=12); flame(s, x, 48 + h, z, 7, 4, 'rosa', 6)
    for i, x in enumerate((-7, -2, 4, 8)): s.rod((x, 46, 5), (x, 38 - 5 * (i % 2), 6), 1.6, .6, 'cera', 5, 5, n=9)
    return s.image()


def mire_rock(seed):
    def f():
        s = S(90, seed=seed)
        for i, (x, z, r) in enumerate(((-13, 2, 9), (5, -3, 13), (17, 5, 7), (-2, 9, 6))): s.ball(x, r * .6, z, (r * 1.25, r * .9, r), 'limo' if (i + seed) % 3 else 'rama', 1 + i, i * .5)
        s.ball(3, 14, -1, (11, 3, 7), 'musgo', 9, 5); s.ball(-12, 9, 3, (8, 3, 5), 'musgo', 9, 5); return s.image()
    return f


def drowned_root(seed):
    def f():
        s = S(150, seed=seed); g = 1 if seed % 2 else -1
        for k, (x, h, e) in enumerate(((-30, 34, 26), (-6, 52, 40), (16, 30, 46))):
            W_ = 26
            for i in range(W_ + 1): u = i / W_; s.ball(g * (x + (e - x) * u), h * sin(pi * u), 3 * k, (4.8 - 2 * u, 4.8 - 2 * u, 5), 'rama', 1 + k, k)
        for x, y in ((-12, 30), (4, 50), (20, 26)): s.ball(g * x, y, 6, (7, 3, 4), 'musgo', 8, 6); s.rod((g * x, y, 6), (g * x, y - 14, 6), 1.6, .5, 'musgo', 8, 6, n=12)
        return s.image()
    return f


def names_stone():
    """Monolito del pantano: una losa de tablillas que nadie ha vuelto a leer."""
    s = S(190, seed=4); s.ball(0, 3, 0, (30, 6, 19), 'barro', 1); W.block(s, -20, 20, 4, 14, 13, 'limo', 2, 3)
    for i in range(10): w = 17 - i * .9; bloque(s, int(-w), int(w), 14 + i * 8, 22 + i * 8, 2, 'limo' if i % 2 else 'rama', 3 + i, 9 + i)
    for i in range(7):
        for j in (-1, 0, 1): y = 88 - i * 11; s.rod((j * 9 - 3, y, 20), (j * 9 + 3 - (i + j) % 3, y, 20), 1., 1., 'rosa' if (i + j * 2) % 3 else 'junco', 30, 90, n=6)
    for a in (-1, 1): s.rod((a * 12, 92, 0), (a * 26, 116, -2), 4, 1.4, 'rama', 32, 3, n=20); s.rod((a * 20, 106, 0), (a * 34, 108, 0), 2, .8, 'rama', 32, 3, n=12)
    for i in range(5): x = -28 + i * 14; y = 104 - abs(i - 2) * 1.; s.rod((x, y, 3), (x, y - 12, 3), .8, .8, 'junco', 33, 4, n=10); tag(s, x, y - 13, 3, 34 + i * 2, i % 2 == 0)
    return s.image()


def trophy_mire():
    s = S(64); W.block(s, -11, 11, 0, 7, 9, 'rama', 1, 1); s.ball(0, 10, 0, (9, 3, 7), 'cera', 2, 2); s.ball(0, 24, 0, (9, 11, 6), 'limo', 3); s.ball(0, 23, 4, (6, 8, 4), 'junco', 4, 2)
    for x in (-1, 1): s.ball(x * 2.6, 25, 8, (1.6, 1.2, .8), 'rosa', 5, 6); s.rod((x * 6, 30, 0), (x * 13, 41, -1), 2, .6, 'rama', 6, 1, n=10)
    flame(s, 0, 34, 2, 8, 7, 'rosa', 5); return s.image()


# ------------------------------------------------------------------------------------------------ Cumbres Escarchadas
def frost_cabin(seed):
    def f():
        s = S(250, foot=220, seed=seed); a = 50
        for i in range(7): bloque(s, -a, a, i * 8, i * 8 + 8, 3, 'tabla', 2 + i % 2, i + seed)
        for i in range(46): u = i / 45; w = (a + 13) * (1 - u) + 2; d = 4 * sin(u * 3); bloque(s, int(-w) - 2, int(w) + 2, 54 + i, 56 + i, 2, 'nieve' if i > 3 else 'tabla', 12 + (i > 3) + (i // 9) % 2)
        bloque(s, -13, 13, 0, 36, 1, 'fauce', 20)
        for x in (-9, -3, 3, 9): bloque(s, x - 2, x + 2, 0, 35, 1, 'tabla', 21 + (x > 0), 3)
        for y, d in ((10, 5), (22, -4)): cord(s, ((-18, y, 2), (18, y + d, 2)), 24, 'hilo', 24, 0, 200)      # atada por fuera
        for x in (-34, 34): bloque(s, x - 8, x + 8, 20, 34, 1, 'brasa' if (x > 0) == (seed % 2 == 1) else 'fauce', 26); bloque(s, x - 1, x + 1, 20, 34, 1, 'tabla', 27); bloque(s, x - 8, x + 8, 26, 28, 1, 'tabla', 27)
        for x in (-46, -40, -22, 20, 31, 44): s.rod((x, 55, 2), (x, 46 - abs(x) % 7, 2), 1.9, .4, 'hielo', 28, 200, n=10)
        s.ball(-38, 3, 14, (18, 7, 8), 'nieve', 30, 210); s.ball(36, 3, 14, (20, 8, 8), 'nieve', 30, 210); return s.image()
    return f


def rope_post():
    s = S(150); s.rod((0, 0, 0), (0, 62, 0), 3.4, 2.8, 'tabla', 1, n=40); s.ball(0, 63, 0, (4.6, 2.6, 4.4), 'nieve', 2, 2); s.ball(0, 1, 2, (10, 3, 7), 'nieve', 2, 2); cord(s, ((-56, 44, 3), (0, 52, 4), (56, 44, 3)), 3)
    for x, y in ((-34, 42), (-16, 45), (20, 45), (40, 42)): s.rod((x, y, 5), (x + 2, y - 11, 5), 2.4, .8, 'hilo', 4, 7, n=8)
    return s.image()


def snow_pine(seed):
    def f():
        s = S(210, foot=188, seed=seed); tall = 124 + seed * 3; s.rod((0, 0, 0), (0, tall, 0), 5, 1.4, 'tabla', 1, n=90)
        for k in range(6):
            y = 20 + k * tall * .145; w = 40 - k * 5.8
            for j in range(13):
                t = j / 13 * TAU + k; s.rod((0, y + 15, 0), (w * cos(t), y - 6, w * .8 * sin(t)), 6, 1.8, 'pino', 2 + k, n=12)
                if j % 2 == seed % 2: s.rod((w * .3 * cos(t), y + 11, w * .26 * sin(t)), (w * .9 * cos(t), y - 2, w * .74 * sin(t)), 4.2, 1.6, 'nieve', 20 + k, 1.6, n=9)
        s.ball(0, 1, 4, (17, 4, 10), 'nieve', 40, 2); return s.image()
    return f


def frost_cage():
    s = S(140); s.rod((-26, 0, 0), (-22, 88, 0), 4, 3.4, 'tabla', 1, n=50); s.rod((-24, 86, 0), (14, 92, 0), 3.4, 3, 'tabla', 1, n=34); s.ball(-8, 92, 0, (18, 2.4, 4), 'nieve', 9, 3); s.rod((12, 90, 2), (12, 66, 2), 1.3, 1.3, 'filo', 2, n=14)
    for i in range(7): x = -12 + i * 4; s.rod((12 + x, 22, 9 - abs(x) * .5), (12 + x * .72, 64, 8 - abs(x) * .5), 1.3, 1.1, 'hierro', 3, 6, n=26)
    s.ball(12, 21, 0, (15, 2.6, 11), 'hierro', 4, 3); s.ball(12, 64, 0, (12, 3, 9), 'hierro', 4, 7); s.ball(12, 67, 0, (10, 2, 7), 'nieve', 8, 8)
    s.ball(13, 42, 0, (5.6, 6.4, 5), 'lona', 5, 1); s.ball(12, 31, 0, (8, 7, 6), 'lona', 6, 1); s.rod((8, 33, 6), (4, 13, 11), 1.9, 1.6, 'piel', 7, 9, n=16); [s.ball(13 + e * 2, 43, 5, (1, 1, .7), 'hilo', 10, 6) for e in (-1, 1)]; return s.image()


def hook_rack():
    s = S(130)
    for x in (-30, 30): s.rod((x, 0, 0), (x * .95, 74, 0), 3.6, 3, 'tabla', 1, n=44)
    s.rod((-34, 73, 0), (34, 73, 0), 3.2, 3.2, 'tabla', 2, 2, n=44); s.ball(0, 76, 0, (30, 2.4, 4), 'nieve', 3, 3)
    for x, L in ((-18, 34), (1, 42), (19, 32)):
        s.rod((x, 72, 2), (x, 62, 2), 1., 1., 'filo', 4, 3, n=8); s.ball(x, 62 - L * .45, 2, (7.4, L * .5, 5), 'lona', 5 + int(x) % 3, 2); [s.rod((x - 3, 56 - q * 7, 7), (x + 3, 54 - q * 7, 7), .9, .9, 'hilo', 9, 6, n=8) for q in range(4)]
    return s.image()


def frozen_hand():
    s = S(110); s.ball(0, 5, 0, (34, 9, 18), 'nieve', 1); s.ball(-14, 8, 4, (16, 8, 10), 'nieve', 1, 1)
    for x, h, g in ((8, 32, .2), (-20, 21, -.3)):
        s.rod((x, 4, 8), (x + g * 10, h, 10), 3.6, 2.8, 'piel', 2 + int(x > 0) * 2, 3, n=22); s.rod((x, 14, 11), (x + g * 5, 16, 12), 4.2, 4.2, 'hierro', 8, 5, n=3)
        for f in range(4): s.rod((x + g * 10 + (f - 1.5) * 2, h, 11), (x + g * 10 + (f - 1.5) * 4, h + 8, 13), 1.3, .9, 'piel', 3 + int(x > 0) * 2, 4, n=8)
    return s.image()


def count_fire():
    s = S(100)
    for i in range(6): t = i / 6 * TAU; s.rod((cos(t) * 15, 1, sin(t) * 11), (0, 11, 0), 2.8, 2.2, 'tabla', 1 + i % 2, n=14)
    for i in range(9): t = i / 9 * TAU; s.ball(17 * cos(t), 2, 12 * sin(t), (4.4, 3.2, 3.6), 'hierro', 6 + i % 2)
    for x, h, w in ((0, 32, 7.5), (-7, 20, 5), (7, 23, 5)): s.rod((x, 6, 4), (x * .6, h, 4), w, .6, 'brasa', 3, 2, n=22)
    return s.image()


def cell_door():
    s = S(170); bloque(s, -38, 38, 0, 96, 14, 'hierro', 1, 4); bloque(s, -25, 25, 0, 82, 1, 'fauce', 2)
    for i in range(7): x = -21 + i * 7; s.rod((x, 1, 2), (x, 82, 2), 1.8, 1.8, 'filo', 3, 200, n=60)
    for y in (26, 54): s.rod((-25, y, 2), (25, y, 2), 2, 2, 'hierro', 4, 204, n=40)
    for x in (-7, 1, 9): s.rod((x, 42, 2), (x + 1, 30 - abs(x), 4), 1.6, 1.2, 'piel', 5, 210, n=12)      # dedos
    for e in (-1, 1): s.ball(2 + e * 2.6, 60, 1, (1.2, .9, .7), 'hilo', 6, 206)
    for x in (-32, -14, 10, 30): s.rod((x, 98, 12), (x, 88 - abs(x) % 9, 12), 2.2, .4, 'hielo', 7, 210, n=12)
    s.ball(0, 103, 4, (39, 4, 12), 'nieve', 8, 200); return s.image()


def cell_lamp():
    s = S(130); W.block(s, -7, 7, 0, 8, 7, 'hierro', 1, 2); s.rod((0, 6, 0), (0, 78, 0), 2.8, 2.2, 'hierro', 2, n=50); s.rod((0, 74, 0), (17, 80, 2), 2.2, 1.8, 'hierro', 2, 1, n=18); s.rod((16, 79, 3), (16, 72, 3), .9, .9, 'filo', 3, 2, n=6)
    s.ball(16, 70, 3, (6.4, 2.2, 5.4), 'hierro', 4, 3); s.ball(16, 54, 3, (6, 2, 5), 'hierro', 4, 3); s.ball(16, 62, 3, (4.6, 6.4, 4), 'brasa', 5, 3); [s.rod((16 + x, 70, 7), (16 + x, 54, 7), .7, .7, 'hierro', 6, 7, n=12) for x in (-4.4, 0, 4.4)]
    s.ball(16, 73, 3, (6, 1.8, 5), 'nieve', 7, 5); s.ball(0, 9, 3, (9, 2.4, 6), 'nieve', 7, 5); return s.image()


def winch():
    """Torno de la reja: hace falta uno a cada lado."""
    s = S(120); W.block(s, -22, 22, 0, 7, 13, 'hierro', 1, 2)
    for x in (-17, 17): s.rod((x, 4, 0), (x, 40, 0), 3.6, 3.2, 'tabla', 2, 1, n=26)
    s.rod((-19, 32, 2), (19, 32, 2), 7, 7, 'tabla', 3, 2, n=28)
    for i in range(7): x = -12 + i * 4; s.rod((x, 32, 2), (x + .6, 32, 2), 8, 8, 'filo' if i % 2 else 'hierro', 4, 3, n=1)
    aro(s, 25, 32, 8, 13, 1.7, 5, .01, 0, 'filo', 40, 6)
    for i in range(6): t = i / 6 * TAU; s.rod((25, 32, 8), (25 + 17 * cos(t), 32 + 17 * sin(t), 8), 1.5, 1.3, 'hierro', 6, 7, n=12)
    s.ball(25, 32, 10, (3, 3, 2), 'hilo', 7, 9); s.ball(0, 42, 0, (19, 2, 4), 'nieve', 8, 3); return s.image()


def ice_cluster(seed):
    return W.crystal('hielo', 80 if seed == 1 else 64, ((0, 0, 4, 54, 8), (13, 5, 15, 32, 6), (-13, 5, -13, 38, 6.4), (2, 10, -3, 20, 5)) if seed == 1 else ((-1, 0, 2, 34, 6), (-10, 4, -7, 19, 4.6), (9, 5, 8, 23, 4.6)))


def snow_rock(seed):
    def f():
        s = S(110, seed=seed)
        for i, (x, z, r) in enumerate(((-15, 2, 13), (8, -3, 20 if seed == 1 else 12), (22, 5, 9), (-3, 9, 8))): s.ball(x, r * .6, z, (r * 1.15, r * .95, r), 'hierro', 1 + i, i * .5)
        s.ball(8, 24 if seed == 1 else 14, -2, (17 if seed == 1 else 12, 5, 9), 'nieve', 9, 6); s.ball(-16, 15, 2, (11, 4, 7), 'nieve', 9, 6); s.ball(4, 2, 12, (26, 3, 7), 'nieve', 9, 6); return s.image()
    return f


def tally_stone():
    """Monolito de las cumbres: la piedra del recuento, una raya por preso."""
    s = S(190, seed=7); W.block(s, -24, 24, 0, 9, 16, 'hierro', 1, 3); s.ball(-12, 7, 14, (20, 5, 7), 'nieve', 40, 90)
    for i in range(11): w = 18 - i * .8; bloque(s, int(-w + (i % 3)), int(w - (i % 2)), 9 + i * 8, 17 + i * 8, 2, 'hierro', 3 + i, 9 + i)
    for i in range(5):
        for j in range(4): s.rod((-11 + j * 5.4, 88 - i * 15, 20), (-11 + j * 5.4, 80 - i * 15, 20), .9, .9, 'hilo' if i < 2 else 'filo', 30, 90, n=8)
        s.rod((-13, 81 - i * 15, 21), (8, 88 - i * 15, 21), .9, .9, 'hilo' if i < 2 else 'filo', 31, 91, n=18)
    for y in (22, 62): cord(s, ((-19, y, 16), (19, y + 5, 16)), 33, 'acero' if 'acero' in F.MAT else 'filo', 22, 4, 95, 1.6)
    s.ball(0, 98, 2, (15, 5, 9), 'nieve', 34, 4); [s.rod((x, 20, 20), (x, 9 + x % 4, 20), 2, .4, 'hielo', 35, 95, n=10) for x in (-15, 13)]; return s.image()


def trophy_peaks():
    s = S(64); W.block(s, -11, 11, 0, 7, 9, 'hierro', 1, 1)
    for i in range(20): u = i / 19; r = 4 + 8 * u ** .6 + 2 * (u > .85); s.ball(0, 34 - 20 * u, 0, (r, 1.4, r), 'hierro', 2 + (.7 < u < .82), 1)
    s.ball(0, 12, 4, (2.6, 3, 2.6), 'hilo', 4, 4); aro(s, 0, 37, 0, 3.4, 1.2, 5, .01, 0, 'filo', 14, 2); s.ball(0, 34, 0, (6, 1.6, 5), 'nieve', 6, 3); return s.image()


# ------------------------------------------------------------------------------------------------ La Corte del Caos
def seam(s, pts, part=60, front=12, r=.9):
    """Grieta cosida con oro."""
    for a, b in zip(pts, pts[1:]): s.rod(a, b, r, r, 'orla', part, front, n=12)


def needle_pillar(seed):
    """Aguja de telar clavada en el suelo, enhebrada."""
    def f():
        s = S(230, foot=206, seed=seed); g = .10 if seed % 2 else -.07; top = 150 + seed * 8; at = lambda h: (g * h, h, 0)
        s.ball(0, 1, 0, (14, 3, 10), 'telar', 1); [s.ball(12 * cos(t), 3, 9 * sin(t), (5, 3, 4), 'loza2', 2 + i, 1) for i, t in enumerate(np.linspace(0, TAU, 8)[:-1])]
        s.rod(at(0), at(top * .72), 1.6, 6., 'filo', 10, 0, n=90)
        for e in (-1, 1): s.rod((g * top * .72 + e * 4, top * .72, 0), (g * top + e * 3.4, top * .96, 0), 2.6, 2.4, 'filo', 10, 0, n=34)      # el ojo
        s.ball(g * top, top, 0, (5.4, 5, 4), 'filo', 10, 0); s.rod(at(top * .70), at(top * .73), 7, 7, 'orla', 11, 2, n=4)
        a = (g * top * .86, top * .86, 2); cord(s, (a, (a[0] + 26, 84, 6), (a[0] + 15, 22, 8)), 12, 'hilo', 50, 10, 4, 1.3); cord(s, (a, (a[0] - 20, 64, 2)), 12, 'hilo', 50, 22, 4, 1.3); return s.image()
    return f


def great_spindle():
    s = S(150); s.ball(0, 2, 0, (17, 4, 13), 'telar', 1); s.rod((0, 2, 0), (0, 108, 0), 3, 1.6, 'orla', 2, n=60)
    for i in range(34): u = i / 33; r = 4 + 15 * sin(pi * u) ** .8; s.ball(0, 26 + 50 * u, 0, (r, 2.2, r), 'velo' if i % 4 else 'hilo', 3 + (i % 4 == 0), 1)
    for y in (22, 80): s.ball(0, y, 0, (13, 2.6, 11), 'loza', 6, 2); s.ball(0, y + 2, 0, (10, 1.4, 8), 'orla', 7, 3)
    cord(s, ((14, 48, 8), (34, 6, 14)), 8, 'hilo', 40, 6, 5, 1.3); return s.image()


def porcelain_mourner(seed):
    """Estatua de alguien que pidió algo: porcelana rota, cosida con oro."""
    def f():
        s = S(170, seed=seed); W.block(s, -19, 19, 0, 10, 14, 'telar', 1, 3); W.block(s, -15, 15, 10, 15, 11, 'loza2', 2, 4); g = 1 if seed % 2 else -1
        for i in range(13): t = i / 13 * TAU; s.rod((5 * cos(t), 62, 4 * sin(t)), (15 * cos(t), 16, 11 * sin(t)), 4.6, 4.4, 'loza' if i % 2 else 'loza2', 3 + i % 2, n=24)
        s.ball(0, 66, 0, (8, 11, 6.6), 'loza', 5, 1); s.ball(0, 73, 0, (12, 5, 6.6), 'loza', 5, 1); s.rod((0, 76, 0), (0, 84, 1), 3, 2.8, 'loza', 5, 1, n=6)
        if seed < 3: s.ball(0, 92, 2, (7, 8.6, 7), 'loza', 6, 2); s.ball(0, 96, -2, (8.4, 7, 7.6), 'telar', 7, 2); [s.rod((x * 1.2, 92, 9), (x * 5, 92.6, 7.4), .7, .6, 'vacio', 8, 8, n=5) for x in (-1, 1)]; s.ball(0, 87.6, 8.4, (1.5, .9, .7), 'hilo', 9, 8)
        else: seam(s, ((-3, 85, 4), (0, 88, 4), (3, 84, 4)))
        for x in (-1, 1): s.rod((x * 11, 73, 1), (x * 15, 56, 8), 3.4, 2.8, 'loza', 10, 2, n=14); s.rod((x * 15, 56, 8), (x * 3 + g * 2, 62, 16), 2.8, 2.2, 'loza', 10, 6, n=12)
        seam(s, ((-7, 76, 7), (-2, 68, 8), (-5, 60, 8), (2, 50, 9), (0, 40, 11), (7, 30, 12))); seam(s, ((2, 50, 9), (9, 46, 9))); cord(s, ((-3, 62, 19), (4, 60, 20), (18, 20, 16)), 20, 'hilo', 26, 6, 14); return s.image()
    return f


def vow_candles():
    s = S(140); s.ball(0, 2, 0, (13, 3.4, 10), 'telar', 1); s.rod((0, 2, 0), (0, 64, 0), 2.6, 2.2, 'orla', 2, n=44); s.ball(0, 30, 0, (5, 3, 5), 'orla', 3, 1)
    for i, x in enumerate((-24, -12, 0, 12, 24)):
        y = 74 - abs(i - 2) * 5; cord(s, ((0, 56, 0), (x, y - 4, 2)), 4, 'orla', 20, 9, 1, 1.7); s.ball(x, y - 3, 2, (5, 1.6, 4.4), 'orla', 5, 3); s.rod((x, y, 2), (x, y + 12 - i % 2 * 4, 2), 2.5, 2.2, 'cera', 6, 3, n=10); flame(s, x, y + 13 - i % 2 * 4, 2, 6, 7); s.rod((x + 1.6, y, 4), (x + 1.6, y - 8, 4), 1.2, .4, 'cera', 8, 5, n=8)
    return s.image()


def torn_curtain(seed):
    def f():
        s = S(210, foot=186, seed=seed); [s.rod((x, 0, 0), (x, 128, 0), 3, 2.6, 'orla', 1, n=70) for x in (-44, 44)]; s.rod((-50, 128, 0), (50, 128, 0), 2.6, 2.6, 'orla', 2, 2, n=70); [s.ball(x, 129, 0, (4.4, 4.4, 4.4), 'loza', 3, 4) for x in (-51, 51)]
        for i in range(17):
            x = -40 + i * 5; low = 10 + 16 * ((i * 7 + seed * 3) % 4) + (34 if abs(i - 8) < 3 else 0); s.rod((x, 126, 2), (x + 3 * sin(i + seed), low, 5 * (i % 2)), 4., 2.6, 'velo', 5 + i % 2, .3 * (i % 2), n=60)
        for i in range(6): s.ball(-36 + i * 14, 112 - 5 * (i % 2), 7, (1.8, 1.8, 1), 'orla', 9, 8)
        return s.image()
    return f


def kintsugi_column(tall, whole=True):
    def f():
        s = S(tall + 90, seed=tall); W.block(s, -16, 16, 0, 8, 12, 'telar', 1, tall); s.rod((0, 8, 0), (0, tall, 0), 10.6, 9.6, 'loza', 2, n=tall // 2)
        for k in range(5): t = k / 5 * TAU + .5; (sin(t) > -.2) and s.rod((9.4 * cos(t), 10, 9.4 * sin(t)), (8.6 * cos(t), tall - 2, 8.6 * sin(t)), 1.6, 1.5, 'loza2', 3, 3, n=tall // 2)
        seam(s, ((-8, tall - 6, 6), (-2, tall * .7, 10), (-6, tall * .5, 9), (4, tall * .32, 10), (1, 14, 10)), 20, 14, 1.1)
        if whole: bloque(s, -13, 13, tall - 2, tall + 3, 2, 'orla', 5); bloque(s, -17, 17, tall + 3, tall + 11, 11, 'loza', 6, tall)
        else: [s.rod((x, tall - 3, 0), (x, tall + t, 0), 4, 1.4, 'loza', 5 + i, n=8) for i, (x, t) in enumerate(((-5, 11), (1, 4), (5, 15)))]
        return s.image()
    return f


def mask_heap():
    s = S(90, seed=3)
    for i, (x, y, z, g) in enumerate(((-15, 5, 2, -.4), (2, 7, -5, .2), (16, 5, 3, .5), (-5, 5, 9, 0), (8, 15, 1, -.3))):
        s.ball(x, y, z, (7.6, 7.4, 4.6), 'loza' if i % 2 else 'loza2', 1 + i * 4, i); [s.rod((x + e * 1.4 + g, y + 1.5, z + 4.4), (x + e * 4.6 + g, y + 2 + e * g, z + 3.4), .8, .7, 'vacio', 2 + i * 4, i + 6, n=5) for e in (-1, 1)]; s.ball(x + g, y - 3, z + 4.4, (1.5, .9, .6), 'hilo', 3 + i * 4, i + 6)
    return s.image()


def cut_threads(seed):
    """Madeja de hilos cortados que sale del suelo como hierba roja."""
    def f():
        s = S(80, seed=seed)
        for i in range(15): x = (i - 7) * 2.9 + s.rng.uniform(-2, 2); h = s.rng.uniform(10, 32); g = s.rng.uniform(-12, 12); cord(s, ((x, 0, i % 3 * 3), (x + g * .5, h, i % 3 * 3), (x + g * 1.4, h * .55, i % 3 * 3 + 2)), 1 + i % 3, 'hilo' if i % 3 else 'velo', 16, -2, i % 3, 1.1)
        return s.image()
    return f


def great_loom():
    """El telar: al fondo de la sala, con la tela a medio rasgar."""
    s = S(380, foot=350, seed=2)
    for x in (-1, 1):
        for i in range(90): u = i / 89; s.ball(x * (126 - 26 * u ** 2), 4 + 250 * u, -4, (10 - 3 * u, 4, 9 - 3 * u), 'loza' if i % 15 else 'orla', 1 + (i % 15 == 0), 1)
        s.ball(x * 127, 4, 0, (22, 7, 16), 'telar', 3); W.block(s, x * 127 - 18, x * 127 + 18, 0, 10, 16, 'telar', 4, 4); seam(s, ((x * 122, 210, 8), (x * 110, 180, 9), (x * 120, 140, 9), (x * 114, 96, 10)), 30, 14, 1.3)
        for k in range(5): s.rod((x * (104 + k * 4), 250 - k * 3, -2), (x * (120 + k * 13), 292 - k * 17, -4), 3, .8, 'orla', 5, 1, n=26)
    for y, r in ((250, 7), (46, 6)): s.rod((-112, y, 0), (112, y, 0), r, r, 'loza2', 6, 2, n=150); [s.rod((x, y, 0), (x + 3, y, 0), r + 1.6, r + 1.6, 'orla', 7, 3, n=2) for x in range(-96, 100, 24)]
    for i in range(43):                                                         # urdimbre
        x = -100 + i * 4.8; cutt = abs(i - 23) < 7; low = 46 if not cutt else 150 + 44 * abs(sin(i * 2.1)); s.rod((x, 248, 2), (x + (0 if not cutt else 7 * sin(i * 3.)), low, 3), .95, .95, 'hilo' if i % 2 else 'velo', 8 + i % 2, 1, n=70)
    for i in range(24):
        y = 54 + i * 4; w = 96 - 9 * ((i * 5) % 4); s.rod((-98, y, 4), (-98 + w * (1 - i / 34), y + 1, 5), 2.1, 2.1, ('telar', 'velo', 'loza2', 'telar')[i % 4], 12 + i % 2, 3, n=60); s.rod((98, y, 4), (98 - w * .72 * (1 - i / 30), y + 1, 5), 2.1, 2.1, ('telar', 'velo', 'loza2', 'telar')[i % 4], 12 + i % 2, 3, n=50)
    for x, y in ((-46, 262), (0, 270), (46, 262)): s.ball(x, y, 4, (9, 11, 6), 'loza', 16, 6); [s.rod((x + e * 1.6, y + 2, 10), (x + e * 5.6, y + 2.6, 8), .9, .8, 'vacio', 17, 12, n=6) for e in (-1, 1)]; s.ball(x, y - 5, 10, (1.8, 1.1, .7), 'hilo', 18, 12)
    return s.image()


def vow_stone():
    """Monolito de la Corte: la aguja del sí, con todas las promesas ensartadas."""
    s = S(200, seed=5); W.block(s, -24, 24, 0, 8, 17, 'telar', 1, 3); W.block(s, -18, 18, 8, 15, 13, 'loza2', 2, 5); s.rod((0, 14, 0), (0, 126, 0), 6.6, 1.4, 'filo', 3, n=80)
    for i, (y, w) in enumerate(((30, 20), (46, 17), (62, 19), (78, 14), (92, 11))): s.ball((-1) ** i * 3, y, 2, (w, 3, w * .7), 'loza' if i % 2 else 'cera', 4 + i, 2); s.rod((-w * .5, y - 1, w * .6), (w * .4, y - 1, w * .6), .8, .8, 'hilo', 12, 8, n=12)
    aro(s, 0, 108, 2, 19, 2.2, 14, .7, pi / 2, 'orla', 70, 20); cord(s, ((18, 108, 4), (24, 60, 10), (10, 18, 16)), 15, 'hilo', 40, 10, 10, 1.3); cord(s, ((-18, 104, 4), (-20, 40, 10)), 15, 'hilo', 40, 14, 10, 1.3); return s.image()


def trophy_court():
    s = S(64); W.block(s, -11, 11, 0, 7, 9, 'telar', 1, 1); W.block(s, -8, 8, 7, 11, 7, 'loza2', 2, 2); s.ball(0, 25, 0, (9, 11, 6), 'loza', 3, 1); s.ball(0, 31, -2, (10, 8, 6), 'velo', 4, 1)
    for x in (-1, 1): s.rod((x * 1.6, 26, 6), (x * 5.6, 27, 4), .9, .8, 'vacio', 5, 6, n=6); s.rod((x * 6, 35, 0), (x * 11, 45, -1), 2, .6, 'orla', 6, 2, n=10)
    s.ball(0, 19, 6, (1.8, 1.1, .7), 'hilo', 7, 6); seam(s, ((3, 34, 4), (5, 27, 5), (2, 21, 6)), 8, 9); return s.image()


MIRE = dict(willow_a=willow(1), willow_b=willow(2), willow_c=willow(5, 2), name_tree=willow(7, 5, 1.35), name_boat=name_boat, ink_reeds=ink_reeds(1), ink_reeds_b=ink_reeds(4), name_post=name_post, mire_bell=mire_bell, ink_lily=ink_lily,
            stilt_hut_a=stilt_hut(1), stilt_hut_b=stilt_hut(4), mirror_mourner=mirror_mourner, wax_lamp=wax_lamp, mire_rock=mire_rock(1), mire_rock_b=mire_rock(3), drowned_root=drowned_root(1), drowned_root_b=drowned_root(2), monolith_names=names_stone, trophy_mire=trophy_mire,
            node_wood_mire=W.dressed(W.node_wood, trunk='rama', glow='rosa', stem='cera', leaf2='musgo'), node_ore_mire=W.dressed(W.node_ore, basalt='limo', lava='rosa'), node_fiber_mire=W.node_bloom('junco', 'rosa', 28))
PEAKS = dict(frost_cabin_a=frost_cabin(1), frost_cabin_b=frost_cabin(2), rope_post=rope_post, snow_pine_a=snow_pine(1), snow_pine_b=snow_pine(4), frost_cage=frost_cage, hook_rack=hook_rack, frozen_hand=frozen_hand, count_fire=count_fire, cell_door=cell_door, cell_lamp=cell_lamp, winch=winch,
             ice_cluster=ice_cluster(1), ice_cluster_b=ice_cluster(2), snow_rock=snow_rock(1), snow_rock_b=snow_rock(2), monolith_count=tally_stone, trophy_peaks=trophy_peaks,
             node_wood_peaks=W.dressed(W.node_wood, trunk='tabla', glow='hielo', stem='nieve', leaf2='pino'), node_ore_peaks=W.dressed(W.node_ore, basalt='hierro', lava='hielo'), node_fiber_peaks=W.node_bloom('pino', 'hilo', 26))
COURT = dict(needle_pillar=needle_pillar(1), needle_pillar_b=needle_pillar(2), great_spindle=great_spindle, porcelain_mourner=porcelain_mourner(1), porcelain_mourner_b=porcelain_mourner(2), porcelain_headless=porcelain_mourner(3), vow_candles=vow_candles, torn_curtain=torn_curtain(1), torn_curtain_b=torn_curtain(2),
             kintsugi_column=kintsugi_column(78), kintsugi_column_broken=kintsugi_column(44, False), mask_heap=mask_heap, cut_threads=cut_threads(1), cut_threads_b=cut_threads(6), great_loom=great_loom, monolith_vow=vow_stone, trophy_court=trophy_court,
             node_wood_court=W.dressed(W.node_wood, trunk='telar', glow='orla', stem='loza', leaf2='velo'), node_ore_court=W.dressed(W.node_ore, basalt='loza2', lava='orla'), node_fiber_court=W.node_bloom('velo', 'loza', 28))
