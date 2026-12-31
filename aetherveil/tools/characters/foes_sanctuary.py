"""Criaturas del Santuario Sumergido: arrecife, roca marina y rayo."""
import math

import numpy as np

import build_characters as B
import figure as F
from creature import SIDES, TAU, cos, drive, eyes, shard, sin, skin, spike, tube, worm_body
from melt import Melt


def coral_sentinel(R, y, clip, u):
    """Centinela de coral: un caparazón bajo con un solo ojo, un abanico de coral a la espalda y dos pinzas de cangrejo."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 17 + 1.6 * abs(sin(a)) * st + d['breath'] + 2 * cr - 3 * hit - 11 * fall
    lean = 3 * st - 4 * cr + 6 * hit - 7 * d['hurt']
    for i in range(4):                                                                     # cuatro patas cortas
        s, front = SIDES[i % 2], i < 2
        ph = a + (0 if (i % 2) == (i // 2) else math.pi)
        foot = (s * ((13 if front else 12) + 4 * fall), 3 + 4 * max(0, sin(ph)) * st, (7 if front else -9) + 5 * cos(ph) * st)
        R.cap((s * 9, max(6, body - 4), 4 if front else -6), foot, 5.4, 4.4, y, 7 + i, 'stone', .1)
        R.ell(foot, (5.6, 3.2, 6), y, 107 + i, 'scale', .3)
    c = (0, body + 3, lean * .6)
    rune = lambda p, q, r: (np.abs(np.abs(p) - .62) < .06) & (q > -.5) | (np.abs(q + .45) < .06)
    k = 1 - .45 * fall
    for i in range(7):                                                                      # abanico: siete ramas que se parten en dos
        t = math.radians(16 + 148 * i / 6 + 1.6 * sin(a) * st)
        far = (30 if i == 3 else 27 if i % 2 else 24) * k * (1 + .06 * cr)
        way = np.array((cos(t), sin(t), -.18))
        base, mid = B.add(B.add(c, (0, 4, -5)), way, 9), B.add(B.add(c, (0, 4, -5)), way, 9 + far * .5)
        R.cap(base, mid, 3.6, 2.6, y, 121 + i, 'reef', .2)
        for s in SIDES:
            w = np.array((cos(t + s * .2), sin(t + s * .2), -.18))
            R.cap(mid, B.add(B.add(c, (0, 4, -5)), w, 9 + far), 2.6, 1.6, y, 121 + i, 'reef', .2)
    m = Melt(R, y, 5, unit=True)                                                           # caparazón ancho
    m.ball(c, (19, 12, 13), 3, ('stone', rune, 'volt'))
    m.ball(B.add(c, (0, 5, 0)), (13.5, 11, 11), 3, 'stone')
    m.paint(.1)
    for s in SIDES:                                                                         # bálanos en el borde
        for x, h, z, r in ((15.5, 7, 2, 3.2), (9, 14, 0, 2.6)):
            p = B.add(c, (s * x, h, z))
            R.cap(p, B.add(p, (s * 2, 4, 1)), r, r * .7, y, 116, 'salt', .6)
            R.ell(B.add(p, (s * 2, 4.6, 1)), (r * .55,) * 3, y, 117, 'maw', 1.2)
    eye = B.add(c, (0, 3, 12))
    R.ell(eye, (9.4, 8.6, 3), y, 118, 'scale', .8)
    R.ell(B.add(eye, (0, 0, 1.6)), (7.4, 6.8, 2.4), y, 119, 'maw', 1.4)
    R.ell(B.add(eye, (0, 0, 3.4)), (4.4, 4.4 - 2 * (clip == 'hurt'), 1.8), y, 120, 'volt', 2.4)
    for i, s in enumerate(SIDES):                                                           # pinzas
        sh = B.add(c, (s * 17, 0, 3))
        claw = (s * (25 + 2 * cr - 11 * hit), max(6, body - 6 + 17 * cr + 2 * hit - 4 * fall), 10 + 12 * hit)
        R.cap(sh, claw, 4, 4.4, y, 5 + i, 'stone', .4)
        R.ell(claw, (7, 7.6, 6.6), y, 15 + i, 'scale', .8)
        op = 1 + .4 * cr - .5 * hit
        for q, r in ((1, 3.6), (-1, 2.8)):
            o = s * q
            tube(R, y, (B.add(claw, (o * 3, 4, 1)), B.add(claw, (o * 6 * op, 11, 3)), B.add(claw, (o * 2 * op, 17, 4))), (r, r * .9, .8), 25 + i * 2 + (q > 0), 'scale' if q > 0 else 'salt', .9)
    if clip != 'death' or u < .5:
        for i in range(4):                                                                  # orbes en cruz: se abren al atacar
            t = (.32, 2.82, 3.46, 5.96)[i] + (.14 * sin(a) if clip in ('walk', 'idle') else 0)
            r = 36 + 3 * cr + 8 * hit
            R.ell((r * cos(t), body + 19 + 1.5 * sin(a), r * sin(t)), (3.2 + .9 * cr,) * 3, y, 130 + i, 'volt', 1.6)


def ether_medusa(R, y, clip, u):
    """Medusa de éter: campana con corona de puntas y cuatro brazos de cinta que se abren hacia fuera."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    beat = sin(a) if clip in ('walk', 'idle') else -cr + 1.2 * hit
    h = 37 + 2.6 * sin(a - .8) + 4 * cr - 5 * hit - 26 * fall
    lean = 5 * d['step'] - 5 * cr + 10 * hit - 9 * d['hurt']
    wide, tall = 16.5 * (1 + .1 * beat), 11.5 * (1 - .12 * beat) * (1 - .35 * fall)
    c = (0, h, lean * .5)
    low = lambda v: max(1.6, v)
    for i, s in enumerate(SIDES):                                                           # cintas grandes, en S hacia fuera
        for j, zz in enumerate((5, -7)):
            curl = 2.2 * sin(a - 1.2)
            p = [(s * x, low(h + v), zz + lean * f) for x, v, f in ((8, -3, .5), (14, -12 + curl * .4, .2), (11 + 3 * hit, -21 + curl, -.1), (17 + 5 * cr + 5 * hit, -29 + curl, -.3), (25 + 5 * cr, -27 + 2 * curl + 4 * cr, -.4))]
            tube(R, y, p, (3.4, 3.2, 2.8, 2.2, .7), 40 + i + 2 * j, ('fin', lambda t: t > .7, 'volt'), .3)
    for i in range(5):                                                                      # flecos del centro, por parejas
        x = (i - 2) * 3.6
        far = (22, 27, 32)[2 - abs(i - 2)] * (1 - .3 * cr + .15 * hit)
        wave = (1 if x > 0 else -1 if x < 0 else 0) * 1.8 * sin(a - 1.6)
        tube(R, y, ((x, h - 3, lean * .5 + 2), (x + wave * .5, low(h - 3 - far * .5), lean * .2 + 2), (x + wave, low(h - 3 - far), 2 - lean * .3)), (2.4, 1.9, .7), 60 + i, 'jelly' if i % 2 else 'amet', .2)
    veins = lambda p, q, r: (np.abs(np.sin(np.arctan2(np.abs(p), r) * 4 + .4)) < .16) & (q < .6)
    R.ell(c, (wide, tall, wide), y, 3, ('jelly', veins, 'fin'), .4, keep=lambda p, q, r: q > -.42, dark=.5)
    for i in range(8):                                                                      # borde festoneado
        t = (i + .5) / 8 * TAU
        R.ell(B.add(c, (cos(t) * wide * .92, -tall * .4, sin(t) * wide * .92)), (5, 3.2, 5), y, 4, 'amet', .6)
    for i, (x, z, l) in enumerate(((0, 0, 13), (8, -1, 9), (-8, -1, 9), (13.5, -2, 6), (-13.5, -2, 6))):      # corona
        base = B.add(c, (x * .85, tall * (.98 - (x / 17) ** 2 * .75) - 2, z))
        spike(R, y, base, B.add(base, (x * .35, l * (1 - .4 * fall), -1)), 2.8, 110 + i, 'fin', .5)
    R.ell(B.add(c, (0, tall * .3, wide * .55)), (4.4, 3.4, wide * .45), y, 101, 'volt', 1.6 + cr)
    for s in SIDES:
        R.ell(B.add(c, (s * 6, -1.2, wide * .86)), (2.6, 3, 1.6), y, 105, 'ink', 2.6)
        R.ell(B.add(c, (s * 5.7, -.6, wide * .96)), (1.2, 1.3, 1), y, 105, 'volt', 3.6)
