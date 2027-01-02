"""Naerun, el que Carga los Nombres: alas de rama y jirones del Velo, careta de barro y los nombres de los muertos por todo el cuerpo."""
import math

import numpy as np

import build_characters as B
import creature as E
import figure as F

TAU, sin, cos, pi, add = math.tau, math.sin, math.cos, math.pi, B.add
MAT = dict(limo='#0f2230 #1d3c48 #33606a #7fb0a8 #091522',
           rosa='#c83a8c #ff6fb4 #ffb6dc #fff2fa #6a1a58',
           rama='#1a1420 #32252f #553f45 #94786c #0f0b15',
           asta='#4a4038 #7d6c58 #b8a482 #f0e2bc #2a2228',
           crin='#6c7f8a #a3b7b8 #d8e6de #ffffff #3a4854',
           trapo='#1e1c2c #36304a #57496a #8d7a9a #12101c',
           tablilla='#4a2c2a #7a4c38 #b07c50 #e8bd84 #2a1820',
           velo1='#2a2044 #4a3468 #7a5494 #c49ad0 #181230',
           velo2='#4c2a5c #8a4886 #cc7cb0 #ffd0ea #2c1640',
           barro='#0c0a16 #17142a #2a2444 #6a4c8a #06050c')
INKS = {k: 'na_' + k for k in MAT}
F.MAT.update({INKS[k]: [F.hx(c) for c in v.split()] for k, v in MAT.items()})
F.NAMES[:] = list(F.MAT)


