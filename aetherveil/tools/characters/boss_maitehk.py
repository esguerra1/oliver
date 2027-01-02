"""Maitehk, la que dijo que sí: la mano que cortó el Velo. Guerrera alta, yelmo sin ojos coronado por un aro roto de agujas, melena de
hilo encendido hasta las rodillas, un brazo de telar y media tijera por espada. f: segunda forma, sin yelmo y con alas de hilo."""
import math

import numpy as np

import build_characters as B
import creature as E
import figure as F

TAU, sin, cos, pi, add = math.tau, math.sin, math.cos, math.pi, B.add
MAT = dict(marfil='#6f5660 #b89c94 #ecdcc4 #fffaf0 #3c2836', plisado='#4c3850 #8a6e7a #c8ae a0 #f0e2d0 #2c1c30'.replace('ae a0', 'aea0'), noche='#160f20 #281b36 #43304e #8a6a84 #0c0712',
           vino='#260818 #4a1022 #6e1a2c #a8404a #14040e',
           punta='#2c0a1c #5a1428 #8c2038 #c84850 #1c0614', pluma='#8a7070 #c8b0a0 #f2e6d0 #ffffff #4c3440', oro='#5c3418 #a06a28 #e2b050 #fff2c0 #301a14', oro2='#3c2420 #6c4630 #a87c48 #e8cc8c #22130f',
           hilo='#a01c3c #e03a4c #ff7a5c #ffe2b0 #5a0e2a', hilo2='#6c1230 #a82040 #dc4450 #ff9a70 #3c0a20', piel='#8a5c64 #c89890 #f0d0bc #fff4e6 #5a3444', acero='#4a4a62 #8688a0 #c8ccd8 #ffffff #262638',
           filo='#ff7a5c #ffc49a #fff4dc #ffffff #a01c3c', fauce='#0c0612 #180c20 #2c1630 #5c2c4c #06030a')
INKS = {k: 'mk_' + k for k in MAT}
F.MAT.update({INKS[k]: [F.hx(c) for c in v.split()] for k, v in MAT.items()})
F.NAMES[:] = list(F.MAT)


def media_tijera(R, y, hand, way, part, long=92., glow=1.):
    """Media tijera: hoja larga y curva con el filo encendido, un remache donde iba la otra mitad y el ojal por pomo."""
    d = np.array(way, float)
    d /= np.linalg.norm(d)
    side = np.array((d[1], -d[0], .15))
    side /= np.linalg.norm(side) + 1e-6
    at = lambda u, v=0., z=0.: tuple(np.array(hand) + d * u + side * v + np.array((0, 0, z)))
    R.cap(at(-16), at(10), 2.5, 2.3, y, part, 'noche', 1.2)
    for i in range(15):                                                                 # el ojal
        t = i / 15 * TAU
        R.ell(at(-25 + 8.4 * cos(t), 6.6 * sin(t)), (2.2, 2.2, 2.), y, part + 1, 'oro', 1.2)
    for v in (-1, 1):                                                                   # guarda corta, como dos hilos atados
        R.cap(at(9), at(13, v * 7.5), 2., .7, y, part + 2, 'oro', 1.6)
    n, pts = 15, []
    for i in range(n):
        u = i / (n - 1)
        q = at(11 + long * u, 11. * u * u * (1.5 - .5 * u))
        if q[1] < .5:                                                                   # clavada: lo que entra en el suelo no se ve
            break
        pts.append(q)
    m = len(pts)
    if m > 1:
        wide = lambda i: 3.1 - 1.1 * i / n if i < n - 2 else (1.5 if i < n - 1 else .4)
        E.tube(R, y, pts, [wide(i) for i in range(m)], part + 3, 'acero', .8)
        E.tube(R, y, [tuple(np.array(q) + side * wide(i) * .85 + (0, 0, .5)) for i, q in enumerate(pts)], [1.05] * (m - 1) + [.5], part + 4, 'filo', 1.5)
        for i in range(1, min(m, n - 3)):                                               # lo grabado a lo largo de la hoja
            R.cap(tuple(np.array(pts[i]) - side * .7 + (0, 0, 2.4)), tuple(np.array(pts[i]) * .55 + np.array(pts[i - 1]) * .45 - side * .7 + (0, 0, 2.4)), .75, .6, y, part + 5, 'hilo' if glow > 1.2 else 'oro', 2.)
    R.ell(at(15, 0, 2.), (3.6, 3.6, 2.), y, part + 6, 'oro', 2.6)
    R.ell(at(15, 0, 3.6), (1.5, 1.5, 1.2), y, part + 7, 'fauce', 3.)
    return at(11 + long)


