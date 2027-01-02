"""Objetos de La Raíz Flotante: la casa con porche, el granero, la huerta, los muebles y lo que solo crece en casa.

  python3 tools/world/build_props.py cabin_1 well barn_1 ...      (los dibuja el mismo guion que el resto)
"""
import math
import random

import build_props as P
from build_props import F, Scene, block, roof

F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    moss='#2c4a34 #4a7340 #7ba452 #b9d472 #1c3226', barnred='#5a2430 #8a3a3c #b85c4c #e39272 #3a1824', thatch='#7a5430 #b0813e #dcb35c #f7e09a #4e3424',
    moonleaf='#33407a #5a6cb8 #93a6e6 #e6ecff #222a54', storm='#2a5a8c #3f8fc8 #82d2f2 #f2fdff #1a3a60', sunny='#a86a18 #e8a428 #ffd95a #fff8c4 #6a3c14',
    paper='#a88f6c #d4bd92 #f0e2bc #fffbe8 #7a6450', water='#1d5a80 #2c86a8 #56b8c4 #c2f4ee #143e5c').items()})
F.NAMES[:] = list(F.MAT)


def near(s, x, y, z, r, mat, part, bias=0., **k):
    """Una bola pegada a la cara de un sillar: se ve delante de él y a su altura."""
    s.lift = z * .447
    s.ball(x, y, z, r, mat, part, bias, **k)
    s.lift = 0


def front(s, z, x0, x1, y0, y1, depth, mat, part, seed=0):
    """Sillar por delante de lo ya pintado (tejados, otros sillares)."""
    s.R.z -= z
    block(s, x0, x1, y0, y1, depth, mat, part, seed)
    s.R.z += z


