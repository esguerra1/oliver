"""Criaturas de las Ruinas del Eclipse (boceto): mármol, tela color vino y luz de un sol que no se pone. Mismo formato que foes_*.py."""
import escena_base  # noqa: F401  (rutas)
import math
import numpy as np
import build_characters as B, figure as F
from creature import SIDES, TAU, cos, drive, sin, spike, tube
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    marmol='#6b5a72 #a08fa0 #d2c2c0 #fff4e2 #3e2f48', marmol2='#43364e #6a5870 #93808f #c6b4b4 #271d31', vino='#3a1230 #66203f #9c3450 #dd6a68 #220a1e',
    noche='#14101f #241c34 #3d3152 #6e5c86 #0b0812', oro='#6e3a1e #b06f2c #eab04a #fff0ae #3c1c1c', sol='#f0a63c #ffd76a #fff0b0 #fffdf0 #a8541e',
    cielo='#16173a #24285a #454a8c #b8c4ff #0b0b20').items()})
F.NAMES[:] = list(F.MAT)
add = B.add


def ring(R, y, c, r, tilt, spin, part, mat, w=1.2, hueco=.7, n=30, bias=1.):
    """Aro roto e inclinado: el motivo del lugar."""
    for i in range(n):
        t = spin + hueco / 2 + i / (n - 1) * (TAU - hueco)
        R.ell(add(c, (r * cos(t), r * sin(t) * sin(tilt), r * sin(t) * cos(tilt))), (w, w, w), y, part, mat, bias)


def dusk_hound(R, y, clip, u):
    """Can de Penumbra: galgo de sombra con media luna de hueso por cara y una cola que es un jirón de noche."""
    d = drive(clip, u); a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 19 + 1.8 * sin(a * 2) * st + .8 * d['breath'] - 3.5 * cr + 2 * hit - 12 * fall; z = 5 * hit - 4 * cr
    c, hip = (0, h + 2, 8 + z), (0, h, -11 + z * .6)
    tube(R, y, (add(c, (0, 1, 3)), (0, h - .5, -2 + z), hip), (8.4, 6.2, 6.8), 3, 'noche', .1)
    for i in range(4):                                                          # lomo con llamas de sombra
        q = B.mix(add(c, (0, 7, 2)), add(hip, (0, 6, 0)), i / 3)
        R.cap(q, add(q, (0, 7 - i * .8 + 1.2 * sin(a + i), -7)), 3.2, .5, y, 30 + i, 'cielo', .4)
    for i in range(4):
        s, front = SIDES[i % 2], i < 2
        ph = a + (0 if front else 2.4) + (.5 if s > 0 else 0)
        base = add(c if front else hip, (s * 5.6, -2, 0))
        foot = (s * (7.5 + 3 * fall), 2.4 + 5 * max(0, sin(ph)) * st, base[2] + 9 * cos(ph) * st + (6 * hit if front else -3 * hit) + (1 if front else -2))
        k = add(B.mix(base, foot, .5), (s * 1.5, 1, 3.5 if not front else -2.5))
        R.cap(base, k, 4.4, 2.7, y, 7 + i, 'noche', .2); R.cap(k, foot, 2.7, 2.3, y, 7 + i, 'noche', .4); R.ell(add(foot, (0, -.4, 1.6)), (3.1, 2.1, 4), y, 107 + i, 'marmol', .5)
    tail = [add(hip, v) for v in ((0, 3, -4), (0, 9, -11), (3 * sin(a), 18, -14), (5 * sin(a - .8), 27, -11))]
    tube(R, y, tail, (3.4, 4.4, 3.4, .5), 20, 'cielo', .3)
    hd = add(c, (0, 7 - 2 * cr - 1 * fall, 9 + 3 * hit))
    R.cap(add(c, (0, 3, 3)), hd, 6, 5, y, 15, 'noche', .2); R.cap(hd, add(hd, (0, -4, 8)), 5.4, 3, y, 1, 'noche', .6)
    for s in SIDES:                                                             # la media luna: máscara y cuernos en una pieza
        m = [add(hd, v) for v in ((0, -3.5, 8.6), (s * 7, .5, 7), (s * 12.5, 8, 4.5), (s * 13, 17.5, 2.5), (s * 8.5, 25, 1))]
        tube(R, y, m, (4.4, 4.8, 4.2, 3., .4), 101, 'marmol', 1.4)
        R.cap(add(hd, (s * 2.6, -1, 13)), add(hd, (s * 7.2, 2.8, 11.4)), 1.7, 1.2, y, 105, 'sol', 3.)
    R.ell(add(c, (0, 1, 8)), (6.8, 2., 5), y, 40, 'oro', .9)


