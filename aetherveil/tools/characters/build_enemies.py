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
    basalt='#241c28 #362a35 #4f3d44 #7a5f5e #17111b', lava='#d8361c #ff6a24 #ffb13d #fff0a0 #7d1a1c', crust='#5a2320 #8c3a26 #c65a2c #ff9a4a #351519',
    bronze='#6a3b22 #a4642d #d99a45 #ffdf8c #42231c', flame='#ff5a24 #ff9433 #ffd257 #fff8c8 #a82c1e', char='#2b2026 #43303a #604553 #8b6a72 #1a131b',
    sand='#a8743f #cf9d57 #ecc57e #fbe6b0 #7d5133', dune='#8f5f38 #b98549 #dcb06a #f3d79a #6a4430', hide='#6b3a3c #96584a #c4845c #e8b888 #47262e', gum='#8a2f45 #c04d5c #e98580 #ffc9b4 #561c34',
    chitin='#1f2a3c #2f4358 #4a6a7c #86b0b4 #141b2a', gold='#8a5a1c #c98f2c #f3c64e #fff1a8 #573716', linen='#8b7a66 #b5a487 #dbcdac #f7eed3 #62533f', spirit='#1c8f96 #35c4c0 #8ff0dc #eafff6 #125f6c',
    shade='#2a2140 #40315f #5f4a86 #8f78b8 #171226', night='#1d1a33 #2d2850 #453d74 #6f64a8 #100e20', red='#e0283c #ff4d4d #ff8a78 #ffe0d0 #7a1230', drop='#2f7fd0 #4fb0f0 #9be4ff #ffffff #1f4f96',
    stone='#3b4150 #59616f #818a92 #b1b8b5 #232734', reef='#a83a5a #e0607a #ff9a92 #ffd6c0 #6b2446', scale='#12566a #1f8290 #46b8b4 #a6ecd8 #0c3a50', salt='#8fb6cc #c4e2ec #effbff #ffffff #5c84a4', jelly='#5a4fc0 #8a7cf0 #c0b4ff #f4eeff #3c3490', volt='#2aa8e0 #6fe2ff #d0fbff #ffffff #1a6cae', fin='#7a2f8a #b052b8 #e08ad8 #ffd0f4 #4c1c60',
    amet='#4a2f8c #7a55c8 #b08cf4 #ece0ff #2c1a5c', prism='#1f7f9c #3fc4d8 #9ff0f4 #ffffff #125066', solar='#c07a1c #f4b436 #ffe07a #fffbe0 #7a4412', robe='#3a2a6a #56429a #7c66c4 #b8a8ec #241848',
    wing='#56408c #8566c4 #b99bea #e8d6ff #35265c').items()})
F.NAMES[:] = list(F.MAT)


class Raster(F.Raster):
    def __init__(s, cell, scale):
        super().__init__(cell)
        s.k = scale
        s.swap = {}                 # cambia materiales: la misma criatura con otro aspecto

    def ell(s, c, r, yaw, part, mat, bias=0., **k):
        w = lambda m: s.swap.get(m, m) if isinstance(m, str) else m
        mat = tuple(w(m) for m in mat) if isinstance(mat, tuple) else w(mat)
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


def dressed(draw, **swap):
    def f(R, y, clip, u):
        R.swap = swap
        draw(R, y, clip, u)
    return f


def ember_salamander(R, y, clip, u):
    """Salamandra de brasa: cuerpo bajo y largo, cresta encendida; escupe fuego en línea."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 10.5 + .6 * d['breath'] + 3 * cr - 2 * hit - 5 * fall
    spine = []
    for i in range(9):                                                             # ondula al andar, de la cabeza a la cola
        t = i / 8
        wave = (5.5 * st + 1.2) * sin(a - t * 4.4) * (.25 + t)
        spine.append((wave, h - (0 if t < .5 else 6.5 * (t - .5) * 2) + (3 * cr if t < .2 else 0), 13 - 46 * t - 5 * cr * (1 - t) + 7 * hit * (1 - t) - 4 * d['hurt']))
    rad = (7.4, 8.4, 8.6, 8.0, 6.6, 5.0, 3.8, 2.8, 1.8)
    spots = lambda p, q, r: (np.sin(p * 5 + 1) * np.sin(r * 5) > .35) & (q > -.2)
    for i in range(8):
        R.cap(spine[i], spine[i + 1], rad[i], rad[i + 1], y, 3, ('char', spots, 'lava'), .1)
    for i in range(1, 7):                                                          # cresta de llamas
        lick = 4.5 + 2.2 * sin(a * 2 + i) + 4 * cr - 3 * fall
        p = B.add(spine[i], (0, rad[i] * .7, 0))
        R.cap(p, B.add(p, (0, max(1, lick), -3)), 2.9 - i * .2, .7, y, 110 + i, 'flame', 1.6)
    for i, (s, j) in enumerate(((1, 1), (-1, 1), (1, 4), (-1, 4))):
        ph = a + (0, math.pi, math.pi, 0)[i]
        top = B.add(spine[j], (s * 5, -1, 0))
        foot = (top[0] + s * (8 + 3 * fall), 2 + 3.5 * max(0, sin(ph)) * st, top[2] + 6 * cos(ph) * st + 2)
        R.cap(top, foot, 3.4, 2.4, y, 7 + i, 'char', .3)
        R.ell(foot, (3.4, 1.7, 3.8), y, 107 + i, 'crust', .6)
    head = B.add(spine[0], (0, 2.5 + 3 * cr, 9))
    R.ell(head, (8.2, 5.6, 9), y, 1, 'char', .6)
    jaw = 1 + 5 * hit + 3 * d['roar']
    R.ell(B.add(head, (0, -2.2 - .4 * jaw, 4.5)), (5.6, .9 + jaw * .7, 5.4), y, 104, 'lava' if hit or cr else 'maw', 1.)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 5.2, 3.2, 2.5)), (2.2, 2.2, 2.2), y, 105, 'flame', 2.2)
        R.ell(B.add(head, (s * 5.7, 3.4, 4.2)), (.9, 1.6, .9), y, 105, 'ink', 3.4)


def bronze_guard(R, y, clip, u):
    """Guardia de bronce: armadura hueca con fuego dentro y un escudo que tapa todo el frente."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    bob = 1.2 * abs(sin(a)) * st + .5 * d['breath'] - 1.5 * cr - 15 * fall
    lean = 5 * st - 7 * cr + 15 * hit - 14 * d['hurt'] + 40 * fall
    feet = [(s * 5.2, 3.1 + 3.4 * max(0, sin(a + (0 if s > 0 else math.pi))) * st, 6 * cos(a + (0 if s > 0 else math.pi)) * st + (5 if s > 0 else -4) * hit) for s in (1, -1)]
    shield_hand = (7 + 8 * max(cr, hit) + 4 * fall, 25 + bob - 6 * fall, 11 - 9 * max(cr, hit))
    spear_hand = (-9, 27 + bob + 11 * cr - 2 * hit - 6 * fall, 3 - 9 * cr + 15 * hit)
    J = F.joints(hip=(0, 20.8 + bob, 0), lean=lean, nod=.6, feet=feet, hands=(shield_hand, spear_hand), elbow=(1.1, -.4, -.4))
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.cap(h, k, 4.6, 4.0, y, 7 + i, 'char', .1)
        R.cap(k, f, 4.4, 4.2, y, 107 + i, 'bronze', .3)
        R.ell(B.add(f, (0, -.4, 1.5)), (4.6, 2.9, 5.6), y, 107 + i, 'bronze', .4)
    plates = lambda p, q, r: np.abs(np.sin(q * 5.5)) < .22
    R.cap(J['hip'], J['chest'], 7.6, 10.2, y, 3, ('bronze', plates, 'crust'), .1)
    R.ell(B.add(J['chest'], (0, 0, 6.5)), (4, 5, 4), y, 103, 'lava', .5)
    for s in (-1, 1):
        R.cap(B.add(J['chest'], (s * 2.8, -5, 9)), B.add(J['chest'], (s * 2.8, 6, 9)), 1.3, 1.3, y, 104, 'bronze', 1.6, n=8)
    for i, (sh, e, w) in enumerate(J['arm']):
        R.ell(B.add(sh, (0, 1.6, 0)), (6.2, 5.0, 6.0), y, 113 + i, 'bronze', .8)
        R.cap(sh, e, 3.6, 3.2, y, 5 + i, 'char', .4)
        R.cap(e, w, 3.6, 3.4, y, 5 + i, 'bronze', .5)
    h = J['head']
    R.ell(h, (7.8, 8.6, 8.0), y, 1, 'bronze', .5)
    R.ell(B.add(h, (0, .2, 5.4)), (5.6, 1.8, 3.6), y, 105, 'maw', 1.4)
    for s in (-1, 1):
        R.ell(B.add(h, (s * 2.6, .2, 7.8)), (1.5, 1.2, 1.2), y, 106, 'flame', 2.4)
    for i in range(6):                                                              # penacho de fuego
        t = i / 5
        R.ell(B.add(h, (0, 9.5 + 3 * sin(t * 3) - 5 * t + sin(a * 2 + i) * .8, 5 - 14 * t)), (2.0, 3.6, 2.8), y, 108, 'flame', .9)
    ax = np.array((0, .5 - .5 * hit, .5 + .5 * hit)); ax /= np.linalg.norm(ax)
    w = J['arm'][1][2]
    R.cap(B.add(w, ax, -14), B.add(w, ax, 20), 1.4, 1.4, y, 109, 'char', .6, n=30)
    R.cap(B.add(w, ax, 20), B.add(w, ax, 30), 3.0, .6, y, 110, 'flame', 1.)
    c = B.add(J['arm'][0][2], (0, 1, 3))                                            # escudo torre
    turned = .9 * max(cr, hit)
    for i in range(-5, 6):
        for j in range(-8, 9):
            if abs(i) == 5 and abs(j) > 6:
                continue
            q = (c[0] + i * 1.9 * cos(turned) - 2 * (1 - turned), c[1] + j * 1.9, c[2] + 3.4 - i * i * .12 - i * 1.9 * sin(turned))
            edge = abs(i) == 5 or abs(j) == 8
            core = abs(i) + abs(j) * .6 < 2.4
            R.ell(q, (1.7, 1.7, 1.3), y, 120 + edge + 2 * core, 'lava' if core else 'bronze' if edge else 'crust', 1.2 + edge + core)


