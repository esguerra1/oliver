"""Morvath, el Carcelero: la celda a la espalda, la llave en la mano y una cerradura que arde en el pecho. m: transformación."""
import math

import numpy as np

import build_characters as B
import creature as E
import figure as F

TAU, sin, cos, pi, add = math.tau, math.sin, math.cos, math.pi, B.add
MAT = dict(hierro='#090b14 #121624 #20273a #435270 #05060c',
           canto='#2a3348 #4c5a74 #7f93aa #cfe2ec #111624',
           manto='#0a0b15 #131524 #20233a #363b58 #05060c',
           forro='#1a0812 #320e1c #551828 #8a2c34 #0c0408',
           escarcha='#6d88a8 #a4c0d6 #d8eaf2 #ffffff #34465e',
           pelo='#4e5c78 #8496ae #c0cedb #f2f8fa #262e42',
           piel='#363c54 #626a80 #959ba6 #cfcfca #171b2a',
           dedos='#14141f #252737 #454b60 #7a8296 #0a0a12',
           hueso='#4c4a50 #827c78 #b8b0a0 #ece4cc #201e26',
           carne='#2c0812 #561020 #8c1f2c #c8483e #16040a',
           fauce='#06040a #0b0610 #160812 #3a0e1a #040206',
           brasa2='#b8201c #ff4a2c #ff9a50 #fff0c0 #5c0c12',
           cuero='#1c1418 #33262a #57423e #86695a #0e0a0c')
INKS = {k: 'mo_' + k for k in MAT}
F.MAT.update({INKS[k]: [F.hx(c) for c in v.split()] for k, v in MAT.items()})
F.NAMES[:] = list(F.MAT)


def cadena(R, y, a, b, part, n=7, cae=6., r=1.9, mat='canto'):
    for i in range(n):
        u = i / (n - 1); p = B.add(B.mix(a, b, u), (0, -cae * sin(pi * u), 0)); R.ell(p, (r * (1.25 if i % 2 else .7), r, r * (.7 if i % 2 else 1.25)), y, part + i % 2, mat, .8)


def mascara(R, y, p, r, part, v, a):
    """Molde de la cara de un muerto: serena, con los ojos cerrados. v la despierta."""
    add = B.add; j = v * r * (.34 + .05 * sin(a * 2))
    R.ell(add(p, (0, r * .22, 0)), (r * .74, r * .84, r * .5), y, part, 'hueso', .5); R.cap(p, add(p, (0, -r * .62 - j, 0)), r * .6, r * .34, y, part, 'hueso', .5)
    R.cap(add(p, (0, r * .2, r * .5)), add(p, (0, -r * .16, r * .62)), r * .12, r * .15, y, part, 'hueso', 2.)
    for s in (-1, 1):
        if v < .5: R.cap(add(p, (s * r * .16, r * .14, r * .5)), add(p, (s * r * .5, r * .1, r * .4)), r * .05, r * .04, y, part + 1, 'fauce', 4.)
        else: R.ell(add(p, (s * r * .32, r * .16, r * .46)), (r * .17, r * .15, r * .14), y, part + 1, 'fauce', 4.); R.ell(add(p, (s * r * .32, r * .15, r * .62)), (r * .075,) * 3, y, part + 2, 'brasa2', 5.)
    R.cap(add(p, (-r * .16, -r * .5 - j * .4, r * .42)), add(p, (r * .16, -r * .5 - j * .4, r * .42)), r * .04 + j * .55, r * .04 + j * .55, y, part + 1, 'fauce', 4.)