def draw(R, y, P, a):
    R.swap = INKS
    y += P['tw']
    st, f = P['st'], P['f']
    br = sin(a) * (P['br'] + st)
    ln, hw = P['ln'], P['hw']
    hip = (P['bow'] * .5, 47 + P['dy'] + .6 * br, ln * .1)
    c = (P['bow'], 73 + P['dy'] * 1.05 + 1. * br, ln * .8)
    wind = lambda k, q=0.: (hw * k * 9 + 2.2 * sin(a - q) * k, -P['drag'] * k * 9)          # hacia dónde tira el viento: lados y espalda
    # --- alas: seis abanicos de hilo tenso con una aguja en cada punta
    if P['wg'] > .02:
        g = P['wg']
        for s in (-1, 1):
            for j, (turn, far, n) in enumerate(((.34, 96, 8), (.98, 80, 7), (1.66, 62, 6))):
                root = add(c, (s * 6, 6 - j * 5, -9))
                for i in range(n):
                    t = turn * (.45 + .55 * g) + (i / (n - 1) - .5) * .50 * g + .05 * sin(a - j - i * .3)
                    L = far * (.35 + .65 * g) * (1 - .32 * (i / (n - 1)) ** 1.6 + .05 * (i % 2))
                    mid = add(root, (s * sin(t) * L * .5, cos(t) * L * .5 + 5 * g, -7))
                    tip = add(root, (s * sin(t) * L, cos(t) * L, -11 - 3 * j))
                    R.cap(root, mid, 1.5, 1.35, y, 300 + j + 4 * (s > 0), 'hilo' if i % 2 else 'hilo2', -2.)
                    R.cap(mid, tip, 1.35, .9, y, 300 + j + 4 * (s > 0), 'hilo' if i % 2 else 'hilo2', -2.)
                    if i % 2 == 0:
                        R.cap(tip, add(tip, (s * sin(t) * 9, cos(t) * 9, -1)), 1.9, .4, y, 310 + j, 'oro', -1.6)
                for u in (.55, .78):                                                    # la trama que une los hilos
                    pts = []
                    for i in range(n):
                        t = turn * (.45 + .55 * g) + (i / (n - 1) - .5) * .50 * g + .05 * sin(a - j - i * .3)
                        L = far * (.35 + .65 * g) * (1 - .32 * (i / (n - 1)) ** 1.6) * u
                        pts.append(add(root, (s * sin(t) * L, cos(t) * L + 3 * g, -9 - 2 * j)))
                    E.tube(R, y, pts, [.95] * n, 314 + j, 'hilo2', -2.4)
    # --- capa: una sola, del hombro izquierdo, larga y rasgada
    seam, mids = [], []
    for i in range(7):
        u = i / 6
        p = add(c, (-19 + 33 * u, 10 - 2 * abs(u - .5), -9))
        wx, wz = wind(1.5, 1. + i * .5)
        q = add(p, (-9 + 11 * u + wx * .5, -36, -13 + wz * .6))
        low = max(2. + 6 * (i % 2), 5 + P['dy'] * .6 + P['lift'] * .5)
        e = (q[0] - 7 + 7 * u + wx, low, q[2] - 9 + wz)
        seam.append((p, e))
        mids.append(q)
        R.cap(p, q, 4.6, 6.6, y, 20 + i % 2, 'vino', -1.)
        R.cap(q, e, 6.6, 3.6 if i % 2 else 2., y, 20 + i % 2, 'vino', -1.)
    for u, v in [(i / 12, .93) for i in range(13)] + [(.5 + .2 * cos(g), .36 + .17 * sin(g)) for g in np.linspace(.3, 5.4, 15)] + [(.5 + .1 * cos(g), .36 + .09 * sin(g)) for g in np.linspace(3.4, 8.6, 8)]:          # bordado: la cenefa y el aro roto
        i = min(5, int(u * 6))
        w = u * 6 - i
        A, Z = (B.mix(seam[i][k], seam[i + 1][k], w) for k in (0, 1))
        M = B.mix(mids[i], mids[i + 1], w)
        R.ell(add(B.mix(A, M, v * 2) if v < .5 else B.mix(M, Z, v * 2 - 1), (0, 0, -5.4)), (1.25, 1.25, 1.1), y, 24, 'oro', .4)
    # --- piernas: grebas finas que asoman por la abertura
    feet = []
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else pi)
        foot = (s * (7 + P['wide']) + P['bow'] * .2, 3.5 + 6 * max(0, sin(ph)) * st + P['lift'], 9 * cos(ph) * st + (P['step'] if s > 0 else -.8 * P['step']))
        knee = (s * (9 + P['wide'] * .8), (foot[1] + hip[1]) * .5, foot[2] * .5 + 5 + P['kn'])
        R.cap((s * 6 + hip[0], hip[1], hip[2]), knee, 6.6, 4.8, y, 7 + i, 'noche', -.2)
        R.cap(knee, add(foot, (0, 2, 0)), 5., 3.1, y, 9 + i, 'oro2', .2)
        E.spike(R, y, add(knee, (0, -3, 3)), add(knee, (0, 9, 6)), 3.7, 11 + i, 'oro', 1.)
        R.cap(foot, add(foot, (0, -1.5, 8)), 3.3, 1.4, y, 13 + i, 'oro2', .3)
        feet.append(foot)
    # --- túnica de pliegues: cintura mínima y vuelo enorme
    n = 17
    for i in range(n):
        t = (i + .5) / n * TAU
        front = sin(t)                                                                  # 1 delante, -1 detrás
        if front > .90:
            continue                                                                    # la abertura
        flare = (17 + 10 * P['sk']) * (1 + .1 * sin(i * 2.3))
        wx, wz = wind(1.1, .6 + i * .4)
        p = add(hip, (9.5 * cos(t), 3, 8 * front))
        m = add(hip, (flare * .72 * cos(t) + wx * .35, -20, flare * .62 * front + wz * .35))
        lo = (hip[0] + flare * 1.25 * cos(t) + wx, max(2.4, 2.4 + P['lift'] * .8 + 8 * P['sk'] * (i % 2)), hip[2] + flare * 1.1 * front + wz + 2)
        cloth = 'marfil' if i % 2 else 'plisado'
        R.cap(p, m, 3.3, 4.5, y, 30 + i % 2, cloth, .1 + .3 * (i % 2))
        R.cap(m, lo, 4.5, 5.0, y, 30 + i % 2, cloth, .1 + .3 * (i % 2))
        if i % 2:
            R.cap(add(lo, (-3.6 * sin(t), .8, 3.6 * cos(t))), add(lo, (3.6 * sin(t), .8, -3.6 * cos(t))), 1.35, 1.35, y, 33, 'oro', 3.6)
    w = 1.4 * sin(a - 1.2)
    for s in (-1, 1):                                                                   # dos estolas de noche, bordadas
        R.cap(add(hip, (s * 5, 1, 8)), (hip[0] + s * 8 + w, hip[1] * .5, 15 + ln * .2), 3.5, 4., y, 35, 'noche', 2.)
        R.cap((hip[0] + s * 8 + w, hip[1] * .5, 15 + ln * .2), (hip[0] + s * 9.5 + w * 2, 7 + P['lift'], 18), 4., 2.8, y, 35, 'noche', 2.)
        for k in range(4):
            u = .2 + k * .2
            R.ell((hip[0] + s * (6 + 3.4 * u) + w * u, hip[1] * (1 - u * .86) + P['lift'] * u, 12.5 + 8 * u), (1.5, 1.9, 1.2), y, 36, 'hilo', 3.4)
    # --- faldares de escama y cinturón
    for s in (-1, 1):
        for j in range(3):
            p = add(hip, (s * (8.5 + j * 2.2), 1 - j * 6.5, 6 - j * 1.6))
            R.ell(p, (6.2 - .5 * j, 5.4, 5.4), y, 40 + j + 4 * (s > 0), 'oro2', 1.2 - .2 * j)
            R.cap(add(p, (-4.4, -3.9, 3)), add(p, (4.4, -3.9, 3)), .9, .9, y, 48, 'oro', 2.2)
    R.ell(add(hip, (0, 4, 0)), (10.6, 3., 8.8), y, 50, 'noche', .8)
    for i in range(9):                                                                  # cadena de gemas, caída hacia un lado
        g = -1.5 + i / 8 * 3.
        q = add(hip, (11.4 * sin(g), .5 - 2.5 * cos(g) - 1.6 * sin(g), 9.6 * cos(g)))
        R.ell(q, (1.9, 2.1, 1.5), y, 53, 'oro', 2.)
        R.ell(add(q, (0, 0, 1.3)), (.95, 1.1, .8), y, 54, 'hilo', 2.6)
    R.ell(add(hip, (0, 4, 8.4)), (3.9, 3.9, 2.2), y, 51, 'oro', 2.)
    R.ell(add(hip, (0, 4, 10.)), (1.9, 1.9, 1.4), y, 52, 'hilo', 2.8)
    # --- torso: coraza ceñida con nervaduras
    R.cap(add(hip, (0, 5, 0)), add(c, (0, -7, 0)), 8.2, 9.4, y, 4, 'noche', .2)
    R.ell(add(c, (0, 1, 0)), (14.5, 11, 9.8), y, 3, 'oro2', .3)
    for s in (-1, 1):
        R.ell(add(c, (s * 5.6, 0, 5.6)), (6.6, 6.2, 5.2), y, 60 + (s > 0), 'oro2', .9)
        for k in range(3):                                                              # nervios dorados que bajan al ombligo
            R.cap(add(c, (s * (11.5 - k * 2.6), -3 - k * 4, 7.6)), add(c, (s * 1.2, -9 - k * 5.4, 9.4)), 1., .8, y, 62, 'oro', 1.9)
        R.cap(add(c, (s * 13, 8.5, 1)), add(c, (s * 3, 12, 2)), 4.4, 3.8, y, 63, 'noche', .5)
    R.cap(add(c, (0, 5, 10.2)), add(c, (0, -4, 10.6)), 1.2 * P['core'], .8, y, 65, 'hilo', 3.2)
    # --- cabeza
    hd = add(c, (P['hx'], 30 + P['hd'] + .5 * br, 4 + ln * .3))
    R.cap(add(c, (0, 9, 1)), add(hd, (0, -5, 0)), 3.8, 3.3, y, 15, 'piel' if f else 'noche', .4)
    R.ell(hd, (8.4, 9.6, 8.4), y, 1, 'piel' if f else 'marfil', .5)
    R.cap(add(hd, (0, -2.5, 3.2)), add(hd, (0, -10.4, 5.)), 6.4, 2.6, y, 1, 'piel', .7)           # barbilla fina: siempre se ve
    # --- melena: haces gruesos que nacen detrás y vuelan enteros
    for j in range(11):
        u = j / 10 * 2 - 1
        wx, wz = wind(1. + .5 * abs(u), .7 + j * .55)
        root = add(hd, (u * 6.2, 5.5 - 2.5 * abs(u), -2.6))
        L = (66 - 12 * abs(u) + 8 * (j % 3)) * P['hl']
        rise = P['hr'] * (16 - 6 * abs(u))
        pts = [root]
        for q in range(1, 9):                                                           # cae, se va con el viento y ondula como si pesara
            v = q / 8
            curl = sin(a - v * 5. + j * 1.3) * (1. + 4.2 * v)
            x = u * (3 + 9 * v + P['hr'] * 34 * v) + wx * 2.5 * v ** 1.3 + curl * .8
            h = -L * 1.1 * v ** 1.15 + rise * sin(v * 2.6) * 1.5 + abs(hw) * 9 * v + curl * .5
            pts.append(add(root, (x, h, -6.5 - 2 * v + wz * 2.3 * v)))
        pts = [(x, max(3., h), z) for x, h, z in pts]
        rad = (3.2, 4.2, 4.4, 4.2, 3.8, 3.3, 2.7, 1.9, .5)
        tone = 'hilo' if j % 2 else 'hilo2'
        E.tube(R, y, pts[:6], rad[:6], 110 + j % 3, tone, -.6 + .25 * (j % 2))
        E.tube(R, y, pts[5:], rad[5:], 110 + j % 3, 'hilo2' if j % 2 else 'punta', -.6 + .25 * (j % 2))
    for s in (-1, 1):                                                                   # dos mechones por delante del hombro
        w = 2.2 * sin(a - .8 + s)
        E.tube(R, y, [add(hd, v) for v in ((s * 7.4, 3, 1), (s * 11.5, -8, 2.5), (s * 13 + w + hw * 3, -21, 5), (s * 12 + w * 1.8 + hw * 7, -35 * P['hl'], 6))], (2.3, 2.7, 2.1, .4), 114, 'hilo', 1.)
    if f:                                                                               # sin yelmo: raya al medio y los ojos por fin abiertos
        for s in (-1, 1):
            E.tube(R, y, [add(hd, v) for v in ((s * .4, 9.6, 3.4), (s * 4.6, 8.2, 5.4), (s * 7.6, 3.4, 4.4), (s * 8.8, -3, 2.6))], (2.1, 2.7, 2.5, 1.6), 115 + (s > 0), 'hilo', .8)
            R.ell(add(hd, (s * 3.6, 7.8, -.6)), (5.2, 4., 7.4), y, 117 + (s > 0), 'hilo2', .5)
            E.spike(R, y, add(hd, (s * 6.4, 7, 1)), add(hd, (s * 12, 16, -3)), 1.9, 105, 'oro', 1.)          # lo que queda del yelmo
    else:                                                                               # yelmo sin ojos: careta lisa, cresta y una sola costura
        R.ell(add(hd, (0, 3.2, .2)), (9., 8.6, 9.2), y, 101, 'oro', 1.)
        R.cap(add(hd, (0, 11.4, 1)), add(hd, (0, 1.6, 10.6)), 2.2, 1.6, y, 105, 'oro', 1.8)          # la quilla, hasta el pico de la visera
        for s in (-1, 1):
            E.tube(R, y, [add(hd, v) for v in ((0, -1.6, 11.6), (s * 5., .4, 8.6), (s * 8.6, 3., 2.5), (s * 8., 5, -5))], (1.3, 1.6, 1.7, 1.2), 108, 'marfil', 2.)          # el ala de la visera
            for k in range(4):                                                          # rendijas
                R.cap(add(hd, (s * (1.7 + k * 1.7), 4.4 + k * .25, 9.2 - k * 1.1)), add(hd, (s * (1.9 + k * 1.75), 1.6 + k * .5, 10.2 - k * 1.25)), .5, .5, y, 107, 'fauce', 2.6)
            E.tube(R, y, [add(hd, v) for v in ((s * 8.4, 2, 1.5), (s * 7.8, -5, 3), (s * 4.6, -10.4, 5))], (2.5, 2.2, .6), 106, 'oro', 1.1)          # carrillera
            # Donde otra llevaría alas, dos medias tijeras barridas hacia atrás.
            E.tube(R, y, [add(hd, v) for v in ((s * 7.4, 6, 1), (s * 12.4, 11, -6), (s * 17., 18, -14), (s * 18.6, 27, -24))], (2.9, 3.2, 2.4, .4), 118 + (s > 0), 'marfil', .9)
            E.tube(R, y, [add(hd, v) for v in ((s * 8.6, 4, .5), (s * 14.6, 8.4, -7), (s * 19.4, 15, -15), (s * 19.8, 25, -24))], (1.3, 1.3, 1.1, .4), 127 + (s > 0), 'oro', 1.2)
            R.ell(add(hd, (s * 8.8, 4.6, 1.6)), (2.6, 2.6, 2.2), y, 129, 'oro', 2.)
            R.ell(add(hd, (s * 9.8, 4.6, 2.6)), (1.15, 1.15, 1.1), y, 130, 'hilo', 2.6)
    # --- corona: un aro fino de agujas detrás de la cabeza. Está roto: le falta un trozo
    k = P['crown']
    if k > .05:
        o = add(hd, (0, 6, -6))
        r = 17. * k
        E.tube(R, y, [add(o, (r * cos(t), r * sin(t), 0)) for t in np.linspace(-.5, 2.2, 14)], [1.5] * 14, 120, 'oro', .2)
        E.tube(R, y, [add(o, (r * cos(t), r * sin(t), 0)) for t in np.linspace(2.75, 3.65, 6)], [1.5] * 6, 121, 'oro', .2)
        for i in range(15):
            t = -.42 + i / 14 * 4.
            if 2.2 < t < 2.75:
                continue
            L = (22 if i % 2 else 12) * k
            R.cap(add(o, (r * cos(t), r * sin(t), 0)), add(o, ((r + L) * cos(t), (r + L) * sin(t), -2)), 1.5, .35, y, 122 + i % 2, 'oro' if i % 2 else 'marfil', 0.)
    # --- cuello de piel, claro: separa la cabeza de todo lo oscuro
    for j in range(23):
        g = -2.9 + j / 22 * 5.8
        p = add(c, (12.5 * sin(g), 12.5 - 2. * max(0, cos(g)), 8 * cos(g) - 1.5))
        R.cap(p, add(p, (5.5 * sin(g), -4.2 - 2.2 * (j % 2), 4. * cos(g) + .5)), 4.1, 1.1, y, 131 + j % 3, 'pluma', .7 + .4 * (j % 2))
    for s in (-1, 1):
        R.cap(add(c, (s * 11, 7, 7)), add(c, (s * 1.5, -1.5, 12)), 2.9, 2., y, 135, 'vino', 1.7)          # el embozo de la capa
    R.ell(add(c, (0, -2, 13.5)), (2.9, 2.9, 1.8), y, 136, 'oro', 2.4)
    R.ell(add(c, (0, -2, 15)), (1.3, 1.3, 1.), y, 137, 'hilo', 3.)
    # --- brazos
    hands = []
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']
        sh = add(c, (s * 16.5, 7, 0))
        hand = (x * s + P['bow'], h + .8 * br, z + ln * .3)
        e, hand = F.bend(sh, hand, 20, 20, (s * 1., -.4, -.3))
        hands.append(hand)
        if s > 0:                                                                       # el brazo de verdad: guantelete
            R.cap(sh, e, 4.4, 3.7, y, 5, 'piel', .3)
            R.cap(F.part_of(e, hand, .05), F.part_of(e, hand, .8), 4.4, 5., y, 70, 'oro2', .7)
            R.cap(F.part_of(e, hand, .76), F.part_of(e, hand, .84), 5.6, 5.6, y, 71, 'oro', .9)
            E.spike(R, y, F.part_of(e, hand, .1), add(e, (s * 8, 6, -4)), 2.6, 72, 'oro', .9)
            R.ell(hand, (4., 3.9, 3.8), y, 73, 'noche', 1.)
        else:                                                                           # el brazo de telar: dos varas y los hilos que hacen de mano
            d = np.subtract(hand, e)
            d = d / (np.linalg.norm(d) + 1e-6)
            o = np.array((d[1], -d[0], 0)) * 2.7
            for v in (-1, 1):
                R.cap(tuple(sh + o * v), tuple(e + o * v), 1.6, 1.5, y, 74, 'oro', .6)
                R.cap(tuple(e + o * v), tuple(np.array(hand) + o * v), 1.5, 1.4, y, 74, 'oro', .6)
            for q in range(7):
                u = (q + .5) / 7
                p = F.part_of(sh, e, u * 2) if u < .5 else F.part_of(e, hand, u * 2 - 1)
                R.cap(tuple(np.array(p) - o * .9), tuple(np.array(p) + o * .9), .95, .95, y, 75, 'hilo', 1.4)
            R.ell(e, (4.1, 4.1, 3.9), y, 76, 'oro2', 1.)
            R.ell(hand, (3.5, 3.5, 3.3), y, 77, 'oro', 1.)
            for j in range(4):
                g = (j - 1.5) * .42
                tip = np.array(hand) + d * 9.5 * cos(g) + np.array((-d[1], d[0], .4)) * 9.5 * sin(g)
                R.cap(hand, tuple(tip), 1.5, .5, y, 78, 'hilo', 1.4)
        R.ell(add(sh, (s * 1.5, 1.5, 0)), (7.6, 6., 7.), y, 80 + i, 'oro2', 1.1, keep=lambda p, q, r: q > -.5)          # hombrera en tres hojas
        for j in range(3):
            q = add(sh, (s * (2 + j * 3.4), 4 - j * 3.2, 1))
            R.cap(q, add(q, (s * (9 - j), 5.5 - 5 * j, -3)), 3.7, .6, y, 82 + j + 4 * i, 'oro' if j == 0 else 'oro2', 1.3)
    tip = media_tijera(R, y, hands[0], P['bl'], 200, 92. * P['long'], P['core'])
    if P['two'] > .5:
        media_tijera(R, y, hands[1], P['b2'], 220, 78. * P['long'], P['core'])
    return hd, add(c, (0, 8, -9))