def vulcanor(R, y, clip, u):
    """Vulcanor, Señor de la Fragua: un horno con brazos, cornamenta de hierro y un martillo de yunque."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall, ro = d['step'], d['crouch'], d['hit'], d['fall'], d['roar']
    body = 35 + 1.6 * abs(sin(a)) * st + 1.0 * d['breath'] + 2 * cr - 7 * hit - 25 * fall + 2 * ro
    lean = 3 * st - 9 * cr + 16 * hit - 5 * d['hurt'] + 12 * fall - 6 * ro
    sway = 2.6 * sin(a) * st
    vein = lambda p, q, r: np.abs(np.sin(p * 3.6 + q * 4.4 + .6)) < .15
    plates = lambda p, q, r: np.abs(np.sin(q * 6)) < .2
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (11 + 6 * fall), 5 + 5 * max(0, sin(ph)) * st, 8 * cos(ph) * st - 2 * hit)
        top = (s * 8 + sway, max(8, body - 10), 0)
        R.cap(top, foot, 7.6, 7.0, y, 7 + i, ('basalt', vein, 'lava'), .1)
        R.ell(B.add(foot, (0, 0, 2)), (9.2, 5.4, 10), y, 107 + i, 'bronze', .3)
    c = (sway, body + 9, lean * .7)
    for i in range(10):                                                             # delantal de forja
        t = i / 9
        R.ell((sway, max(6, body - 2 - 22 * t), 9 + 2 * t + 2 * sin(a) * st), (11 - 1.5 * t, 3.2, 3.2), y, 122, 'crust', .5)
    R.ell(B.add(c, (0, -13, -lean * .4)), (13, 11, 11), y, 4, 'basalt')
    R.ell(c, (21, 17.5, 15.5), y, 3, ('basalt', vein, 'lava'), .1)
    R.ell(B.add(c, (0, 5, -1)), (22.4, 13.5, 16.6), y, 103, ('bronze', plates, 'crust'), .5, keep=lambda p, q, r: (q > -.1) & (r < .55))
    heat = 1 + .28 * max(cr, ro) + .08 * d['breath']
    R.ell(B.add(c, (0, -3, 12)), (10, 9.6, 5), y, 118, 'maw', .7)                    # boca del horno
    R.ell(B.add(c, (0, -4.5, 14.6)), (7.4 * heat, 6.6 * heat, 3.6), y, 119, 'lava', 1.2)
    for t in (-1, 0, 1):
        R.cap(B.add(c, (t * 5.2, -12, 16)), B.add(c, (t * 5.2, 6, 16)), 1.4, 1.4, y, 120, 'char', 2.4, n=12)
    for s in (-1, 1):                                                               # chimeneas del lomo
        p = B.add(c, (s * 10, 13, -9))
        R.cap(p, B.add(p, (s * 2, 15 * (1 - .4 * fall), -2)), 4.4, 3.8, y, 130, 'char', .4)
        for i in range(4):
            R.ell(B.add(p, (s * 2 + 1.5 * sin(a + i * 1.4), 17 * (1 - .4 * fall) + 4 * i, -3 - i)), (4 - .8 * i, 3.6, 4 - .8 * i), y, 131, 'flame', .8 - .1 * i)
    head = B.add(c, (0, 13 - 3 * hit + 3 * ro - 4 * fall, 11 + lean * .3))
    R.ell(head, (9.4, 9.4, 8.8), y, 1, 'bronze', .8)
    R.ell(B.add(head, (0, .8, 6)), (7, 2.4, 3.6), y, 104, 'maw', 1.4)
    jaw = 1 + 4.5 * ro + 2.6 * hit
    R.ell(B.add(head, (0, -5 - .3 * jaw, 6.4)), (4.6, 1 + jaw * .7, 3), y, 106, 'lava', 1.6)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 3.8, .8, 8.4)), (2.3, 1.7, 1.8), y, 105, 'flame', 2.4)
        R.cap(B.add(head, (s * 7, 5, 0)), B.add(head, (s * 18, 9, 1)), 3.8, 2.8, y, 107, 'char', .7)
        R.cap(B.add(head, (s * 18, 9, 1)), B.add(head, (s * 22, 23, 4)), 2.8, .9, y, 107, 'crust', .8)
    for i in range(7):                                                               # barba de brasas
        t = (i - 3) / 3
        R.cap(B.add(head, (t * 6, -6, 5 - abs(t) * 2)), B.add(head, (t * 7.5, -15 + 4 * abs(t) + 1.5 * sin(a + i), 7)), 2.6, .9, y, 108, 'flame', 1.1)
    hands = []
    for i, s in enumerate((1, -1)):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 10 * st
        up = max(cr, .5 * ro)
        sh = B.add(c, (s * 20, 5, 0))
        hand = (s * (30 - 15 * max(cr, hit) + 9 * ro + 4 * fall) + sway, max(9, 17 + d['breath'] + 54 * up - 7 * hit - 8 * fall), 9 + swing + 19 * hit + lean * .4)
        e, hand = F.bend(sh, hand, 19, 20, (s * 1., -.1, -.4 + .4 * cr))
        R.ell(sh, (11, 10, 10.6), y, 5 + i, 'bronze', .7)
        R.cap(sh, e, 6.6, 5.8, y, 5 + i, ('basalt', vein, 'lava'), .3)
        R.cap(e, hand, 7.0, 8.2, y, 5 + i, 'bronze', .4)
        R.ell(hand, (8.4, 7.8, 8.4), y, 125 + i, ('basalt', vein, 'lava'), .6)
        hands.append(hand)
    ax = np.array((.05, .75 - 1.1 * hit + .3 * cr, .5 + .6 * hit - .9 * cr)); ax /= np.linalg.norm(ax)
    w = hands[1]
    R.cap(B.add(w, ax, -12), B.add(w, ax, 17), 2.4, 2.4, y, 140, 'char', .8, n=30)
    top = B.add(w, ax, 21)
    for t in np.linspace(-1, 1, 9):
        R.ell(B.add(top, (t * 11, 0, 0)), (4, 7.4, 7.4), y, 141, 'bronze' if abs(t) > .8 else 'char', 1.)
    R.ell(B.add(top, (0, 0, 0)), (3.2, 8, 8), y, 142, 'lava', 1.4)


def worm(big):
    """Gusano de arena. Andando va enterrado: solo se ve el montículo. Al golpear sale disparado con la boca abierta."""
    def f(R, y, clip, u):
        d = drive(clip, u)
        a = u * TAU
        cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
        out = 0. if clip == 'walk' else .16 + .22 * cr if clip == 'windup' else 1.
        # montículo de arena, con surco
        for i in range(12):
            t = i / 12 * TAU + a * .3
            r = (17 if out else 13) * (1 + .1 * sin(i * 3.1))
            R.ell((cos(t) * r, 1.6, sin(t) * r * .9), (6, 3.4 + 1.6 * sin(t * 2 + a) ** 2, 5.4), y, 90, 'sand', -2.)
        if clip == 'walk':
            for i in range(5):
                R.ell((2.2 * sin(a + i * 1.3), 4.4 + 2.2 * abs(sin(a + i)), 9 - i * 6.5), (8 - abs(i - 1.5) * .8, 5.4 - .4 * i, 6), y, 91 + i % 2, 'dune' if i % 2 else 'sand', .4)
            R.ell((0, 9 + 1.6 * sin(a), 7), (2.4, 5.5, 4.6), y, 94, 'hide', .8)
            return
        length = (46 if big else 38) * out * (1 + .16 * hit - .10 * d['hurt'])
        bow = 5 * sin(a) * (clip == 'idle') + 0
        head_z = 24 * hit - 9 * (cr if out == 1 else 0) - 7 * d['hurt'] - 6 * ro + 26 * fall
        drop = 1 - .82 * fall
        pts = []
        n = 11
        for i in range(n):
            t = i / (n - 1)
            s = t * t * (3 - 2 * t)
            pts.append((bow * s + (3 if fall else 0) * s, 1 + length * drop * (t - .22 * max(0, hit) * s), head_z * s + 2.6 * sin(t * 5 + a) * (1 - hit)))
        w = 11.5 if big else 10.5
        rings = lambda p, q, r: np.abs(np.sin(q * 3.1)) < .32
        for i in range(n):
            t = i / (n - 1)
            r = w * (1 - .16 * t) * (1 + .07 * (i % 2)) * (1 + .1 * sin(a * 2 - i) * (clip == 'roar'))
            R.ell(pts[i], (r, 4.6 if big else 4.2, r * .96), y, 3 + i % 2, ('hide', rings, 'dune'), .1 * i)
            R.ell(B.add(pts[i], (0, -.4, r * .42)), (r * .66, 3.6, r * .62), y, 20 + i % 2, 'linen', .6)       # vientre claro
            if i % 2 and i > 1:
                for s in (-1, 1):
                    q = B.add(pts[i], (s * r * .8, 1, -r * .4))
                    R.cap(q, B.add(q, (s * 5, 4, -3)), 2.2, .7, y, 40 + i, 'dune', .8, n=6)
        top = pts[-1]
        face = np.array((0, 1 - .75 * hit - .2 * ro + .1 * cr, .35 + .75 * hit + .3 * ro)); face /= np.linalg.norm(face)
        up = np.array((0, face[2], -face[1]))
        gape = 1 + 5.5 * hit + 4.5 * ro + 2.2 * cr + .5 * (1 + d['breath']) * (clip == 'idle')
        m = B.add(top, face, 4)
        R.ell(m, (w * .98, w * .72, w * .98), y, 50, 'hide', .8)
        c = B.add(top, face, 9.5)
        R.ell(c, (4 + gape * .8, 4 + gape * .6, 4 + gape * .8), y, 52, 'maw', 2.)
        if hit or ro:
            R.ell(B.add(c, face, -1), (2.5 + gape * .4,) * 3, y, 53, 'gum', 2.4)
        for i in range(6):                                                              # mandíbulas en flor
            t = i / 6 * TAU + .3
            side = np.array((cos(t), 0, 0)) + up * sin(t)
            base = B.add(c, side, w * .62 - 1)
            tip = B.add(B.add(base, side, gape * .9), face, 8.5 - .5 * gape)
            R.cap(base, tip, 3.6, 1.0, y, 60 + i, 'hide', 1.6, n=8)
            R.cap(B.add(base, face, 2), B.add(tip, side, -1.6), 1.5, .6, y, 70 + i, 'cream', 3., n=6)
        if big:                                                                         # corona dorada del rey enterrado
            for i in range(7):
                t = i / 7 * TAU
                p = B.add(pts[-2], (cos(t) * w * .95, 2.5, sin(t) * w * .95))
                R.cap(p, B.add(p, (cos(t) * 5, 9, sin(t) * 5)), 2.4, .8, y, 80 + i, 'gold', 1.4, n=8)
            for s in (-1, 1):
                for j in (4, 6, 8):
                    R.ell(B.add(pts[j], (s * w * .62, 1.5, w * .72)), (1.8, 1.8, 1.6), y, 87, 'spirit', 2.4)
        else:
            for s in (-1, 1):
                R.ell(B.add(pts[-2], (s * w * .62, 2, w * .68)), (1.7, 1.9, 1.6), y, 87, 'glow', 2.4)
    return f


def dune_scorpion(R, y, clip, u):
    """Escorpión de las dunas: pinzas por delante y aguijón que pica por encima."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 9 + .5 * d['breath'] + 1.4 * cr - 5 * fall
    z = -3 * cr + 6 * hit - 4 * d['hurt']
    gilt = lambda p, q, r: (np.abs(np.sin(r * 5)) < .28) & (q > .1)
    for i in range(4):
        R.ell((0, h - i * .3, z + 6 - i * 5.6), (9.6 - abs(i - 1) * 1.1, 5.6, 5.4), y, 3 + i % 2, ('chitin', gilt, 'gold'), .1 * (4 - i))
    for i in range(8):                                                             # patas en trípode
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 7, h - 1, z + 6 - j * 4.6)
        foot = (s * (18 + 3 * fall), 1.4 + 4 * max(0, sin(ph)) * st, base[2] + (4 - j * 3.2) + 5 * cos(ph) * st)
        knee = B.add(B.mix(base, foot, .45), (0, 7.5 - 4 * fall, 0))
        R.cap(base, knee, 1.9, 1.7, y, 10 + i, 'chitin', .2, n=8)
        R.cap(knee, foot, 1.6, .9, y, 10 + i, 'gold', .3, n=8)
    head = (0, h + .5, z + 11)
    R.ell(head, (6, 4.4, 4.8), y, 1, 'chitin', .6)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 2.4, 2, 3.8)), (1.3, 1.3, 1.2), y, 105, 'glow', 2.2)
        sh = B.add(head, (s * 6, 0, -1))
        spread = 13 + 5 * cr - 8 * hit
        claw = (s * spread, h + 1 + 7 * cr, z + 19 - 5 * cr + 8 * hit)
        R.cap(sh, B.add(B.mix(sh, claw, .5), (s * 5, 1, 0)), 2.4, 2.4, y, 30 + s, 'chitin', .4, n=8)
        R.cap(B.add(B.mix(sh, claw, .5), (s * 5, 1, 0)), claw, 2.4, 3.4, y, 30 + s, 'chitin', .4, n=8)
        R.ell(claw, (4.8, 3.8, 5.4), y, 33 + s, 'chitin', .8)
        op = 3.4 * (1 - .7 * hit) + 1.5 * cr
        for q in (-1, 1):
            R.cap(B.add(claw, (q * 2, 0, 3)), B.add(claw, (q * op, .5, 10.5)), 2.3, .8, y, 36 + q, 'gold', .9, n=8)
    curl = 1 - .85 * hit
    pts = [(0, h + 1, z - 13)]                                                     # cola arqueada
    for i in range(1, 8):
        t = i / 7
        ang = (.5 + 2.35 * t * curl + 1.0 * t * (1 - curl)) + .12 * sin(a + t * 3)
        p = pts[-1]
        pts.append((1.2 * sin(a + t * 4), max(2, p[1] + 6.6 * sin(ang) * (1 - .8 * fall)), p[2] - 6.6 * cos(ang) + 5.5 * hit * t * 1.5))
    for i in range(7):
        R.cap(pts[i], pts[i + 1], 4 - i * .28, 3.7 - i * .28, y, 40 + i % 2, 'chitin' if i % 2 else 'gold', .5, n=6)
    tip = pts[-1]
    R.ell(tip, (3.6, 3.6, 3.6), y, 50, 'spirit', 1.2)
    R.cap(tip, B.add(tip, (0, -4 + 2 * cr, 7)), 2, .5, y, 51, 'cream', 1.6, n=8)