def brazo_preso(R, y, sh, hand, L, g, part, a, cerca, m):
    """Brazo de un preso: demasiado largo, seco, con los dedos negros de frío y el grillete todavía puesto."""
    add = B.add; e, hand = F.bend(sh, hand, L, L, (0., 1., -.3)); d = np.subtract(hand, e); d = d / (np.linalg.norm(d) + 1e-6)
    R.cap(sh, F.part_of(sh, e, .45), 5.2 * m, 5. * m, y, part, 'piel', -1.1); R.cap(F.part_of(sh, e, .45), F.part_of(sh, e, .9), 4.6 * m, 2.5 * m, y, part, 'piel', -.5); R.ell(e, (4.1 * m,) * 3, y, part, 'piel', .4); R.cap(e, F.part_of(e, sh, -.10), 3.2 * m, 2. * m, y, part, 'piel', .6)
    R.cap(e, F.part_of(e, hand, .32), 2.7 * m, 4.3 * m, y, part, 'piel', .1); R.cap(F.part_of(e, hand, .32), hand, 4.3 * m, 2. * m, y, part, 'piel', .1)
    q = F.part_of(e, hand, .8); R.cap(q, F.part_of(e, hand, .89), 4.7 * m, 4.7 * m, y, part + 1, 'hierro', 1.5)
    if m > .7: cadena(R, y, q, add(q, (3 * sin(a + part), -15, 1)), part + 1, 5, 0, 1.2, 'canto')
    n = np.array((-d[1], d[0], 0)); p = np.add(hand, d * 4 * m); R.ell(p, (4.7 * m, 4.7 * m, 3.4 * m), y, part, 'piel', .4)
    for f in range(4):
        w = (f - 1.5); k = p + d * 3.6 * m + n * w * 2.7 * m; k2 = k + (d * (11.5 - abs(w)) + n * w * 2.9) * m; k3 = k2 + (d * (11. - abs(w)) + n * w * (.4 - cerca * 1.6) + np.array((0, -2.5, 4.)) * (cerca + .3)) * m
        R.cap(k, k2, 1.75 * m, 1.45 * m, y, part + 2, 'piel', .5); R.cap(k2, k3, 1.5 * m, .35, y, part + 3, 'dedos', 1.1)
    k = p + n * 4.4 * m * g; k2 = k + (n * 6 * g + d * 3.6) * m; R.cap(k, k2, 1.9 * m, 1.5 * m, y, part + 2, 'piel', .5); R.cap(k2, k2 + (n * 1.5 * g + d * 5.6) * m, 1.5 * m, .35, y, part + 3, 'dedos', 1.1)


def llave(R, y, hand, dr, part, k=1.22):
    """La Llave de la Última Celda. dr: hacia dónde apunta la cabeza. Los dientes son el filo."""
    add = B.add; dr = np.array(dr, float); dr /= np.linalg.norm(dr); at = lambda u, v=0., w=0.: tuple(np.array(hand) + dr * u * k + sd * v * k + np.array((0, 0, w)))
    sd = np.array((dr[1], -dr[0], 0.)); sd = sd / (np.linalg.norm(sd) + 1e-6) if np.linalg.norm(sd) > .2 else np.array((1., 0, 0))
    R.cap(at(-50), at(74), 3.1, 3.1, y, part, 'hierro', 1.6)
    for u in (-34, -8, 10, 36, 40): R.cap(at(u), at(u + 2.6), 4.9, 4.9, y, part + 1, 'canto', .4)
    for i in range(-7, 8): R.cap(at(-7 + i * 1.1, -2.6, 2.4), at(-6.2 + i * 1.1, 2.6, 2.4), .9, .9, y, part + 2, 'cuero', 2.) if abs(i) < 7 else None
    for c_, r in ((-61, 11.), ):                                                # anilla con el aro roto
        for i in range(22):
            t = .5 + i / 21 * (TAU - .8); R.ell(at(c_ + cos(t) * r, sin(t) * r), (3.4, 3.4, 3.), y, part + 3, 'hierro', 1.9)
            if i % 2: R.ell(at(c_ + cos(t) * (r + 1.2), sin(t) * (r + 1.2), 2.6), (1.3, 1.3, 1.1), y, part + 4, 'canto', 2.)
    for u0, u1, L in ((46, 53, 30), (54.5, 60, 21), (61.5, 70, 34)):              # paletón: tres hojas
        slant = 5 if u0 > 60 else 0
        E.skin(R, y, lambda q, v: at(u0 + (u1 - u0) * q + slant * q * v, 2 + (L + 1) * v), 5, 24, 1.9, part + 5, lambda q, v: 'canto' if (q > .9 and v > .2) else 'hierro', 2.2)
        R.cap(at((u0 + u1) / 2, 7, 2.2), at((u0 + u1) / 2, 3 + L * .62, 2.), .9, .9, y, part + 9, 'fauce', 3.) if L > 24 else None
        R.cap(at(u0 + .5, 3 + L), at(u1 - .5 + (5 if u0 > 60 else 0), 3 + L), 1.7, 1.7, y, part + 6, 'canto', 2.6)
    E.spike(R, y, at(72), at(92), 4.6, part + 7, 'canto', .6); R.ell(at(74), (5.6, 5.6, 5.), y, part + 8, 'hierro', 2.)
    return at


