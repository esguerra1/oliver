"""Genera las hojas de los enemigos. Requiere: pip install pillow numpy

  python3 tools/characters/build_enemies.py [nombre ...]

Usa el mismo dibujante que build_characters.py (figure.py de nb3-pixel-craft): misma luz, paleta y contorno.
Filas: S, SE, E, NE, N (el oeste es el espejo). Columnas: CLIPS, iguales a las de EnemyVisual.gd.
Cada criatura es una función que recibe el clip y el avance de 0 a 1 y coloca sus piezas.
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import build_characters as B
import figure as F

CLIPS = (('walk', 8), ('idle', 4), ('windup', 3), ('strike', 3), ('hurt', 1), ('death', 5), ('roar', 4))
YAWS = B.YAWS
TAU = math.tau
sin, cos = math.sin, math.cos

F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    rot='#33303a #4c4a4b #6d6a5a #97916f #211d29', fungus='#5a2470 #8a3a94 #c25bb0 #f39ad0 #35134a',
    toxic='#5f7a1c #93b52a #cbe04a #f6ff9c #39480f', glow='#ffb23d #ffd05a #ffe88a #fffbe0 #c0561c',
    aqua='#39d6e0 #7ff2ea #c9fff6 #ffffff #1b7f98', maw='#2a0f1c #45162a #7a2338 #b8434a #17070f',
    stone='#3b4150 #59616f #818a92 #b1b8b5 #232734', wing='#56408c #8566c4 #b99bea #e8d6ff #35265c').items()})
F.NAMES[:] = list(F.MAT)


class Raster(F.Raster):
    def __init__(s, cell, scale):
        super().__init__(cell)
        s.k = scale

    def ell(s, c, r, yaw, part, mat, bias=0., **k):
        super().ell([q * s.k for q in c], [q * s.k for q in r], yaw, part, mat, bias, **k)


def ease(u):
    return u * u * (3 - 2 * u)


def drive(clip, u):
    """Curvas comunes: b = fase del paso, crouch = anticipación, hit = golpe, fall = caída."""
    d = dict(step=0., crouch=0., hit=0., fall=0., breath=0., hurt=0., roar=0.)
    if clip == 'walk':
        d['step'] = 1.
    elif clip == 'idle':
        d['breath'] = sin(u * TAU)
    elif clip == 'windup':
        d['crouch'] = (.45, .85, 1.)[round(u * 2.99 - .49)] if u < 1 else 1.
    elif clip == 'strike':
        d['hit'] = (1., .8, .35)[min(2, int(u * 3))]
    elif clip == 'hurt':
        d['hurt'] = 1.
    elif clip == 'death':
        d['fall'] = ease((int(u * 5) + 1) / 5)
    elif clip == 'roar':
        d['roar'] = (.4, 1., .9, .6)[min(3, int(u * 4))]
    return d


# ---------------------------------------------------------------- criaturas
def sporeling(R, y, clip, u):
    """Seta saltarina: se aplasta y se estira."""
    d = drive(clip, u)
    a = u * TAU
    hop = max(0., sin(a)) * 8 if clip == 'walk' else d['hit'] * 9
    sq = 1 + (.20 * sin(a) if clip == 'walk' else .05 * d['breath']) - .34 * d['crouch'] + .26 * d['hit'] - .25 * d['hurt'] - .62 * d['fall']
    w = 1 / math.sqrt(max(.3, sq))
    fwd = 9 * d['hit'] - 4 * d['crouch'] - 5 * d['hurt']
    base = hop + 2
    for s in (-1, 1):
        lift = max(0., sin(a + (0 if s > 0 else 1.2))) * 2 if clip == 'walk' else 0
        R.ell((s * 6.2, base + lift, fwd + 1.5 + 2 * (hop > 2)), (4.0, 2.6, 5.0), y, 7 + (s > 0), 'bark', .2)
    R.ell((0, base + 9 * sq, fwd), (9.6 * w, 10 * sq, 9.2 * w), y, 3, 'cream')
    top = base + 17 * sq
    dots = lambda p, q, r: (np.sin(p * 5.2 + 1.1) * np.sin(r * 5.2 + .4) > .46) & (q < .92)
    tilt = 3 * d['hit'] - 4 * d['hurt']
    R.ell((0, top - .6, fwd + tilt * .5), (15.0 * w, 2.2, 14.4 * w), y, 101, 'spot', .3)
    R.ell((0, top + .6, fwd + tilt), (17.6 * w, 13.5 * sq, 16.6 * w), y, 101, ('fungus', dots, 'toxic'), .8, keep=lambda p, q, r: q > -.04)
    for s in (-1, 1):
        R.ell((s * 3.9 * w, base + 10.5 * sq, fwd + 8.4 * w), (1.7, 2.4 * sq, 1.5), y, 103, 'ink', 1.6)
        R.ell((s * 3.4 * w, base + 11.6 * sq, fwd + 9.6 * w), (.9, .9, .9), y, 103, 'glow', 2.4)
    mouth = 1.4 + 3.2 * d['hit'] + 1.2 * d['crouch']
    R.ell((0, base + 5.4 * sq, fwd + 8.6 * w), (2.8, mouth, 1.3), y, 104, 'maw', 1.6)


def sapro_beast(R, y, clip, u):
    """Bestia de carroña: galope de cuatro patas, encogida y salto con mordisco."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], d['crouch'], d['hit'], d['fall']
    front = 21 + 2.6 * st * sin(a) + .7 * d['breath'] - 6.5 * cr + 7 * hit - 14 * fall
    rear = 20 + 2.6 * st * sin(a + 2.2) + .4 * d['breath'] - 1.5 * cr + 2 * hit - 13 * fall
    z = -5 * cr + 11 * hit - 5 * d['hurt']
    roll = 9 * fall
    legs = []
    for i, (s, hip) in enumerate(((1, 11), (-1, 11), (1, -12), (-1, -12))):
        ph = a + (0, .7, math.pi + .3, math.pi + 1.)[i]
        fwd = 8.5 * cos(ph) * st
        lift = max(0., sin(ph)) * 6 * st
        if hit:
            fwd, lift = (13, 7) if hip > 0 else (-9, 0)
            fwd, lift = fwd * hit, lift * hit
        fwd += (4 if hip > 0 else -2) * cr + (6 if hip > 0 else -6) * fall
        by = front if hip > 0 else rear
        top = (s * 6.2 + roll * .4, by - 1, hip + z)
        foot = (s * (6.6 + 5 * fall), 2.6 + lift, hip + fwd + z * (.15 if hip > 0 else 0))
        k, foot = F.bend(top, foot, 10.5, 10., (0, .1, 1. if hip < 0 else -1.))
        R.cap(top, k, 5.0 if hip < 0 else 4.4, 3.2, y, 7 + i, 'rot', .1)
        R.cap(k, foot, 3.0, 2.4, y, 7 + i, 'rot', .12)
        R.ell(B.add(foot, (0, -.3, 1.8)), (3.2, 2.2, 4.4), y, 107 + i, 'bark', .3)
    chest, rump = (roll * .4, front, 9 + z), (roll * .3, rear, -11 + z)
    R.cap(chest, rump, 9.6, 7.6, y, 3, 'rot')
    moss = lambda p, q, r: np.sin(p * 6 + r * 4) * np.sin(r * 7) > -.1
    R.cap(B.add(chest, (0, 4.4, 0)), B.add(rump, (0, 3.6, 0)), 7.4, 6.2, y, 103, ('moss', moss, 'bark'), .4)
    for i, t in enumerate((.02, .3, .58, .86)):                                  # hongos del lomo
        p = B.add(B.mix(chest, rump, t), ((-1) ** i * 2.6, 9.8, 0))
        R.cap(B.add(p, (0, -3, 0)), p, 1.7, 1.5, y, 110 + i, 'cream', .8, n=5)
        R.ell(p, (4.2 - .5 * i, 3.0, 4.2 - .5 * i), y, 120 + i, 'fungus', 1.4, keep=lambda p_, q, r: q > -.2)
    nod = 2 * st * sin(a + .5) + d['breath'] - 6 * cr + 3 * hit - 9 * fall + 9 * d['roar']
    head = (roll * .5, front + 7 + nod, 21 + z + 3 * hit)
    R.cap(B.add(chest, (0, 3, 3)), head, 7, 6, y, 2, 'moss', .3)
    R.ell(head, (7.6, 7.0, 8.2), y, 1, 'rot', .5)
    jaw = 1.2 + 5.5 * hit + 2.5 * cr + 4 * d['roar']
    R.ell(B.add(head, (0, -1.4 + .2 * jaw, 9)), (4.6, 3.2, 6.4), y, 105, 'rot', .8)
    R.ell(B.add(head, (0, -3.6 - .35 * jaw, 8)), (3.8, 1.7, 5.6), y, 106, 'maw', .7)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 2.6, -3.6, 13)), (.9, 1.9, .9), y, 108, 'cream', 1.4)
        R.ell(B.add(head, (s * 4.6, 2.4, 6.0)), (1.8, 1.5, 1.8), y, 109, 'glow', 2.)
        R.cap(B.add(head, (s * 4.8, 4, -2)), B.add(head, (s * 9, 14 - 5 * cr, -6 - 4 * cr)), 2.8, 1.0, y, 111, 'bark', .6)
        R.cap(B.add(head, (s * 7.2, 9.5 - 3 * cr, -4 - 2 * cr)), B.add(head, (s * 12, 12 - 3 * cr, -2)), 1.3, .7, y, 111, 'bark', .6)
    sway = 6 * sin(a) * (st + .5 * abs(d['breath']))
    R.cap(B.add(rump, (0, 2, -5)), (sway * .5 + rump[0], rear + 6 - 4 * fall, -25 + z), 3.4, 2.6, y, 4, 'moss')
    R.cap((sway * .5 + rump[0], rear + 6 - 4 * fall, -25 + z), (sway, rear + 3 + 9 * cr - 5 * fall, -34 + z), 2.6, 1.2, y, 4, 'moss')