def sand_djinn(R, y, clip, u):
    """Djinn de arena: torso vendado sobre un remolino; levanta los brazos y lanza trombas."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 27 + 1.8 * sin(a) + 4 * cr - 2 * hit - 17 * fall
    lean = 4 * d['step'] - 6 * cr + 9 * hit - 8 * d['hurt']
    for i in range(15):                                                             # remolino
        t = i / 14
        ang = a * 2 + t * 9
        r = 2.4 + 8.5 * t * (1 - .6 * fall)
        for k in range(3):
            q = ang + k * TAU / 3
            R.ell((r * .55 * cos(q) + 2 * sin(a + t * 4) * (1 - t), 1.5 + (h - 9) * t, r * .55 * sin(q)), (r * .62, 2.6, r * .62), y, 60 + (i + k) % 2, 'sand' if (i + k) % 3 else 'dune', -.4)
    wraps = lambda p, q, r: np.abs(np.sin(q * 7 + p * 2)) < .3
    chest = (0, h + 6, lean * .6)
    R.cap((0, h - 6, 0), chest, 6.4, 9.6, y, 3, ('linen', wraps, 'dune'), .2)
    R.ell(B.add(chest, (0, 3.4, 0)), (12.4, 4.4, 8), y, 103, 'gold', .5, keep=lambda p, q, r: q > -.3)
    R.ell(B.add(chest, (0, 1, 8.4)), (2.8, 3.2, 2), y, 104, 'spirit', 1.8)
    head = B.add(chest, (0, 14, 2 + lean * .3))
    R.ell(head, (7.2, 8.2, 7.4), y, 1, 'maw', .5)
    R.ell(B.add(head, (0, 2.6, -1)), (8.8, 7.6, 8.4), y, 101, ('linen', wraps, 'dune'), .6, keep=lambda p, q, r: (q > .05) | (r < .1))
    R.ell(B.add(head, (0, 6.2, 5.6)), (3, 2.6, 2.4), y, 102, 'gold', 1.6)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 2.8, .2, 6.4)), (1.9, 1.4, 1.4), y, 105, 'spirit', 2.6)
        R.cap(B.add(head, (s * 7, 0, -2)), B.add(head, (s * 9, -15 + 2 * sin(a + s), -4)), 3.4, 1.6, y, 106, 'linen', .4)
        sh = B.add(chest, (s * 11, 2, 0))
        hand = (s * (16 + 3 * cr - 6 * hit), h + 4 + 24 * cr - 4 * hit - 6 * fall + 1.5 * sin(a + s), 7 + 13 * hit + lean * .4)
        e, hand = F.bend(sh, hand, 10, 11, (s * 1., -.4, -.4))
        R.cap(sh, e, 3.8, 3.0, y, 5 + s, 'linen', .5)
        R.cap(e, hand, 3.2, 3.4, y, 5 + s, 'gold', .6)
        R.ell(hand, (3.6, 3.6, 3.6), y, 15 + s, 'spirit' if cr or hit else 'linen', 1.)


def coral_sentinel(R, y, clip, u):
    """Centinela de coral: un ídolo de piedra marina colonizado por el arrecife; cuatro orbes de rayo le orbitan."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 24 + 1.8 * abs(sin(a)) * st + d['breath'] + 2 * cr - 4 * hit - 17 * fall
    lean = 3 * st - 4 * cr + 6 * hit - 7 * d['hurt']
    sway = 2.2 * sin(a) * st
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (8 + 4 * fall), 3.6 + 4 * max(0, sin(ph)) * st, 6 * cos(ph) * st)
        R.cap((s * 6 + sway, max(6, body - 7), 0), foot, 5.4, 5.4, y, 7 + i, 'stone', .1)
        R.ell(B.add(foot, (0, 0, 1.6)), (6.4, 3.8, 7.2), y, 107 + i, 'scale', .3)
    c = (sway, body + 7, lean * .6)
    rune = lambda p, q, r: (np.abs(q - .1) < .09) | (np.abs(np.sin(p * 4)) < .12) & (q < .1)
    R.ell(B.add(c, (0, -7, 0)), (10, 7, 8.6), y, 4, 'stone')
    R.ell(c, (13.6, 14, 10.6), y, 3, ('stone', rune, 'volt'), .1)
    R.ell(B.add(c, (0, 5, 9.4)), (5.4, 5.4, 2.6), y, 119, 'maw', .6)                      # un solo ojo
    R.ell(B.add(c, (0, 5, 11.2)), (3.2, 3.2 - 1.4 * (clip == 'hurt'), 1.8), y, 120, 'volt', 2.4)
    for i, (x, h, z, tx, ty) in enumerate(((-7, 12, -3, -15, 13), (6, 13, -4, 13, 16), (0, 14, -5, -1, 20), (-11, 6, -4, -20, 5), (11, 7, -4, 20, 7))):   # ramas de coral
        k = 1 - .5 * fall
        base = B.add(c, (x, h, z))
        tip = B.add(base, (tx * .55 * k, ty * .72 * k, -2))
        R.cap(base, tip, 3.6, 2.0, y, 121 + i, 'reef', .4, n=8)
        for s in (-1, 1):
            R.cap(B.add(base, (tx * .3 * k, ty * .4 * k, -1)), B.add(tip, (s * 4.6, 2.6, 0)), 2.1, 1.4, y, 121 + i, 'reef', .5, n=6)
    for s in (-1, 1):                                                                       # brazos cortos de roca
        sh = B.add(c, (s * 13, 2, 0))
        hand = (s * (18 + 5 * cr - 4 * hit) + sway, max(5, body - 3 + 19 * cr - 2 * hit - 6 * fall), 5 + 10 * hit)
        e, hand = F.bend(sh, hand, 9, 9, (s * 1., -.2, -.3))
        R.cap(sh, e, 5, 4.2, y, 5 + s, 'stone', .3)
        R.cap(e, hand, 4.4, 5.4, y, 5 + s, 'scale', .4)
    if clip != 'death' or u < .5:
        for i in range(4):                                                                  # orbes en cruz: se abren al atacar
            t = a * .5 + i * TAU / 4 if clip in ('walk', 'idle') else i * TAU / 4
            r = 21 + 3 * cr + 12 * hit
            R.ell((r * cos(t), body + 6 + 2 * sin(a + i), r * sin(t)), (3.4 + .9 * cr,) * 3, y, 130 + i, 'volt', 2.2)