def gnomon_guard(R, y, clip, u):
    """Centinela del Gnomon: un reloj de sol que anda. El disco es su escudo y la aguja, su espada."""
    d = drive(clip, u); a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    b = 27 + 1.4 * abs(sin(a)) * st + .7 * d['breath'] + 2 * cr - 3 * hit - 14 * fall; lean = 3 * st - 4 * cr + 8 * hit - 7 * d['hurt'] + 6 * fall
    c = (0, b + 6, lean * .6)
    for i, s in enumerate(SIDES):
        ph = a + (0 if s > 0 else math.pi); foot = (s * (10 + 4 * fall), 4 + 4 * max(0, sin(ph)) * st, 7 * cos(ph) * st)
        R.cap((s * 7, max(8, b - 8), 0), foot, 6.6, 6.2, y, 7 + i, 'marmol2', .1); R.ell(add(foot, (0, -.8, 1.5)), (7.6, 4, 8.4), y, 107 + i, 'marmol', .4)
        R.cap(add(foot, (0, 5, 0)), add(foot, (0, 7, 0)), 7.2, 7.2, y, 117 + i, 'oro', .5)
    R.ell(c, (16, 15, 11), y, 3, 'marmol2', .1)
    face = add(c, (0, 1, 10)); veta = lambda p, q, r: np.abs(p * .8 + .22 * np.sin(q * 5)) < .05
    R.ell(add(c, (0, 1, 5)), (23, 23, 8), y, 20, 'oro', .4); R.ell(add(c, (0, 1, 8)), (20.4, 20.4, 7), y, 21, ('marmol', veta, 'marmol2'), .8)
    ring(R, y, add(face, (0, 0, 5.2)), 14, pi2, 0, 22, 'marmol2', 1.0, .5, 34, 1.6)
    for i in range(12):                                                         # horas; las de la noche, apagadas
        t = i / 12 * TAU; on = sin(t) > -.3
        R.cap(add(face, (17.2 * cos(t), 17.2 * sin(t), 3.2)), add(face, (19 * cos(t), 19 * sin(t), 2.6)), 1.3, 1.1, y, 23, 'sol' if on else 'noche', 2.4)
    R.ell(add(face, (0, 0, 6)), (5.4, 5.4, 3), y, 24, 'noche', 2.2); R.ell(add(face, (0, 0, 8.4)), (2.6, 2.6 if clip != 'hurt' else 1, 1.6), y, 25, 'sol', 3.)
    for i, s in enumerate(SIDES):
        sh = add(c, (s * 21, 8, 0)); hand = (s * (25 - 10 * hit * (s > 0)) , b - 4 + (26 * cr if s > 0 else 4 * cr), 7 + 16 * hit * (s > 0))
        e, hand = F.bend(sh, hand, 11, 11, (s * 1., -.2, -.4))
        R.ell(sh, (8, 7.4, 8), y, 113 + i, 'marmol', .7); R.ell(add(sh, (0, -2.6, 0)), (8.6, 1.8, 8.4), y, 115 + i, 'oro', .9)
        R.cap(sh, e, 5, 4.4, y, 5 + i, 'marmol2', .3); R.cap(e, hand, 5, 5.6, y, 5 + i, 'marmol2', .4); R.ell(hand, (5.8, 5.6, 5.8), y, 15 + i, 'marmol', .8)
        if s > 0:                                                               # la aguja del reloj
            w = np.array((.25, 1 - 1.0 * hit, .1 + 1.0 * hit)); w = w / np.linalg.norm(w)
            R.cap(add(hand, w, -7), add(hand, w, 5), 1.8, 1.8, y, 30, 'noche', 1.); R.cap(add(hand, w, 7), add(hand, w, 30), 4.4, 3.4, y, 31, 'oro', 1.); R.cap(add(hand, w, 30), add(hand, w, 42), 3.4, .4, y, 31, 'oro', 1.)
            R.cap(add(hand, w, 9), add(hand, w, 34), 1.4, 1, y, 32, 'sol', 3.4)
    R.cap(add(c, (0, 21, 2)), add(c, (0, 28, 0)), 5.6, 2, y, 40, 'vino', .5)