def thorn_shaman(R, y, clip, u):
    """Chamán de zarza: levita la vara y la clava."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    bob = 1.4 * abs(sin(a)) * st + .8 * d['breath'] + 2 * cr - 3 * hit - 17 * fall
    lean = 6 * st - 9 * cr + 20 * hit - 16 * d['hurt'] + 46 * fall
    feet = [(s * 4.4, 3.1 + 3.5 * max(0, sin(a + (0 if s > 0 else math.pi))) * st, 6 * cos(a + (0 if s > 0 else math.pi)) * st + (5 if s < 0 else -3) * hit) for s in (1, -1)]
    grip = (-9 + 2 * hit, 25 + bob + 15 * cr - 3 * hit - 6 * fall, 6 + 7 * hit)
    J = F.joints(hip=(0, 20 + bob, 0), lean=lean, nod=.7, feet=feet, hands=((7 + 6 * cr, 24 + bob + 17 * cr, 8 + 2 * hit), grip), elbow=(1.1, -.4, -.3))
    B.boots(R, J, y, 'bark', .5)
    ragged = lambda p, q, r: np.sin(p * 9 + r * 6) > .4
    hip, chest = J['hip'], J['chest']
    for i in range(12):                                                                 # manto de hojas
        t = i / 11
        c = (hip[0] + 1.4 * t * sin(a + t * 2) * (st + .4), max(3.5, chest[1] - 30 * t), chest[2] * (1 - t) + hip[2] * t - 2 * t)
        R.ell(c, (8.4 + 4.6 * t, 3.4, 7.4 + 4 * t), y, 103, ('moss', ragged, 'bark'), .1)
    for i, (sh, e, w) in enumerate(J['arm']):
        R.cap(sh, e, 3.4, 2.6, y, 5 + i, 'bark', .5)
        R.cap(e, w, 2.6, 2.4, y, 5 + i, 'bark', .6)
        R.ell(w, (2.8, 2.8, 2.8), y, 5 + i, 'wood', .7)
        R.ell(B.add(sh, (0, 2, 0)), (5.4, 3.8, 5.2), y, 113, 'moss', .7)
    h = J['head']
    R.ell(h, (8.2, 9.4, 8.0), y, 1, 'wood', .5)                                              # máscara
    for s in (-1, 1):
        R.ell(B.add(h, (s * 3.7, .6, 6.9)), (2.2, 1.7, 1.6), y, 104, 'maw', 1.2)
        R.ell(B.add(h, (s * 3.6, .5, 8.0)), (1.3, 1.1, 1.1), y, 105, 'toxic', 2.4)
        p = B.add(h, (s * 5, 7, -1))
        for q in ((s * 6, 7, -1), (s * 3, 14, -3)):                                      # cornamenta
            n = B.add(p, q)
            R.cap(p, n, 2.1, 1.3, y, 106, 'bark', .6)
            R.cap(n, B.add(n, (s * 4.5, 3, 2)), 1.3, .7, y, 106, 'bark', .6)
        R.cap(B.add(h, (s * 3, -7, 5)), B.add(h, (s * 4, -14, 6)), 2.2, .9, y, 107, 'moss', .9)
    R.cap(B.add(h, (0, -7, 6)), B.add(h, (0, -17, 7)), 2.6, .9, y, 107, 'moss', .9)
    ax = np.array((-.15 - .2 * hit, 1 - .35 * hit, .1 + .75 * hit)); ax /= np.linalg.norm(ax)
    w = J['arm'][1][2]
    R.cap(B.add(w, ax, -19 + 5 * cr + 13 * fall), B.add(w, ax, 23), 1.5, 1.5, y, 108, 'wood', .6, n=34)
    gem = B.add(w, ax, 27)
    for s in (-1, 1):
        R.cap(B.add(w, ax, 22), B.add(gem, (s * 5, 2, 0)), 1.5, .8, y, 108, 'wood', .7)
    r = 3.3 + 1.8 * cr
    R.ell(gem, (r, r, r), y, 109, 'toxic', 1.4)


def frost_golem(R, y, clip, u):
    """Gólem gálido: piedra y hielo, puños enormes."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    drop = 24 * fall
    body = 27 + 1.6 * abs(sin(a)) * st + d['breath'] + 2.5 * cr - 5 * hit - drop
    lean = 3 * st - 7 * cr + 12 * hit - 7 * d['hurt']
    sway = 2.6 * sin(a) * st
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (8 + 5 * fall), 4 + 4.5 * max(0, sin(ph)) * st, 7 * cos(ph) * st)
        top = (s * 7 + sway, max(7, body - 8), 0)
        R.cap(top, foot, 6.2, 6.0, y, 7 + i, 'stone', .1)
        R.ell(B.add(foot, (0, -.4, 1.6)), (7.0, 4.4, 8.0), y, 107 + i, 'stone', .3)
        R.ell(B.add(foot, (0, 4.5, 4)), (4.2, 3, 3.6), y, 117 + i, 'ice', .7)
    c = (sway, body + 6, lean * .6)
    vein = lambda p, q, r: np.abs(np.sin(p * 3.7 + q * 4.6 + 1)) < .17
    R.ell(B.add(c, (0, -9, -lean * .3)), (10.4, 8, 8.6), y, 4, 'stone')
    R.ell(c, (16.5, 12.5, 12.5), y, 3, ('stone', vein, 'aqua'), .1)
    R.ell(B.add(c, (0, 0, 11.2)), (4.4, 4.8, 2.6), y, 120, 'aqua', .8)
    for q in ((-9, 9, -5, -14, 25, -9), (8, 10, -5, 13, 27, -10), (0, 10, -8, -1, 29, -13), (-14, 5, -3, -23, 15, -6), (14, 5, -3, 23, 15, -6)):
        k = 1 - .5 * fall
        R.cap(B.add(c, q[:3]), B.add(c, (q[3] * k, q[4] * k, q[5])), 4.0, 1.0, y, 121 + (q[0] > 0), 'ice', .4)
    head = B.add(c, (0, 9 - 2 * hit, 9 + lean * .3))
    R.ell(head, (7.4, 6.2, 7.0), y, 1, 'stone', .6)
    R.ell(B.add(head, (0, 3.6, 2.6)), (7.8, 2.4, 6.0), y, 101, 'ice', .8)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 3.2, .2, 6.0)), (1.8, 1.4, 1.6), y, 105, 'aqua', 2.)
    for i, s in enumerate((1, -1)):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 9 * st
        sh = B.add(c, (s * 16, 4, 0))
        hand = (s * (22 - 9 * max(cr, hit) + 3 * fall) + sway, max(6.5, 13 + d['breath'] + 45 * cr - 7 * hit - 10 * fall), 6 + swing + 1 * cr + 15 * hit + lean * .5)
        e, hand = F.bend(sh, hand, 14, 15, (s * 1., -.1, -.4 + .4 * cr))
        R.ell(sh, (8.6, 7.6, 8.4), y, 5 + i, 'stone', .4)
        R.ell(B.add(sh, (s * 1, 5, 0)), (6.6, 3.6, 6.4), y, 115 + i, 'ice', .8)
        R.cap(sh, e, 5.4, 4.8, y, 5 + i, 'stone', .3)
        R.cap(e, hand, 5.6, 7.0, y, 5 + i, 'stone', .4)
        R.ell(hand, (8.0, 7.4, 8.0), y, 105 + i + 20, ('stone', vein, 'aqua'), .6)