# La cara se pinta entera a mano, píxel a píxel: a este tamaño, modelada, no tiene ni barbilla ni mirada.
# p q s piel, de la luz a la sombra; H pelo en sombra; b ceja, k línea, w blanco, r e iris; u d L l labios. De frente, tres cuartos y perfil.
FACES = dict(
    front='''
...............
......HpH......
....HHpppHH....
...HpppppppHH..
..HHpppppppqHH.
.HHbpppppppbHH.
.HpbbbpppbbbqH.
.Hpppbpppbpqqq.
.kkkkkpppkkkkk.
.qkrrwkpkwrrkq.
.ppkekpppkekqq.
.pppssppqssqqq.
.ppppppppqqqqq.
..ppppppqqpqq..
..pppppsqspqq..
..ppppppppqqq..
...ppuupuuqq...
...pddddddqq...
....pLLLLqq....
....ppllqqq....
.....ppsqq.....
.....pppqq.....
......kkk......''',
    quarter='''
..............
......HHppHH..
....HHpppppHH.
..HHpppppppppH
.HHqpppppppppH
.Hqpbpppppppb.
.Hqppbbbppbbp.
.Hqpppppbpbpp.
.HqpkkkkkpkkkH
.HqppkrrwkkrrH
.Hqqppkekpqkk.
.Hqqpppssppsp.
.Hqqqppppppppp
.Hqqqqppppppp.
..Hqqqppppqss.
..Hqqqpppppp..
..HqqqqppuupH.
...qqqqpddddH.
...sqqqppLLL..
....sqqqpll...
....sqqqpps...
.....sqqppp...
......kkkkk...''',
    side='''
...........
...HHHH....
HHHHppppH..
HHpppppppH.
Hqpppppppp.
Hqpppppppb.
Hqppppbbbp.
Hqpppppppp.
Hqqppkkkkk.
Hqqpppkrrw.
Hqqppppkek.
Hqqpppppsp.
Hqqqppppppp
Hqqqqppppps
.Hqqqpppps.
.Hqqqqpppp.
.Hqqqqppuu.
..sqqqpddd.
..sqqqppLL.
...sqqqpl..
...sqqqqpp.
....sqqqpp.
.....kkkkk.''')
FACES = {k: v.strip().split() for k, v in FACES.items()}
SHUT = dict(k='k', r='q', w='q', e='q')
TONES = dict(H='#7c1a30', b='#a03038', k='#3c1428', r='#ffb040', e='#d8582c', w='#fff4e0', p='#f4d4c0', q='#dcaa9c', s='#a87470', u='#a01c3c', d='#5c1028', L='#f07078', l='#c83450')