def ether_medusa(R, y, clip, u):
    """Medusa de éter: campana que se contrae para nadar por el aire y tentáculos con retraso."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    beat = sin(a) if clip in ('walk', 'idle') else -cr + 1.2 * hit
    h = 38 + 3.2 * sin(a - .8) + 5 * cr - 5 * hit - 27 * fall
    lean = 5 * d['step'] - 5 * cr + 10 * hit - 9 * d['hurt']
    wide, tall = 14.5 * (1 + .13 * beat), 11.5 * (1 - .15 * beat) * (1 - .4 * fall)
    c = (0, h, lean * .5)
    for i in range(9):                                                                      # tentáculos
        t = i / 9 * TAU
        px, pz = cos(t) * wide * .62, sin(t) * wide * .62
        length = 27 if i % 3 else 33
        for k in range(9):
            q = k / 8
            wave = 3.4 * sin(a - q * 4 + i * 1.7) * q
            y_ = max(1.5, h - 3 - length * q * (1 - .35 * cr + .18 * hit))
            out = 1 - .35 * q + .5 * cr * q + .9 * hit * q
            R.ell((px * out + wave, y_, pz * out + lean * .5 - lean * .8 * q), (2.1 - 1.2 * q, 2.4, 2.1 - 1.2 * q), y, 40 + i, 'volt' if i % 3 == 0 else 'jelly', .2 + q)
    for i in range(5):                                                                      # brazos centrales con volantes
        t = i / 5 * TAU + .3
        R.cap((cos(t) * 3.4, h - 2, sin(t) * 3.4 + lean * .4), (cos(t + a * .2) * 5 + 2 * sin(a + i), max(2, h - 19), sin(t) * 5 - lean * .3), 3.2, 1.2, y, 60 + i, 'fin', .4, n=8)
    veins = lambda p, q, r: (np.abs(np.sin(np.arctan2(p, r) * 4)) < .20) & (q < .75)
    R.ell(c, (wide, tall, wide), y, 3, ('jelly', veins, 'fin'), .4, keep=lambda p, q, r: q > -.42)
    R.ell(B.add(c, (0, -tall * .34, 0)), (wide * 1.05, 2.8, wide * 1.05), y, 4, 'volt', .6)
    R.ell(B.add(c, (0, tall * .12, wide * .5)), (5.4, 4.4, wide * .5), y, 101, 'volt', 1.0 + cr)   # núcleo que brilla
    for s in (-1, 1):
        R.ell(B.add(c, (s * 5.4, -1.4, wide * .86)), (1.7, 2.4, 1.4), y, 105, 'ink', 2.6)


def leviathan(R, y, clip, u):
    """Leviatán de Sal: serpiente marina que asoma medio cuerpo del agua, con lomos que siguen por detrás."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
    swim = clip == 'walk'
    for i in range(14):                                                                     # agua que hierve en la base
        t = i / 14 * TAU + a * .25
        r = 19 * (1 + .09 * sin(i * 2.3 + a))
        R.ell((cos(t) * r, 1.4, sin(t) * r * .9), (5.6, 2.4 + 1.8 * sin(t * 2 + a) ** 2, 4.8), y, 90, 'aqua' if i % 2 else 'drop', -2.)
    for j, (x, z, h) in enumerate(((-17, -15, 13), (16, -18, 11), (25, -5, 7))):             # lomos que asoman
        k = (1 - .8 * fall) * (1 + .14 * sin(a + j * 1.6))
        for i in range(9):
            t = i / 8 * math.pi
            p = (x + 8.5 * cos(t), h * sin(t) * k, z)
            R.ell(p, (5.2, 4.8, 5.2), y, 91 + j, 'scale', -.4)
            if 1 < i < 7:
                R.cap(B.add(p, (0, 3, 0)), B.add(p, (0, 8, -1)), 1.8, .6, y, 95 + j, 'fin', .4, n=5)
    length = 45 * (1 + .10 * hit - .08 * d['hurt'] + .10 * ro)
    head_z = 25 * hit - 10 * cr - 7 * d['hurt'] - 5 * ro + 24 * fall + (5 if swim else 0)
    drop = 1 - .84 * fall
    pts, n = [], 13
    for i in range(n):                                                                      # cuello en S
        t = i / (n - 1)
        s = t * t * (3 - 2 * t)
        curve = 9 * sin(t * math.pi * 1.35 - .5) * (1 - .7 * hit) * drop
        pts.append((2.6 * sin(a + t * 3) * (1 - hit) * (clip in ('walk', 'idle')), 1 + length * drop * (t - .26 * max(0, hit) * s), head_z * s - curve + 4))
    belly = lambda p, q, r: np.abs(np.sin(q * 3.2)) < .34
    for i, p in enumerate(pts):
        t = i / (n - 1)
        r = 11.4 * (1 - .30 * t)
        R.ell(p, (r, 4.6, r * .96), y, 3 + i % 2, 'scale', .1 * i)
        R.ell(B.add(p, (0, -.3, r * .44)), (r * .64, 3.8, r * .62), y, 20 + i % 2, ('salt', belly, 'scale'), .7)
        if i > 1:                                                                          # cresta dorsal
            R.cap(B.add(p, (0, 1, -r * .8)), B.add(p, (0, 5, -r * .8 - 9 * (1 - .4 * abs(t - .6)))), 2.4, .7, y, 40 + i, 'fin', .6, n=6)
        if i % 3 == 1:                                                                     # costras de sal
            for s in (-1, 1):
                R.cap(B.add(p, (s * r * .8, 1, 0)), B.add(p, (s * (r * .8 + 5), 5, -1)), 2.3, .8, y, 60 + i, 'salt', .9, n=6)
    top = pts[-1]
    face = np.array((0, .10 - .45 * hit + .45 * ro + .15 * cr, 1.)); face /= np.linalg.norm(face)
    up = np.array((0, face[2], -face[1]))
    gape = 1.2 + 6.5 * hit + 6 * ro + 2.6 * cr
    skull = B.add(B.add(top, up, 4), face, 2)
    R.ell(skull, (9.8, 7.6, 10.4), y, 1, 'scale', .8)
    snout = B.add(B.add(skull, face, 11), up, .6 + gape * .22)
    R.cap(skull, snout, 7.2, 4.6, y, 1, 'scale', .9, n=8)
    R.ell(B.add(snout, up, 1.8), (4.4, 2.2, 5.4), y, 101, 'salt', 1.4)
    jaw = B.add(B.add(skull, face, 10), up, -3.4 - gape * .75)
    R.cap(B.add(skull, up, -3), jaw, 5.6, 3.6, y, 102, 'scale', .7, n=8)
    R.ell(B.add(B.add(skull, face, 7), up, -1.6 - gape * .25), (5, 1.4 + gape * .42, 6), y, 103, 'gum' if gape < 4 else 'volt', 1.2)
    for s in (-1, 1):
        for k in (0, 5, 9):
            q = B.add(B.add(B.add(skull, face, 5 + k * .8), up, -.6), (s * (5.4 - k * .2), 0, 0))
            R.cap(q, B.add(q, up, -3.6), 1.3, .5, y, 104, 'cream', 3., n=5)
        R.ell(B.add(B.add(B.add(skull, face, 5.4), up, 3.4), (s * 6.2, 0, 0)), (2, 2, 2), y, 105, 'glow' if clip != 'death' else 'maw', 2.8)
        fin = B.add(skull, (s * 8, 1, -2))                                                 # aletas de la cabeza en abanico
        for k in range(4):
            spread = (.7 + .5 * max(ro, cr)) * (1 - .5 * fall)
            R.cap(fin, B.add(fin, (s * (13 - k) * spread, 11 - k * 7, -5)), 2.4, 1.0, y, 106, 'fin', .8, n=8)
        R.cap(B.add(B.add(skull, up, 5), (s * 4, 0, -1)), B.add(B.add(skull, up, 17), (s * 9, 0, -10)), 3.0, .9, y, 107, 'salt', 1.2, n=9)
    R.cap(B.add(skull, up, 6), B.add(B.add(skull, up, 15), face, 3), 2.8, .8, y, 108, 'salt', 1.4, n=8)