def draw(R, y, P, a):
    R.swap = INKS
    y += P['tw']
    st, br = P['st'], sin(a) * (P['br'] + P['st'])
    glow, dos = P['core'] * (1 + .12 * br), False
    if st:
        P = {**P, **{k: add(P[k], (0, 7 * max(0, sin(a + q)) * st, 11 * cos(a + q) * st)) for k, q in (('lf', 0), ('rf', pi), ('lk', .2), ('rk', pi + .2))}}
    hip = (0, 46 + P['dy'], -3); c = (0, 79 + P['dy'] * 1.1 - abs(P['ln']) * .18 + 1.2 * br, P['ln'] * 1.05)
    # --- piernas de chivo: muslo ancho, caña fina, pezuña; una falda de tablillas
    for i, s in enumerate((1, -1)):
        f, k = (P['rf'], P['rk']) if s > 0 else (P['lf'], P['lk'])
        R.cap(add(hip, (s * 8, 0, 0)), k, 11., 7.6, y, 7 + i, 'limo', .1); ank = (f[0], f[1] + 9, f[2] - 7)
        R.cap(k, ank, 7.6, 4.8, y, 9 + i, 'limo', .3); R.ell(add(k, (0, 1, 3)), (7.6, 7.4, 6), y, 19 + i, 'rama', .9); R.cap(ank, add(f, (0, 2, 3)), 5.6, 6.2, y, 11 + i, 'limo', .5); R.ell(add(f, (0, 0, 5)), (9.6, 6, 10), y, 13 + i, 'rama', .7)
        for j in range(3): R.cap(add(ank, (-4 + 4 * j, 5, 2)), add(ank, (-6 + 6 * j, -3, 4)), 2.6, .6, y, 15 + i, 'trapo', 1.)
    for j in range(7):                                                      # faldón roto
        t = (j - 3) / 3; w = 1.8 * sin(a - 1 + j); p = add(hip, (t * 13, 1, 11 - 4 * abs(t))); q = (t * 17 + w, max(6, hip[1] - 27 - 5 * (j % 2)), p[2] + 9)
        R.cap(p, q, 5., 4.2, y, 48 + j % 2, 'trapo', .7); R.cap(q, (q[0] + w, max(0, q[1] - 9), q[2] + 1), 4.2, .7, y, 48 + j % 2, 'trapo', .7)
    # --- alas: ramas muertas y, entre ellas, jirones del Velo
    for i, s in enumerate((1, -1)):
        o, u = P['al'], P['up']; base = add(c, (s * 9, 8, -11)); fl = 3.5 * sin(a - .7)
        el = add(c, (s * (20 + 30 * o), 30 + 12 * u + fl, -18)); wr = add(c, (s * (22 + 62 * o), 44 + 34 * u + fl * 1.6, -20))
        R.cap(base, el, 6.4, 4.6, y, 130 + i, 'rama', .5); R.cap(el, wr, 4.8, 3.4, y, 130 + i, 'rama', .5)
        R.cap(wr, add(wr, (s * 3, 15, -1)), 3., .5, y, 132 + i, 'asta', .8); R.cap(wr, add(wr, (-s * 8, 9, 0)), 2.4, .5, y, 132 + i, 'asta', .8)
        tip = [add(c, (s * x, h + fl * q, -22)) for x, h, q in ((26 + 96 * o, 24 + 46 * u, 2.2), (24 + 88 * o, -12 + 32 * u, 2.), (18 + 68 * o, -38 + 20 * u, 1.6), (12 + 40 * o, -50 + 12 * u, 1.))]
        root = [wr, wr, wr, el]; fing = []
        for j, (r0, t) in enumerate(zip(root, tip)):
            m = add(B.mix(r0, t, .5), (s * (7 - 2 * j), 5, -1)); q = [r0, m, t]
            R.cap(r0, m, 2.9, 2.1, y, 134 + i, 'rama', 1.6); R.cap(m, t, 2.1, .5, y, 134 + i, 'rama', 1.6); fing.append(q)
            R.cap(m, add(m, (s * 5, 6, 0)), 1.5, .4, y, 134 + i, 'rama', 1.6)
        fing.append([base, add(base, (s * 6, -18, -3)), add(c, (s * 12, -44, -14))])
        pt = lambda q, t: [(1 - t) ** 2 * q[0][n] + 2 * t * (1 - t) * q[1][n] + t * t * q[2][n] for n in range(3)]
        for j in range(4):
            A, Z = fing[j], fing[j + 1]
            for ii in range(44):
                v = ii / 43
                for jj in range(26):
                    w = jj / 25; lim = 1 - .30 * sin(pi * w) - .10 * abs(sin(w * 14 + j * 2 + s))
                    if v > lim: continue
                    hole = sin(v * 11 + j * 3.1) * sin(w * 9 + j * 1.7 + v * 4)
                    if hole > .80 and v > .35: continue
                    p = B.mix(pt(A, v), pt(Z, v), w); edge = v > lim - .07 or (hole > .68 and v > .35)
                    R.ell(add(p, (0, -1.5 * sin(pi * w), -3 - 3 * sin(pi * w))), (2.5, 2.5, 1.3), y, 140 + j + 5 * i, 'rosa' if edge and (dos or glow > 1.25) else 'velo2' if edge or v > .72 else 'velo1', -1. + .6 * abs(w - .5))
    # --- cadera: cinto y tablillas con nombres
    R.ell(add(hip, (0, 4, 1)), (16.5, 5.4, 12), y, 52, 'rama', 1.)
    for i in range(15):
        t = (i + .5) / 15 * TAU; p = add(hip, (16 * cos(t), 2, 12.5 * sin(t))); w = 1.6 * sin(a + i * 1.3); L = 9 + 6 * (i % 3)
        q = add(p, (3.5 * cos(t) + w, -L, 4 * sin(t))); R.cap(p, q, .9, .9, y, 54, 'rama', 1.6)
        R.cap(q, add(q, (w * .4, -7, .6)), 3.1, 3.1, y, 56 + i % 2, 'tablilla', 1.8); R.cap(add(q, (-1.2, -2, 3)), add(q, (1.2, -2, 3)), .8, .8, y, 58, 'rosa' if (i * 7) % 3 == 0 else 'barro', 3.); R.cap(add(q, (-1., -5, 3.2)), add(q, (.8, -5, 3.2)), .8, .8, y, 58, 'barro', 3.)
    # --- torso encorvado, ancho de espalda
    R.cap(hip, add(c, (0, -7, 0)), 12.5, 14, y, 4, 'limo'); 
    for h, w in ((.28, 5.6), (.5, 6.2), (.7, 6.4)):
        for s in (-1, 1): R.ell(add(B.mix(hip, c, h), (s * 5, 0, 10.5)), (w, 4, 3.8), y, 60 + (s > 0), 'limo', .8)
    R.ell(add(c, (0, 3, -2)), (28 + .8 * br, 15, 16), y, 3, 'limo')
    for s in (-1, 1):
        R.ell(add(c, (s * 11, 1, 10)), (12, 9, 7.8), y, 62 + (s > 0), 'limo', .8); R.cap(add(c, (s * 24, 9, 0)), add(c, (s * 6, 17, 1)), 8.6, 7.4, y, 64, 'limo', .3)
    for s in (-1, 1):                                                       # los nombres: renglones cortos, no dibujos
        for r in range(4):
            for q in range(3 - r // 3):
                x0 = 5.5 + q * 6 + (r % 2) * 1.5; R.cap(add(c, (s * x0, 6 - r * 3.7, 19.5 - q * 1.8 - r * .2)), add(c, (s * (x0 + 2.6 + (q + r) % 2 * 1.2), 6.3 - r * 3.7, 19. - q * 1.9 - r * .2)), .85, .85, y, 66, 'rosa', 3.2)
    R.cap(add(c, (0, 10, 18)), add(B.mix(hip, c, .15), (0, 0, 14.5)), .9, .6, y, 66, 'rosa', 3.)
    hands = []
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']; sh = add(c, (s * 29, 6, 0)); hand = (s * x, h + .8 * br * (h > 12), z); e, hand = F.bend(sh, hand, 27, 27, (s * 1., -.1, -.5)); hands.append(hand)
        R.ell(sh, (12.5, 12, 12.5), y, 5 + i, 'limo', .5); R.cap(sh, e, 10.2, 7.8, y, 5 + i, 'limo', .3); R.cap(e, hand, 8.8, 6.4, y, 70 + i, 'limo', .4)
        for q in range(4): w = F.part_of(sh, e, .15 + q * .2); R.cap(add(w, (s * -2.5, 0, 9.4)), add(w, (s * (1.5 + q % 2), .6, 9.4)), .85, .85, y, 67, 'rosa', 2.6)
        for q in (.45, .62): w = F.part_of(e, hand, q); R.cap(w, F.part_of(e, hand, q + .06), 8.6, 8.4, y, 72 + i, 'rama', .5)
        for j in range(3): R.cap(add(F.part_of(e, hand, .1 + j * .1), (s * 4, 0, -4)), add(F.part_of(e, hand, .0 + j * .1), (s * 12, 5, -9)), 2.6, .5, y, 74 + i, 'rama', .7)
        R.ell(hand, (8.6, 7.8, 7.8), y, 76 + i, 'limo', .8); g0 = P['mano']; up = 1 if h > 45 else -1
        for j in range(4):
            g = (j - 1.5) * .44; k1 = add(hand, (sin(g) * 10.5, up * cos(g) * (4 + 4 * g0), 5)); k2 = add(k1, (sin(g) * 6, up * (1 + 8 * g0), 4 - 2 * g0)); R.cap(k1, k2, 3.5, 2.8, y, 78 + j + 5 * i, 'limo', 1.1)
            if g0 > .25: R.cap(k2, add(k2, (sin(g) * 3, up * 10 * g0, 2)), 2.7, .5, y, 88 + j + 5 * i, 'asta', 1.3)
    # --- cabeza: careta lisa de barro negro con una sola rendija; crin y cuernos de carnero con ofrendas
    hd = add(c, (0, 17 + P['hd'] + .5 * br, 13 + P['ln'] * .28)); R.cap(add(c, (0, 9, 4)), hd, 9.5, 8, y, 15, 'limo', .2); R.ell(hd, (11, 12, 10), y, 1, 'barro', .6)
    R.cap(add(hd, (0, 5, 4.5)), add(hd, (0, -14, 8)), 9.4, 3.4, y, 101, 'barro', 1.5)
    e_ = P['eye']
    R.cap(add(hd, (0, 7, 12)), add(hd, (0, -7, 12.4)), .8, .6, y, 105, 'rosa', 4.); R.ell(add(hd, (0, .6, 12.6)), (.9 + 1.9 * e_, 1.6 + 2.6 * e_, 1.4), y, 105, 'rosa', 4.)
    if e_ > .9: R.ell(add(hd, (0, .6, 14.6)), (.9, 3., .8), y, 106, 'barro', 6.)
    for j in range(5):                                                      # astillas de la careta, como una corona baja
        R.cap(add(hd, ((j - 2) * 3.6, 8 - abs(j - 2), 6)), add(hd, ((j - 2) * 5.5, 17 - 3 * abs(j - 2), 4)), 2.6, .5, y, 107, 'barro', 1.4)
    for s in (-1, 1):                                                       # crin: mechones finos que caen por detrás de los hombros
        for j in range(4):
            w = 2.4 * sin(a - 1 + j * .9); x = 8 + j * 3.4; L = 30 + 11 * (j % 3)
            pts = [add(hd, v) for v in ((s * (3 + j), 8, -5), (s * (x + 2), 3, -7 + j), (s * (x + 6) + w * .5, -12, -2 + 2 * j), (s * (x + 5) + w, -L, 4 + 2 * j))]; E.tube(R, y, pts, (3., 3.1, 2.4, .4), 110 + j % 3, 'crin', -.4 + .3 * (j % 2))
    for s in (-1, 1):
        h = [add(hd, v) for v in ((s * 6, 8, 1), (s * 17, 19, -4), (s * 31, 20, -4), (s * 39, 9, 0), (s * 36, -4, 5), (s * 27, -6, 8), (s * 23, 1, 9))]
        for n, (p, q) in enumerate(zip(h, h[1:])):
            r0, r1 = (6.4, 6.4, 6, 5.2, 4, 2.6, .6)[n:n + 2]; R.cap(p, q, r0, r1, y, 120 + (s > 0), 'asta', .9)
            if n < 5:
                for u_ in (.12, .45, .78): d = B.mix(p, q, u_); v_ = np.subtract(q, p) / np.linalg.norm(np.subtract(q, p)); R.cap(d, add(d, v_, .1), r0 + (r1 - r0) * u_ + .42, r0 + (r1 - r0) * u_ + .42, y, 122 + (s > 0) + 2 * (int(u_ * 9) % 2), 'rama', .55)
        for j, L in ((2, 9), (3, 15)): q = add(h[j], (s * 1 + 1.5 * sin(a + j), -7 - L, 1)); R.cap(h[j], q, .8, .8, y, 126, 'rama', .8); R.cap(q, add(q, (0, -6, 0)), 2.9, 2.9, y, 127, 'tablilla', 1.5); R.cap(add(q, (-1, -3, 3)), add(q, (1, -3, 3)), .8, .8, y, 128, 'rosa', 3.)
    return hd, c


# --- posturas. lf/rf, lk/rk: pies y rodillas; al: cuánto se abren las alas; up: cuánto suben; mano: garras.
STILL = dict(dy=0., ln=8., hd=0., lh=(42., 34., 22.), rh=(42., 34., 22.), lf=(-23., 4., -3.), rf=(23., 4., 5.), lk=(-21., 27., 11.), rk=(21., 27., 14.), al=.62, up=.25, eye=1., core=1., tw=0., mano=.6, st=0., br=0.)
DOWN = dict(lf=(-15., 4., -26.), rf=(17., 4., 13.), lk=(-17., 6., 2.), rk=(20., 33., 20.))
AIR = dict(lf=(-15., 17., -16.), rf=(17., 20., -12.), lk=(-19., 32., 7.), rk=(20., 36., 9.))
KEYS = dict(
    sleep=dict(DOWN, dy=-27., ln=19., hd=-7., lh=(25., 7., 36.), rh=(21., 31., 29.), al=.34, up=.0, eye=.2, core=.5, mano=0.),
    stun=dict(DOWN, dy=-22., ln=15., hd=-5., lh=(32., 8., 30.), rh=(34., 12., 26.), al=.5, up=-.1, eye=.5, core=.7, mano=.2),
    roar=dict(dy=5., ln=-7., hd=5., lh=(56., 68., 12.), rh=(56., 68., 12.), al=1.05, up=1., eye=1.7, core=1.7, mano=1.),
    curl=dict(dy=-13., ln=17., hd=-6., lh=(14., 48., 34.), rh=(14., 48., 34.), al=.26, up=.5, eye=.5, core=1.2, mano=.1),
    burst=dict(AIR, dy=14., ln=-9., hd=5., lh=(58., 66., 8.), rh=(58., 66., 8.), al=1.1, up=1.15, eye=1.8, core=1.9, mano=1.),
    die1=dict(dy=-3., ln=-8., hd=4., lh=(50., 58., 14.), rh=(40., 70., 12.), al=.9, up=.7, eye=1.4, core=1.6, mano=1.),
    die2=dict(DOWN, dy=-25., ln=14., hd=-3., lh=(28., 8., 32.), rh=(20., 44., 28.), al=.7, up=-.1, eye=.9, core=1.4, mano=.3),
    die3=dict(DOWN, dy=-33., ln=25., hd=-10., lh=(38., 6., 34.), rh=(36., 6., 38.), al=.85, up=-.55, eye=0., core=.3, mano=.1))
ACTS = dict(
    a=('Zarpazo', dict(ln=-2., tw=.38, rh=(54., 70., -8.), lh=(40., 34., 28.), al=.8, up=.6, mano=1., eye=1.5, core=1.2), dict(dy=-7., ln=18., tw=-.42, rh=(10., 30., 50.), lh=(48., 40., 0.), al=.9, up=.4, mano=1., eye=1.6, core=1.3),
       dict(dy=-5., ln=14., tw=-.2, rh=(24., 16., 38.), lh=(44., 30., 14.), al=.5, up=.1, mano=.5, eye=.7, core=.9)),
    b=('Campanada', dict(dy=7., ln=-9., hd=3., rh=(20., 100., 2.), lh=(20., 100., 2.), al=1., up=1.1, mano=.1, eye=1.6, core=1.5), dict(dy=-15., ln=20., hd=-5., rh=(16., 9., 42.), lh=(16., 9., 42.), al=.7, up=.1, mano=.1, eye=1.6, core=1.7),
       dict(dy=-13., ln=17., hd=-6., rh=(22., 9., 38.), lh=(22., 9., 38.), al=.5, up=-.1, mano=.2, eye=.6, core=.8)),
    c=('Los nombres', dict(dy=2., ln=1., hd=-3., rh=(16., 50., 36.), lh=(16., 50., 36.), al=.5, up=.5, mano=.4, eye=1.4, core=1.8), dict(dy=3., ln=3., hd=3., rh=(58., 52., 24.), lh=(58., 52., 24.), al=1.05, up=.8, mano=1., eye=1.7, core=1.8),
       dict(ln=11., rh=(46., 30., 24.), lh=(46., 30., 24.), al=.6, up=.1, mano=.4, eye=.7, core=.8)),
    d=('Picado', dict(AIR, dy=24., ln=-3., hd=3., rh=(44., 84., 8.), lh=(44., 84., 8.), al=1.08, up=1.2, mano=1., eye=1.6, core=1.5), dict(DOWN, dy=-17., ln=21., hd=-3., rh=(28., 12., 44.), lh=(28., 12., 44.), al=1., up=.5, mano=1., eye=1.7, core=1.6),
       dict(DOWN, dy=-19., ln=17., hd=-5., rh=(28., 9., 38.), lh=(28., 9., 38.), al=.6, up=.0, mano=.3, eye=.6, core=.8), dict(AIR, dy=12., ln=18., rh=(36., 66., 26.), lh=(36., 66., 26.), al=.55, up=1.25, mano=1., eye=1.7, core=1.6)),
    e=('Lamento', dict(dy=-6., ln=13., hd=-5., rh=(18., 58., 30.), lh=(18., 58., 30.), al=.3, up=.7, mano=.3, eye=1.4, core=1.7), dict(dy=6., ln=-9., hd=6., rh=(56., 58., 4.), lh=(56., 58., 4.), al=1.12, up=.9, mano=1., eye=1.9, core=2.),
       dict(ln=10., rh=(44., 30., 22.), lh=(44., 30., 22.), al=.6, up=.1, mano=.4, eye=.6, core=.8)))