def finish(o, at, yaw, P):
    """La cara, encima del dibujo ya hecho. Solo tapa piel, pelo y línea: lo que pase por delante (manos, hoja, yelmo) se queda."""
    ang = (yaw + P['tw'] + pi) % TAU - pi
    far = abs(ang)
    if far > 1.95:
        return
    face = FACES['front' if far < .36 else 'quarter' if far < 1.2 else 'side']
    under = {tuple(c) for c in F.MAT['mk_piel']}
    below = set(under)
    if P['f']:
        under |= {tuple(c) for k in ('mk_hilo', 'mk_hilo2', 'mk_punta') for c in F.MAT[k]}
    wide, tall = len(face[0]), len(face)
    mid = at[0] + 4.5 * sin(ang) + (.5 if far < .36 else 0)
    left, top = round(mid - wide / 2), round(at[1] - (9 if P['f'] else 6))
    if not P['f'] and far >= .36:
        left += 1 if ang > 0 else -1
    for h in range(max(0, top - 2), min(o.shape[0], top + tall + 9)):
        for x in range(max(0, left - 5), min(o.shape[1], left + wide + 5)):
            here = tuple(o[h, x, :3])
            j, i = h - top, x - left
            mark = '.'
            if 0 <= j < tall and 0 <= i < wide:
                mark = face[j][i if ang >= 0 else wide - 1 - i]
                mark = SHUT.get(mark, mark) if P['eye'] <= .3 and j > 7 and j < 12 else mark
            if mark != '.' and (here in under) and o[h, x, 3]:
                o[h, x, :3] = F.hx(TONES[mark])
            elif mark == '.' and here in below and P['f']:          # sobra de la cabeza modelada: cuello en sombra o pelo
                neck = j > 14 and abs(x - at[0] - 1 * sin(ang)) < 4
                o[h, x, :3] = F.hx(TONES['s' if neck and j < tall + 3 else 'q' if neck else 'H'])


