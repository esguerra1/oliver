"""Criaturas del Páramo de Ceniza: magma, brasas y bronce."""
import math

import numpy as np

import build_characters as B
import figure as F
from creature import SIDES, TAU, cos, drive, eyes, shard, sin, skin, spike, tube, worm_body
from melt import Melt


def magma_golem(R, y, clip, u):
    """Gólem de Magma: ancho y bajo, un volcán que anda. Roca fundida y redonda, cráter abierto en la espalda y puños que gotean."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 21 + 1.8 * abs(sin(a)) * st + 1.2 * d['breath'] + 2.5 * cr - 4 * hit - 13 * fall
    lean = 3 * st - 6 * cr + 11 * hit - 7 * d['hurt']
    sway = 3.4 * sin(a) * st
    fat = 1 + .03 * d['breath'] + .05 * cr + .10 * fall
    flow = lambda p, q, r: np.abs(np.sin(p * .25 + 1.3 * np.sin(q * .21)) + .15 * np.sin(q * .6)) < .21
    c = (sway, body + 3, lean * .6)
    m = Melt(R, y, 7)
    for i, s in enumerate(SIDES):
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
    for i, s in enumerate(SIDES):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 7 * st
        sh = B.add(c, (s * 19, 5, 0))
        hand = (s * (28 - 10 * max(cr, hit) + 2 * fall) + sway, max(8, 9 + d['breath'] + 38 * cr - 2 * hit - 3 * fall), 6 + swing + 15 * hit + lean * .5)
        e, hand = F.bend(sh, hand, 11, 11, (s * 1., .1, -.4 + .4 * cr))
        m = Melt(R, y, 6)
        m.ball(sh, (8.4, 8, 8.6), 5 + i, 'basalt')
        m.limb(sh, e, 6.2, 5.6, 5 + i, 'basalt')
        m.limb(e, hand, 6.0, 8.4, 5 + i, ('basalt', flow, 'lava'))
        m.ball(hand, (9.6, 8.6, 9.6), 5 + i, ('basalt', flow, 'lava'))
        for j, (x, z) in enumerate(((s * -5, 3), (s * 1, 6), (s * 5, 0))):                                  # goterones
            drop = 3 + 3.5 * (.5 + .5 * sin(a + j * 2))
            m.limb(B.add(hand, (x, -5, z)), B.add(hand, (x, max(-7 - drop, 1.5 - hand[1]), z)), 2.6, 1.6, 125 + i, 'lava')
        m.paint(.3)


def ember_salamander(R, y, clip, u):
    """Salamandra de brasa: baja y ancha, con una gola de llamas que se abre alrededor de la cabeza; escupe fuego en línea."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 10.5 + .6 * d['breath'] + 3 * cr - 2 * hit - 5 * fall
    spine = []
    for i in range(9):                                                             # ondula al andar, de la cabeza a la cola
        t = i / 8
        wave = (5.5 * st + .5) * sin(a - t * 4.4) * (.1 + t)
        spine.append((wave, h - (0 if t < .5 else 6.5 * (t - .5) * 2) + (3 * cr if t < .2 else 0), 11 - 46 * t - 5 * cr * (1 - t) + 7 * hit * (1 - t) - 4 * d['hurt']))
    rad = (8, 9.6, 9.8, 8.6, 6.8, 5.0, 3.8, 2.8, 1.6)
    spots = lambda p, q, r: (np.abs(np.abs(p) - .55) < .16) & (np.sin(r * 5) > -.2)
    m = Melt(R, y, unit=True)
    for i in range(8):
        m.limb(spine[i], spine[i + 1], rad[i], rad[i + 1], 3, ('char', spots, 'lava'))
    m.paint(.1)
    for i in range(1, 7):                                                          # cresta
        p = B.add(spine[i], (0, rad[i] * .7, 0))
        R.cap(p, B.add(p, (0, max(1, 5 + 1.6 * sin(a * 2 + i) + 4 * cr - 3 * fall), -4)), 3 - i * .2, .6, y, 110 + i, 'flame', 1.4)
    for i, (s, j) in enumerate(((1, 1), (-1, 1), (1, 4), (-1, 4))):
        ph = a + (0, math.pi, math.pi, 0)[i]
        top = B.add(spine[j], (s * 6, -1, 0))
        foot = (spine[j][0] + s * (17 + 2 * fall), 2 + 3.5 * max(0, sin(ph)) * st, top[2] + 6 * cos(ph) * st + 2)
        k = B.add(B.mix(top, foot, .5), (s * 2, 5 - 3 * fall, 0))
        R.cap(top, k, 4, 3.4, y, 7 + i, 'char', .3)
        R.cap(k, foot, 3.4, 2.6, y, 7 + i, 'char', .3)
        for q in (-1, 0, 1):
            R.cap(foot, B.add(foot, (s * 1 + q * 3.4, -1, 4.6)), 2., .8, y, 107 + i, 'lava', .7)
    head = B.add(spine[0], (0, 2 + 3 * cr, 11))
    wide = 1 + .35 * cr + .2 * hit - .5 * fall
    for i in range(9):                                                             # gola: abanico de lenguas detrás de la cabeza
        t = math.radians(-12 + 204 * i / 8)
        lick = 1 + .09 * sin(a * 2 + abs(i - 4) * 1.3)
        q = B.add(head, (cos(t) * 6, sin(t) * 5, -5))
        tip = B.add(head, (cos(t) * 20 * wide * lick, sin(t) * 18 * wide * lick, -9))
        R.cap(q, B.mix(q, tip, .55), 3.4, 3.2, y, 120 + i, 'lava', -.4)
        R.cap(B.mix(q, tip, .55), tip, 3.2, .6, y, 120 + i, 'flame', -.4)
    R.ell(head, (9, 6, 9), y, 1, 'char', .8)
    R.ell(B.add(head, (0, -1, 6)), (6.6, 4, 5.4), y, 1, 'char', .8)
    jaw = 1 + 5 * hit + 3 * d['roar']
    R.ell(B.add(head, (0, -2.6 - .4 * jaw, 6)), (6, .9 + jaw * .7, 5.6), y, 104, 'lava' if hit or cr else 'maw', 1.)
    for s in SIDES:
        R.ell(B.add(head, (s * 4.4, 2.2, 6)), (2.5, 2.2, 2.2), y, 105, 'flame', 2.2)
        R.ell(B.add(head, (s * 4.5, 2.2, 8)), (.8, 1.7, .9), y, 105, 'ink', 3.4)