def window(s, x, y, part, lit=True, w=10, h=11, box=True, z=0):
    """Ventana con luz, cruceta y jardinera."""
    front(s, z, x - 2, x + w + 2, y - 2, y + h + 2, 2, 'trunk', part)
    front(s, z, x, x + w, y, y + h, 0, 'warm' if lit else 'glow', part + 1)
    front(s, z, x + w // 2 - 1, x + w // 2 + 1, y, y + h, 0, 'trunk', part + 2)
    if box:
        front(s, z, x - 3, x + w + 3, y - 6, y - 2, 2, 'plank', part + 3)
        for i in range(5):
            near(s, x - 1 + i * (w + 2) / 4, y - 1, 70, (2.2, 2.4, 2), ('coral', 'gold', 'leaf')[i % 3], part + 4, .9)


def cottage(level):
    """De cabaña con porche a casona con torre de éter. Siempre con luz dentro: es lo que se ve de noche."""
    def f():
        s = Scene(300, foot=262, seed=level)
        wide, tall = (38, 30) if level == 1 else (50, 34) if level == 2 else (58, 38)
        high = 6 + tall
        if level == 3:                                                                 # torre, detrás
            block(s, -86, -52, 0, 96, 20, 'stone', 40, 9)
            for y in (30, 62):
                window(s, -74, y, 44 + y, box=False, w=9, h=12)
            for i in range(10):
                s.ball(-69, 97 + i * 4.2, 2, (23 - i * 2.4, 3.8, 17 - i * 1.7), 'tile', 50 + i % 2)
            s.rod((-69, 136, 2), (-69, 156, 2), 5, 1.2, 'glow', 56, 1.5)
        if level > 1:                                                                  # ala de la cocina
            block(s, wide - 2, wide + 30, 0, 24, 18, 'plank', 20, 4)
            window(s, wide + 10, 10, 22)
            roof(s, wide + 15, 22, 42, 17, 'barnred', 28, .7, 3)
        block(s, -wide, wide, 0, 7, 26, 'stone', 1, 3)
        block(s, -wide + 2, wide - 2, 6, high, 24, 'plank', 2, 5)
        for x in range(-wide + 2, wide - 1, 13):                                       # vigas vistas
            block(s, x, x + 3, 6, high, 4, 'trunk', 3, x)
        block(s, -wide + 2, wide - 2, high - 4, high, 4, 'trunk', 3, 1)
        block(s, -9, 10, 6, 30, 2, 'trunk', 4)                                         # puerta redonda
        block(s, -7, 8, 6, 28, 2, 'tile', 5)
        near(s, 4, 16, 60, 1.5, 'gold', 6, 1.5)
        for x in (-wide + 9, wide - 19):
            window(s, x, 15, 7)
        block(s, wide - 26, wide - 15, high + 14, high + 46, 10, 'stone', 29, 2)       # chimenea
        block(s, wide - 28, wide - 13, high + 44, high + 48, 10, 'darkstone', 29, 1)
        roof(s, 0, high - 2, high + (28, 32, 36)[level - 1], wide, 'tile')
        if level > 1:                                                                  # buhardilla
            front(s, 14, -12, 13, high + 4, high + 20, 4, 'plank', 62, 2)
            window(s, -5, high + 8, 63, box=False, w=11, h=9, z=15)
            s.R.z -= 16
            roof(s, 0, high + 18, high + 30, 14, 'barnred', 68, .35, 3)
            s.R.z += 16
        # porche: tejadillo de teja, dos postes y farolillos
        half = 24
        for x in (-half, half - 3):
            block(s, x, x + 4, 0, 32, 4, 'trunk', 80, 3)
        for Y in range(int(s.foot - 41), int(s.foot - 30)):
            u = (Y - (s.foot - 41)) / 11
            for X in range(int(150 - half - 1 - u * 5), int(150 + half + 2 + u * 5)):
                k = (X + (4 if int(u * 3) % 2 else 0)) % 8
                s.R.z[Y, X], s.R.part[Y, X], s.R.mat[Y, X], s.R.tone[Y, X] = 82, 82, F.NAMES.index('barnred'), .6 - .3 * (k == 0) + .2 * (u > .8) - .25 * ((Y % 4) == 0)
        s.lift = 0
        for x in (-half + 2, half - 2):
            near(s, x, 25, 90, (2.6, 3.4, 2.4), 'warm', 84, 2)
        block(s, -13, 14, 0, 4, 10, 'stone', 85, 1)                                    # escalón
        for x in (-wide - (38 if level == 3 else 8), wide + (34 if level > 1 else 7)):
            s.crown((x, 7, 12), (11, 8, 7), 'leaf', 3.6, 46, part=90 + int(x > 0), bright=.1)
            for i in range(5):
                near(s, x - 7 + i * 3.4, 8 + 4 * (i % 2), 22, 1.5, 'coral', 92, 2)
        return s.image()
    return f


def well():
    """Pozo de piedra con tejadillo, torno y cubo."""
    s = Scene(110, foot=92)
    for i in range(26):
        a = i / 26 * math.tau
        s.ball(math.cos(a) * 17, 7 + 3 * (i % 2), math.sin(a) * 12, (5, 7, 5), 'stone', 1 + i % 3, .2)
    s.ball(0, 13, 0, (14, 1.5, 9), 'water', 5, .4)
    for x in (-15, 15):
        s.rod((x, 10, 0), (x, 42, 0), 2.2, 2.2, 'trunk', 6)
    s.rod((-15, 32, 0), (15, 32, 0), 1.8, 1.8, 'plank', 7)
    s.rod((0, 32, 2), (0, 22, 2), .8, .8, 'paper', 8, n=10)
    s.ball(0, 20, 3, (4, 4, 4), 'plank', 9, .4)
    roof(s, 0, 40, 56, 20, 'moss', 20, .25, 3)
    for x, z in ((-20, 10), (19, 12)):
        s.crown((x, 3, z), (6, 4, 5), 'leaf', 2.6, 16, part=30)
    return s.image()


def barn(level):
    """Establo: puertas abiertas con paja dentro. El segundo, más alto y con nido."""
    def f():
        s = Scene(190, foot=150, seed=level)
        wide, tall = (40, 32) if level == 1 else (48, 40)
        mat = 'plank' if level == 1 else 'barnred'
        block(s, -wide, wide, 0, 6, 24, 'stone', 1, 3)
        block(s, -wide + 2, wide - 2, 5, 5 + tall, 22, mat, 2, 5)
        for x in range(-wide + 2, wide - 1, 9):
            block(s, x, x + 1, 6, 5 + tall, 2, 'trunk', 3, x)
        block(s, -17, 18, 0, 30, 2, 'paper', 4)
        block(s, -15, 16, 0, 28, 2, 'charred', 5)
        for i in range(16):                                                            # paja
            near(s, -13 + i * 1.8, 3 + (i * 5) % 4, 62, (3.4, 2.4, 2), 'thatch', 6, .3 + .2 * (i % 2))
        for side in (-1, 1):                                                           # hojas abiertas, con aspa
            x0 = 18 if side > 0 else -31
            block(s, x0, x0 + 14, 0, 28, 2, mat, 7)
            for i in range(13):
                near(s, x0 + 1 + i, 3 + i * 1.8, 64, 1.1, 'paper', 8, .6)
                near(s, x0 + 13 - i, 3 + i * 1.8, 64, 1.1, 'paper', 8, .6)
        roof(s, 0, 3 + tall, 3 + tall + (28, 34)[level - 1], wide, 'thatch' if level == 1 else 'tile', 30, .5)
        if level > 1:
            front(s, 14, -8, 9, 5 + tall + 7, 5 + tall + 22, 2, 'paper', 40)
            front(s, 14, -6, 7, 5 + tall + 9, 5 + tall + 20, 0, 'warm', 41)
            s.rod((0, tall + 39, 2), (0, tall + 50, 2), 1, 1, 'trunk', 42, n=8)
            s.ball(0, tall + 52, 2, (5, 2, 2), 'gold', 43, 1.4)
        return s.image()
    return f


def trough(full):
    """Comedero: vacío o con cosecha."""
    def f():
        s = Scene(90)
        block(s, -20, 20, 3, 12, 12, 'plank', 1, 4)
        block(s, -18, 18, 11, 13, 7, 'charred' if not full else 'thatch', 2)
        for x in (-19, 15):
            block(s, x, x + 4, 0, 14, 3, 'trunk', 3)
        if full:
            for i in range(12):
                near(s, -15 + i * 2.8, 16 + (i * 7) % 3, 60, (2.8, 2.4, 2), ('sunny', 'coral', 'thatch', 'glow')[i % 4], 5 + i % 4, .8)
        return s.image()
    return f


def beehive():
    """Colmena de paja sobre su banco."""
    s = Scene(70)
    block(s, -12, 12, 4, 8, 8, 'plank', 1)
    for x in (-10, 7):
        block(s, x, x + 3, 0, 5, 2, 'trunk', 2)
    for i in range(7):
        r = (10, 11, 11, 10, 8.4, 6, 3)[i]
        s.ball(0, 15 + i * 3.4, 4, (r, 2.6, r * .8), 'thatch', 3 + i % 2, .2 * (i % 2))
    s.ball(0, 19, 13, (2.6, 2.4, 1), 'charred', 9)
    return s.image()


def mailbox():
    """Buzón: desde aquí se manda en la isla."""
    s = Scene(70)
    s.rod((0, 0, 0), (0, 20, 0), 2.4, 2.2, 'trunk', 1)
    for i in range(12):
        s.ball(-9 + i * 1.6, 25, 2, (4, 6.4, 6), 'barnred', 2, .3)
    s.ball(-10, 25, 4, (1.6, 5.6, 5), 'paper', 3, .6)
    s.rod((6, 26, 8), (6, 37, 8), 1, 1, 'gold', 4, 1, n=8)
    s.ball(8.5, 36, 8, (3, 2.2, 1), 'gold', 4, 1.2)
    s.crown((-4, 2, 6), (7, 4, 5), 'leaf', 2.4, 16, part=6)
    return s.image()


def relic_dais():
    """Estrado de las reliquias: piedra con el sello roto encendido."""
    s = Scene(110, foot=80)
    s.ball(0, 3, 0, (36, 6, 25), 'darkstone', 1)
    s.ball(0, 7, 0, (31, 5, 21), 'stone', 2, .1)
    for i in range(44):
        a = i / 44 * math.tau
        if i % 11 < 8:
            s.ball(math.cos(a) * 24, 12, math.sin(a) * 15, 1.5, 'aether', 3, 1.4)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        s.ball(math.cos(a) * 32, 8, math.sin(a) * 22, (4, 7, 4), 'mossy', 5, .2)
    return s.image()


def oven():
    """Horno de barro, encendido."""
    s = Scene(90)
    block(s, -18, 18, 0, 10, 14, 'stone', 1, 4)
    s.ball(0, 20, 2, (17, 15, 13), 'paper', 2, .1, keep=lambda p, q, r: q > -.6)
    for i in range(9):
        a = math.pi * i / 8
        near(s, math.cos(a) * 8, 13 + math.sin(a) * 9, 61, 2.2, 'barnred', 3)
    near(s, 0, 15, 60, (6.5, 6.5, 2), 'charred', 4)
    for x, h in ((-3, 5), (1, 8), (4, 4)):
        for i in range(6):
            near(s, x, 11 + h * i / 5, 64, 1.9 - i * .25, 'lava', 5, 1.6)
    s.rod((8, 30, -2), (8, 44, -2), 3.4, 3, 'darkstone', 6)
    return s.image()


def lilies():
    """Nenúfares del estanque."""
    s = Scene(70, foot=40)
    for i, (x, z, r) in enumerate(((-12, 2, 7), (4, -6, 6), (11, 8, 7.4), (-2, 13, 5.4))):
        s.ball(x, 1, z, (r, 1.2, r * .8), 'grass', 1 + i, .6, keep=lambda p, q, r_: abs(math.atan2(0, 1)) >= 0)
    for x, z in ((-12, 2), (11, 8)):
        for k in range(5):
            a = k / 5 * math.tau
            s.ball(x + math.cos(a) * 2, 4, z + math.sin(a) * 1.6, (2, 2.4, 1.6), 'coral', 10, .9)
        s.ball(x, 5.4, z, 1.4, 'gold', 11, 2)
    return s.image()


def rowboat():
    s = Scene(110, foot=70)
    for i in range(30):
        u = i / 29 * 2 - 1
        w = 11 * math.sqrt(max(.02, 1 - u * u * .92))
        s.ball(u * 32, 5 + 5 * u * u, 0, (2.6, 4.4, w), 'plank', 1, -.1)
        s.ball(u * 29, 9 + 5 * u * u, 0, (2.4, 1.4, w * .72), 'trunk', 2, -.4)
    for x in (-9, 9):
        s.rod((x, 11, -8), (x, 11, 8), 1.8, 1.8, 'paper', 3)
    s.rod((-22, 14, 10), (20, 11, 14), 1.1, 1.1, 'paper', 4)
    s.ball(23, 11, 14, (5, 1.4, 2.4), 'paper', 4)
    return s.image()


def hay():
    s = Scene(70)
    for i in range(3):
        block(s, *((-20, 0), (1, 21), (-10, 11))[i], *((0, 12), (0, 12), (13, 24))[i], 9, 'thatch', 1 + i, i)
        x = (-20, 1, -10)[i]
        for k in (5, 14):
            block(s, x + k, x + k + 1, *((0, 14), (0, 14), (13, 26))[i], 4, 'barnred', 5)
    return s.image()


def pumpkins():
    s = Scene(70, seed=3)
    for i, (x, z, r) in enumerate(((-9, 0, 9), (9, 4, 7.4), (0, 12, 6))):
        for k in range(5):
            a = (k - 2) * .55
            s.ball(x + math.sin(a) * r * .6, r * .8, z + math.cos(a) * r * .3, (r * .5, r * .8, r * .6), 'warm', 1 + i * 6 + k, .1)
        s.rod((x, r * 1.5, z), (x + 2, r * 1.5 + 4, z), 1.3, 1, 'grass', 30 + i, n=5)
    for x, z in ((-16, 10), (14, 14), (-2, -4)):
        s.ball(x, 2, z, (6, 1.6, 4), 'leaf', 40, .6)
    return s.image()


# ---------------------------------------------------------------- por dentro
def rug(a, b, c, shape):
    """Alfombra, tumbada en el suelo."""
    def f():
        s = Scene(190, foot=120)
        R, mid = s.R, 95
        ids = [F.NAMES.index(m) for m in (a, b, c)]
        for Y in range(70, 121):
            for X in range(20, 171):
                u, v = (X - mid) / 62, (Y - 95) / 24
                d = math.hypot(u, v) if shape != 'square' else max(abs(u), abs(v))
                if d >= 1:
                    continue
                t = math.atan2(v, u)
                m, tone = ids[0], .45
                if .8 < d < .9:
                    m = ids[2]
                elif d < .8 and shape == 'moon':
                    m = ids[2] if d < .5 and math.hypot(u - .16, v) > .42 else ids[1]
                elif d < .8 and shape == 'leaf':
                    m = ids[2] if abs(math.sin(t * 4)) > .9 - .5 * (d < .4) and d > .12 else ids[1]
                elif d < .8:
                    m = ids[2] if (abs(u) + abs(v)) % .42 < .09 else ids[1]
                tone += .18 * ((X + Y * 3) % 5 == 0) - .25 * (d > .93)
                R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = 50, 1, m, tone
        if shape == 'square':                                                          # flecos
            for Y in range(72, 119, 3):
                for X in (*range(28, 33), *range(158, 163)):
                    R.z[Y, X], R.part[Y, X], R.mat[Y, X], R.tone[Y, X] = 50, 2, ids[2], .6
        return s.image()
    return f


def wall_map():
    """Mapa de Aetherveil, clavado en la pared."""
    s = Scene(110)
    block(s, -24, 24, 8, 40, 0, 'plank', 1, 2)
    block(s, -22, 22, 10, 38, 0, 'paper', 2, 3)
    rng = random.Random(5)
    for i, (x, y, w, h) in enumerate(((-16, 26, 12, 8), (2, 28, 15, 7), (-12, 14, 16, 8), (9, 14, 9, 9))):
        for _ in range(26):
            near(s, x + rng.random() * w, y + rng.random() * h, 60, 1.6, ('grass', 'sandst', 'sea', 'violetleaf')[i], 3 + i, .5)
    for i in range(12):
        near(s, -18 + i * 3.2, 24 + 4 * math.sin(i * .9), 64, .8, 'barnred', 8, 1)
    for x in (-21, 20):
        near(s, x, 37, 66, 1.3, 'gold', 9, 2)
    return s.image()


def wall_banner():
    """Estandarte de la Raíz: el sello roto sobre tela."""
    s = Scene(90, foot=74)
    s.rod((-16, 52, 0), (16, 52, 0), 1.6, 1.6, 'gold', 1)
    for X in range(-13, 14):
        low = 8 + abs(X) * .7
        block(s, X, X + 1, int(low), 51, 0, 'aether' if abs(X) < 12 else 'gold', 2)
    for i in range(40):
        a = i / 40 * math.tau
        if i % 10 < 7:
            near(s, math.cos(a) * 7.4, 33 + math.sin(a) * 7.4, 60, 1.2, 'gold', 3, 1.2)
    near(s, 0, 33, 60, (2, 4, 1), 'glow', 4, 2)
    return s.image()


def wall_horns():
    """Cornamenta de la primera cacería."""
    s = Scene(90)
    s.ball(0, 22, 0, (9, 12, 3), 'plank', 1, .2)
    for side in (-1, 1):
        s.rod((side * 4, 26, 6), (side * 15, 32, 6), 2.6, 2.2, 'bone', 2, n=12)
        s.rod((side * 15, 32, 6), (side * 18, 45, 6), 2.2, .8, 'bone', 2, n=12)
        s.rod((side * 10, 30, 6), (side * 10, 40, 6), 1.8, .7, 'bone', 2, n=9)
    s.ball(0, 22, 5, (5, 6.4, 4), 'bone', 3, .4)
    for side in (-1, 1):
        s.ball(side * 2.2, 23, 9, 1.4, 'charred', 4)
    return s.image()


def arcon(grand):
    """Arcón de almacenaje."""
    def f():
        s = Scene(110)
        body, band = ('plank', 'brass') if not grand else ('tile', 'gold')
        block(s, -22, 22, 0, 16, 0, body, 1, 3)
        for i in range(9):
            a = math.pi * i / 8
            block(s, -23, 23, 15 + int(math.sin(a / 2) * 9), 17 + int(math.sin(a / 2) * 9), 4, body, 2, i)
        for x in (-17, 13):
            block(s, x, x + 4, 0, 26, 0, band, 3)
        block(s, -23, 23, 14, 17, 0, band, 4)
        block(s, -4, 5, 10, 19, 0, 'gold', 5)
        if grand:
            near(s, 0, 15, 62, 2.2, 'glow', 6, 2)
        return s.image()
    return f


def armchair():
    s = Scene(90)
    block(s, -16, 16, 3, 32, 8, 'barnred', 1, 2)
    block(s, -12, 12, 4, 14, 18, 'rug', 2, 1)
    for x in (-19, 13):
        block(s, x, x + 6, 2, 19, 20, 'barnred', 3, 1)
    for x in (-17, 14):
        block(s, x, x + 3, 0, 3, 2, 'trunk', 4)
    for x, y in ((-7, 25), (0, 25), (7, 25)):
        near(s, x, y, 62, 1.2, 'gold', 5, 1)
    return s.image()


def fish_tank():
    """Pecera con dos peces y algas."""
    s = Scene(110)
    block(s, -21, 21, 0, 11, 12, 'plank', 1, 3)
    block(s, -20, 20, 12, 34, 4, 'water', 2, 1)
    block(s, -20, 20, 12, 15, 0, 'sandst', 3)
    block(s, -20, 20, 32, 34, 2, 'paper', 4)
    for x in (-15, 13):
        for i in range(9):
            near(s, x + math.sin(i * .9) * 1.6, 15 + i * 1.5, 60, 1.3, 'kelp', 5, .6)
    for x, y, m, w in ((-4, 26, 'warm', 1), (7, 20, 'gold', -1)):
        near(s, x, y, 62, (3.6, 2.2, 1), m, 6, 1.2)
        near(s, x - 4.4 * w, y, 62, (1.8, 2.4, 1), m, 7, .8)
    return s.image()


def globe():
    s = Scene(80)
    for a in (0, 2.1, 4.2):
        s.rod((math.cos(a) * 9, 0, math.sin(a) * 7), (0, 13, 0), 1.6, 1.4, 'trunk', 1, n=10)
    s.ball(0, 24, 2, (11, 11, 10), ('sea', lambda p, q, r: np.sin(p * 5 + q * 3) + np.cos(q * 6 - p * 2) > .5, 'grass'), 2, .4)
    for i in range(26):
        a = math.pi * (.5 + i / 25)
        s.ball(math.cos(a) * 13, 24 + math.sin(a) * 13, 2, 1.1, 'gold', 3, 1)
    return s.image()


def loom_table():
    """Mesa de juego con velas: para las noches con visita."""
    s = Scene(100)
    s.ball(0, 14, 0, (22, 3, 15), 'plank', 1, .3)
    s.rod((0, 0, 0), (0, 13, 0), 4, 3, 'trunk', 2)
    s.ball(0, 17, 0, (15, 1, 10), 'mossy', 3, .5)
    for x, z in ((-8, 2), (-3, 5), (5, 3), (9, -2)):
        s.ball(x, 19, z, (2.2, .8, 1.8), ('paper', 'coral', 'gold')[int(x) % 3], 4, 1)
    s.rod((0, 18, -3), (0, 26, -3), 1.4, 1.2, 'pearl', 5, 1, n=7)
    s.ball(0, 29, -3, (1.5, 2.6, 1.4), 'warm', 6, 2.4)
    for x in (-25, 25):
        s.ball(x, 7, 6, (6, 2.4, 5), 'barnred', 7, .4)
        s.rod((x, 0, 6), (x, 6, 6), 2, 2, 'trunk', 8, n=5)
    return s.image()


import numpy as np  # noqa: E402

HOME = dict(
    cabin_1=cottage(1), cabin_2=cottage(2), cabin_3=cottage(3), well=well, barn_1=barn(1), barn_2=barn(2), trough=trough(False), trough_full=trough(True), beehive=beehive,
    mailbox=mailbox, relic_dais=relic_dais,
    oven=oven, lilies=lilies, rowboat=rowboat, hay=hay, pumpkins=pumpkins,
    rug_moon=rug('violetleaf', 'aether', 'pearl', 'moon'), rug_ember=rug('rug', 'barnred', 'gold', 'square'), rug_leaf=rug('mossy', 'leaf', 'moss', 'leaf'),
    wall_map=wall_map, wall_banner=wall_banner, wall_horns=wall_horns, arcon=arcon(False), arcon_gold=arcon(True), armchair=armchair, fish_tank=fish_tank, globe=globe, game_table=loom_table)
