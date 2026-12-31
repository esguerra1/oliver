"""Criaturas de las Dunas Perdidas: lo que vive bajo la arena y lo que la mueve."""
import math

import numpy as np

import build_characters as B
import figure as F
from creature import SIDES, TAU, cos, drive, eyes, shard, sin, skin, spike, tube, worm_body
from melt import Melt


def sand_worm(R, y, clip, u):
    """Gusano de arena: columna de placas con dos tenazas de hormiga león. Andando va enterrado; al golpear sale con la boca abierta."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
    out = 0. if clip == 'walk' else .16 + .22 * cr if clip == 'windup' else 1.
    for i in range(12):                                                             # montículo de arena, con surco
        t = i / 12 * TAU + (a * .3 if clip == 'walk' else 0)
        r = (18 if out else 13) * (1 + .07 * cos(i / 12 * TAU * 4))
        R.ell((cos(t) * r, 1.6, sin(t) * r * .9), (6, 3.4 + 1.6 * sin(t * 2 + a) ** 2, 5.4), y, 90, 'sand', -2.)
    if clip == 'walk':
        for i in range(5):
            R.ell((1.6 * sin(a + i * 1.3), 4.4 + 2.2 * abs(sin(a + i)), 9 - i * 6.5), (8 - abs(i - 1.5) * .8, 5.4 - .4 * i, 6), y, 91 + i % 2, 'dune' if i % 2 else 'sand', .4)
        for s in SIDES:                                                             # las tenazas asoman por delante
            tube(R, y, ((s * 5, 5, 9), (s * 9, 11 + sin(a), 12), (s * 5, 16 + sin(a), 14)), (3, 2.4, .7), 94 + s, 'hide', .8)
        return
    length = 36 * out * (1 + .16 * hit - .10 * d['hurt'])
    bow = 2.5 * sin(a) * (clip == 'idle')
    head_z = 24 * hit - 9 * (cr if out == 1 else 0) - 7 * d['hurt'] - 6 * ro + 26 * fall
    n, w = 11, 11.5
    pts = []
    for i in range(n):
        t = i / (n - 1)
        s = t * t * (3 - 2 * t)
        pts.append((bow * s, 1 + length * (1 - .82 * fall) * (t - .22 * max(0, hit) * s), head_z * s + 2.6 * sin(t * 5 + a) * (1 - hit)))
    rad = [w * (1.1 - .3 * i / (n - 1)) * (1 + .1 * sin(a * 2 - i) * (clip == 'roar')) for i in range(n)]
    worm_body(R, y, pts, rad)
    for i in (3, 6, 9):                                                             # púas laterales, por parejas
        for s in SIDES:
            q = B.add(pts[i], (s * rad[i] * .85, 1, -2))
            R.cap(q, B.add(q, (s * 7, 5, -2)), 2.8, .7, y, 40 + i, 'dune', .6)
    top = pts[-1]
    face = np.array((0, 1 - .75 * hit - .2 * ro + .1 * cr, .55 + .75 * hit + .3 * ro)); face /= np.linalg.norm(face)
    up = np.array((0, face[2], -face[1]))
    gape = 1.2 + 5 * hit + 4 * ro + 2 * cr + .5 * (1 + d['breath']) * (clip == 'idle')
    head = B.add(top, face, 4)
    R.ell(head, (12.5, 9, 11), y, 50, 'hide', .8)
    c = B.add(top, face, 10)
    R.ell(c, (5 + gape * .7, 4 + gape * .6, 4 + gape * .7), y, 52, 'maw', 2.)
    if hit or ro:
        R.ell(B.add(c, face, -1), (2.5 + gape * .4,) * 3, y, 53, 'gum', 2.4)
    for i in range(6):                                                              # dientes en corro
        t = i / 6 * TAU
        side = np.array((cos(t), 0, 0)) + up * sin(t)
        q = B.add(c, side, 5.5 + gape * .5)
        R.cap(q, B.add(B.add(q, side, -2.5), face, 3.5), 1.6, .5, y, 70 + i, 'cream', 3.)
    for i, s in enumerate(SIDES):                                                   # las tenazas: se abren al avisar y se cierran al morder
        op = 1 + .3 * cr + .35 * ro - .35 * hit
        p = [B.add(B.add(B.add(head, (s * x, 0, 0)), face, f), up, v) for x, f, v in ((9, 0, 0), (19 * op, 7, 1), (19 * op, 16 - 3 * hit, 2), (8 * op, 24 - 6 * hit, 2))]
        tube(R, y, p, (4.4, 4, 3, .7), 60 + i, 'hide', 1.4)
        R.cap(p[2], B.add(p[2], (s * -6, 1, 1)), 2, .6, y, 62 + i, 'cream', 1.6)
        R.ell(B.add(B.add(B.add(head, (s * 7.6, 0, 0)), up, 4.4), face, 5), (2.4, 2.4, 2.2), y, 87, 'glow', 2.4)


def dune_scorpion(R, y, clip, u):
    """Escorpión de las dunas: pinzas en alto a los lados y el aguijón justo en medio, que pica por encima."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 9 + .5 * d['breath'] + 1.4 * cr - 5 * fall
    z = -3 * cr + 6 * hit - 4 * d['hurt']
    for i in range(8):                                                             # patas en trípode
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 7, h - 1, z + 6 - j * 4.6)
        foot = (s * (19 + 3 * fall), 1.4 + 4 * max(0, sin(ph)) * st, base[2] + (4 - j * 3.2) + 5 * cos(ph) * st)
        knee = B.add(B.mix(base, foot, .5), (s * 1, 7.5 - 4 * fall, 0))
        R.cap(base, knee, 2.1, 1.8, y, 10 + i, 'chitin', .2)
        R.cap(knee, foot, 1.8, .8, y, 10 + i, 'gold', .3)
    for i in range(4):                                                             # placas que montan una sobre otra
        R.ell((0, h + .6 - i * .3, z + 6 - i * 5.6), (10.4 - abs(i - 1) * 1.1, 6, 5.6), y, 3 + i % 2, ('chitin', lambda p, q, r: (np.abs(p) < .16) & (q > .3), 'gold'), .1 * (4 - i))
    head = (0, h + .5, z + 11)
    R.ell(head, (7.6, 5, 5.4), y, 1, 'chitin', .6)
    eyes(R, y, head, 3.2, 2, 4.4, 1.9, 'glow')
    for i, s in enumerate(SIDES):
        R.cap(B.add(head, (s * 2, -2, 4)), B.add(head, (s * 1.4, -4, 8)), 1.4, .6, y, 106, 'gold', .8)
        op = 1 + .5 * cr - .6 * hit
        claw = (s * (22 + 3 * cr - 11 * hit - 1 * fall), max(5, h + 9 + 9 * cr - 8 * hit - 7 * fall), z + 13 - 4 * cr + 14 * hit)
        el = (s * (15 + 2 * cr - 4 * hit), h + 1 + 2 * cr, z + 10 + 4 * hit)
        R.cap(B.add(head, (s * 6, 0, -1)), el, 2.6, 2.8, y, 30 + i, 'chitin', .4)
        R.cap(el, claw, 2.8, 4, y, 30 + i, 'chitin', .4)
        R.ell(claw, (6, 6.4, 5.6), y, 33 + i, 'chitin', .8)
        way = (0, 11 * (1 - hit), 3 + 11 * hit)
        for q in SIDES:                                                             # dedos curvos, abiertos hacia arriba
            p1 = B.add(claw, B.add(way, (q * 4.4 * op, 0, 0)), .55)
            p2 = B.add(claw, B.add(way, (q * 1.8 * op, 0, 0)), 1.35)
            tube(R, y, (B.add(claw, (q * 2.6, 2, 0)), p1, p2), (2.8, 2.5, .7), 36 + i * 2 + (q > 0), 'gold', .9)
    curl = 1 - .85 * hit
    pts = [(0, h + 1, z - 13)]                                                     # cola arqueada
    for i in range(1, 8):
        t = i / 7
        ang = (.5 + 2.2 * t * curl + 1.0 * t * (1 - curl)) + .1 * sin(a + t * 3)
        p = pts[-1]
        pts.append((.8 * sin(a + t * 4) * st, max(2, p[1] + 6.8 * sin(ang) * (1 - .8 * fall)), p[2] - 6.6 * cos(ang) + 5.5 * hit * t * 1.5))
    tube(R, y, pts, [4.8 - i * .22 for i in range(8)], 40, ('chitin', lambda t: t > .62, 'gold'), .5)
    tip = pts[-1]
    R.ell(tip, (5, 5, 5), y, 50, 'spirit', 1.2)
    R.cap(tip, B.add(tip, (0, -5 + 2 * cr, 8)), 2.6, .5, y, 51, 'cream', 1.6)


