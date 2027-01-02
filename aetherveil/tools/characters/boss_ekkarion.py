"""Ekkarion, el Último Mediodía: lleva un eclipse entre los cuernos y dos braseros en los hombros."""
import math

import numpy as np

import build_characters as B
import creature as E
import figure as F

TAU, sin, cos, pi, add = math.tau, math.sin, math.cos, math.pi, B.add
MAT = dict(carne='#3b0f22 #701a2a #ad3330 #ec7340 #220a1a',
           obsid='#17121f #2a2133 #463650 #7d6482 #0e0a15',
           oro='#6e3a1e #b06f2c #eab04a #fff0ae #3c1c1c',
           hueso='#7a5a58 #b89a82 #e8d6b0 #fffbe6 #3f2732',
           cuerno='#17101b #2c1c28 #553440 #b06c50 #0e0811',
           pano='#1c0c1e #30122a #561d34 #a04040 #12060f',
           brasa='#7d1a1c #c8361c #ff7a2a #ffd060 #3c0f18')
INKS = {k: 'ek_' + k for k in MAT}
F.MAT.update({INKS[k]: [F.hx(c) for c in v.split()] for k, v in MAT.items()})
F.NAMES[:] = list(F.MAT)


def draw(R, y, P, a):
    R.swap = INKS
    y += P['tw']
    br = sin(a) * (P['br'] + P['st'])
    cloth, ember, skin, hot = 'pano', 'brasa', 'carne', 'flame'
    c = (1.2 * sin(a), 62 + P['dy'] + 1.3 * br, P['ln'] * .7)
    crack = lambda p, q, r: np.abs(p * .9 + .16 * np.sin(q * 7 + 1)) < .07 * P['core']
    # --- faldón: tiras largas de tela quemada y placas; abajo lo borra el fuego
    hip = add(c, (0, -25, -P['ln'] * .4))
    for i in range(13):
        t = i / 13 * TAU + .12
        p = add(hip, (14 * cos(t), 0, 11 * sin(t))); w = 2.4 * sin(a - 1.1 + i)
        q = (p[0] + 17 * cos(t) + w, 10 + 3 * (i % 2), p[2] + 14 * sin(t))
        R.cap(p, q, 6.4, 5.2, y, 20 + i % 2, cloth, -.4); R.cap(q, (q[0] + 4 * cos(t) + w, -1, q[2]), 5.2, 1., y, 20 + i % 2, ember, -.4)
    for s in (-1, 1):                                                       # faldares: dos lunas menguantes
        for j in range(3):
            p = add(hip, (s * (12 + j * 2.5), 1 - j * 9, 8 - j))
            R.ell(p, (9.2 - j * .9, 7.4, 6.5), y, 30 + j + 4 * (s > 0), 'obsid', 1.2 - j * .2)
            R.cap(add(p, (-7 + j * .6, -5.4, 3)), add(p, (7 - j * .6, -5.4, 3)), 1.3, 1.3, y, 40 + j + 4 * (s > 0), 'oro', 3.)
    sw = 1.8 * sin(a - 1.4)                                                  # pendón con el sello roto
    R.cap(add(hip, (0, 0, 13)), (sw, 12, 25), 7.6, 8.2, y, 50, cloth, 2.4); R.cap((sw, 12, 25), (sw * 2, -2, 28), 8.2, .8, y, 50, cloth, 2.4)
    for i in range(11):
        t = pi * .5 + .5 + i / 10 * (TAU - 1.)
        R.ell((sw * .6 + 5 * cos(t), 24 + 5.4 * sin(t), 30), (1.35, 1.35, 1.2), y, 51, 'oro', 4)
    R.ell(add(hip, (0, 3, 1)), (17, 4.2, 14), y, 52, 'obsid', .8); R.ell(add(hip, (0, 3, 14)), (6.4, 6.4, 3), y, 53, 'oro', 2); R.ell(add(hip, (0, 3, 17)), (3.8, 3.8, 2), y, 54, 'maw', 2.4)
    # --- torso en uve
    R.ell(add(c, (0, -14, 0)), (14.5, 14, 11), y, 4, skin)
    for h, w in ((-8, 6.2), (-14, 5.8), (-19.5, 5.2)):
        for s in (-1, 1): R.ell(add(c, (s * 5, h, 9.6)), (w, 3.9, 3.8), y, 60 + (s > 0), skin, .8)
    R.ell(add(c, (0, 3, -1)), (27 + .8 * br, 14, 14.5), y, 13, skin)
    for s in (-1, 1):
        R.ell(add(c, (s * 10.4, 1.5, 9.5)), (11.4, 8.6, 7.6), y, 62 + (s > 0), skin, .8)
        R.cap(add(c, (s * 23, 9, 2)), add(c, (s * 5, 15, 3)), 7.2, 6., y, 64, skin, .3)
    for (x0, h0), (x1, h1), r in (((0, 9), (-2.4, 2), 1.5), ((-2.4, 2), (2., -5), 2.3), ((2., -5), (-1., -12), 1.9), ((-1, -12), (.6, -18), 1.), ((-2.4, 2), (-9, 5), 1.1), ((2, -5), (9.5, -3), 1.1)):
        R.cap(add(c, (x0, h0, 17)), add(c, (x1, h1, 17)), r * P['core'], r * P['core'] * .8, y, 66, hot, 2.4)
    # --- hombreras: lunas de obsidiana que guardan un brasero
    tips = []
    hands = []
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']
        sh = add(c, (s * 31, 9, 0)); hand = (s * x + c[0], h + 1.5 * sin(a - .8), z)
        e, hand = F.bend(sh, hand, 26, 26, (s * 1., -.5, -.3)); hands.append(hand)
        R.cap(sh, e, 9.6, 7.4, y, 5 + i, skin, .2); R.ell(F.part_of(sh, e, .45), (9.6, 9., 9.6), y, 5 + i, skin, .6)
        R.cap(e, hand, 7.4, 6., y, 7 + i, skin, .3)
        R.cap(F.part_of(e, hand, .12), F.part_of(e, hand, .74), 8.6, 10.2, y, 70 + i, 'obsid', .6)
        R.cap(F.part_of(e, hand, .74), F.part_of(e, hand, .80), 10.8, 10.8, y, 72 + i, 'oro', .7)
        R.cap(F.part_of(e, hand, .18), add(e, (s * 13, 5, -3)), 4.4, .7, y, 74 + i, 'obsid', .9)
        R.ell(hand, (9.6, 8.8, 8.2), y, 76 + i, skin, .8)                   # mano con garras
        up = 1 if h > 26 else -1
        for j in range(4):
            g = (j - 1.5) * .46; L = 14.
            k1 = add(hand, (sin(g) * 12.5 + s * 1.5, up * cos(g) * 8.6, 5.5)); k2 = add(k1, (sin(g) * L * .55, up * L * (.35 + .5 * P['cl']), 5.5 - 3 * P['cl']))
            R.cap(k1, k2, 4., 3.2, y, 78 + j + 5 * i, skin, 1.1); R.cap(k2, add(k2, (sin(g) * 3, up * (12 * P['cl'] + 2), 5 - 2.5 * P['cl'])), 3.2, .5, y, 88 + j + 5 * i, 'cuerno', 1.3)
        th = add(hand, (-s * 11, 1 * up, 4)); R.cap(hand, th, 3.4, 3., y, 98 + i, skin, 1.); R.cap(th, add(th, (-s * 4, up * 11, 3)), 3.3, .5, y, 99 + i * 2, 'cuerno', 1.2)
        R.ell(add(sh, (s * 3, 4, 0)), (18, 11.5, 15), y, 110 + i, 'obsid', 1., keep=lambda p, q, r: q > -.55)
        R.ell(add(sh, (s * 4, -2.2, 0)), (19.2, 2.6, 15.6), y, 112 + i, 'oro', 1.1)
        moon = [add(sh, v) for v in ((-s * 13, 9, 5), (s * 3, 6, 9), (s * 19, 8, 6), (s * 29, 20, 3), (s * 29, 38, 0), (s * 21, 50, -1))]
        for (p, q), r0, r1 in zip(zip(moon, moon[1:]), (3.6, 6.4, 7.2, 5.6, 3.4), (6.4, 7.2, 5.6, 3.4, .5)): R.cap(p, q, r0, r1, y, 114 + i, 'obsid', 1.4)
        for (p, q), r0, r1 in zip(zip(moon[1:], moon[2:]), (1.7, 2., 1.8, 1.2), (2., 1.8, 1.2, .4)): R.cap(add(p, (-s * 1, -1, 7)), add(q, (-s * 1, -1, 5)), r0, r1, y, 116 + i, 'oro', 3.)
        small = [add(sh, v) for v in ((-s * 12, 9, 4), (-s * 15, 18, 2), (-s * 11, 27, 0))]
        for (p, q), r0, r1 in zip(zip(small, small[1:]), (4, 2.8), (2.8, .5)): R.cap(p, q, r0, r1, y, 114 + i, 'obsid', 1.4)
        R.ell(add(sh, (s * 6, 3, 14)), (5.4, 5.4, 2.6), y, 124 + i, 'oro', 3.5); R.ell(add(sh, (s * 4.8, 4, 16.5)), (4.2, 4.2, 2), y, 126 + i, 'maw', 4.5)
        bowl = add(sh, (s * 5, 15, 1)); R.ell(bowl, (11.5, 6, 10), y, 118 + i, 'obsid', 1.2); R.ell(add(bowl, (0, 3.4, 0)), (12, 2.2, 10.4), y, 120 + i, 'oro', 1.6); R.ell(add(bowl, (0, 4.4, 1)), (9.6, 2, 8.2), y, 122 + i, hot, 2.6)
        tips.append(add(bowl, (0, 5, 0)))
    # --- cabeza: una máscara de sol partida, sin cara; los cuernos casi cierran un aro
    head = add(c, (0, 21 + P['hd'] + .6 * br, 9 + P['ln'] * .25))
    R.cap(add(c, (0, 10, 2)), head, 8.5, 7.5, y, 15, skin, .2); R.ell(head, (10.4, 11.4, 9.6), y, 1, 'obsid', .6)
    for s in (-1, 1):
        R.cap(add(head, (s * 4.4, 8, 6)), add(head, (s * 5.2, -1, 8.4)), 5., 4.8, y, 101 + (s > 0), 'hueso', 1.6)
        R.cap(add(head, (s * 5.2, -1, 8.4)), add(head, (s * 2.2, -12.5, 9.5)), 4.8, 1.2, y, 101 + (s > 0), 'hueso', 1.6)
        R.cap(add(head, (s * 1.8, 1.0, 13.4)), add(head, (s * 8.8, 4.6, 10.6)), 2.5, 1.5, y, 104, 'maw', 2.4)
        if P['eye'] > .2: R.cap(add(head, (s * 2.8, 1.5, 15)), add(head, (s * 7.4, 3.8, 12.8)), 1.55 * P['eye'], 1. * P['eye'], y, 105, hot, 4.)
        R.cap(add(head, (s * 9, -2, 6)), add(head, (s * 13, -12, 6)), 2.6, .6, y, 106, 'cuerno', 1.2)
        horn = [add(head, v) for v in ((s * 7, 8, 1), (s * 19, 13, -1), (s * 27, 25, -2), (s * 27.5, 40, -2), (s * 20, 53, -1), (s * 8.5, 60, 0))]
        for (p, q), r0, r1 in zip(zip(horn, horn[1:]), (6.4, 6., 5.2, 4.2, 2.9), (6., 5.2, 4.2, 2.9, .5)): R.cap(p, q, r0, r1, y, 107 + (s > 0), 'cuerno', .9)
        for u, r in ((1, 6.6), (2, 5.8), (3, 4.8)): 
            d = np.subtract(horn[u + 1], horn[u]); d = d / np.linalg.norm(d); R.cap(horn[u], add(horn[u], d, 1.5), r, r, y, 109 + (s > 0) * 20, 'oro', 1.)
    for j in (-1, 0, 1): R.cap(add(head, (j * 4.6, 9, 7)), add(head, (j * 7.5, 18 - 3 * abs(j), 5)), 2.4, .5, y, 130 + j, 'hueso', 2.)
    R.ell(add(head, (0, -7.5 - .4 * P['jaw'], 9)), (2.8, 1 + .7 * P['jaw'], 3), y, 103, hot if P['jaw'] > 1 else 'maw', 3.)
    return head, c