def shard(R, y, p, q, r, mat, part, bias=.4, n=9):
    """Prisma de cristal entre dos puntos: una cara clara y otra oscura."""
    for i in range(n + 1):
        t = i / n
        w = r * (.55 + .9 * t if t < .5 else 2. * (1 - t)) + .35
        c = B.mix(p, q, t)
        R.ell(B.add(c, (-w * .3, 0, 0)), (w * .75, w * .9 + .7, w * .7), y, part, mat, bias - .5)
        R.ell(B.add(c, (w * .4, 0, .4)), (w * .6, w * .8 + .7, w * .6), y, part, mat, bias + .6)


def quartz_scorpion(R, y, clip, u):
    """Escorpión de Cuarzo: ariete acorazado. Cuerpo ancho, cuerno frontal, lomo de cristales y cola de maza que arrastra."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], d['crouch'], d['hit'], d['fall']
    ro = d['roar']
    h = 11 + .6 * d['breath'] + .8 * abs(sin(a)) * st - 3 * cr + 2 * ro - 6 * fall
    z = -7 * cr + 9 * hit - 4 * d['hurt']
    for i in range(6):                                                             # seis patas gruesas en punta
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 10, h, z + 7 - j * 8)
        foot = (s * (21 + 4 * fall), 1.2 + 5 * max(0, sin(ph)) * st, base[2] + 3 - j * 4 + 6 * cos(ph) * st)
        knee = B.add(B.mix(base, foot, .5), (s * 2, 9 - 5 * fall, 0))
        R.cap(base, knee, 3, 2.6, y, 10 + i, 'dune', .1, n=8)
        R.cap(knee, foot, 2.6, .8, y, 10 + i, 'amet', .4, n=9)
    for i in range(4):                                                             # placas de arena petrificada
        R.ell((0, h + .5, z + 9 - i * 7.4), (13.6 - abs(i - 1) * 1.4, 7.6, 6.6), y, 3 + i % 2, 'dune', .16 * (4 - i))
    for i, (x, zz, k) in enumerate(((0, 6, 11), (0, -2, 15), (0, -10, 12), (-8, 2, 9), (8, 2, 9), (-7, -7, 10), (7, -7, 10))):
        shard(R, y, (x * .8, h + 4, z + zz), (x * 1.5, h + 5 + k + 2 * cr, z + zz - 5), 3.6 if x == 0 else 2.9, 'amet' if i % 2 else 'prism', 60 + i)
    head = (0, h + 1 - 3 * cr, z + 17)
    R.ell(head, (9, 6.6, 7.4), y, 1, 'dune', .7)
    R.ell(B.add(head, (0, 3.4, 1.4)), (9.6, 3.6, 7), y, 101, 'gold', .8)
    shard(R, y, B.add(head, (0, 1, 4)), B.add(head, (0, 4 + 4 * cr, 22 + 3 * hit)), 4.4, 'solar' if cr or hit else 'prism', 102, 1.4)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 5, .4, 6.2)), (1.7, 1.4, 1.4), y, 105, 'red', 2.6)
        sh = B.add(head, (s * 8, -1, -3))                                          # pinzas de martillo, pegadas a los lados
        claw = (s * (15 + 4 * cr + 4 * ro - 3 * hit), h - 1 + 9 * ro, z + 21 + 6 * hit)
        R.cap(sh, claw, 3.2, 4, y, 30 + s, 'dune', .4, n=8)
        R.ell(claw, (6, 5.4, 6.6), y, 33 + s, 'amet', .8)
        shard(R, y, B.add(claw, (s * 1.5, 1, 3)), B.add(claw, (s * 1, 1, 13)), 2.8, 'prism', 36 + s, .9, 7)
    pts = [(0, h + 1, z - 19)]                                                     # cola baja que barre
    for i in range(1, 7):
        t = i / 6
        p = pts[-1]
        pts.append((5 * sin(a + t * 3) * t * (1 - cr) + p[0] * .6, max(3, h + 1 + 12 * t * t + 13 * cr * t + 9 * ro * t - 10 * fall * t), p[2] - 5.6))
    for i in range(6):
        R.cap(pts[i], pts[i + 1], 5 - i * .4, 4.6 - i * .4, y, 40 + i % 2, 'dune' if i % 2 else 'amet', .4, n=6)
    tip = pts[-1]
    for i in range(6):                                                              # maza de puntas
        t = i / 6 * TAU
        shard(R, y, tip, B.add(tip, (9 * cos(t), 9 * sin(t), -3)), 2.8, 'prism' if i % 2 else 'solar', 50 + i, .8, 6)
    R.ell(tip, (5, 5, 5), y, 57, 'solar', .9)


def prism_golem(R, y, clip, u):
    """Gólem de Prisma: un prisma vivo que flota, con bloques de arenisca en órbita y una lente por cara."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
    up = max(cr, ro)
    h = 13 + 2 * sin(a) * (1 - fall) + 3 * up - 11 * fall
    lean = 5 * d['step'] + 7 * hit - 5 * cr - 7 * d['hurt']
    core = lambda t, x=0., zz=0.: (x + .0, h + 46 * t * (1 - .45 * fall), lean * t + zz)
    for i in range(24):                                                            # el cuerpo: prisma alto de tres caras
        t = i / 23
        w = 13.5 * min(1, t / .34) * (1 if t < .74 else (1 - t) / .26) + .5
        R.ell(core(t, -w * .32), (w * .72, 2, w * .72), y, 3, 'amet', -.3)
        R.ell(core(t, w * .42, .6), (w * .58, 2, w * .62), y, 3, 'amet', .8)
        if .3 < t < .72:
            R.ell(core(t, 0, w * .6), (w * .22, 1.9, w * .34), y, 4, 'prism', 1.2)
    eye = B.add(core(.56), (0, 0, 13))                                             # lente
    R.ell(eye, (6.6 + 1.6 * up, 6.6 + 1.6 * up, 2.6), y, 101, 'gold', .8)
    R.ell(B.add(eye, (0, 0, 2.2)), (4.4 + 1.6 * up, 4.4 + 1.6 * up, 1.8), y, 102, 'solar' if up or hit else 'prism', 2.4)
    R.ell(B.add(eye, (0, 0, 3.8)), (1.5, 1.5, 1), y, 103, 'cream' if up or hit else 'ink', 3.4)
    spin = a * .125 if clip in ('idle', 'walk') else 1.4 * up + 2 * hit
    for i in range(8):                                                             # cinturón de bloques
        t = i / 8 * TAU + spin
        r = 21 + 5 * up - 6 * hit + 4 * fall
        c = (cos(t) * r, h + 17 + 2 * sin(t * 2 + a) - (h + 12) * fall, sin(t) * r * .9 + lean * .4)
        R.ell(c, (4.6, 5.2, 4.6), y, 20 + i, 'dune', .3)
        R.ell(B.add(c, (0, 2.6, .4)), (4.2, 2.2, 4.2), y, 20 + i, 'sand', .9)
        if i % 2:
            R.ell(B.add(c, (0, 0, 4)), (1.5, 2.2, 1.2), y, 30 + i, 'prism', 2)
    for s in (-1, 1):                                                              # hombros: losas talladas, y puños sueltos
        c = B.add(core(.78), (s * (17 + 4 * up), 1 - 34 * fall, 0))
        R.cap(B.add(c, (s * -3, 3, 0)), B.add(c, (s * 6, -3, 0)), 6.4, 6.6, y, 40 + s, 'dune', .4, n=8)
        R.ell(B.add(c, (s * 2, 5, 0)), (7, 2.4, 6.4), y, 43 + s, 'gold', .7)
        shard(R, y, B.add(c, (s * 1, 5, -1)), B.add(c, (s * 5, 17, -4)), 3.4, 'prism', 46 + s, .6)
        f = (s * (25 + 2 * up - 10 * hit), max(6, h + 7 + 26 * up - 6 * hit + 1.8 * sin(a + s) - 12 * fall), 7 + 14 * hit + lean * .5)
        R.ell(f, (7, 7.4, 7), y, 50 + s, 'dune', .5)
        R.ell(B.add(f, (0, 1, 5.4)), (3, 3, 2), y, 53 + s, 'solar' if up else 'prism', 1.8)
    for x, k in ((-7, 10), (7, 10)):
        shard(R, y, core(.84, x * .7), B.add(core(1.0, x), (0, k * (1 - fall), -3)), 3, 'solar', 60 + x, 1)