def draw(R, y, P, a):
    R.swap = INKS
    y += P['tw']
    m, ab, ln = P['m'], P['ab'], P['ln']
    br = sin(a) * (P['br'] + P['st'])
    P = {**P, 'dy': P['dy'] + 3. * abs(sin(a)) * P['st']}
    c = (0, 94 + 20 * m + P['dy'] + 1.3 * br, ln * .8); hip = (0, 56 + 8 * m + P['dy'] * .8, ln * .1)
    top = add(c, (0, 20, -18))
    # --- la celda a la espalda: reja de arco, vacía y negra por dentro
    gw, gh = 46 + 8 * m, 88 + 12 * m; lean = -.10 - ln * .004
    G = lambda x, h, z=0.: add(top, (x, h - 10, z + h * lean))
    def arco(x): return gh * (.66 + .34 * math.sqrt(max(0, 1 - (x / gw) ** 2)))
    for i in range(9):                                                         # fondo
        x = (i - 4) / 4 * (gw - 5); R.cap(G(x, 0, -7), G(x, arco(x) - 5, -7), 6.4, 6.4, y, 2, 'fauce', -6.)
    bars = [-1, -.68, -.34, 0, .34, .68, 1]
    for i, q in enumerate(bars):
        x = q * gw; bend = 0 if abs(q) in (0, 1) else m * (9 if q > 0 else -9) * (1.3 - abs(q)); h1 = arco(x)
        if i == 3 and m > .4: R.cap(G(0, 0), G(2, h1 * .22), 2.5, 2.4, y, 10 + i, 'hierro', 1.2); R.cap(G(0, h1), G(-2, h1 * .78), 2.5, 2.3, y, 10 + i, 'hierro', 1.2); continue
        R.cap(G(x, 0), G(x + bend, h1 * .5, 3 * (bend != 0)), 2.9, 2.6, y, 10 + i, 'hierro', 1.3); R.cap(G(x + bend, h1 * .5, 3 * (bend != 0)), G(x, h1), 2.6, 2.6, y, 10 + i, 'hierro', 1.3)
        E.spike(R, y, G(x, h1 + 1), G(x * 1.07, h1 + (21 if i == 3 else 15 if i % 2 else 11)), 3.9, 20 + i, 'hierro', 1.3); R.cap(G(x - .8, h1 + 4, 3), G(x * 1.07 - .6, h1 + (17 if i == 3 else 9), 2), 1., .4, y, 20 + i, 'canto', 2.)
    for k, rr in ((1., 3.6), ):
        pts = [G(-gw + 2 * gw * i / 16, arco(-gw + 2 * gw * i / 16) * k) for i in range(17)]; E.tube(R, y, pts, [rr] * 17, 28, 'hierro', 1.)
        for i in range(3, 14, 2): R.ell(add(pts[i], (0, 3, 1.4)), (4., 1.7, 2.8), y, 29, 'escarcha', 1.)        # nieve posada en el arco
    R.cap(G(-gw, gh * .36, 1), G(gw, gh * .36, 1), 2.4, 2.4, y, 30, 'hierro', 1.2)
    if m < .5:                                                                  # alguien mira desde dentro
        for x, h, k in ((-24, 56, 1.2), (-17, 56, 1.2), (8, 66, 1.), (14, 66, 1.), (26, 48, .9), (32, 48, .9), (-8, 74, .8), (-3, 74, .8)):
            if sin(a * .5 + x) > -.8 and P['eye'] > .2: R.ell(G(x, h, 1.), (1.5 * k, 1.1 * k, 1), y, 31, 'brasa2', 4.)
        for q, h, s, d in ((-.68, 40, 1, 0), (-.34, 60, -1, 1), (.34, 38, 1, 1), (.68, 58, -1, 0), (0, 72, 1, 2), (-.68, 22, -1, 2)):
            o = G(q * gw, h + .8 * sin(a + d), 3.4); R.cap(add(o, (-s * 7, -5, -8)), o, 2., 2.2, y, 32, 'piel', -2.6)
            for f in range(4): R.cap(add(o, (-s * 3, f * 2.4 - 3.4, .6)), add(o, (s * 3.4, f * 2.2 - 4, .6)), 1.15, .7, y, 33 + f % 2, 'piel' if f < 3 else 'dedos', .2)
    else:                                                                      # los presos: seis brazos en abanico, cada uno con su peso
        for j, (g, L, bx, bh, cerca, gr) in enumerate(((.36, 50, .30, .86, 0., 1.), (.98, 62, .62, .66, .4, 1.16), (1.60, 64, .80, .34, 1., 1.42))):
            for s in (-1, 1):
                w = .07 * sin(a + j * 1.7 + (s > 0)) + .05 * s * (j - 1); sh = G(s * bx * gw, bh * gh, 2); r = (L * 1.66 + 4 * sin(a * 1.0 + j * 2 + s)) * (.25 + .75 * m)
                hand = add(sh, (s * sin(g + w) * r, cos(g + w) * r - 5 * j, 14 + 22 * j)); brazo_preso(R, y, sh, hand, L * (.3 + .7 * m), -s, 300 + j * 10 + (s > 0) * 5, a + j, cerca, m * gr)
    # --- piernas
    for i, s in enumerate((1, -1)):
        foot = (s * (25 + 6 * m), 5, 8 + 7 * (s < 0)); knee = (s * (25 + 5 * m), max(16, hip[1] * .55), 15); R.cap((s * 12, max(14, hip[1]), 0), knee, 13, 8.4, y, 40 + i, 'hierro', -.6)
        R.cap(add(knee, (0, -3, 0)), F.part_of(knee, foot, .45), 8., 8.6, y, 42 + i, 'hierro', .3); R.cap(F.part_of(knee, foot, .45), add(foot, (0, 3, -2)), 8.6, 5.6, y, 42 + i, 'hierro', .3)
        E.spike(R, y, add(knee, (0, -9, 7)), add(knee, (s * 3, 13, 13)), 7.4, 44 + i, 'hierro', 1.3); R.cap(add(knee, (0, -10, 12)), add(knee, (s * 2.6, 9, 14)), .9, .5, y, 46, 'canto', 1.6)
        for h in (.38, .6): w = F.part_of(knee, foot, h); R.cap(add(w, (-7.6, 1.5, 5)), add(w, (7.6, 1.5, 5)), 1.1, 1.1, y, 48, 'canto', -.2)
        E.spike(R, y, add(foot, (0, -.5, -5)), add(foot, (s * 5, -4, 25)), 8., 49 + i, 'hierro', .8); R.cap(add(foot, (-5, 2.5, 5)), add(foot, (6, 2.5, 6)), 1.1, 1.1, y, 51 + i, 'canto', .8)
    # --- cintura larga (al crecer se le ve la columna) y faldares
    R.cap(hip, add(c, (0, -12, 0)), 15 - 4 * m, 19 - 3 * m, y, 52, 'hierro' if m < .5 else 'fauce', .2)
    if m > .3:
        for i in range(5): u = i / 4; p = B.mix(hip, add(c, (0, -12, 0)), u); R.cap(add(p, (-11, 1, 8)), add(p, (11, 1, 8)), 2.5, 2.5, y, 53 + i % 2, 'hueso', -.2)
    R.ell(add(hip, (0, 1, 0)), (21, 6, 16), y, 56, 'cuero', .6); R.ell(add(hip, (0, 1, 15)), (6.4, 6.4, 3), y, 57, 'canto', .2)
    for s in (-1, 1):
        for j in range(3): p = add(hip, (s * (11 + j * 3), -2 - j * 8, 10 - j)); R.ell(p, (9.4, 7.6, 7), y, 60 + j + 4 * (s > 0), 'hierro', 1.1 - j * .2); R.cap(add(p, (-7, -5.4, 4)), add(p, (7, -5.4, 4)), .9, .9, y, 70, 'canto', 1.)
    # --- manto: tiras pesadas hasta el suelo, forro rojo, bajo helado. Es lo que da la forma de montaña
    for i in range(20):
        g = (-2.66 + i / 19 * 5.32); g2 = g * (1 - .03 * m); w = (1.6 + 2.6 * m) * sin(a - .9 * abs(i - 9.5)); sx, cz = sin(g2), -cos(g2)
        p = add(c, (40 * sx, 13 - 3 * abs(sx), 17 * cz - 3)); q = (58 * sx + w + 4 * m * np.sign(sx), 48 + 5 * m, 27 * cz - 4 + ln * .3); corte = (12 + 12 * ((i * 7) % 4) / 3) * m; f = (74 * sx + w * 2 + 9 * m * np.sign(sx), 3.5 + 2 * (i % 3) + corte, 36 * cz - 4)
        R.cap(p, q, 9.2, 9.6, y, 100 + i % 3, 'manto', .1); R.cap(q, f, 9.6, 8.4 - 4.4 * m, y, 100 + i % 3, 'manto', .3); R.cap(add(f, (0, 4, 1.4)), add(f, (0, -1.5, 1.4)), 8.4 - 4.6 * m, 5.6 - 3.6 * m, y, 104 + i % 3, 'escarcha' if i % 2 else 'pelo', -.6)
        if i in (1, 18): R.cap(add(p, (-np.sign(sx) * 7, -4, -1)), add(f, (-np.sign(sx) * 8, 6, -4)), 5.4, 4.6, y, 108, 'forro', .5)
    # --- peto: una cerradura
    R.ell(add(c, (0, 2, 0)), (29, 24, 19), y, 110, 'hierro', -.2)
    zc = c[2] + 19
    if ab > .04:                                                                # por dentro: horno, costillas y el corazón
        for i in range(19): u = i / 18; R.ell((0, c[1] - 23 + 46 * u, zc - 1 - 3 * (2 * u - 1) ** 2), ((2 + 16 * ab) * sin(pi * (u * .9 + .05)) ** .7, 2.4, 3), y, 111, 'carne' if i < 3 or i > 15 else 'fauce', -.4)
        R.ell((0, c[1] + 3, zc + 2), (5.2 * ab * (1 + .16 * sin(a * 3)), 7. * ab * (1 + .16 * sin(a * 3)), 3), y, 112, 'brasa2', 1.)
        for i in range(5):
            u = (i + .7) / 5.3; w = (3 + 17 * ab) * sin(pi * u) ** .6; h = c[1] - 23 + 46 * u
            for s in (-1, 1): E.tube(R, y, [(s * w * 1.1, h + 5, zc), (s * w * .95, h + 2, zc + 9), (s * w * .42, h - 5, zc + 12)], (3.2, 2.4, .4), 114 + i % 2, 'hueso', .7)
    for s in (-1, 1):                                                           # las dos hojas del peto
        o = s * 15 * ab; k = (lambda s: lambda p, q, r: p * s > -.60)(s); R.ell(add(c, (s * 13.5 + o, 3, 6 - 5 * ab)), (15, 22 + 2 * ab, 15.5), y, 120 + (s > 0), 'hierro', .8, keep=k)
        pts = [add(c, (s * 1.2 + o * (1.06), 23, 17)), add(c, (s * 1.2 + o * 1.06, 2, 23 - 3 * ab)), add(c, (s * 1.2 + o * 1.06, -19, 17))]; E.tube(R, y, pts, (1.5, 1.5, 1.5), 122 + (s > 0), 'canto', 1.2)
        for h in (14, 2, -10): R.cap(add(c, (s * 6 + o, h + 1, 21 - 3 * ab)), add(c, (s * 24 + o, h + 5, 10 - 4 * ab)), 1., .8, y, 124, 'canto', -.6)
    if ab < .6:                                                                # placa de la cerradura, lo único que arde
        zk = zc + 5.5; R.ell((0, c[1] + 3, zk), (10.5, 11.5, 3), y, 126, 'hierro', 2.4)
        for i in range(16): g = i / 16 * TAU; R.ell((10.2 * cos(g), c[1] + 3 + 11.2 * sin(g), zk + 2), (1.5, 1.5, 1.3), y, 127, 'canto', 1.2)
        R.ell((0, c[1] + 6, zk + 4), (3.3, 3.3, 1.6), y, 128, 'brasa2', 2.5 + P['eye'] * .5); R.cap((0, c[1] + 4, zk + 4), (0, c[1] - 3.6, zk + 4), 1.3, 2.6, y, 128, 'brasa2', 2.5 + P['eye'] * .5)
    # --- cadenas cruzadas con las caras de los que lleva
    for s in (-1, 1):
        A_, Z_ = add(c, (s * 33, 15, 12)), add(c, (s * (38 + 10 * m), -52, 24)); cadena(R, y, A_, Z_, 130 + (s > 0) * 2, 13, -3, 1.5)
        for j in range(6):
            u = .10 + j * .155; p = add(B.mix(A_, Z_, u), (s * (1.5 + 4.6 * (1 if j % 2 else -1)) + .7 * sin(a + j), 0, 6 + j % 2)); mascara(R, y, p, 7.2 - (j % 3) * .7, 140 + j * 3 + (s > 0) * 18, m * (.7 + .3 * (j % 2)), a * (1 + j % 3) + j)
    # --- hombreras: laderas que caen, con la nieve acumulada
    for i, s in enumerate((1, -1)):
        o = add(c, (s * 40, 22 + 2 * m, 0))
        for j in range(4): R.ell(add(o, (s * (j * 4.6), -j * 6.4 + 2, 0)), (21.5 - j * 1.2, 12.5 - j * .6, 20 - j), y, 172 + j + i * 6, 'hierro', .9 - .1 * j, keep=lambda p, q, r: q > -.35); R.ell(add(o, (s * (j * 4.6 + .6), -j * 6.4 - 1.6, .4)), (21.8 - j * 1.2, 1.2, 20.3 - j), y, 184, 'canto', .0)
        for (dx, dz, r, hh) in ((-5, -2, 12, 12.4), (5, -2, 10, 11.)): R.ell(add(o, (s * dx, hh, dz)), (r, 4.2, r * 1.1), y, 186 + i, 'escarcha', .6)
        for j in range(4): p = add(o, (s * (-6 + j * 7.5), 6.5 - j * 1.6, 15 - j * 1.6)); E.spike(R, y, p, add(p, (0, -6 - 5 * (j % 2), 1)), 1.9, 188 + i, 'escarcha', .4)
    # --- cuello de piel nevada: claro detrás del yelmo negro
    for j in range(25):
        g = -2.0 + j / 24 * 4.; p = add(c, (27 * sin(g), 23 - 2.5 * abs(sin(g)), 13 * cos(g))); E.spike(R, y, p, add(p, (10 * sin(g), -8 - 4 * (j % 2), 7 * cos(g) + 2)), 5.6, 200 + j % 4, 'pelo', -.5 + .5 * (j % 2))
    R.ell(add(c, (0, 24, -3)), (26, 8, 15), y, 205, 'pelo', -1.2)
    # --- yelmo alto, estrecho; una cruz de luz. Al romperse pierde la mitad de abajo: hay una boca
    hd = add(c, (0, 26 + 15 * m + P['hd'] + .5 * br, 20 + ln * .35))
    if m > .2: R.cap(add(c, (0, 20, 4)), add(hd, (0, -4, -3)), 7, 6, y, 206, 'carne', -.2)
    fin = -12 + 9 * min(1, m * 1.4)
    R.cap(add(hd, (0, 5, 0)), add(hd, (0, fin, 1)), 9.6, 8.6, y, 208, 'hierro', 1.2); R.ell(add(hd, (0, 8.6, 1)), (11.6, 3., 10.6), y, 209, 'hierro', 1.5); R.cap(add(hd, (-9, 7, 7)), add(hd, (9, 7, 7)), 1.9, 1.9, y, 210, 'canto', .4)
    R.ell(add(hd, (0, 2.6, 7.4)), (7.8, 3.2, 3.), y, 211, 'fauce', 1.6)
    for s in (-1, 1):
        if P['eye'] > .1: R.cap(add(hd, (s * 2.6, 2.4, 10.6)), add(hd, (s * 5.8, 3.5, 9.4)), .6 + .25 * P['eye'], .4 + .2 * P['eye'], y, 212, 'brasa2', 4.5)
        R.cap(add(hd, (s * 8.6, 5, 4)), add(hd, (s * 9., fin, 4)), 1.5, 1.5, y, 213, 'canto', -.2)
    for j in range(7):
        g = (j - 3) * .46; q = add(hd, (10.4 * sin(g), 9, 9 * cos(g) - .5)); E.spike(R, y, q, add(q, (4.2 * sin(g), (15 if j == 3 else 11 if j % 2 else 8), -2)), 2.7, 221 + j % 2, 'hierro', 1.7)
    if m < .5:
        for j in range(5): R.cap(add(hd, ((j - 2) * 3.1, 1, 10.6 - abs(j - 2) * .9)), add(hd, ((j - 2) * 2.8, -12, 10 - abs(j - 2))), .95, .95, y, 214, 'canto', .2)
    else:
        jw = add(hd, (0, -8, 3)); R.ell(add(jw, (0, 2, 1)), (8.6, 7, 7.4), y, 215, 'piel', -.1); R.ell(add(jw, (0, -1.5 - 2 * ab, 6.5)), (5.6, 5.6 + 1.2 * sin(a * 2), 3.5), y, 216, 'fauce', 2.)
        R.cap(add(jw, (-5, -10 - 3 * ab, 5)), add(jw, (5, -10 - 3 * ab, 5)), 3.2, 3.2, y, 217, 'piel', .6)
        for j in range(5): x = (j - 2) * 2.3; E.spike(R, y, add(jw, (x, 3.4, 9.4)), add(jw, (x, -1 - (j % 2), 10)), 1.25, 218, 'hueso', 2.); E.spike(R, y, add(jw, (x, -8.6 - 3 * ab, 9)), add(jw, (x, -4.2 - 3 * ab, 9.6)), 1.15, 219, 'hueso', 2.)
    # --- brazos: codales, guanteletes; la llave en la derecha, el farol con lo que le queda en la izquierda
    hands = []
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']; sh = add(c, (s * 39, 9, 3)); e, hand = F.bend(sh, (s * x, h + br, z + ln * .3), 35, 35, (s * 1., -.35, -.4)); hands.append(hand)
        R.cap(sh, e, 9.5, 8.2, y, 240 + i, 'hierro', -.5); R.ell(e, (8.6, 8.6, 8.6), y, 242 + i, 'hierro', .7); E.spike(R, y, add(e, (s * 4, 1, -2)), add(e, (s * 19, 9, -6)), 4.6, 244 + i, 'hierro', 1.2)
        R.cap(F.part_of(e, hand, .14), F.part_of(e, hand, .80), 8., 11., y, 246 + i, 'hierro', .5); R.cap(F.part_of(e, hand, .80), F.part_of(e, hand, .87), 10.8, 10.8, y, 248 + i, 'canto', .1)
        for q in (.32, .5, .68): w = F.part_of(e, hand, q); R.ell(add(w, (s * 1.5, 1.5, 8.6 + 1.5 * q)), (1.5, 1.5, 1.2), y, 250 + i, 'canto', .6)
        E.spike(R, y, add(F.part_of(e, hand, .2), (s * 6, 0, 0)), add(F.part_of(e, hand, .2), (s * 17, 12, -5)), 4., 251 + i * 8, 'hierro', .9)
        R.ell(hand, (7.6, 7.2, 7.2), y, 252 + i, 'hierro', 1.1)
        for j in range(4): g = (j - 1.5) * 3.9; R.cap(add(hand, (g, 3, 5)), add(hand, (g * 1.02, -4.5, 8.4)), 2.5, 2.1, y, 254 + j + 4 * i, 'hierro', 1.9); R.ell(add(hand, (g, 3, 7)), (1.5, 1.4, 1.1), y, 262, 'canto', 1.6)
    k = P['kx']
    if k > .5: at = llave(R, y, (0, c[1] + 3, zc + 50 - 20 * (k - .5) * 2), (0.02, .10, -1.), 270, .6)
    else: lx, lz = P['ll']; at = llave(R, y, add(hands[0], (0, 0, 5)), (lx, 1., lz), 270)
    lamp = None
    if k < .5:
        l = hands[1]; sw = 4 * sin(a * .9); g0 = add(l, (sw * .3, -8, 4)); g1 = add(l, (sw, max(-34, 22 - l[1]), 6)); cadena(R, y, g0, g1, 284, 4, 0, 1.4); g2 = add(g1, (0, -9, 0)); lamp = g2
        R.ell(g2, (4.6, 6.4, 4.6), y, 286, 'brasa2', .6 + .5 * sin(a * 3)); R.ell(add(g2, (0, 9, 0)), (7.6, 2.8, 7), y, 287, 'hierro', 1.5); R.ell(add(g2, (0, -9, 0)), (7.6, 2.2, 7), y, 288, 'hierro', 1.2)
        for j in range(6): g = j / 6 * TAU + .3; R.cap(add(g2, (7 * cos(g), 8, 6 * sin(g))), add(g2, (7 * cos(g), -8, 6 * sin(g))), .95, .95, y, 289, 'canto' if j % 2 else 'hierro', .6)
    return hd, add(c, (0, 16, -14))