# --- posturas. cl: manos abiertas; jaw: boca; core: la grieta del pecho.
STILL = dict(lh=(55., 42., 24.), rh=(55., 42., 24.), ln=0., dy=0., jaw=0., eye=1., core=1., tw=0., cl=.5, hd=0., st=0., br=0.)
KEYS = dict(
    sleep=dict(dy=-27., ln=15., hd=-9., lh=(20., 13., 30.), rh=(20., 13., 30.), cl=.05, eye=0., core=.15),
    stun=dict(dy=-15., ln=15., hd=-7., lh=(40., 12., 26.), rh=(46., 14., 20.), cl=.2, eye=.5, core=.7, tw=.1),
    roar=dict(dy=6., ln=-9., hd=4., lh=(60., 90., 6.), rh=(60., 90., 6.), cl=1., jaw=7., eye=1.5, core=1.6),
    curl=dict(dy=-13., ln=16., hd=-8., lh=(17., 58., 30.), rh=(17., 58., 30.), cl=.1, eye=.5, core=1.3),
    burst=dict(dy=9., ln=-11., hd=5., lh=(66., 78., 0.), rh=(66., 78., 0.), cl=1.1, jaw=8., eye=1.7, core=2.),
    die1=dict(dy=-3., ln=-9., hd=4., lh=(50., 74., 10.), rh=(58., 58., 4.), cl=.8, jaw=5., eye=1.3, core=1.6),
    die2=dict(dy=-22., ln=13., hd=-4., lh=(33., 11., 28.), rh=(24., 46., 28.), cl=.3, jaw=3., eye=.8, core=1.5),
    die3=dict(dy=-39., ln=22., hd=-11., lh=(44., 7., 28.), rh=(42., 7., 32.), cl=.1, eye=0., core=.3))