def ether_moth(R, y, clip, u):
    """Polilla de éter: vuela y escupe polvo. Las alas baten en todos los clips."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    flap = sin(a * 2 + .5 if clip == 'walk' else a + .4) if clip in ('walk', 'idle') else (.9 * cr - 1. * hit - .5 * fall)
    h = 33 - 2.5 * flap - 27 * fall + 4 * cr - 2 * hit
    z = -4 * cr + 7 * hit - 5 * d['hurt']
    body = (0, h, z)
    for s in (-1, 1):
        for k, (reach, dz, r, mat) in enumerate(((25, 3, 8.5, 'wing'), (18, -9, 6.6, 'fungus'))):
            ang = .15 + .75 * flap - .2 * k
            for i in range(9):
                t = i / 8
                p = B.add(body, (s * reach * t * cos(ang), 3 + reach * t * sin(ang), dz * t - 2 - 3 * t))
                rr = r * (.42 + .85 * sin(math.pi * min(1, .25 + .6 * t)))
                R.ell(p, (3.2, 1.6 + rr * .22 * abs(sin(ang)), rr), y, 121 + k * 2 + (s > 0), mat, .1)
            tip = B.add(body, (s * reach * .78 * cos(ang), 3.6 + reach * .78 * sin(ang), dz * .78 - 4))
            R.ell(tip, (2.6, 2.0, 2.8), y, 131 + k, 'glow' if k == 0 else 'aqua', 2.2)
    R.cap(B.add(body, (0, -1, -3)), B.add(body, (0, -5 - 5 * cr + 3 * hit, -14 + 12 * cr)), 4.8, 1.8, y, 3, ('mustard', lambda p, q, r: np.sin(r * 9) > 0, 'cream'), .1)
    R.ell(body, (6.4, 6.0, 6.2), y, 103, 'cream', .3)
    head = B.add(body, (0, 4, 6.5))
    R.ell(head, (5.2, 4.8, 4.9), y, 1, 'plum', .5)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 3.0, .8, 3.4)), (2.0, 2.2, 1.8), y, 105, 'aqua', 1.6)
        q = B.add(head, (s * 6, 10 - 3 * hit, 3))
        R.cap(B.add(head, (s * 2, 4, 1)), q, 1.2, .8, y, 106, 'plum', .6)
        R.ell(q, (1.8, 1.8, 1.8), y, 107, 'glow', 1.)


def moss_colossus(R, y, clip, u):
    """Coloso de Musgo: un trozo de bosque que camina."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall, ro = d['step'], d['crouch'], d['hit'], d['fall'], d['roar']
    body = 33 + 1.6 * abs(sin(a)) * st + 1.1 * d['breath'] + 2 * cr - 7 * hit - 25 * fall + 2 * ro
    lean = 3 * st - 9 * cr + 15 * hit - 5 * d['hurt'] + 12 * fall - 6 * ro
    sway = 2.8 * sin(a) * st
    leafy = lambda p, q, r: np.sin(p * 9 + 1) * np.sin(r * 8 + q * 5) > .1
    vein = lambda p, q, r: np.abs(np.sin(p * 3.3 + q * 4.1 + .6)) < .13
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (11 + 6 * fall), 5 + 5 * max(0, sin(ph)) * st, 8 * cos(ph) * st - 2 * hit)
        top = (s * 9 + sway, max(8, body - 9), 0)
        R.cap(top, foot, 8.2, 7.4, y, 7 + i, 'bark', .1)
        R.ell(B.add(foot, (0, -.6, 2)), (9.4, 5.2, 10), y, 107 + i, 'stone', .3)
        for t in (-1, 0, 1):                                                        # raíces de los pies
            R.cap(B.add(foot, (t * 5, -1, 6)), B.add(foot, (t * 9, -4, 14)), 2.8, 1.2, y, 117 + i, 'bark', .6)
    c = (sway, body + 9, lean * .7)
    R.ell(B.add(c, (0, -13, -lean * .4)), (14, 11, 11.5), y, 4, 'bark')
    R.ell(c, (22, 17, 16.5), y, 3, ('stone', vein, 'toxic'), .1)
    R.ell(B.add(c, (0, 5.5, -2)), (23.2, 14, 17.4), y, 103, ('moss', leafy, 'bark'), .5, keep=lambda p, q, r: q > -.12 + .2 * np.sin(p * 11 + r * 7))
    pulse = 1 + .25 * max(cr, ro) + .08 * d['breath']
    R.ell(B.add(c, (0, -2.5, 15)), (6.4 * pulse, 6.8 * pulse, 3.6), y, 120, 'bark', .4)
    R.ell(B.add(c, (0, -2.5, 17)), (4.4 * pulse, 4.8 * pulse, 2.8), y, 119, 'toxic', 1.3)
    k = 1 - .35 * fall
    trunk = B.add(c, (2, 15, -8))                                                     # árbol del lomo
    crown = B.add(trunk, (4 + sway * .5, 19 * k, -4))
    R.cap(trunk, crown, 4.6, 3.0, y, 130, 'bark', .3)
    for q, r in (((0, 5, 0), 10.5), ((-9, 1, 3), 7.5), ((9, 0, 1), 8), ((2, 1, -8), 7)):
        R.ell(B.add(crown, [v * k for v in q]), (r, r * .78 * k, r), y, 131, ('moss', leafy, 'toxic'), .5)
    for (x, yy, z), r in (((-14, 13, -2), 5.5), ((-7, 16, -9), 4.2), ((15, 12, -4), 5)):         # setas
        p = B.add(c, (x, yy, z))
        R.cap(p, B.add(p, (0, 6, 0)), 2, 1.7, y, 132, 'cream', .7)
        R.ell(B.add(p, (0, 6, 0)), (r, r * .75, r), y, 133, 'fungus', 1.2, keep=lambda p_, q_, r_: q_ > -.15)
    head = B.add(c, (0, 8 - 3 * hit + 3 * ro - 4 * fall, 15 + lean * .3))
    R.ell(head, (9.8, 9.0, 8.6), y, 1, 'wood', .8)
    R.ell(B.add(head, (0, 5, -.6)), (10.6, 4.8, 8.6), y, 101, 'moss', 1.1)
    jaw = 1.6 + 4.5 * ro + 2.6 * hit + 1.4 * cr
    R.ell(B.add(head, (0, -4.2 - .3 * jaw, 6.2)), (5.6, 1.2 + jaw * .7, 3.0), y, 104, 'maw', 1.4)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 4.4, 1.0, 7.0)), (2.5, 1.9, 2.0), y, 105, 'glow', 2.2)
        R.cap(B.add(head, (s * 7, 6, -1)), B.add(head, (s * 16, 13, -2)), 3.2, 1.9, y, 106, 'bark', .7)
        R.cap(B.add(head, (s * 16, 13, -2)), B.add(head, (s * 15, 25, -1)), 1.9, .8, y, 106, 'bark', .7)
        R.cap(B.add(head, (s * 13, 11, -2)), B.add(head, (s * 23, 15, 3)), 1.7, .8, y, 106, 'bark', .7)
        for t in (0, 1):
            R.cap(B.add(head, (s * (2 + 4 * t), -8, 5 - t)), B.add(head, (s * (2 + 5 * t), -17 + 3 * t, 6)), 2.6, 1., y, 108, 'moss', 1.)
    for i, s in enumerate((1, -1)):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 11 * st
        up = max(cr, .55 * ro)
        sh = B.add(c, (s * 21, 5, 0))
        hand = (s * (32 - 15 * max(cr, hit) + 10 * ro + 4 * fall) + sway, max(9, 16 + d['breath'] + 57 * up - 7 * hit - 8 * fall), 9 + swing + 20 * hit + lean * .4)
        e, hand = F.bend(sh, hand, 20, 21, (s * 1., -.1, -.4 + .4 * cr))
        R.ell(sh, (11.5, 10.5, 11), y, 5 + i, 'stone', .4)
        R.ell(B.add(sh, (s * 1, 4.6, 0)), (11.8, 7.6, 11), y, 115 + i, ('moss', leafy, 'bark'), .9)
        R.cap(sh, e, 7.0, 6.2, y, 5 + i, 'bark', .3)
        R.cap(e, hand, 7.4, 9.4, y, 5 + i, ('bark', leafy, 'moss'), .4)
        R.ell(hand, (11, 10, 11), y, 125 + i, ('stone', vein, 'toxic'), .6)