# --- posturas. ll: inclinación de la llave; kx: clavada en el pecho; m: transformación; ab: pecho abierto.
STILL = dict(dy=0., ln=5., hd=0., lh=(62., 56., 22.), rh=(70., 72., 24.), ll=(.10, 0.), m=0., ab=0., eye=1., core=1., tw=.06, kx=0., st=0., br=0.)
KEYS = dict(
    sleep=dict(dy=-34., ln=20., hd=-6., lh=(54., 18., 22.), rh=(64., 52., 22.), ll=(0., 0.), eye=0., core=.3),
    stun=dict(dy=-24., ln=18., hd=-6., lh=(50., 14., 30.), rh=(64., 48., 30.), ll=(.3, .1), eye=.4, core=.6),
    roar=dict(dy=5., ln=-6., hd=4., lh=(74., 92., 16.), rh=(76., 108., 4.), ll=(.5, -.1), eye=1.8, core=1.5),
    curl=dict(rh=(15., 94., 50.), lh=(-11., 92., 50.), ll=(0., 0.), kx=1., ln=10., dy=-9., hd=2., eye=2., core=1.4, tw=0.),
    burst=dict(rh=(74., 110., 0.), lh=(74., 104., 6.), ll=(.6, 0.), ln=-8., dy=8., hd=5., eye=2., core=1.8, tw=0.),
    die1=dict(dy=-4., ln=-4., hd=3., lh=(60., 80., 26.), rh=(74., 84., 16.), ll=(.5, .1), eye=1.5, core=1.5),
    die2=dict(dy=-28., ln=16., hd=-4., lh=(48., 12., 32.), rh=(64., 52., 32.), ll=(.15, .1), eye=.8, core=1.3),
    die3=dict(dy=-42., ln=26., hd=-9., lh=(58., 8., 34.), rh=(64., 10., 34.), ll=(1.4, .5), eye=0., core=.3))