ACTS = dict(
    a=('Garras del ocaso', dict(ln=-5., tw=.35, rh=(60., 80., -8.), lh=(44., 38., 30.), cl=1., eye=1.5, core=1.3), dict(ln=13., tw=-.45, dy=-5., rh=(12., 36., 50.), lh=(56., 46., -4.), cl=.9, jaw=4., eye=1.6, core=1.5),
       dict(ln=8., tw=-.2, dy=-3., rh=(26., 24., 38.), lh=(54., 36., 10.), cl=.4, eye=.7, core=.8)),
    b=('Puño de la última hora', dict(dy=6., ln=-10., rh=(22., 108., 6.), lh=(22., 108., 6.), cl=.05, eye=1.6, core=1.6), dict(dy=-13., ln=18., hd=-4., rh=(18., 10., 42.), lh=(18., 10., 42.), cl=.05, jaw=6., eye=1.6, core=1.8),
       dict(dy=-10., ln=13., hd=-5., rh=(24., 11., 36.), lh=(24., 11., 36.), cl=.1, eye=.6, core=.8)),
    c=('Medias lunas', dict(dy=3., ln=-4., rh=(30., 66., 30.), lh=(30., 66., 30.), cl=.7, eye=1.5, core=1.5), dict(dy=1., ln=8., rh=(60., 62., 30.), lh=(60., 62., 30.), cl=1.1, jaw=4., eye=1.6, core=1.5),
       dict(ln=5., rh=(50., 40., 26.), lh=(50., 40., 26.), cl=.4, eye=.7, core=.8)),
    d=('Sierpes', dict(dy=-8., ln=12., hd=-3., rh=(48., 12., 30.), lh=(48., 12., 30.), cl=.2, eye=1.4, core=1.5), dict(dy=5., ln=-6., hd=3., rh=(52., 76., 20.), lh=(52., 76., 20.), cl=1.1, jaw=6., eye=1.7, core=1.7),
       dict(ln=4., rh=(54., 44., 22.), lh=(54., 44., 22.), eye=.7, core=.8)),
    e=('Último Mediodía', dict(dy=10., ln=-8., hd=5., rh=(40., 112., -4.), lh=(40., 112., -4.), cl=1.1, jaw=5., eye=1.7, core=1.9), dict(dy=2., ln=9., hd=-2., rh=(70., 54., 16.), lh=(70., 54., 16.), cl=1.1, jaw=9., eye=1.8, core=2.2),
       dict(dy=-10., ln=12., hd=-6., rh=(44., 16., 26.), lh=(44., 16., 26.), cl=.2, eye=.4, core=.6)))