# nombre: (función, celda, fila del suelo, escala)
ENEMIES = dict(
    sporeling=(sporeling, 64, 52, .74), sapro_beast=(sapro_beast, 80, 62, .72), thorn_shaman=(thorn_shaman, 80, 68, .76),
    frost_golem=(frost_golem, 112, 88, .88), ether_moth=(ether_moth, 80, 62, .84), moss_colossus=(moss_colossus, 192, 152, 1.28),
    pet_moth=(ether_moth, 48, 38, .40), pet_spore=(sporeling, 48, 36, .42), pet_beast=(sapro_beast, 56, 42, .42))


def dissolve(o, amount, seed):
    """La muerte termina en motas: borra píxeles en grupos de dos por dos."""
    n = o.shape[0]
    noise = np.random.default_rng(seed).random((n // 2, n // 2)).repeat(2, 0).repeat(2, 1)
    o[noise < amount] = 0
    return o


def row(job):
    name, r = job
    draw, cell, foot, scale = ENEMIES[name]
    F.FOOT = float(foot)
    y = math.radians(YAWS[r])
    out = []
    for clip, count in CLIPS:
        for f in range(count):
            R = Raster(cell, scale)
            draw(R, y, clip, f / count)
            o = R.draw()[0]
            if clip == 'death' and f >= 3:
                dissolve(o, (.35, .75)[f - 3], 7)
            out.append(o)
    return np.concatenate(out, 1)


if __name__ == '__main__':
    names = sys.argv[1:] or list(ENEMIES)
    with ProcessPoolExecutor() as pool:
        rows = {n: [pool.submit(row, (n, r)) for r in range(len(YAWS))] for n in names}
        for n in names:
            o = np.concatenate([q.result() for q in rows[n]], 0)
            c = ENEMIES[n][1]
            a = o[..., 3].reshape(len(YAWS), c, -1, c).transpose(0, 2, 1, 3) > 0
            cut = a[..., 0, :].any(-1) | a[..., -1, :].any(-1) | a[..., 0].any(-1) | a[..., -1].any(-1)
            path = os.path.normpath(os.path.join(B.ASSETS, 'enemies', n + '.png'))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            Image.fromarray(o).save(path, optimize=True)
            print(n, o.shape[1::-1], 'CORTADO %s' % [tuple(map(int, q)) for q in np.argwhere(cut)][:8] if cut.any() else '')