# --- posturas. rh/lh: manos. bl/b2: hacia dónde apunta cada hoja. sk: vuelo de la falda. hr: melena que sube. hw/drag: viento de lado y de espalda.
STILL = dict(tw=.12, f=0., dy=0., ln=3., bow=0., hx=0., hd=0., wide=1., step=3., lift=0., kn=0., sk=.25, hl=1., hr=.12, hw=-.9, drag=.3, wg=0., crown=1., core=1., eye=1., long=1., two=0.,
             rh=(25., 46., 8.), lh=(21., 47., 8.), bl=(.62, -.40, .5), b2=(-.62, -.34, .4), st=0., br=0.)
KEYS = dict(
    sleep=dict(dy=-23., ln=13., hd=-7., step=14., kn=9., wide=3., sk=1., hl=.9, hw=0., drag=-.25, rh=(7., 47., 27.), lh=(7., 50., 27.), bl=(0., -1., .04), eye=0., core=.4, tw=0.),
    stun=dict(dy=-16., ln=15., hd=-4., hx=2., step=11., kn=7., sk=.8, hw=-.2, rh=(21., 33., 22.), lh=(25., 22., 13.), bl=(.7, -.3, .5), core=.7, eye=.4),
    roar=dict(dy=5., ln=-7., hd=2., wide=3., hr=.55, sk=.8, hw=.2, drag=.5, rh=(34., 86., -2.), lh=(32., 70., 6.), bl=(.45, .85, -.2), b2=(-.6, .75, -.1), core=1.5, eye=1.5),
    curl=dict(dy=-15., ln=17., hd=-7., step=9., kn=6., sk=.9, hr=.1, rh=(11., 58., 20.), lh=(12., 62., 20.), bl=(-.2, -.9, .3), b2=(.2, -.9, .3), core=1.3, eye=.4, wg=0.),
    burst=dict(dy=9., ln=-9., hd=3., lift=12., wide=4., hr=1., sk=1.1, hw=0., drag=.3, rh=(44., 80., 2.), lh=(44., 80., 2.), bl=(.8, .55, 0.), b2=(-.8, .55, 0.), core=1.7, eye=1.7),
    die1=dict(dy=-4., ln=-10., hd=4., hr=.3, sk=.6, rh=(33., 62., 4.), lh=(30., 66., 8.), bl=(.9, .3, 0.), core=1.4),
    die2=dict(dy=-23., ln=9., hd=-4., step=14., kn=9., wide=3., sk=1., rh=(16., 36., 25.), lh=(11., 62., 17.), bl=(.2, -.95, .1), core=1.2, eye=.6),
    die3=dict(dy=-31., ln=23., hd=-12., step=15., kn=9., wide=4., sk=1.3, hl=.85, rh=(29., 10., 20.), lh=(18., 9., 26.), bl=(.95, -.05, .25), core=.5, eye=0., crown=.8))
