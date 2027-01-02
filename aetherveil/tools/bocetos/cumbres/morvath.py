"""Boceto del jefe del tercer mapa, Cumbres Escarchadas: Morvath, el carcelero que juró que nadie moriría solo.
Cosió a su pueblo a su propio cuerpo. Siguen despiertos."""
import os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', d) for d in ('eclipse_y_pantano', 'ekkarion')]
import escena_base  # noqa: F401  (rutas)
from jefe import *
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    hierro='#14161f #232733 #3c4252 #7c869a #090a10', hierro2='#1c1a22 #322e3a #4e4858 #8e8698 #0c0a10', filo='#4a4e5c #78808e #b0b8c2 #f0f4f6 #23262f', oxido='#3a1a1a #5c2a24 #84443a #b87458 #200e10',
    piel='#5a5c66 #8a8c90 #bab8b2 #e6e0d2 #32333c', carne='#4a0c1a #7c1626 #b02c38 #e06a60 #26060e', fauce='#14040a #2c0812 #560e1c #98202e #080204', brasa2='#c01c2c #ff3a3c #ff8a68 #ffecd0 #600a1a',
    piel_lobo='#1e2028 #34363f #54565f #8c8c92 #101116', hueso2='#7c6c5c #b4a48c #ded0b4 #fff8e4 #40362e', hilo='#6c1020 #a41e30 #d8404a #ff9a88 #36060f', hielo='#3a6a8c #6aa6c4 #aadcec #f4ffff #1e3c58').items()}); F.NAMES[:] = list(F.MAT)
NA, PA, KA = 620, 520, 1.5
DORMIDO = dict(dy=-28., ln=18., hd=-8., lh=(46., 11., 30.), rh=(46., 11., 30.), m=0., eye=0., tw=0., boca=0.)
EN_PIE = dict(dy=0., ln=5., hd=0., lh=(62., 26., 22.), rh=(62., 26., 22.), m=0., eye=1., tw=0., boca=0.)
TIRA = {**EN_PIE, 'rh': (54., 132., -6.), 'lh': (54., 32., 34.), 'ln': -4.}
GOLPE_ = {**EN_PIE, 'rh': (14., 12., 60.), 'lh': (60., 30., 10.), 'ln': 20., 'dy': -8.}
ENCOGE = {**EN_PIE, 'lh': (18., 66., 46.), 'rh': (18., 66., 46.), 'ln': 18., 'dy': -14., 'hd': -8., 'eye': 1.6}
ROTO = {**EN_PIE, 'lh': (84., 48., 26.), 'rh': (84., 48., 26.), 'm': 1., 'ln': -3., 'hd': 7., 'eye': 2., 'boca': 1., 'dy': 7.}
CIERRA = {**ROTO, 'lh': (34., 40., 58.), 'rh': (34., 40., 58.), 'm': .9, 'boca': .4, 'ln': 16.}


def cadena(R, y, a, b, part, n=7, cae=6., r=1.9):
    for i in range(n):
        u = i / (n - 1); p = add3(B.mix(a, b, u), (0, -cae * sin(pi * u), 0)); R.ell(p, (r * (1.25 if i % 2 else .75), r, r * (.75 if i % 2 else 1.25)), y, part + i % 2, 'filo', 2.)


add3 = lambda p, q: tuple(p[i] + q[i] for i in range(3))