def bronze_guard(R, y, clip, u):
    """Guardia de bronce: armadura hueca con fuego dentro, cresta de lado a lado y un escudo con ariete centrado."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 25 + 1.2 * abs(sin(a)) * st + .6 * d['breath'] + 1.5 * cr - 2 * hit - 13 * fall
    lean = 3 * st - 5 * cr + 9 * hit - 8 * d['hurt'] + 8 * fall
    chest = (0, body + 8, lean * .7)
    for i, s in enumerate(SIDES):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (7.4 + 4 * fall), 3 + 3.6 * max(0, sin(ph)) * st, 6 * cos(ph) * st + 3 * hit * s)
        hip = (s * 5, max(6, body - 5), 0)
        k = B.add(B.mix(hip, foot, .5), (s * 1, 0, 2))
        R.cap(hip, k, 4.6, 4, y, 7 + i, 'char', .1)
        R.cap(k, foot, 4.4, 5, y, 107 + i, 'char', .3)
        R.ell(B.add(foot, (0, -.4, 1.8)), (5, 2.9, 6), y, 107 + i, 'bronze', .4)
    R.cap((0, body - 3, 0), chest, 8, 10.8, y, 3, ('char', lambda p, q, r: np.abs(np.sin(q * 3)) < .2, 'lava'), .1)
    for i, s in enumerate(SIDES):                                                   # hombreras de campana, con púa
        sh = B.add(chest, (s * 13, 3 + 2 * cr, 0))
        hand = (s * (7 + 3 * cr), body + 1 + 11 * cr, 12 - 5 * cr + 10 * hit)
        e, hand = F.bend(B.add(sh, (0, -2, 0)), hand, 9, 9, (s * 1., -.3, -.3))
        R.cap(sh, e, 3.8, 3.4, y, 5 + i, 'char', .4)
        R.cap(e, hand, 3.8, 3.6, y, 5 + i, 'char', .5)
        R.ell(sh, (8, 7, 7.6), y, 113 + i, 'bronze', .8, keep=lambda p, q, r: q > -.35)
        R.ell(B.add(sh, (0, -2.4, 0)), (8.6, 1.8, 8), y, 113 + i, 'gold', .8)
        spike(R, y, B.add(sh, (s * 2, 5, 0)), B.add(sh, (s * 7, 15, -1)), 2.8, 115 + i, 'gold', .8)
    h = B.add(chest, (0, 14 - 2 * hit - 2 * fall, 2 + lean * .2))
    for i in range(9):                                                              # cresta de fuego, de lado a lado
        t = math.radians(18 + 144 * i / 8)
        flick = 1 + .07 * sin(a * 2 + abs(i - 4) * 1.4)
        R.cap(B.add(h, (cos(t) * 6, 2 + sin(t) * 6, -2)), B.add(h, (cos(t) * 14 * flick, 2 + sin(t) * 17 * flick, -3)), 2.8, 1.2, y, 117, 'flame' if i % 2 else 'lava', .2)
    R.ell(h, (7.8, 8.4, 7.8), y, 1, 'bronze', .8)
    R.ell(B.add(h, (0, -.4, 5.2)), (6.6, 3, 3.6), y, 104, 'maw', 1.6)
    R.cap(B.add(h, (0, 6, 6)), B.add(h, (0, -7, 7)), 1.1, 1.4, y, 106, 'gold', 1.8)
    eyes(R, y, h, 3.4, -.4, 7.8, 2.1, 'flame')
    c = (0, body + 1 + 7 * cr - 2 * hit - 1 * fall, 15 - 4 * cr + 13 * hit + lean * .4)      # escudo en punta: deja ver la cara
    for i in range(-5, 6):
        for j in range(-7, 7):
            edge = abs(i) * 1.45 + max(0, -j) * .9
            if edge > 8 or (j == 6 and abs(i) < 2):
                continue
            rim = edge > 6.5 or j >= 5
            R.ell((c[0] + i * 2, c[1] + j * 1.9, c[2] - i * i * .16), (1.8, 1.8, 1.4), y, 120 + rim, 'bronze' if rim else 'char', 1.2 + rim)
    R.ell(B.add(c, (0, 1, 1.4)), (4.6, 4.6, 2), y, 123, 'lava', 2.)
    spike(R, y, B.add(c, (0, 1, 2)), B.add(c, (0, 1, 11 + 4 * hit)), 3., 124, 'gold', 2.4)