ACTS = dict(
    # La estocada: el cuerpo entero detrás de la punta.
    a=('Hilván', dict(dy=-7., ln=-9., tw=-.5, step=-9., hw=.5, rh=(21., 62., -19.), lh=(22., 63., 21.), bl=(.1, .1, 1.), eye=1.5, core=1.3),
       dict(dy=-9., ln=25., tw=.3, step=19., kn=4., hw=0., drag=1.6, sk=.7, rh=(9., 55., 43.), lh=(27., 54., -15.), bl=(-.05, -.05, 1.), eye=1.6, core=1.4),
       dict(dy=-7., ln=13., step=13., drag=.5, rh=(20., 34., 26.), bl=(.3, -.28, .8), eye=.7)),
    # El tajo: de abajo atrás a arriba delante, con la falda abierta por el giro.
    b=('Corte al bies', dict(dy=-5., ln=5., tw=-.9, step=7., hw=-.6, sk=.5, rh=(33., 32., -13.), lh=(14., 60., 19.), bl=(.75, -.5, -.5), eye=1.5, core=1.3),
       dict(dy=1., ln=11., tw=.85, step=13., hw=1.5, sk=1.1, rh=(25., 76., 25.), lh=(29., 48., -11.), bl=(-.75, .5, .45), eye=1.6, core=1.4),
       dict(dy=-3., ln=7., tw=.45, hw=.6, sk=.5, rh=(12., 62., 23.), bl=(-.7, -.2, .6), eye=.7)),
    # Alza la mano de hilo: llama, ata o suelta.
    c=('Sí a todo', dict(dy=3., ln=-5., hd=2., hr=.35, sk=.5, lh=(25., 92., 11.), rh=(29., 42., 0.), bl=(.5, -.8, 0.), eye=1.5, core=1.6),
       dict(dy=-2., ln=9., hr=.2, sk=.6, drag=.5, lh=(13., 58., 39.), rh=(31., 46., -6.), bl=(.7, -.6, -.2), eye=1.7, core=1.8),
       dict(ln=7., lh=(20., 40., 17.), eye=.7)),
    # Suspendida en el aire, recogida: el instante de silencio antes de la danza.
    d=('Mil puntadas', dict(dy=17., ln=3., lift=21., wide=-2., kn=7., hr=.5, sk=1.1, hw=.1, drag=0., rh=(13., 84., 9.), lh=(15., 76., 13.), bl=(-.8, .25, .5), eye=1.7, core=1.7),
       dict(dy=7., ln=17., tw=.9, lift=11., hr=.3, hw=1.9, sk=1.3, rh=(37., 66., 23.), lh=(31., 78., -9.), bl=(.9, .1, .4), b2=(-.7, .6, -.3), eye=1.8, core=1.8),
       dict(dy=-13., ln=13., step=13., kn=6., sk=.9, rh=(19., 32., 25.), bl=(.1, -.85, .5), eye=.5), dict(dy=12., ln=9., tw=-.9, lift=17., hr=.5, hw=-1.9, sk=1.3, rh=(31., 52., 29.), bl=(-.6, -.5, .6), eye=1.8, core=1.8)),
    # Cae en picado con la hoja por delante.
    e=('Flor de hilo', dict(dy=21., ln=-7., lift=25., hr=.8, sk=1., rh=(9., 96., 7.), lh=(9., 99., 9.), bl=(0., .95, -.3), b2=(.1, .95, -.3), eye=1.7, core=1.8),
       dict(dy=-21., ln=23., hd=-5., step=13., kn=9., wide=4., sk=1.5, hr=1., rh=(6., 42., 31.), lh=(7., 45., 31.), bl=(0., -1., .1), b2=(.1, -1., .1), eye=1.8, core=1.9),
       dict(dy=-21., ln=17., hd=-6., step=13., kn=9., wide=3., sk=1.1, hr=.2, rh=(6., 44., 29.), lh=(8., 46., 29.), bl=(0., -1., .1), b2=(.1, -1., .1), eye=.5)))
# Segunda forma: lo que cambia en todas las posturas; wg según cuánto se abre.
SECOND = dict(f=1., crown=0., two=1., hr=.35, hl=1.12, wg=.85, core=1.3, sk=.5, lh=(27., 42., 9.))
WINGS = dict(sleep=0., stun=.25, roar=1.05, curl=.1, burst=1.15, die1=.6, die2=.3, die3=.12)


def second(boss):
    """La misma tabla de posturas, sin yelmo, con las dos hojas y las alas."""
    still = {**STILL, **SECOND}
    keys = {k: {**v, 'crown': 0., 'wg': WINGS[k], 'hr': max(v.get('hr', 0.), .2)} for k, v in KEYS.items()}
    acts = {k: (v[0],) + tuple({'wg': g, **q, 'hr': q.get('hr', .25) + .1} for q, g in zip(v[1:], (.7, 1., .5, 1.))) for k, v in ACTS.items()}
    return {**boss, 'still': still, 'keys': keys, 'acts': acts}