def glass_wasp(R, y, clip, u):
    """Avispa de Cristal: cintura fina, cuatro alas de vidrio y un aguijón-lanza."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 24 + 2 * sin(a) + 4 * cr - 3 * hit - 19 * fall
    z = -4 * cr + 9 * hit - 4 * d['hurt']
    head, chest = (0, h + 3 - 2 * hit, z + 10), (0, h + 2, z + 1)
    R.ell(chest, (6.4, 6, 7), y, 3, 'chitin', .4)
    R.ell(B.add(chest, (0, 3.4, 0)), (5.4, 3, 5.6), y, 103, 'solar', .7)
    R.ell(head, (5.6, 5, 5), y, 1, 'chitin', .7)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 3.6, 1, 2.4)), (2.6, 3.4, 2.8), y, 105 + s, 'red', 1.6)
        R.cap(B.add(head, (s * 1.8, 4, 2)), B.add(head, (s * 6, 10, 7)), 1, .6, y, 108, 'solar', .8, n=7)
        beat = sin(a * 4 + (.6 if clip == 'windup' else 0))
        for k, (zz, lg, wd) in enumerate(((2, 25, 6.4), (-4, 18, 5))):                # alas
            tip = B.add(chest, (s * lg * (1 - .3 * fall), 9 + 9 * beat * (1 - fall) - 4 * k, zz - 7 - 4 * k))
            root = B.add(chest, (s * 4, 4, zz))
            for i in range(10):
                t = i / 9
                c = B.mix(root, tip, t)
                R.ell(c, (3, .9, wd * (.35 + .75 * sin(t * 2.7))), y, 60 + k + s * 3, 'prism' if (i + k) % 3 else 'cream', .5 + .3 * k)
        for k in range(3):                                                          # patas recogidas
            p = B.add(chest, (s * 4, -4, 4 - k * 4))
            R.cap(p, B.add(p, (s * 4, -5 - 2 * cr, 2 - k * 2)), 1.2, .7, y, 70 + k, 'amet', .4, n=6)
    R.cap(chest, B.add(chest, (0, -.4, -8)), 2.2, 2, y, 4, 'solar', .4, n=6)            # cintura
    curl = 1. * cr + 1.7 * hit                                                       # abdomen que se dobla para clavar
    p, ang = B.add(chest, (0, -.6, -9)), .45 + .5 * curl
    for i in range(5):
        R.ell(p, (6.6 - i * .9, 6.4 - i * .9, 4.4), y, 5 + i % 2, 'chitin' if i % 2 else 'solar', .3)
        ang += .16 * curl
        p = B.add(p, (0, -4.4 * sin(ang), -4.4 * cos(ang)))
    shard(R, y, p, B.add(p, (0, -15 * sin(ang), -15 * cos(ang) + 8 * hit)), 2.4, 'prism', 80, 1.2)


def sun_beetle(R, y, clip, u):
    """Escarabajo Solar: caparazón de oro y cuarzo; se hace bola para rodar y estalla en luz al morir."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, st = d['crouch'], d['hit'], d['fall'], d['step']
    if cr > .6 or hit:                                                              # hecho bola
        turn = 5.2 * hit + 2 * cr
        c = (0, 15 + 3 * hit, 3 * hit)
        seams = lambda p, q, r: np.abs(np.sin(np.arctan2(q, r) * 3 + turn)) < .26
        R.ell(c, (14, 15, 15), y, 3, ('gold', seams, 'solar'), .4)
        for i in range(7):
            t = i / 7 * TAU + turn
            shard(R, y, B.add(c, (0, 13 * sin(t), 13 * cos(t))), B.add(c, (0, 22 * sin(t), 22 * cos(t))), 3, 'prism' if i % 2 else 'amet', 40 + i, .9, 7)
        return
    h = 10 + .8 * abs(sin(a)) * st + .5 * d['breath'] - 4 * fall - 3 * cr + 4 * d['roar']
    z = -3 * d['hurt'] - 3 * cr
    for i in range(6):
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 10, h - 2, z + 7 - j * 7)
        foot = (s * 18, 1.4 + 4 * max(0, sin(ph)) * st, base[2] + 3 - j * 3 + 5 * cos(ph) * st)
        R.cap(base, B.add(B.mix(base, foot, .5), (0, 4, 0)), 2.4, 2, y, 10 + i, 'chitin', .2, n=6)
        R.cap(B.add(B.mix(base, foot, .5), (0, 4, 0)), foot, 2, 1, y, 10 + i, 'chitin', .3, n=6)
    R.ell((0, h, z), (13, 7, 14), y, 4, 'chitin')
    split = .5 + 5 * d['roar'] + 3 * fall                                             # élitros que se abren
    for s in (-1, 1):
        R.ell((s * (5 + split), h + 5 + split * .6, z - 2), (9.4, 10.4, 13), y, 5 + s, 'gold', .5, keep=lambda p, q, r: q > -.35)
        shard(R, y, (s * (6 + split), h + 13, z - 1), (s * (12 + split), h + 23, z - 5), 3.2, 'prism', 20 + s, .8, 7)
        shard(R, y, (s * (7 + split), h + 11, z - 8), (s * (13 + split), h + 18, z - 14), 2.8, 'amet', 23 + s, .8, 7)
    R.ell((0, h + 10, z + 3), (3.4, 4, 5), y, 26, 'solar', 2.2)                        # sol del lomo
    head = (0, h + 1, z + 14)
    R.ell(head, (8, 5.4, 6), y, 1, 'chitin', .6)
    shard(R, y, B.add(head, (0, 2, 2)), B.add(head, (0, 15 + 3 * sin(a) * st, 11)), 3.2, 'solar', 102, 1.2)
    for s in (-1, 1):
        R.ell(B.add(head, (s * 4, 1, 4.6)), (1.8, 1.7, 1.4), y, 105, 'prism', 2.8)
        R.cap(B.add(head, (s * 4, -1, 4)), B.add(head, (s * 2.4, -2, 10)), 1.8, .8, y, 106, 'gold', .8, n=6)