def morvath(P, a, t=0.):
    F.FOOT = float(PA); R = E.Raster(NA, KA); y = P['tw']; add = B.add; m = P['m']; br = sin(a); bo = P['boca']
    c = (0, 66 + 20 * m + P['dy'] + 1.2 * br, P['ln'] * .8); hip = (0, c[1] - 30, 0)
    for i, s in enumerate((1, -1)):                                             # grebas de hierro
        foot = (s * 25, 6, 5 + 4 * s); knee = (s * 25, max(13, hip[1] * .58), 9); R.cap((s * 18, max(12, hip[1]), 0), knee, 14, 11, y, 7 + i, 'carne', .1)
        R.cap(knee, add(foot, (0, 4, -2)), 11, 11.5, y, 9 + i, 'hierro', .5); R.ell(add(knee, (0, 2, 5)), (10.5, 10, 7), y, 11 + i, 'hierro2', 1.2); E.spike(R, y, add(knee, (0, 3, 9)), add(knee, (0, 8, 20)), 3.6, 13 + i, 'filo', 1.4)
        R.ell(add(foot, (0, -1, 8)), (13, 6.4, 14), y, 15 + i, 'hierro', .8); R.cap(add(foot, (-11, 5, 4)), add(foot, (11, 5, 4)), 2, 2, y, 17 + i, 'filo', 1.2)
    if m > .03:                                                                # lo que le nace por la espalda
        for j in range(11):
            if j == 5: continue
            g = (j - 5) * .33; L = (30 + 24 * (j % 2)) * m; p = add(c, (sin(g) * 32, 24 * cos(g), -20)); E.spike(R, y, p, add(p, (sin(g) * L * 1.15, cos(g) * L + 8 * m, -6)), 6 * m + .5, 20 + j, 'hueso2', -1.)
        for j, (ax, ay, hx_, hy, sz) in enumerate(((26, 30, 96, 96, 1.25), (36, 14, 130, 36, 1.3), (16, 38, 46, 130, 1.15), (40, -6, 108, -24, 1.05))):
            for s in (-1, 1):
                sw = a * (1. if j % 2 else -1) + j * 1.3 + (s > 0) * .8; sh = add(c, (s * ax, ay, -10))
                hand = add(c, (s * (ax + (hx_ - ax) * m + 5 * sin(sw) * m), ay + (hy - ay) * m + 6 * cos(sw) * m, -6 + 20 * m)); L = np.linalg.norm(np.subtract(hand, sh)) * .57 + 1
                e, hand = F.bend(sh, hand, L, L, (s * .4, 1. if j != 3 else -.4, -.6)); pt = 30 + j * 8 + (s > 0) * 4
                R.cap(sh, e, 8 * sz * m + 1, 4.6 * sz * m + .6, y, pt, 'carne', .2); R.cap(F.part_of(sh, e, .25), F.part_of(sh, e, .9), 2.2 * sz * m, 1.4 * sz * m, y, pt, 'brasa2', -2.)
                R.cap(F.part_of(sh, e, .82), F.part_of(e, hand, .12), 4.9 * sz * m + .5, 4.9 * sz * m + .5, y, pt + 1, 'piel', .4); R.cap(e, hand, 4.8 * sz * m + .6, 3.2 * sz * m + .5, y, pt + 1, 'piel', .4)
                q = F.part_of(e, hand, .74); q2 = F.part_of(e, hand, .88); R.cap(q, q2, 5.4 * sz * m, 5.4 * sz * m, y, pt + 2, 'hierro2', .8)   # grillete con su cadena rota
                if m > .6: cadena(R, y, q, add(q, (4 * sin(a + j), -19 * m, 3)), pt + 2, 6, 0, 1.5)
                d = np.subtract(hand, e); d = d / (np.linalg.norm(d) + 1e-6); n = np.array((-d[1], d[0], 0)); R.ell(hand, (5.6 * sz * m,) * 3, y, pt + 1, 'piel', .8)
                for f in range(4): k = add(hand, d * 4 * m + n * (f - 1.5) * 4.2 * m); k2 = add(k, d * 11 * sz * m + n * (f - 1.5) * 3 * m); R.cap(k, k2, 2.1 * m + .2, 1.5 * m + .2, y, pt + 1, 'piel', 1.); R.cap(k2, add(k2, d * 8 * m + np.array((0, -3, 5)) * m), 1.6 * m + .2, .3, y, pt + 2, 'carne', 1.2)
    # --- cuerpo: carne dentro, hierro fuera
    R.ell(c, (42, 41, 31), y, 3, 'carne', 0); R.ell(add(c, (0, 24, -2)), (41, 21, 26), y, 3, 'carne', 0)
    for s in (-1, 1):                                                           # costados: lamas superpuestas; entre ellas asoma lo de dentro
        for j in range(4): R.ell(add(c, (s * 27, 15 - j * 14, 3)), (20 - j * 1.1, 6.4, 26), y, 60 + j + 6 * (s > 0), 'hierro' if j % 2 else 'hierro2', .9); R.cap(add(c, (s * 14, 10.4 - j * 14, 27)), add(c, (s * 42, 10.8 - j * 14, 13)), 1.2, 1., y, 72, 'filo', 2.6)
    R.ell(add(hip, (0, 2, 0)), (34, 7, 27), y, 74, 'hierro2', 1.2); R.cap(add(hip, (-27, 2, 17)), add(hip, (27, 2, 17)), 3, 3, y, 75, 'filo', 1.)
    for j in range(5): x = (j - 2) * 12; E.spike(R, y, add(hip, (x, 0, 24 - abs(x) * .3)), add(hip, (x * 1.15, -21 - 5 * (j % 2), 28 - abs(x) * .3)), 7.4, 76 + j, 'hierro' if j % 2 else 'piel_lobo', 1.2)
    # --- el peto son las dos puertas de su cárcel: cerradas con cuerda; al romperse, una doncella de hierro
    z0 = c[2] + 30; w0 = 19; ab = bo * (1 + .06 * sin(a * 2)); ho = 37; yc = c[1] + 1
    if bo > .04:
        for i in range(27):
            u = i / 26; w = (w0 + 6) * sin(math.pi * (u * .9 + .05)) ** .5; yy_ = yc - ho + 2 * ho * u; zz = z0 - 6 * (2 * u - 1) ** 2
            R.ell((0, yy_, zz), (w, 2.7, 3), y, 81, 'fauce', 2.2)
            if i % 2: R.ell((3 * sin(i * 1.9 + a), yy_, zz + 2.4), (w * .42, 2.1, 2.4), y, 82 + i % 4, 'carne', 2.6)
        R.ell((0, yc + 8, zz + 5), (7.6 * (1 + .14 * sin(a * 3)), 9 * (1 + .14 * sin(a * 3)), 5), y, 87, 'brasa2', 4.)                  # lo único que sigue caliente
        for i in range(6):
            u = (i + .9) / 7; w = (w0 + 6) * sin(math.pi * u) ** .5; yy_ = yc - ho + 2 * ho * u; zz = z0 - 6 * (2 * u - 1) ** 2
            for s in (-1, 1): R.cap((s * w, yy_ + 2, zz + 1), (s * w * .72, yy_, zz + 9), 2.7, 2., y, 88 + i % 2, 'hueso2', 3.2); R.cap((s * w * .72, yy_, zz + 9), (s * w * .36, yy_ - 4, zz + 10), 2., .3, y, 88 + i % 2, 'hueso2', 3.2)
    an = 2.45 * bo                                                             # ángulo de las hojas
    for s in (-1, 1):
        gozne = (s * (w0 + 5), yc, z0 - 7)
        for i in range(30):
            u = i / 29; hh = ho * (1 - .10 * (2 * u - 1) ** 4)
            for j in range(9):
                v = j / 8; larg = (w0 + 5) * (1 - .16 * (2 * u - 1) ** 4); dx = -cos(an) * larg * v; dz = sin(an) * larg * v * .8 + 4.5 * sin(v * 1.57) * (1 - bo) - 5 * (2 * u - 1) ** 2
                borde = u < .05 or u > .95 or v > .92; rem = (i in (4, 14, 25)) and j in (2, 6); ver = (j in (4,) and 5 < i < 24)
                R.ell((gozne[0] + s * dx * 1., yc - hh + 2 * hh * u, gozne[2] + 9 + dz), ((2., 1.9, 1.6) if borde or rem else (4.2, 4.2, 1.7)), y, 92 + (s > 0) + 2 * (borde or rem), 'filo' if borde or rem else 'hierro2' if ver else 'hierro', 3.4 if not borde else 3.7)
        if bo > .3:                                                            # pinchos por dentro, mojados
            for i in range(5):
                for v in (.45, .85): q = (gozne[0] - s * cos(an) * (w0 + 4) * v, yc - 27 + i * 13.5, gozne[2] + 11 + sin(an) * (w0 + 4) * v * .8); E.spike(R, y, q, add(q, (-s * 9 * bo, 1, 7)), 2.7, 97 + (s > 0), 'carne' if (i + (v > .5)) % 3 else 'filo', 4.2)
        for h in (-24, 24): R.ell((gozne[0] + s * 1, yc + h, gozne[2] + 10), (3.6, 4.6, 3.6), y, 99, 'oxido', 4.)
    if bo < .5:
        k = 1 - 2 * bo
        for i in range(6):
            yy_ = yc - 27 + i * 11; zz = z0 + 9 - 4 * ((i - 2.5) / 2.5) ** 2
            for s in (-1, 1): R.cap((-s * 8, yy_ - 3.4, zz), (s * 8, yy_ + 3.4, zz), 1.7 * k + .2, 1.7 * k + .2, y, 100 + (s > 0), 'hilo', 5.5); R.ell((s * 8.6, yy_ - 3.4, zz), (2.3, 2.3, 1.6), y, 102, 'filo', 5.5)
    else:
        for i in range(6): s = 1 if i % 2 else -1; p = (s * 24, yc + 26 - i * 10, z0 + 4); E.tube(R, y, [p, add(p, (s * 7, -2, 4)), add(p, (s * (9 + 3 * sin(a + i)), -12, 5)), add(p, (s * (7 + 5 * sin(a + i)), -23, 4))], (1.6, 1.5, 1.4, .8), 103 + i, 'hilo', 5.)
    # --- hombreras: campanas de hierro con caras que empujan desde dentro y sangre helada
    for i, s in enumerate((1, -1)):
        o = add(c, (s * 42, 27, 0)); R.ell(o, (22, 16, 21), y, 110 + i, 'hierro', 1., keep=lambda p, q, r: q > -.25)
        for j in range(3): R.ell(add(o, (0, -3.5 - j * 6, 1)), (22.5 - j * .6, 3.6, 21.5), y, 112 + j + 4 * i, 'hierro2' if j % 2 else 'hierro', 1.4); R.ell(add(o, (0, -6 - j * 6, 1)), (22.8 - j * .6, 1.1, 21.8), y, 120, 'filo', 1.5)
        for j, (dx, dy, dz, L) in enumerate(((6, 13, 2, 24), (15, 8, 2, 20), (-4, 14, 2, 15))): p = add(o, (s * dx, dy, dz)); E.spike(R, y, p, add(p, (s * L * .55, L, -2)), 5, 121 + j, 'filo' if j else 'hueso2', 1.)
        for j in range(5): p = add(o, (s * (-12 + j * 7), -19, 14 - abs(j - 2) * 2)); E.spike(R, y, p, add(p, (0, -9 - 5 * (j % 2), 0)), 2.3, 125 + j, 'hilo' if j % 2 else 'hielo', 1.6)
        cara(R, y, add(o, (-s * 2, -1, 20)), 8.4, 130 + 3 * i, m * 1.3, a + i, t)
    R.ell(add(c, (0, 33, 1)), (31, 11, 22), y, 140, 'piel_lobo', 1.6)          # cuello de lobo
    for j in range(13): x = (j - 6) * 5; p = add(c, (x, 35 - abs(x) * .18, 20 - abs(x) * .3)); E.spike(R, y, p, add(p, (x * .25, -12 - 4 * (j % 2), 5)), 4.6, 141 + j % 3, 'piel_lobo', 2.4)
    for j, (x0, y0, x1, y1, r) in enumerate(((-20, 36, -40, 78, 11), (20, 36, 46, 70, 12), (-34, 26, -84, 60, 10), (34, 26, 86, 50, 9.5))):
        if m < .12: break
        w = 5 * sin(a * (1 if j % 2 else -1) + j * 2); p0, p1 = add(c, (x0, y0 - 4, -2)), add(c, (x0 + (x1 - x0) * m + w, y0 + (y1 - y0) * m, 12 * m)); q = add(B.mix(p0, p1, .5), (x0 * .3, -6, -4)); E.tube(R, y, [p0, q, p1], (6.5 * m, 4.2 * m, 3.4 * m), 150 + j * 5, 'carne', .4)
        for k in (.3, .5, .7, .88): w2 = add(B.mix(B.mix(p0, q, k), B.mix(q, p1, k), k), (0, 0, 0)); R.ell(w2, (5.2 * m, 1.3 * m, 5.2 * m), y, 151 + j * 5, 'hueso2', .9)
        cara(R, y, add(p1, (0, 2, 3)), r * m, 152 + j * 5, m * 1.5, a * 2 + j * 2, t)
    hands = []
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']; sh = add(c, (s * 44, 17, 2)); hand = (s * x, h + br, z); e, hand = F.bend(sh, hand, 35, 35, (s * 1., .1, -.5)); hands.append(hand)
        R.cap(sh, e, 12, 10, y, 180 + i, 'carne', .4); R.cap(F.part_of(sh, e, .45), e, 12.4, 11.4, y, 182 + i, 'hierro2', .6); R.ell(e, (12.6, 12, 12.6), y, 184 + i, 'hierro', .9); E.spike(R, y, add(e, (s * 8, 2, -2)), add(e, (s * 23, 9, -8)), 4.6, 186 + i, 'filo', 1.)
        R.cap(F.part_of(e, hand, .18), F.part_of(e, hand, .82), 12, 14, y, 188 + i, 'hierro', .8)
        for q in (.3, .55, .8): w = F.part_of(e, hand, q); R.cap(w, F.part_of(e, hand, q + .05), 12.6 + 2 * q, 12.8 + 2 * q, y, 190 + i, 'filo' if q > .7 else 'hierro2', .8) if q < .7 else R.cap(w, F.part_of(e, hand, q + .02), 14.4, 14.4, y, 191 + i, 'oxido', .9)
        R.ell(hand, (11.5, 10.5, 11), y, 192 + i, 'hierro2', 1.)
        for j in range(4): g = (j - 1.5) * 5.6; f = add(hand, (g, -2, 9)); k1 = add(f, (g * .25, -8 - 4 * m, 4)); R.cap(f, k1, 4, 3.4, y, 194 + j + 4 * i, 'hierro', 1.4); R.cap(k1, add(k1, (g * .2, -8 - 8 * m, 2)), 3.1, .4, y, 202 + j, 'filo', 1.6)
    cadena(R, y, add(c, (-26, 24, 24)), add(c, (26, 24, 24)), 212, 15, 7 + 8 * m, 2.1) if bo < .6 else None
    # --- yelmo de carcelero: una rendija. Al abrirse, dos mitades y la cara de dentro
    hd = add(c, (0, 42 + 14 * m + P['hd'] + .6 * br, 14 + P['ln'] * .3)); ra = 7.5 * max(0, m - .25) / .75
    if m > .1: R.cap(add(c, (0, 28, 4)), hd, 8, 7, y, 219, 'carne', .5)
    if ra > .5: cara(R, y, add(hd, (0, -2, 6)), 12.5, 220, P['eye'], a, t)
    for s in (-1, 1):
        k = (lambda s: lambda p, q, r: p * s > -.02)(s); h2 = add(hd, (s * ra, 1 + ra * .3, 0)); R.ell(h2, (13.5, 16, 13.5), y, 223 + (s > 0), 'hierro', 2.6, keep=k)
        R.cap(add(h2, (s * 4.5, -3, 11)), add(h2, (s * 6, -15, 9)), 6, 4, y, 223 + (s > 0), 'hierro', 2.6); R.cap(add(h2, (s * 1.6, 14, 6)), add(h2, (s * 1.8, -15, 14)), 1.5, 1.5, y, 225, 'filo', 3.4)
        R.cap(add(h2, (s * 3, 2, 13.4)), add(h2, (s * 10, 3.4, 9)), 2.2, 1.7, y, 226, 'fauce', 3.6)
        if m < .4: R.ell(add(h2, (s * 5.4, 2.4, 14)), (.5 + 1.5 * P['eye'],) * 2 + (1.4,), y, 227, 'brasa2', 5.)
        for j in range(3): R.ell(add(h2, (s * (4.6 + j * .4), -5 - j * 3.4, 15.6 - j * .8)), (1.1, 1.1, 1), y, 226, 'fauce', 4.)
        cu = [add(h2, v) for v in ((s * 9, 9, 0), (s * 19, 14, -3), (s * 25, 25, -3), (s * 21, 38 + 6 * m, 2))]; E.tube(R, y, cu, (5.4, 5, 3.6, .5), 228 + (s > 0), 'hueso2', 2.)
    o = R.draw()[0]; px = lambda p: (NA / 2 + (p[0] * cos(y) + p[2] * sin(y)) * KA, PA + (-p[1] * F.COS + (p[2] * cos(y) - p[0] * sin(y)) * F.SIN) * KA)
    F.FOOT = float(FOOT); return o, dict(manos=[px(h) for h in hands], pecho=px((0, c[1], z0)), cabeza=px(hd))