def dawnless_lamplighter(R, y, clip, u):
    """Farolero sin Alba: encorvado bajo un sombrero enorme, con un farol donde guarda un eclipse pequeño."""
    d = drive(clip, u); a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    b = 30 + .9 * abs(sin(a)) * st + .7 * d['breath'] + 2 * cr - 2 * hit - 17 * fall; lean = 4 + 2 * st - 5 * cr + 7 * hit - 8 * d['hurt']
    top = (0, b + 7, lean)
    for i in range(9):                                                          # abrigo largo en tiras
        t = i / 9 * TAU + .2; w = 1.5 * sin(a + i) * (st + .4)
        R.cap(add(top, (5 * cos(t), 0, 5 * sin(t))), (12 * cos(t) + w, 4 + 2 * (i % 2), 10 * sin(t) + lean * .1 - 2 * st), 5.4, 4.4, y, 20 + i % 2, 'vino', .1)
    R.ell(add(top, (0, 1, 0)), (11, 7.5, 9), y, 3, 'vino', .5); R.ell(add(top, (0, 4, 1)), (12.5, 3.4, 10.5), y, 4, 'noche', .8)
    for z in (0, 1, 2): R.ell(add(top, (0, -5 - z * 6, 9.5 + z * .6)), (1.5, 1.5, 1.2), y, 25, 'oro', 2.4)
    hd = add(top, (0, 9 - 2 * hit, 4)); R.ell(hd, (6.6, 7, 6.4), y, 1, 'noche', .6)
    for s in SIDES: R.ell(add(hd, (s * 2.7, -.8, 6)), (1.5, 1.9, 1.2), y, 105, 'sol', 3.)
    R.ell(add(hd, (0, 4.4, 0)), (19, 2.6, 17), y, 101, 'noche', 1.); R.ell(add(hd, (0, 5.4, 0)), (9.4, 2.4, 9), y, 102, 'oro', 1.6)
    R.ell(add(hd, (0, 6, 0)), (11, 7, 10), y, 103, 'noche', 1.4)
    ring(R, y, add(hd, (0, 19, 0)), 8, pi2, pi2 - .5, 104, 'oro', 2.0, 1.0, 30, 2.)            # aro roto: la luna que ya no sale
    for i in range(8):                                                          # velo que cae del ala y tapa la cara
        t = i / 8 * TAU + .39; p = add(hd, (16.5 * cos(t), 3, 14.5 * sin(t))); R.cap(p, add(p, (1.2 * sin(a + i), -7 - 3 * (i % 2), 0)), 2.4, .9, y, 110 + i, 'vino', .6)
    hand = (17 + 3 * hit, b + 2 + 9 * cr, 8 + 9 * hit); e, hand = F.bend(add(top, (9, 1, 0)), hand, 10, 10, (1., -.5, -.2))
    R.cap(add(top, (9, 1, 0)), e, 4, 3.6, y, 5, 'vino', .6); R.cap(e, hand, 4, 4.4, y, 5, 'vino', .7); R.ell(hand, (3.4, 3.4, 3.4), y, 15, 'marmol', 1.2)
    l = (-10, b - 8 - 3 * cr, 9); R.cap(add(top, (-9, 1, 0)), l, 4, 4.2, y, 6, 'vino', .6); R.ell(l, (3.2, 3.2, 3.2), y, 16, 'marmol', 1.)
    k = np.array((.10, 1., -.12 + .5 * hit)); k = k / np.linalg.norm(k); lo, hi = add(hand, k, -(b + 1) * (1 - .4 * fall)), add(hand, k, 30)
    R.cap(lo, hi, 1.7, 1.5, y, 40, 'oro', .6)
    hook = [hi, add(hi, (3, 7, 1)), add(hi, (11, 9, 3)), add(hi, (16, 3, 4))]; tube(R, y, hook, (1.7, 1.7, 1.6, 1.2), 41, 'oro', .8)
    f = add(hook[-1], (1.6 * sin(a), -11, 1)); g = 1 + .25 * cr + .2 * hit
    for s in SIDES: R.cap(add(f, (s * 6, 6, 0)), add(f, (s * 6.5, -6, 0)), 1.2, 1.2, y, 42, 'noche', 2.)
    R.ell(add(f, (0, 7.4, 0)), (7.4, 2.2, 7), y, 43, 'noche', 1.6); R.ell(add(f, (0, -7.4, 0)), (6.8, 1.8, 6.4), y, 43, 'noche', 1.6)
    R.ell(f, (6. * g,) * 2 + (4.,), y, 44, 'sol', 1.); R.ell(add(f, (0, 0, 4)), (3.7, 3.7, 2), y, 45, 'noche', 2.)


