"""Propuesta de los dos gólems con formas fundidas (melt.py). Todavía no está en el juego: build_enemies.py sigue con los de siempre.
`sheet(nombre)` devuelve la hoja entera, con las mismas filas, columnas y tamaño que la del juego.
"""
import math
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_characters as B
import build_enemies as E
import figure as F
from melt import Melt

TAU, sin, cos = math.tau, math.sin, math.cos


def spike(R, y, a, b, r, part, mat='ice', bias=.4):
    """cristal: prisma tallado que acaba en punta"""
    m = Melt(R, y, .5)
    c = B.mix(a, b, .62)
    m.limb(a, c, r, r * .86, part, mat)
    m.limb(c, b, r * .86, .3, part, mat)
    m.paint(bias, facet=1.1)


def glacier(R, y, clip, u):
    """Gólem Gálido: alto y encorvado, como un pico de hielo. Un brazo es una maza de cristal; el otro, piedra fina."""
    d = E.drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 30 + 1.5 * abs(sin(a)) * st + d['breath'] + 2 * cr - 5 * hit - 23 * fall
    lean = 4 + 3 * st - 7 * cr + 12 * hit - 7 * d['hurt'] + 6 * fall
    sway = 2.4 * sin(a) * st
    crack = lambda p, q, r: np.abs(np.sin(p * .16 + q * .26 + .8 * np.sin(p * .4))) < .19
    c = (sway, body + 4, lean * .6)
    m = Melt(R, y, 5)
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (8 + 5 * fall), 4 + 4.5 * max(0, sin(ph)) * st, 7 * cos(ph) * st)
        knee = (s * 8.5 + sway * .5, max(6, (body - 7 + foot[1]) * .5), foot[2] * .5 + 2.5)
        m.limb((s * 5 + sway, max(7, body - 8), 0), knee, 5.2, 4.2, 7 + i, 'stone')
        m.limb(knee, foot, 4.2, 5.0, 7 + i, 'stone')
        m.ball(B.add(foot, (0, -1, 2)), (6.0, 3.6, 7.4), 7 + i, 'stone')
    m.ball(B.add(c, (0, -9, -lean * .3)), (8, 7, 7), 3, 'stone')
    m.ball(c, (12.5, 11, 10), 3, ('stone', crack, 'aqua'))
    m.limb(B.add(c, (-12, 7, -2)), B.add(c, (12, 9, -2)), 7.5, 8.5, 3, ('stone', lambda p, q, r: q > 1.5 + .1 * p + 3.4 * np.sin(p * .62 + 2), 'ice'))   # joroba, con nieve que escurre
    m.limb(B.add(c, (-11, 12, -4)), B.add(c, (12, 14.5, -4)), 5.6, 6.6, 3, 'ice')   # nieve helada sobre los hombros
    head = B.add(c, (-1, 7 - 3 * hit + 2 * d['roar'], 13 + lean * .25))
    m.limb(B.add(c, (0, 5, 4)), head, 6, 5, 3, 'stone')
    m.paint(facet=1.15)
    m = Melt(R, y, 2)
    m.ball(head, (6.2, 6.0, 5.6), 1, 'stone')
    m.limb(B.add(head, (-4.5, 2.6, 3)), B.add(head, (4.5, 2.6, 3)), 2.4, 2.4, 1, 'stone')      # ceño
    m.paint(.6, facet=1.15)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 2.7, .2, 5.6)), (1.7, 1.2, 1.2), y, 105, 'aqua', 2.2)
    for x, l in ((-3.4, 7), (0, 11), (3.4, 8)):                                               # barba de carámbanos
        spike(R, y, B.add(head, (x, -3.4, 3.6)), B.add(head, (x * .9, -4 - l * (1 - .6 * fall), 3)), 1.9, 130, 'ice', 1.4)
    k = 1 - .45 * fall
    for i, (p, t, r) in enumerate((((5, 11, -6), (13, 40, -15), 5.4), ((-3, 11, -7), (-5, 30, -16), 4.4), ((12, 11, -4), (25, 27, -9), 4.2), ((-10, 9, -5), (-17, 20, -10), 3.2))):
        spike(R, y, B.add(c, p), B.add(c, (t[0] * k, t[1] * k, t[2])), r, 121 + i)
    for i, s in enumerate((1, -1)):
        big = s > 0
        swing = -sin(a + (0 if big else math.pi)) * 8 * st
        sh = B.add(c, (s * (14 if big else 12), 6, 0))
        lift = 44 * cr if big else 14 * cr
        hand = (s * ((23 if big else 18) - (9 * max(cr, hit) if big else 0) + 3 * fall) + sway, max(7, (11 if big else 14) + d['breath'] + lift - (6 * hit if big else 0) - 8 * fall),
                5 + swing + (15 if big else 4) * hit + lean * .5)
        e, hand = F.bend(sh, hand, 14, 15, (s * 1., -.1, -.4 + .4 * cr))
        m = Melt(R, y, 4)
        m.ball(sh, (8.4, 7.8, 8.4) if big else (5.6, 5.6, 5.6), 5 + i, 'stone')
        m.limb(sh, e, 5.0 if big else 3.8, 4.4 if big else 3.2, 5 + i, 'stone')
        m.limb(e, hand, 5.6 if big else 3.4, 6.8 if big else 4.6, 5 + i, 'stone')
        m.ball(hand, (6.6, 6.2, 6.6) if big else (4.8, 4.8, 4.8), 5 + i, 'stone')
        m.paint(.3, facet=1.15)
        if big:                                                                           # la maza: racimo de cristal alrededor del puño
            for j, (x, h, z, r) in enumerate(((4, -10, 3, 6.4), (15, -4, 1, 6.0), (12, 9, -3, 5.2), (-7, -6, 9, 5.0), (4, 3, 16, 6.2), (3, 13, 2, 4.4))):
                spike(R, y, hand, B.add(hand, (x * 1.35, max(h * 1.3, 2 - hand[1]), z * 1.2)), r, 140 + j, 'ice', .9)