def cara(R, y, p, r, part, viva, a, t, grieta=0.):
    """Careta de hueso lisa. Con vida, los ojos se encienden y la mandíbula se descuelga."""
    if r < 1: return
    add = B.add; ab = max(0., min(1., viva - .8)) * r * (1 + .18 * sin(a * 2))
    R.ell(add(p, (0, r * .25, 0)), (r * .86, r * .95, r * .5), y, part, 'piel', 2.4); R.cap(add(p, (0, -r * .1, r * .05)), add(p, (0, -r * .95 - ab * .75, 0)), r * .66, r * .4, y, part, 'piel', 2.35)
    R.cap(add(p, (0, -r * .62, r * .5)), add(p, (0, -r * .72 - ab * .72, r * .45)), r * (.13 + .17 * min(1, viva)), r * (.1 + .2 * min(1, viva)), y, part + 1, 'fauce', 3.6)
    for s in (-1, 1):                                                          # cuencas caídas hacia fuera, vacías
        R.cap(add(p, (s * r * .26, r * .34, r * .42)), add(p, (s * r * .5, -r * .04, r * .36)), r * .2, r * .25, y, part + 1, 'fauce', 3.2)
        R.cap(add(p, (s * r * .5, -r * .3, r * .36)), add(p, (s * r * .5, -r * .8, r * .2)), r * .07, r * .05, y, part + 1, 'carne', 3.)   # surco de lágrima
        if viva > .2: R.ell(add(p, (s * r * .4, r * .1, r * .62)), (r * .07 + .55 * viva,) * 3, y, part + 1, 'brasa2', 5.)
    if grieta > .1: E.tube(R, y, [add(p, (r * .1, r * 1.0, r * .2)), add(p, (-r * .12, r * .6, r * .56)), add(p, (r * .12, r * .25, r * .62)), add(p, (-r * .05, -r * .1, r * .62))], (r * .1, r * .08, r * .07, .3), part + 1, 'brasa2', 4.)


if __name__ == '__main__':
    o = Image.new('RGB', (NA * 3, NA), (92, 104, 120))
    for k, P in enumerate((EN_PIE, mix(ENCOGE, ROTO, .5), ROTO)): i = Image.fromarray(morvath(P, .8)[0]); o.paste(i, (k * NA, 0), i)
    o.save(sys.argv[1])