def oracle(R, y, clip, u):
    """Oráculo de Cristal: vidente gigante clavado en su estrado; halo de prismas, un solo ojo y dos manos que flotan."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
    up = max(cr, ro)
    sway = 1.6 * sin(a) * (clip in ('idle', 'walk'))
    sink = 34 * fall
    lean = 9 * hit - 5 * cr - 6 * d['hurt'] + 6 * fall

    prism = lambda p, q, r, mat, part, bias=.4: shard(R, y, p, q, r, mat, part, bias, 11)
    for i in range(11):                                                                     # corona de cristal en la base
        t = i / 11 * TAU
        r = 23 + 3 * sin(i * 5.)
        p = (cos(t) * r, 0, sin(t) * r * .8)
        prism(p, (cos(t) * (r + 9), 12 + 5 * sin(i * 3.1), sin(t) * (r + 7) * .8), 4.4, 'amet' if i % 3 else 'prism', 80 + i)
    facet = lambda p, q, r: np.abs(np.sin(p * 4.1 + q * 5.3)) < .2
    for i in range(9):                                                                      # manto que se abre hacia abajo
        t = i / 8
        r = 20 - 11 * t + 1.4 * sin(a + t * 5)
        R.ell((sway * t, 3 + 40 * t - sink * t, lean * t * .6), (r, 5.4, r * .84), y, 3, ('robe', facet, 'prism'), .05 * i)
    chest = (sway, 45 - sink, lean * .7)
    R.ell(chest, (14, 10, 11), y, 4, 'robe', .4)
    R.ell(B.add(chest, (0, 5, 0)), (17, 4.2, 12), y, 5, 'gold', .6, keep=lambda p, q, r: q > -.4)
    prism(B.add(chest, (0, -8, 11)), B.add(chest, (0, 6, 12)), 4.4, 'solar', 6, 1.6)          # corazón solar
    for s in (-1, 1):                                                                       # hombreras de cristal
        for k in range(3):
            prism(B.add(chest, (s * (11 + k * 3), 3, -3)), B.add(chest, (s * (18 + k * 7), 20 - k * 6, -6)), 4.2 - k * .5, 'amet', 7 + k + (s > 0) * 4)
    head = B.add(chest, (sway * .3, 20 - 3 * hit, 3 + lean * .25))
    R.cap(B.add(chest, (0, 6, 0)), B.add(head, (0, -5, 0)), 4.6, 4.2, y, 15, 'robe', .3)
    R.ell(head, (9, 11.5, 9), y, 1, 'gold', .5)
    R.ell(B.add(head, (0, .6, 4.6)), (6.6, 8.6, 5.6), y, 101, 'maw', .8)
    wide = 1. + .5 * up + .7 * hit
    R.ell(B.add(head, (0, 1, 8.6)), (4.6, 2.6 * wide, 2.4), y, 102, 'cream' if clip != 'death' else 'shade', 2.2)
    R.ell(B.add(head, (0, 1, 10.6)), (2.0, 2.0 * wide, 1.2), y, 103, 'red' if (up or hit) and clip != 'death' else 'prism', 3.4)
    for x, h in ((0, 17), (-6, 13), (6, 13)):                                                # mitra
        prism(B.add(head, (x, 7, 0)), B.add(head, (x * 1.5, 7 + h, -2)), 3.8, 'solar' if x == 0 else 'amet', 16 + x, .9)
    for i in range(10):                                                                     # halo de prismas que gira detrás
        t = i / 10 * TAU + a * .1 * (1 if clip in ('idle', 'walk') else 2)
        r = 27 + 6 * up - 4 * hit
        c = B.add(head, (cos(t) * r, 2 + sin(t) * r - 20 * fall * (i % 3 == 0), -9))
        e = (cos(t) * 9, sin(t) * 9, 0)
        prism(B.add(c, (-e[0] * .5, -e[1] * .5, 0)), B.add(c, e), 3.4, 'prism' if i % 2 else 'amet', 30 + i, .7)
    for s in (-1, 1):                                                                       # manos flotantes
        bob = 1.8 * sin(a + s * 1.2)
        hand = (s * (31 - 5 * up - 6 * hit + 4 * fall), 33 + bob + 32 * up - 18 * hit - 27 * fall, 12 + 16 * hit + 2 * up)
        R.ell(hand, (7, 6.4, 6.4), y, 45 + s, 'gold', .7)
        R.ell(B.add(hand, (0, 0, 5)), (3.4, 3.4, 2.4), y, 48 + s, 'solar' if up or hit else 'prism', 1.8)
        for k in range(4):
            q = (k - 1.5) * .42
            tip = B.add(hand, (sin(q) * 14 + s * 1.5, (cos(q) * 13) * (1 if up else -1), 6 * hit + 2))
            prism(B.add(hand, (sin(q) * 5, (4 if up else -4), 2)), tip, 2.8, 'amet', 52 + k + (s > 0) * 5, .8)


def flame_pet(R, y, clip, u):
    """Brasita: una llama con cara que da brincos."""
    d = drive(clip, u)
    a = u * TAU
    hop = max(0., sin(a)) * 7 if clip == 'walk' else 1.5 + d['breath']
    sq = 1 + (.16 * sin(a) if clip == 'walk' else .04 * d['breath'])
    c = (0, hop + 10 * sq, 0)
    R.ell(c, (11 / sq, 10.5 * sq, 10.4 / sq), y, 3, 'flame', .2)
    for i, (x, z, h) in enumerate(((0, 0, 19), (-6, -2, 12), (6, -1, 13), (1, -7, 11))):
        lick = 1.6 * sin(a * 2 + i * 1.7)
        R.cap(B.add(c, (x, 3, z)), B.add(c, (x * 1.1 + lick, h, z - 2)), 6.4 - i * .7, .8, y, 3, 'flame' if i else 'lava', .4)
    R.ell(B.add(c, (0, -2.4, 6.6)), (6.4, 5.6, 4.2), y, 104, 'cream', .6)
    for s in (-1, 1):
        R.ell(B.add(c, (s * 4, 1.6, 9.2)), (2, 3, 1.6), y, 105, 'ink', 2.4)
        R.ell(B.add(c, (s * 3.4, 3, 10.4)), (.9, .9, .9), y, 106, 'cream', 4)
        R.ell((s * 6, hop + .8, 2), (3.6, 1.8, 4.2), y, 107, 'char', .4)


def drop_pet(R, y, clip, u):
    """Gotita rúnica: agua viva con una runa dentro; flota."""
    d = drive(clip, u)
    a = u * TAU
    wob = .10 * sin(a * (1 if clip == 'walk' else 1))
    h = 15 + 2 * sin(a)
    c = (0, h, 0)
    R.ell(c, (11.5 * (1 + wob), 11 * (1 - wob), 11 * (1 + wob)), y, 3, 'drop', .2)
    R.cap(B.add(c, (0, 5, 0)), B.add(c, (1.5 * sin(a), 21 - 40 * wob * .1, -1)), 7.6, .8, y, 3, 'drop', .2)
    R.ell(B.add(c, (-4.4, 5.4, 6.2)), (2.2, 3, 1.8), y, 104, 'cream', 1.6)
    for s in (-1, 1):
        R.ell(B.add(c, (s * 4, .6, 9.6)), (1.9, 2.7, 1.5), y, 105, 'ink', 2.4)
        R.ell(B.add(c, (s * 3.5, 1.8, 10.8)), (.9, .9, .9), y, 106, 'cream', 4)
    R.ell(B.add(c, (0, -4.6, 9.4)), (2.2, 1.1, 1.2), y, 106, 'glow', 2)
    for i in range(3):                                                                # runas que orbitan
        t = a + i * TAU / 3
        R.ell(B.add(c, (15 * cos(t), 2 * sin(t * 2), 15 * sin(t))), (2.1, 2.1, 2.1), y, 107 + i, 'aqua', 1)


# nombre: (función, celda, fila del suelo, escala)
ENEMIES = dict(
    sporeling=(sporeling, 64, 52, .74), sapro_beast=(sapro_beast, 80, 62, .72), thorn_shaman=(thorn_shaman, 80, 68, .76),
    frost_golem=(frost_golem, 112, 88, .88), ether_moth=(ether_moth, 80, 62, .84), moss_colossus=(moss_colossus, 192, 152, 1.28),
    magma_golem=(dressed(frost_golem, stone='basalt', ice='crust', aqua='lava'), 112, 88, .88), ember_salamander=(ember_salamander, 80, 60, .82),
    bronze_guard=(bronze_guard, 80, 69, .75), vulcanor=(vulcanor, 176, 142, 1.12),
    sand_worm=(worm(False), 96, 74, .92), dune_scorpion=(dune_scorpion, 96, 66, .82), sand_djinn=(sand_djinn, 80, 66, .80), dune_devourer=(worm(True), 176, 136, 1.95),
    coral_sentinel=(coral_sentinel, 96, 76, .84), ether_medusa=(ether_medusa, 80, 66, .84), salt_leviathan=(leviathan, 192, 146, 1.85),
    quartz_scorpion=(quartz_scorpion, 112, 76, .82), prism_golem=(prism_golem, 112, 88, .86), glass_wasp=(glass_wasp, 96, 70, .92), sun_beetle=(sun_beetle, 80, 60, .80), crystal_oracle=(oracle, 208, 162, 1.48),
    pet_ember=(flame_pet, 48, 38, .62), pet_drop=(drop_pet, 48, 36, .56), pet_shade=(dressed(ether_moth, wing='night', fungus='shade', cream='shade', plum='night', mustard='night', glow='red', aqua='red'), 48, 38, .42),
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