def blind_astronomer(R, y, clip, u):
    """Astrónomo Ciego: flota con los ojos vendados dentro de su propio cielo de aros y planetas."""
    d = drive(clip, u); a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    b = 33 + 2.2 * sin(a) * (1 - fall) + 4 * cr - 2 * hit - 24 * fall; lean = 5 * d['step'] - 5 * cr + 7 * hit - 8 * d['hurt']
    c = (0, b + 7, lean * .6)
    tube(R, y, (c, (1.5 * sin(a), b - 7, lean * .2), (3 * sin(a - .8), max(3, b - 20), -3), (6 * sin(a - 1.6), max(2, b - 29), -6)), (9.4, 8.2, 5, .6), 3, ('cielo', lambda h: h < .0, 'cielo'), .1)
    for i in range(6):
        t = i / 6 * TAU + .5; p = add(c, (8 * cos(t), -3, 7 * sin(t))); w = 1.6 * sin(a + i)
        R.cap(p, (11 * cos(t) + w, max(3, b - 15 - 4 * (i % 2)), 9 * sin(t)), 4.2, .8, y, 20 + i, 'cielo', .5)
    for i in range(5): R.ell(((i * 37 % 11 - 5) * 1.3, b - 10 + i * 4, 10.2 - abs(i - 2) * .8), (.9, .9, .8), y, 28, 'sol', 3.)   # estrellas bordadas
    R.ell(add(c, (0, 3, 0)), (13, 5.6, 10), y, 4, 'marmol', .8); R.ell(add(c, (0, 0, 0)), (13.4, 1.6, 10.4), y, 25, 'oro', 1.)
    hd = add(c, (0, 13 - 1.5 * hit, 2)); R.ell(hd, (7.2, 8.2, 7), y, 1, 'marmol', .7); R.ell(add(hd, (0, 3, -2.4)), (9, 9, 7), y, 101, 'cielo', .2)
    R.ell(add(hd, (0, 1, .6)), (7.9, 2.6, 7.5), y, 102, 'vino', 1.4)
    for s in SIDES: R.cap(add(hd, (s * 6.5, 1, -2)), add(hd, (s * 13 + 1.5 * sin(a), -7, -6)), 1.9, .7, y, 103, 'vino', .8)
    R.ell(add(hd, (0, 7.4, 5.4)), (2.3, 2.3, 1.6), y, 104, 'sol', 3.)
    for i, s in enumerate(SIDES):
        hand = (s * (17 + 5 * cr + 2 * hit), b + 6 + 12 * cr + 2 * hit, 10 + 9 * hit); e, hand = F.bend(add(c, (s * 10, 3, 0)), hand, 10, 10, (s * 1., -.7, -.2))
        R.cap(add(c, (s * 10, 3, 0)), e, 4, 4.2, y, 5 + i, 'cielo', .5); R.cap(e, hand, 4.4, 5.4, y, 5 + i, 'cielo', .6); R.ell(hand, (3.2, 3.2, 3), y, 15 + i, 'marmol', 1.4)
    k = (1 + .16 * cr + .22 * hit) * (1 - .25 * fall); o = add(c, (0, 4, 0))
    for j, (r, tilt, w, sp) in enumerate(((27, .42, 2.1, 1.), (34, -.30, 1.8, -1.))):
        ring(R, y, o, r * k, tilt, sp * a + j * 2, 50 + j, 'oro', w, .8, 90)
        for q in range(2):
            t = sp * a + j * 1.7 + q * 2.6 + 1; p = add(o, (r * k * cos(t), r * k * sin(t) * sin(tilt), r * k * sin(t) * cos(tilt))); R.ell(p, (4.6 - q * 1.2,) * 3, y, 55 + j * 2 + q, ('sol', 'noche', 'vino', 'marmol')[j * 2 + q], 1.2)


pi2 = math.pi / 2 + .0001
FOES = dict(dusk_hound=(dusk_hound, 120, 90, .96), gnomon_guard=(gnomon_guard, 152, 120, .96), dawnless_lamplighter=(dawnless_lamplighter, 152, 124, .94), blind_astronomer=(blind_astronomer, 144, 112, .96))
def dibuja(n, clip='idle', u=0., yaw=0.):
    import creature as E
    f, cell, foot, k = FOES[n]; F.FOOT = float(foot); R = E.Raster(cell, k); f(R, math.radians(yaw), clip, u); return R.draw()[0], foot