def crater(R, y, clip, u):
    """Gólem de Magma: ancho y bajo, un volcán que anda. Roca fundida y redonda, cráter abierto en la espalda y puños que gotean."""
    d = E.drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 21 + 1.8 * abs(sin(a)) * st + 1.2 * d['breath'] + 2.5 * cr - 4 * hit - 13 * fall
    lean = 3 * st - 6 * cr + 11 * hit - 7 * d['hurt']
    sway = 3.4 * sin(a) * st
    fat = 1 + .03 * d['breath'] + .05 * cr + .10 * fall
    flow = lambda p, q, r: np.abs(np.sin(p * .25 + 1.3 * np.sin(q * .21)) + .15 * np.sin(q * .6)) < .21
    c = (sway, body + 3, lean * .6)
    m = Melt(R, y, 7)
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (11 + 4 * fall), 4 + 3.6 * max(0, sin(ph)) * st, 5.5 * cos(ph) * st)
        m.limb((s * 9 + sway, max(7, body - 5), 0), foot, 7.4, 6.4, 7 + i, 'basalt')
        m.ball(B.add(foot, (0, -1, 1.5)), (7.6, 3.6, 8), 7 + i, 'basalt')
    m.ball(c, (20 * fat, 12.5, 15), 3, ('basalt', flow, 'lava'))
    rim = B.add(c, (0, 17 - 8 * fall, -4))
    m.limb(B.add(c, (0, 4, -3)), rim, 15, 9.5, 3, ('basalt', flow, 'lava'))                    # el cono
    m.paint()
    m = Melt(R, y, 3)                                                                        # borde mellado del cráter y lava dentro
    for i in range(7):
        t = i / 7 * TAU + .3
        m.ball(B.add(rim, (9 * cos(t), 5 + 1.6 * sin(i * 2.4), 8 * sin(t))), (3.6, 3.4 + (i % 3) * .7, 3.6), 110, 'basalt')
    m.paint(.3)
    R.ell(B.add(rim, (0, 5.6, 0)), (7.6, 2.4, 6.8), y, 111, 'lava', 3.4)
    glow = (1 - fall) * (1 + .7 * cr + .5 * hit)
    for i, (x, z, h) in enumerate(((0, 0, 13), (-4, 1, 8), (4, -1, 9))):                         # llama que se dobla
        lick = 2.2 * sin(a + i * 2.1)
        if glow > .15:
            m = Melt(R, y, 3)
            m.limb(B.add(rim, (x, 6, z)), B.add(rim, (x + lick, 6 + h * .55 * glow, z)), 3.8, 2.6, 112, 'flame')
            m.limb(B.add(rim, (x + lick, 6 + h * .55 * glow, z)), B.add(rim, (x - lick * .8, 7 + h * glow, z - 1)), 2.6, .5, 112, 'flame')
            m.paint(3.6)
    face = B.add(c, (0, 1 - 2 * hit, 13 + lean * .2))                                           # sin cuello: la cara va en el pecho
    m = Melt(R, y, 3)
    m.limb(B.add(face, (-7, 6, .5)), B.add(face, (7, 6, .5)), 3.4, 3.4, 101, 'basalt')
    m.limb(B.add(face, (-6, -8 - 2 * d['roar'], 1)), B.add(face, (6, -8 - 2 * d['roar'], 1)), 3.6, 3.6, 101, 'basalt')
    m.paint(1.)
    wide = 1.4 + 2.4 * max(d['roar'], hit) + 1.2 * cr
    R.ell(B.add(face, (0, -3.6, 2.2)), (5.2, wide, 1.6), y, 104, 'lava', 1.)
    for s in (-1, 1):
        R.ell(B.add(face, (s * 5.2, 3.0, 3)), (2.6, 1.8, 1.4), y, 105, 'flame', 2.4)
    for i, s in enumerate((1, -1)):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 7 * st
        sh = B.add(c, (s * 19, 5, 0))
        hand = (s * (28 - 10 * max(cr, hit) + 2 * fall) + sway, max(8, 9 + d['breath'] + 38 * cr - 2 * hit - 3 * fall), 6 + swing + 15 * hit + lean * .5)
        e, hand = F.bend(sh, hand, 11, 11, (s * 1., .1, -.4 + .4 * cr))
        m = Melt(R, y, 6)
        m.ball(sh, (8.4, 8, 8.6), 5 + i, 'basalt')
        m.limb(sh, e, 6.2, 5.6, 5 + i, 'basalt')
        m.limb(e, hand, 6.0, 8.4, 5 + i, ('basalt', flow, 'lava'))
        m.ball(hand, (9.6, 8.6, 9.6), 5 + i, ('basalt', flow, 'lava'))
        for j, (x, z) in enumerate(((-5, 3), (1, 6), (5, 0))):                                  # goterones
            drop = 3 + 3.5 * (.5 + .5 * sin(a + j * 2 + i))
            m.limb(B.add(hand, (x, -5, z)), B.add(hand, (x, max(-7 - drop, 1.5 - hand[1]), z)), 2.6, 1.6, 125 + i, 'lava')
        m.paint(.3)


NEW = dict(frost_golem=glacier, magma_golem=crater)
CELL, FOOT, SCALE = 112, 88, .88


def frame(job):
    name, row, clip, u, f = job
    F.FOOT = float(FOOT)
    R = E.Raster(CELL, SCALE)
    NEW[name](R, math.radians(E.YAWS[row]), clip, u)
    o = R.draw()[0]
    return E.dissolve(o, (.35, .75)[f - 3], 7) if clip == 'death' and f >= 3 else o


def sheet(name):
    jobs = [(name, r, clip, f / n, f) for r in range(len(E.YAWS)) for clip, n in E.CLIPS for f in range(n)]
    with ProcessPoolExecutor() as pool:
        o = np.stack(list(pool.map(frame, jobs, chunksize=4)))
    return o.reshape(len(E.YAWS), -1, CELL, CELL, 4).transpose(0, 2, 1, 3, 4).reshape(len(E.YAWS) * CELL, -1, 4)