def sand_djinn(R, y, clip, u):
    """Djinn de arena: vendas oscuras sobre un remolino, una media luna de oro tras la cabeza y brazos sueltos en alto."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 26 + 1.6 * sin(a) + 3 * cr - 2 * hit - 16 * fall
    lean = 4 * d['step'] - 6 * cr + 9 * hit - 8 * d['hurt']
    for i in range(16):                                                             # remolino: embudo con bandas que giran
        t = i / 15
        r = 2.4 + 10 * t ** 1.3 * (1 - .4 * fall)
        band = lambda p, q, r_, t=t: np.sin(np.arctan2(p, r_) * 2 + a * 2 + t * 9) > .25
        R.ell((1.6 * sin(a + t * 4) * (1 - t) * d['step'], 1.5 + (h - 8) * t, 0), (r, 2.6, r), y, 60, ('sand', band, 'dune'), -.4)
    wraps = lambda p, q, r: np.abs(np.sin(q * 6)) < .3
    chest = (0, h + 6, lean * .6)
    R.cap((0, h - 6, 0), chest, 7, 10.5, y, 3, ('hide', wraps, 'dune'), .2)
    R.ell(B.add(chest, (0, 4, 0)), (13.6, 4.4, 8.6), y, 103, 'gold', .5, keep=lambda p, q, r: q > -.3)
    R.ell(B.add(chest, (0, -1, 9.6)), (3.2, 3.8, 2), y, 104, 'spirit', 1.8)
    head = B.add(chest, (0, 13, 2 + lean * .3))
    q = 1 - .3 * fall
    for i in range(2):                                                              # media luna, puntas hacia arriba
        s = SIDES[i]
        arc = [B.add(head, (s * 17 * cos(t), 2 + 17 * sin(t) * q, -6)) for t in (-1.57, -1., -.45, .1, .65)]
        tube(R, y, arc, (3.4, 3.4, 3.1, 2.4, .6), 110, 'gold', -.4)
    R.ell(head, (7.2, 8.2, 7.4), y, 1, 'maw', .5)
    R.ell(B.add(head, (0, 2.6, -1)), (8.8, 7.6, 8.4), y, 101, ('hide', wraps, 'dune'), .6, keep=lambda p, q_, r: (q_ > .05) | (r < .1))
    spike(R, y, B.add(head, (0, 7, 4)), B.add(head, (0, 18 * q, 1)), 3, 102, 'gold', 1.6)
    eyes(R, y, head, 3, .2, 6.6, 2.2, 'spirit')
    for i, s in enumerate(SIDES):                                                   # antebrazos sueltos, unidos por hilos de arena
        hand = (s * (21 + 2 * cr - 9 * hit), max(5, h + 3 + 22 * cr - 3 * hit - 8 * fall + 1.4 * sin(a + .8)), 6 + 14 * hit + lean * .4)
        e = B.add(hand, (s * 2, -9 + 3 * hit, -4 - 4 * hit))
        e = (e[0], max(4, e[1]), e[2])
        sh = B.add(chest, (s * 11, 2, 0))
        R.ell(sh, (5.6, 5, 5.6), y, 5 + i, 'hide', .6)
        for t in (.4, .7):
            R.ell(B.mix(sh, e, t), (1.8, 1.8, 1.8), y, 15 + i, 'sand', .4)
        R.cap(e, hand, 3.4, 4.8, y, 7 + i, 'gold', .6)
        R.ell(B.add(hand, (0, 2.4, .6)), (5, 4.4, 5), y, 17 + i, 'spirit' if cr or hit else 'hide', 1.)