ACTS = dict(
    a=('Giro de llave', dict(rh=(74., 92., -14.), ll=(.9, -.6), ln=-3., tw=.42, eye=1.6, core=1.3), dict(rh=(16., 58., 54.), ll=(-1.2, .9), ln=14., dy=-7., tw=-.45, eye=1.7, core=1.4),
       dict(rh=(30., 48., 48.), ll=(-.8, .5), ln=11., dy=-5., tw=-.25, eye=.7, core=.8)),
    b=('Cerrojo', dict(rh=(50., 140., -8.), ll=(.35, -.5), lh=(40., 110., 10.), ln=-8., dy=4., tw=-.05, eye=1.7, core=1.5), dict(rh=(22., 34., 52.), ll=(-.2, 1.5), lh=(30., 32., 46.), ln=19., dy=-12., tw=.12, eye=1.7, core=1.6),
       dict(rh=(26., 32., 48.), ll=(-.15, 1.4), ln=15., dy=-11., tw=.1, eye=.6, core=.8)),
    c=('Manos de los presos', dict(lh=(66., 112., 14.), ln=-4., dy=3., tw=-.12, eye=1.6, core=1.5), dict(lh=(40., 58., 54.), ln=13., dy=-5., tw=.2, eye=1.7, core=1.6),
       dict(lh=(50., 44., 38.), ln=9., tw=.1, eye=.7, core=.8)),
    d=('La celda', dict(lh=(80., 90., 20.), rh=(84., 100., 14.), ll=(.6, .1), ln=-7., dy=5., tw=0., eye=1.8, core=1.7), dict(lh=(34., 48., 58.), rh=(36., 58., 58.), ll=(-.4, 1.), ln=18., dy=-9., tw=0., eye=1.9, core=1.8),
       dict(lh=(46., 40., 42.), rh=(50., 54., 42.), ll=(-.1, .6), ln=13., dy=-6., tw=0., eye=.6, core=.8)),
    e=('Recuento', dict(lh=(54., 100., 24.), rh=(72., 96., 20.), ll=(.05, 0.), ln=-4., dy=4., tw=0., eye=1.7, core=1.6), dict(lh=(56., 64., 30.), rh=(66., 48., 34.), ll=(.02, .05), ln=10., dy=-11., tw=0., eye=1.8, core=1.7),
       dict(rh=(68., 52., 30.), ll=(.05, .05), ln=9., dy=-7., tw=0., eye=.7, core=.8)))


def second(boss):
    """Ha girado la llave: pecho abierto, seis brazos y un palmo más de alto."""
    grown = lambda q: {**q, **{k: (q[k][0] * 1.16, q[k][1] + 12., q[k][2] * 1.1) for k in ('lh', 'rh') if k in q}}
    still = {**grown(STILL), 'm': 1., 'ab': 1., 'ln': 0., 'hd': 2., 'eye': 1.6, 'core': 1.3}
    keys = {k: {**grown(v), 'kx': 0.} for k, v in KEYS.items()}
    keys['sleep']['m'] = .2
    keys['curl'].update(ab=.3, m=.8, rh=(40., 66., 52.), lh=(34., 62., 52.), ll=(-.3, .6))
    keys['die3'].update(m=.5, ab=.6)
    acts = {k: (v[0],) + tuple(grown(q) for q in v[1:]) for k, v in ACTS.items()}
    return {**boss, 'still': still, 'keys': keys, 'acts': acts}
