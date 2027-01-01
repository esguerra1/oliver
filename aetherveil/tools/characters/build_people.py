"""Los vecinos del Nexo: cada uno con su cuerpo, su ropa, su herramienta y su oficio, para que se le conozca por la silueta.

  python3 tools/characters/build_people.py [nombres]

Usa el esqueleto, las prendas y los recortes de build_characters.py. Todo va en una sola hoja (herramienta incluida) y solo se
dibujan los gestos que un vecino hace; el resto de la tabla repite el reposo. El pelo y las telas que ondean: RaceFlow.
"""
import math
import os
import re
import numpy as np
import build_characters as B
from build_characters import F, G, HEAD, CHEST, WAIST, ARM, LEG, add, mix, under, boot, hem, sash, claw, belt

F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    bronze='#6b3f26 #a3683a #d49a55 #f6d591 #3f2318', tar='#1b3238 #2a4c52 #417070 #74a89a #101f24', wine='#45182f #6d2747 #9c4168 #cf7c9c #2a0f1e',
    hide='#3b2522 #5c3a2e #84563c #b28358 #251515', glass='#2a9aa8 #4fd6d2 #a8fff0 #f2fffb #17606c', lamp='#d8802a #ffb43d #ffe07a #fffbe0 #8a4a1a',
    drowned='#4c7f8c #6fa8ae #a2d2cc #dcf6ea #2f5664', paper='#a79285 #d8c8b0 #f6ecd6 #fffdf4 #6d5a52').items()})
F.NAMES[:] = list(F.MAT)
PROP = 260                                                                # partes de lo que llevan en la mano


def at(J, hands, lean=2, hip=0., feet=B.REST, nod=.6, elbow=(1., -.4, -.3)):
    return B.joints(hip=(0, B.DOLL['hip_y'] - 1.2 + hip, 0), lean=lean, nod=nod, feet=feet, hands=hands, elbow=elbow) | J


def held(J, axis):
    """Lo que lleva en la mano derecha, a lo largo de `axis`."""
    u = np.array(axis, float)
    u /= np.linalg.norm(u)
    v = np.array((u[2], 0, -u[0]), float)
    J['weapon'] = (J['arm'][1][2], u, v / (np.linalg.norm(v) + 1e-9))
    return J


def fist(R, J, y, mat, size=1.):
    for i, (sh, e, w) in enumerate(J['arm']):
        R.ell(w, [3.6 * size] * 3, y, ARM + G + 30 + i, mat, .9)


def sleeves(R, J, y, mat, cuff, r=3.9, wide=4.3, far=.72):
    for i, (sh, e, w) in enumerate(J['arm']):
        R.cap(sh, e, r + .2, r, y, ARM + G + 18 + i, mat, .35)
        R.cap(e, mix(e, w, far), r, wide, y, ARM + G + 20 + i, mat, .45)
        R.ell(mix(e, w, far), (wide + .7, 1.7, wide + .7), y, ARM + G + 22 + i, cuff, .8)


def gown(R, J, y, mat, rim, length, wide, folds=12, lean=0.):
    """Falda entera con pliegues: cae de la cintura hasta casi el suelo."""
    hip = mix(J['hip'], J['waist'], .5)
    for i in range(folds):
        a = i / folds * 2 * math.pi + .13
        p, q = add(hip, (5.6 * math.cos(a), 0, 5.0 * math.sin(a))), add(hip, (wide * math.cos(a), -length, wide * .86 * math.sin(a) - lean))
        q[1] = max(q[1], 2.4)
        R.cap(p, q, 3.4, 3.2, y, WAIST + G + 4 + i % 2, mat, .3, n=14)
        R.ell(q, (3.4, 1.5, 3.4), y, WAIST + G + 6, rim, .7)


# ---------------------------------------------------------------- Kaelen, herrero
def kaelen(R, J, y):
    """Viejo y enorme: barriga bajo el mandil, calva, barba trenzada con aros y un brazo de hierro que se hizo él."""
    under(R, J, y, 'soot')
    boot(R, J, y, 'hide', 'iron', .6, 1.2)
    R.ell(add(J['chest'], (0, -.5, 0)), (10.6, 8.0, 8.2), y, CHEST + G + 1, 'char', .3)
    R.ell(add(J['waist'], (0, -.5, 1.6)), (10.2, 7.4, 9.4), y, CHEST + G + 2, 'char', .3)
    for k in range(9):                                                    # mandil de cuero, del pecho a las rodillas
        u = k / 8
        c = mix(add(J['chest'], (0, 2, 5.2)), add(J['hip'], (0, -9.5, 7.6)), u)
        R.ell(add(c, (0, 0, 3.0 * math.sin(u * 2.6))), (5.6 + 3.0 * min(1, u * 1.8), 3.2, 2.6), y, WAIST + G + 8, 'hide', .9)
    R.ell(add(mix(J['hip'], J['waist'], .2), (3.4, -3, 10.4)), (3.1, 2.4, 1.4), y, WAIST + G + 9, 'leather', 1.5)
    sash(R, J, y, 'leather', 'ember', .8)
    (sh, e, w), (rs, re_, rw) = J['arm']
    R.cap(rs, re_, 5.2, 4.6, y, ARM + G + 19, 'skin', .5)                  # brazo desnudo
    R.cap(re_, rw, 4.6, 4.0, y, ARM + G + 21, 'skin', .6)
    R.ell(mix(re_, rw, .75), (4.9, 1.9, 4.9), y, ARM + G + 23, 'leather', .9)
    R.ell(add(sh, (2.6, 2.0, 0)), (7.0, 6.0, 6.6), y, ARM + G + 10, 'bronze', 1.1)                  # el de hierro
    R.cap(sh, e, 3.6, 3.2, y, ARM + G + 18, 'iron', .4)
    R.ell(e, (4.4, 4.4, 4.4), y, ARM + G + 24, 'ember', 1.)
    R.cap(mix(e, w, .15), w, 4.4, 5.6, y, ARM + G + 20, 'bronze', .8)
    R.ell(w, (5.4, 5.0, 5.4), y, ARM + G + 30, 'iron', 1.)
    R.ell(rw, (4.2, 4.2, 4.2), y, ARM + G + 31, 'skin', 1.)
    h = J['head']
    for s in (-1, 1):                                                     # barba: dos trenzas y un centro
        R.cap(add(h, (s * 6.8, -1.5, 4.5)), add(h, (s * 2.5, -9, 8.0)), 3.4, 3.6, y, HEAD + G + 2, 'silver', 1.0, n=8)
        R.cap(add(h, (s * 2.8, -8, 7.8)), add(h, (s * 3.8, -19, 9.4)), 3.0, 1.9, y, HEAD + G + 3 + s, 'silver', 1.3, n=10)
        R.ell(add(h, (s * 3.7, -15.5, 9.4)), (3.0, 1.3, 3.0), y, HEAD + G + 6, 'bronze', 2.2)
        R.ell(add(h, (s * 9.0, -.5, 0)), (1.9, 2.8, 2.2), y, HEAD + G + 8, 'skin', .9)
    R.cap(add(h, (-3.4, -3.6, 8.4)), add(h, (3.4, -3.6, 8.4)), 1.9, 1.9, y, HEAD + G + 5, 'silver', 1.6, n=6)
    R.ell(add(h, (0, 6.2, 0)), (9.3, 1.4, 9.0), y, HEAD + G + 9, 'leather', .8)                     # gafas de fragua, en la frente
    for s in (-1, 1):
        R.ell(add(h, (s * 3.7, 7.4, 6.6)), (3.1, 2.8, 1.8), y, HEAD + G + 10, 'bronze', 1.6)
        R.ell(add(h, (s * 3.7, 7.6, 7.8)), (1.8, 1.6, 1.3), y, HEAD + G + 11, 'lamp', 2.2)


def hammer(R, J, y):
    g, u, v = J['weapon']
    R.cap(add(g, u, -6), add(g, u, 15), 1.5, 1.5, y, PROP, 'wood', .8, n=24)
    R.cap(add(add(g, u, 15), v, -6), add(add(g, u, 15), v, 6), 4.0, 4.0, y, PROP + 1, 'iron', 1., n=8)
    R.cap(add(add(g, u, 15), v, 6), add(add(g, u, 15), v, 7.5), 4.4, 4.4, y, PROP + 2, 'ember', 1., n=3)


def kaelen_poses(f):
    if f is None or f < 4:
        b = (0, -.7, -1.3, -.7)[f or 0]
        return held(at({}, ((13.5, 22 + b * .3, 3), (-14, 19, 5)), hip=b - 1), (-.25, -1, .3))
    f -= 4
    h, z, lean = ((26, 10, 4), (38, 4, -4), (47, -2, -10), (48, -3, -11), (26, 14, 16), (21, 15, 20), (23, 14, 17), (25, 12, 9))[f]
    return held(at({}, ((9, 24, 12), (-7, h, z)), lean=lean, hip=-1.5), (0, 1, .1 if f in (1, 2, 3) else 1.3) if f < 4 else (0, .15, 1))


# ---------------------------------------------------------------- Mira, tabernera
def mira(R, J, y):
    """Bajita y redonda como un pan: seta ancha con moño de setas, delantal blanco y bandeja en alto."""
    boot(R, J, y, 'bark', 'bark', .5)
    gown(R, J, y, 'wine', 'rose', 17.5, 13.4, 13)
    R.ell(add(J['hip'], (0, 0, 0)), (11.0, 7.4, 9.8), y, WAIST + G + 4, 'wine', .4)
    R.ell(J['chest'], (8.9, 7.2, 7.8), y, CHEST + G + 1, 'wine', .3)
    for k in range(9):                                                    # delantal
        u = k / 8
        c = mix(add(J['chest'], (0, 1, 5.6)), add(J['hip'], (0, -12.5, 10.5)), u)
        R.ell(add(c, (0, 0, 2.6 * math.sin(u * 2.4))), (4.6 + 4.6 * min(1, u * 1.6), 3.0, 2.4), y, WAIST + G + 8, 'paper', 1.)
    R.ell(add(mix(J['hip'], J['waist'], .6), (0, 0, .4)), (10.4, 1.7, 9.8), y, WAIST + G + 9, 'leaf', 1.2)
    for s in (-1, 1):                                                     # lazo detrás
        R.ell(add(J['hip'], (s * 4.5, 3, -10)), (4.4, 2.8, 2.0), y, WAIST + G + 10, 'leaf', 1.)
    for i, (sh, e, w) in enumerate(J['arm']):
        R.ell(add(sh, (0, .6, 0)), (5.6, 5.0, 5.4), y, ARM + G + 18 + i, 'paper', .7)               # manga abullonada
        R.cap(sh, e, 3.4, 3.0, y, ARM + G + 20 + i, 'skin', .4)
        R.cap(e, w, 3.0, 2.9, y, ARM + G + 20 + i, 'skin', .5)
    fist(R, J, y, 'skin')
    R.ell(add(J['neck'], (0, -.4, .6)), (6.8, 2.2, 6.4), y, CHEST + G + 7, 'leaf', 1.)
    h = J['head']
    for s in (-1, 1):
        R.ell(add(h, (s * 5.6, -3.4, 7.2)), (1.7, 1.2, 1.1), y, HEAD + G + 1, 'rose', 1.3)            # coloretes
        R.ell(add(h, (s * 8.8, -3.2, 1.0)), (2.9, 4.8, 3.6), y, HEAD + G + 2, 'auburn', .8)          # patillas de pelo
    dots = lambda a, b, c: (np.sin(a * 5.2 + 1.1) * np.sin(c * 5.2 + .4) > .5) & (b < .95)
    R.ell(add(h, (0, 6.6, -1.4)), (11.4, 1.8, 11.0), y, HEAD + G + 3, 'spot', .5)
    R.ell(add(h, (0, 7.4, -1.6)), (15.6, 9.0, 14.2), y, HEAD + G + 4, ('brick', dots, 'paper'), .9, keep=lambda a, b, c: b > -.1)
    for x, z, t, q in ((-3.5, 0, 14.5, 4.6), (4.2, -1, 15.5, 5.2), (1, -6, 13, 4.4)):                # moño de setas
        R.cap(add(h, (x * .8, 11, z)), add(h, (x, t + 2, z)), 1.8, 1.5, y, HEAD + G + 5, 'spot', 1.4, n=5)
        R.ell(add(h, (x, t + 2.8, z)), (q, q * .7, q), y, HEAD + G + 6 + int(x), ('brick', dots, 'paper'), 1.8, keep=lambda a, b, c: b > -.2)


def tray(R, J, y):
    if not J.get('tray'):
        return
    w = add(J['arm'][0][2], (0, 4.4, 1))
    R.ell(w, (10.0, 1.1, 8.0), y, PROP, 'bronze', 1.5)
    for x, z in ((-4, 2), (4.4, -1)):
        R.cap(add(w, (x, 2, z)), add(w, (x, 6.4, z)), 2.9, 2.9, y, PROP + 1 + int(x), 'wood', 1.9, n=5)
        R.ell(add(w, (x, 8.6, z)), (3.2, 2.0, 3.0), y, PROP + 7, 'paper', 2.4)


def mira_poses(f):
    if f is None or f < 4:
        b = (0, -.7, -1.3, -.7)[f or 0]
        return held(at(dict(tray=1), ((16, 30 + b * .8, 5), (-10.5, 22, 2)), hip=b), (0, -1, .1))
    a = (f - 4) / 8 * 2 * math.pi                                          # sirve: la bandeja baila y la otra mano remueve
    return held(at(dict(tray=1), ((16 + math.sin(a), 31 + 2.4 * math.sin(a * 2), 6), (-3 + 4 * math.cos(a), 31 + 1.6 * math.sin(a), 13 + 2.4 * math.sin(a))), lean=5, hip=-.8 * abs(math.sin(a))), (0, -1, .1))


# ---------------------------------------------------------------- Vespera, mercader
def vespera(R, J, y):
    """Alta, estrecha y cara: vestido de noche hasta el suelo, cuello en abanico, sombrero ladeado y luna al hombro."""
    gown(R, J, y, 'night', 'gold', 25, 12.4, 13, 2)
    R.ell(add(J['hip'], (0, 1, 0)), (7.2, 6.4, 6.4), y, WAIST + G + 4, 'night', .4)
    R.ell(J['waist'], (5.8, 5.4, 5.2), y, CHEST + G, 'wine', .4)
    R.ell(add(J['chest'], (0, .6, 0)), (7.6, 6.2, 6.6), y, CHEST + G + 1, 'wine', .4)
    R.cap(add(J['chest'], (0, 3, 6.2)), add(J['hip'], (0, 1, 6.6)), 1.1, 1.0, y, CHEST + G + 3, 'gold', 1.2, n=14)
    belt(R, J, y, 'gold', 'violet')
    for i, (sh, e, w) in enumerate(J['arm']):                             # mangas de campana
        R.cap(sh, e, 3.5, 3.3, y, ARM + G + 18 + i, 'night', .4)
        R.cap(e, mix(e, w, .8), 3.3, 5.0, y, ARM + G + 20 + i, 'night', .5)
        R.cap(mix(e, w, .7), add(mix(e, w, .7), (0, -8, -1)), 4.4, 1.6, y, ARM + G + 20 + i, 'night', .4, n=8)
        R.ell(mix(e, w, .84), (5.0, 1.5, 5.0), y, ARM + G + 22 + i, 'gold', .8)
    fist(R, J, y, 'skin', .9)
    for k in range(7):                                                    # cuello en abanico, abierto por delante
        a = math.radians(-20 - k / 6 * 140)
        p = (math.cos(a), math.sin(a))
        R.cap(add(J['neck'], (p[0] * 6, -1, p[1] * 5)), add(J['neck'], (p[0] * 13, 9, p[1] * 11)), 2.9, 1.9, y, CHEST + G + 10 + k % 2, 'violet' if k % 2 else 'wine', .6, n=8)
    h = J['head']
    R.ell(add(h, (0, .6, -2.4)), (10.2, 9.6, 8.6), y, HEAD + G + 1, 'umbra', .5, keep=lambda a, b, c: (c < .1) | (b > .5))                       # pelo recogido
    R.ell(add(h, (-4, -4.5, -8)), (5.4, 5.2, 4.8), y, HEAD + G + 2, 'umbra', .7)
    for s in (-1, 1):                                                     # orejas largas con aros
        R.cap(add(h, (s * 8.4, 0, 0)), add(h, (s * 17.5, 4.5, -3)), 2.7, .7, y, HEAD + G + 3, 'skin', .9, n=9)
        R.ell(add(h, (s * 12.0, -1.0, .4)), (1.4, 2.4, 1.4), y, HEAD + G + 4, 'gold', 2.2)
    top = add(h, (0, 6.8, -.4))                                           # sombrero ancho, ladeado
    for k in range(-6, 7):
        R.ell(add(top, (k * 2.6, -k * .62, 0)), (3.6, 1.5, 14.5 * math.sqrt(1 - (k / 7.4) ** 2)), y, HEAD + G + 5, 'night', .9)
    R.ell(add(top, (0, 3.2, 0)), (8.6, 6.2, 8.2), y, HEAD + G + 6, 'night', 1.2)
    R.ell(add(top, (0, 1.9, 0)), (9.0, 1.5, 8.6), y, HEAD + G + 7, 'gold', 1.5)
    R.cap(add(top, (7.5, 2.5, 2)), add(top, (13, 12, -6)), 2.1, 2.6, y, HEAD + G + 8, 'violet', 1.5, n=10)                                       # pluma
    R.cap(add(top, (13, 12, -6)), add(top, (9, 17.5, -12)), 2.6, .7, y, HEAD + G + 8, 'violet', 1.5, n=8)


def moon(R, J, y):
    """Bastón con una luna de oro y un farol de éter colgando."""
    g, u, v = J['weapon']
    R.cap(add(g, u, -19), add(g, u, 23), 1.25, 1.25, y, PROP, 'dark', .8, n=44)
    c = add(g, u, 31)
    for k in range(13):
        a = math.radians(-250 + k / 12 * 280)
        R.ell(add(c, (7.6 * math.cos(a), 7.6 * math.sin(a), 0)), [1.0 + 1.5 * math.sin(k / 12 * math.pi)] * 3, y, PROP + 1, 'gold', 1.4)
    R.ell(add(c, (0, -.5, 0)), (2.9, 3.6, 2.9), y, PROP + 3, 'violet', 1.9)


def coin(R, J, y):
    moon(R, J, y)
    if 'coin' in J:
        R.ell(add(J['arm'][0][2], (0, 5 + J['coin'], 2)), (2.7, 2.7 * abs(math.cos(J['coin'] * .5)) + .8, 1.3), y, PROP + 5, 'gold', 3.)


def vespera_poses(f):
    if f is None or f < 4:
        b = (0, -.6, -1.1, -.6)[f or 0]
        return held(at(dict(coin=0.), ((10, 31 + b, 10), (-16, 28, 3)), hip=b, feet=((3, 3.1, 2), (-3, 3.1, -2)), lean=0), (-.2, 1, 0))
    up = (0, 7, 12, 15, 15, 12, 7, 1)[f - 4]                                # tira la moneda y la recoge
    return held(at(dict(coin=up), ((10, 29 + (3 if 0 < f - 4 < 6 else 0), 10), (-16, 28, 3)), feet=((3, 3.1, 2), (-3, 3.1, -2)), lean=-2), (-.2, 1, 0))


# ---------------------------------------------------------------- Lyra, cronista
def lyra(R, J, y):
    """Túnica clara de archivo, manto azul corto, moño alto con plumas de escribir y un libro más grande que ella."""
    gown(R, J, y, 'frost', 'deep', 24, 11.0, 12, 1)
    R.ell(add(J['hip'], (0, 1, 0)), (7.6, 6.6, 6.8), y, WAIST + G + 4, 'frost', .4)
    for k in range(10):                                                   # estola con letras, hasta abajo
        R.ell(add(mix(add(J['chest'], (0, 1, 7)), add(J['hip'], (0, -19, 9.2)), k / 9), (0, 0, .6)), (3.1, 2.4, 1.5), y, WAIST + G + 8, 'deep' if k % 3 else 'gold', 1.)
    R.ell(J['chest'], (7.7, 6.6, 6.7), y, CHEST + G + 1, 'frost', .3)
    belt(R, J, y, 'leather', 'gold')
    R.ell(add(J['hip'], (-7.8, -2.5, 2)), (3.2, 4.2, 3.0), y, WAIST + G + 12, 'leather', 1.)         # tintero y rollos al cinto
    for dx in (-1.4, 1.2):
        R.cap(add(J['hip'], (-7.8 + dx, 0, 2)), add(J['hip'], (-8.4 + dx * 2, 7, 2.6)), 1.5, 1.5, y, WAIST + G + 13 + int(dx > 0), 'paper', 1.4, n=6)
    sleeves(R, J, y, 'frost', 'deep', 3.5, 4.5)
    fist(R, J, y, 'skin', .9)
    c = add(J['chest'], (0, 4.2, -.2))
    hem(R, c, y, CHEST + G + 10, 'deep', 11, 7.4, 5.8, 8.4, 1.5, 4.0, 1.8, 1., 0, .2)               # manto corto
    R.ell(add(J['neck'], (0, -.6, 0)), (6.0, 3.4, 5.6), y, CHEST + G + 14, 'gold', .8)
    h = J['head']
    R.ell(add(h, (0, .9, -1.2)), (10.3, 9.8, 9.6), y, HEAD + G + 1, 'steel', .6, keep=lambda a, b, c: (c < -.05) | (b > .42 + .2 * np.abs(a)))
    for s in (-1, 1):
        R.cap(add(h, (s * 8.8, 3, 2.5)), add(h, (s * 9.2, -9, 3.5)), 2.3, 1.1, y, HEAD + G + 2, 'steel', .9, n=9)
    R.ell(add(h, (0, 11.5, -3)), (6.2, 5.6, 5.8), y, HEAD + G + 3, 'steel', .9)                     # moño alto
    for s, mat in ((-1, 'paper'), (1, 'cyan')):                           # plumas cruzadas
        R.cap(add(h, (2 - s * 3, 9, -2)), add(h, (5 + s * 4.5, 24 + s * 2, -5)), 1.0, 1.0, y, HEAD + G + 4, mat, 2., n=18)
        R.cap(add(h, (4.4 + s * 2, 18 + s, -3.8)), add(h, (5 + s * 4.5, 24 + s * 2, -5)), 2.3, .9, y, HEAD + G + 4, mat, 2., n=8)


def book(R, J, y):
    """Abierto sobre el brazo izquierdo; la pluma, en la derecha."""
    if J.get('book'):
        c = add(J['arm'][0][2], (-3.4, 2.6, 2.2))
        for s in (-1, 1):
            for t in np.linspace(0, 1, 6):
                R.ell(add(c, (s * (1 + 6.6 * t), 2.2 * t - .8, 0)), (1.9, 1.5, 6.2), y, PROP, 'deep', 1.5)
                R.ell(add(c, (s * (1 + 5.8 * t), 2.0 * t + .9, 0)), (1.7, 1.2, 5.4), y, PROP + 1 + (s > 0), 'paper', 2.2)
    g, u, v = J['weapon']
    R.cap(add(g, u, -3), add(g, u, 6), .8, .9, y, PROP + 4, 'paper', 2., n=10)
    R.cap(add(g, u, 5), add(g, u, 14), 2.1, .7, y, PROP + 4, 'cyan', 2., n=9)


def lyra_poses(f):
    feet = ((3.4, 3.1, 2), (-3.4, 3.1, -2))
    if f is None or f < 4:
        b = (0, -.6, -1.1, -.6)[f or 0]
        return held(at(dict(book=1), ((7, 30 + b, 10.5), (-8, 29 + b, 9)), hip=b, feet=feet, lean=4, nod=1.1), (-.5, 1, .1))
    k = f - 4                                                             # escribe; al final levanta la pluma y piensa
    x, h = ((-4, 34), (-1, 34.6), (2, 34), (-4, 34), (0, 34.6), (3, 34), (-6, 39), (-7, 40))[k]
    return held(at(dict(book=1), ((7, 29, 11), (x, h, 12 if k < 6 else 8)), feet=feet, lean=8 if k < 6 else 1, nod=1.3 if k < 6 else .2), (-.5, 1, -.2))


# ---------------------------------------------------------------- Tork, maestro de guerra
def tork(R, J, y):
    """Coraza de bronce abollada, parche, cresta roja, el escudo de su compañía a la espalda y la espada clavada delante."""
    under(R, J, y, 'soot')
    boot(R, J, y, 'bronze', 'iron', .75, 1.2)
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.ell(add(k, (0, .4, 2)), (4.5, 4.2, 3.8), y, LEG + G + 20 + i, 'bronze', 1.1)
    back = J['chest']                                                     # escudo redondo a la espalda
    R.ell(add(back, (0, -2, -10.5)), (17.0, 17.0, 3.0), y, CHEST + G + 20, ('bronze', lambda a, b, c: np.abs(np.hypot(a, b) - .62) < .12, 'brick'), -1.)
    R.ell(add(back, (0, -2, -13.5)), (4.6, 4.6, 2.6), y, CHEST + G + 21, 'iron', -.4)
    hip = mix(J['hip'], J['waist'], .45)
    for k in range(8):                                                    # faldón de tiras rojas con tachuelas
        a = k / 8 * 2 * math.pi + .39
        p = add(hip, (7.0 * math.cos(a), -1, 6.2 * math.sin(a)))
        q = add(p, (3.2 * math.cos(a), -11.5, 2.8 * math.sin(a)))
        R.cap(p, q, 3.1, 2.8, y, WAIST + G + 4 + k % 2, 'brick', .5, n=8)
        R.ell(q, (2.6, 1.8, 2.6), y, WAIST + G + 7, 'bronze', .9)
    R.ell(add(J['chest'], (0, .6, .3)), (10.2, 7.8, 8.2), y, CHEST + G + 3, 'bronze', .4)
    for s in (-1, 1):                                                     # pectorales marcados y banda
        R.ell(add(J['chest'], (s * 4.2, 1.4, 5.2)), (4.6, 3.8, 3.6), y, CHEST + G + 4 + (s > 0), 'bronze', .9)
    R.ell(add(J['waist'], (0, -.5, .4)), (7.8, 4.6, 7.0), y, CHEST + G + 7, 'iron', .6)
    sash(R, J, y, 'brick', 'gold', 1.1)
    for i, (sh, e, w) in enumerate(J['arm']):
        s = 1 if i == 0 else -1
        for k in range(3):                                                # hombreras de tres láminas
            R.ell(add(sh, (s * (3.0 + 1.0 * k), 2.6 - 2.9 * k, 0)), (6.2 + .3 * k, 3.0, 6.6), y, ARM + G + 10 + i * 4 + k, 'bronze', .5 - .2 * k)
        R.cap(sh, e, 4.6, 4.2, y, ARM + G + 18 + i, 'skin', .4)
        R.cap(mix(e, w, .1), w, 4.3, 4.8, y, ARM + G + 20 + i, 'bronze', .7)
    fist(R, J, y, 'leather', 1.2)
    h = J['head']
    R.cap(add(h, (-4.5, -6.5, 5.5)), add(h, (4.5, -6.5, 5.5)), 4.4, 4.4, y, HEAD + G + 1, 'skin', .7, n=6)                                       # mandíbula
    R.cap(add(h, (-4.6, -3.8, 8.6)), add(h, (0, -2.9, 9.4)), 1.6, 2.0, y, HEAD + G + 2, 'brick', 1.7, n=6)                                       # mostacho
    R.cap(add(h, (4.6, -3.8, 8.6)), add(h, (0, -2.9, 9.4)), 1.6, 2.0, y, HEAD + G + 2, 'brick', 1.7, n=6)
    for s in (-1, 1):
        R.cap(add(h, (s * 4.6, -3.8, 8.6)), add(h, (s * 7.4, -7.5, 8)), 1.5, .7, y, HEAD + G + 2, 'brick', 1.7, n=6)
    R.ell(add(h, (0, 1.6, .2)), (9.9, 1.3, 9.5), y, HEAD + G + 4, 'ink', .8, keep=lambda a, b, c: np.abs(a + .2) > .0)
    R.ell(add(h, (4.0, .2, 8.4)), (3.0, 3.0, 1.4), y, HEAD + G + 5, 'ink', 1.8)                      # parche
    for z, t in ((6, 0), (3, 2.4), (-.5, 4), (-4.5, 3.6), (-8, .5)):       # cresta
        R.cap(add(h, (0, 6.5 - abs(z) * .14, z)), add(h, (0, 12 + t, z - 2.6)), 3.9, 2.2, y, HEAD + G + 6, 'brick', .9, n=8)


def great(R, J, y):
    g, u, v = J['weapon']
    R.cap(add(g, u, -7), add(g, u, 2), 1.5, 1.5, y, PROP, 'leather', .8, n=12)
    R.ell(add(g, u, -8), (2.5, 2.5, 2.5), y, PROP + 1, 'bronze', 1.2)
    R.cap(add(add(g, u, 3), v, -7), add(add(g, u, 3), v, 7), 1.9, 1.9, y, PROP + 2, 'bronze', 1.1, n=12)
    for s in (-1, 1):
        R.cap(add(add(g, u, 5), v, s * 1.3), add(add(g, u, 28), v, s * .3), 2.0, 1.0, y, PROP + 3, 'steel' if s < 0 else 'silver', .9, n=30)


def tork_poses(f):
    wide = ((9.4, 3.1, 1), (-9.4, 3.1, -1))
    if f is None or f < 4:
        b = (0, -.7, -1.3, -.7)[f or 0]
        J = at({}, ((1.6, 27.5 + b * .5, 13), (-1.6, 30 + b * .5, 12.5)), hip=b, feet=wide, lean=0)
        return with_edge(held(J, (0, -1, .08)))
    lean, grip, axis = (((-4, (-8, 38, 2), (-.2, 1, -.5)), (-9, (-5, 47, -3), (0, .7, -.8)), (-10, (-4, 48, -4), (0, .6, -.9)), (18, (-2, 32, 15), (0, .15, 1)),
                         (24, (0, 21, 16), (.1, -.3, 1)), (20, (2, 22, 15), (.4, -.2, 1)), (8, (-4, 28, 11), (-.2, .6, .6)), (0, (-5, 33, 7), (-.1, 1, -.1)))[f - 4])
    feet = B.STANCE if f - 4 < 3 or f - 4 > 5 else ((7, 3.1, -9), (-7, 3.1, 10))
    return B.with_weapon(B.joints(hip=(0, B.DOLL['hip_y'] - (4 if 2 < f - 4 < 6 else 1.5), 0), lean=lean, feet=feet), grip, axis, True)


def with_edge(J):
    """La hoja, de cara: de canto no se ve."""
    g, u, _ = J['weapon']
    J['weapon'] = (g, u, np.array((1., 0, 0)))
    return J


# ---------------------------------------------------------------- Bram, guardamuelle
def bram(R, J, y):
    """Barquero ahogado: gabán encerado que gotea, sombrero de ala caída, barba de escarcha, red al hombro y el remo."""
    under(R, J, y, 'tar')
    for i, (h, k, f, t) in enumerate(J['leg']):                            # descalzo, pantalón remangado
        R.cap(mix(k, f, .55), f, 3.0, 2.9, y, LEG + G + 10 + i, 'skin', .6)
        R.cap(f, add(t, (0, 0, 1)), 3.0, 3.0, y, LEG + G + 10 + i, 'skin', .6)
    hip = mix(J['hip'], J['waist'], .4)
    for i in range(13):                                                   # gabán largo, abierto por delante
        a = math.radians(122 + i / 12 * 296)
        p, q = add(hip, (6.8 * math.cos(a), 0, 6.0 * math.sin(a))), add(hip, (11.4 * math.cos(a), -17.5 + 1.6 * (i % 2), 10.4 * math.sin(a)))
        R.cap(p, q, 3.5, 2.7, y, WAIST + G + 5, 'tar', .3, n=13)
        if i % 2:
            R.ell(add(q, (0, -2.4, 0)), (1.1, 2.0, 1.1), y, WAIST + G + 6, 'glass', .9)              # gotas
    R.ell(add(J['chest'], (0, .6, 0)), (8.8, 7.2, 7.4), y, CHEST + G + 3, 'tar', .3)
    R.ell(J['waist'], (7.4, 5.0, 6.6), y, CHEST + G + 3, 'tar', .2)
    for k in range(3):                                                    # botones de concha
        R.ell(add(mix(J['chest'], J['waist'], k * .55), (-2.6, 1.5, 7.2)), (1.1, 1.1, 1.0), y, CHEST + G + 4, 'glass', 1.5)
    knot = lambda a, b, c: (np.sin(a * 11 + b * 11) > .35) | (np.sin(a * 11 - b * 11) > .35)
    for k in range(12):                                                   # red de pesca cruzada
        u = k / 11
        R.ell(add(J['chest'], (9 - 17 * u, 6 - 15 * u, 5.5 + 2.2 * math.sin(u * 3))), (2.9, 2.9, 1.8), y, CHEST + G + 8, ('root', knot, 'paper'), 1.)
    sash(R, J, y, 'root', 'glass', .8)
    sleeves(R, J, y, 'tar', 'moss', 3.9, 4.4, .66)
    fist(R, J, y, 'skin')
    h = J['head']
    R.ell(add(h, (0, -8.2, 4.4)), (7.0, 4.6, 5.0), y, HEAD + G + 1, 'ice', .8)                       # barba con carámbanos
    for x, t in ((-4.6, 13), (-1.6, 17), (1.6, 15.5), (4.6, 12.5)):
        R.cap(add(h, (x, -8.5, 6.6)), add(h, (x * 1.1, -t, 8.0)), 2.5, .7, y, HEAD + G + 2 + (x > 0), 'ice', 1.2, n=8)
    R.ell(add(h, (0, 1, -3)), (9.8, 9.4, 8.0), y, HEAD + G + 4, 'ice', .4, keep=lambda a, b, c: c < .1)
    R.ell(add(h, (0, 7.0, -2.6)), (15.0, 2.0, 14.6), y, HEAD + G + 5, 'leather', 1.)                  # sombrero de lluvia, largo por detrás
    for k in range(6):
        R.ell(add(h, (0, 6.4 - k * .9, -10 - k * 1.5)), (11 - k, 1.9, 5), y, HEAD + G + 5, 'leather', .8)
    R.ell(add(h, (0, 9.8, -1.2)), (9.2, 6.2, 9.0), y, HEAD + G + 6, 'leather', 1.3)
    R.ell(add(h, (0, 8.4, -1.2)), (9.7, 1.4, 9.4), y, HEAD + G + 7, 'moss', 1.6)
    R.ell(add(h, (6.8, 9.4, 6.0)), (2.5, 2.5, 1.6), y, HEAD + G + 8, 'glass', 2.)                     # anzuelo de éter


def oar(R, J, y):
    g, u, v = J['weapon']
    R.cap(add(g, u, -23), add(g, u, 21), 1.35, 1.35, y, PROP, 'wood', .8, n=48)
    for s in (-1, 0, 1):
        R.cap(add(add(g, u, 21), v, s * .8), add(add(g, u, 36), v, s * 2.0), 2.2, 2.4, y, PROP + 1, 'root', .9 + .2 * (s == 0), n=14)
    R.ell(add(g, u, 20), (2.4, 2.0, 2.4), y, PROP + 2, 'moss', 1.3)
    w = J['arm'][0][2]
    if J.get('lamp'):                                                     # farol, en la otra mano
        R.ell(add(w, (0, -4.0, 1)), (1.9, 1.2, 1.9), y, PROP + 4, 'iron', 1.)
        R.ell(add(w, (0, -7.6, 1)), (3.3, 3.5, 3.3), y, PROP + 5, 'glass', 1.)
        R.ell(add(w, (0, -11.2, 1)), (3.5, 1.1, 3.5), y, PROP + 4, 'iron', 1.)


def bram_poses(f):
    if f is None or f < 4:
        b = (0, -.7, -1.3, -.7)[f or 0]
        return blade_out(held(at(dict(lamp=1), ((12.5, 26 + b * .6, 7), (-14, 29, 3)), hip=b, lean=3), (-.05, 1, 0)))
    a = (f - 4) / 8 * 2 * math.pi                                         # rema en el aire, como si aún estuviera en la barca
    grip = (-6, 30 + 3 * math.sin(a), 11 + 4.5 * math.cos(a))
    return B.with_weapon(B.joints(hip=(0, B.DOLL['hip_y'] - 2.5, 1.5 * math.cos(a)), lean=8 + 9 * math.cos(a), feet=B.STANCE), grip, (-.55, -.8, .35 * math.cos(a)), True)


def blade_out(J):
    J['weapon'] = (*J['weapon'][:2], np.array((1., 0, 0)))
    return J


# ---------------------------------------------------------------- hojas
# ropa, herramienta, poses, piel, tamaño y ojos (color, brillo)
PEOPLE = dict(
    kaelen=(kaelen, hammer, kaelen_poses, '#5a3a34 #80564a #a87a66 #d0a48a #35211f', 1.0, ('#ffb23d', '#fff0a0')),
    mira=(mira, tray, mira_poses, '#b08a70 #dcb898 #f6dcbc #fff4de #7c5a50', .86, ('#2e1824', '#5a3440')),
    vespera=(vespera, coin, vespera_poses, '#5d4a86 #8370b0 #aa98d2 #d4c6ee #382a58', 1.02, ('#ffd84a', '#fffbd0')),
    lyra=(lyra, book, lyra_poses, '#8fb0d2 #b8d6ea #dff0f8 #ffffff #5f84ac', .93, ('#1f4f9c', '#7ff2ea')),
    tork=(tork, great, tork_poses, '#6b3a2e #96543e #bf7a58 #e6a884 #40221e', 1.06, ('#ff8a3d', '#ffe9a0')),
    bram=(bram, oar, bram_poses, '#2f5664 #4c7f8c #6fa8ae #a2d2cc #1f3c48', 1.0, ('#7ff2ea', '#ffffff')))
OWN = {**{32 + i: i for i in range(4)}, **{i: 4 + i for i in range(8)}}    # reposo, y su oficio en el sitio de correr, que un vecino no usa
SHARED = (39, 40, 51, 52, 53, 58, 59, 60, 61, 62, 66, 67)
LOOK = {0: (-4, 2), 45: (0, 4), 90: (4,)}
OUT = os.path.join(B.ASSETS, '..', 'entities', 'npc', 'people_frames.gd')


def poses(name, yaw):
    """Columna -> esqueleto."""
    mine = PEOPLE[name][2]
    shared = list(B.columns(yaw))
    out = {c: mine(k) for c, k in OWN.items()}
    for c in SHARED:
        J = shared[c]
        if 'weapon' in J and name in ('mira', 'lyra'):
            J['weapon'] = (J['weapon'][0], np.array((-.5, 1, 0.)) / 1.118, np.array((1., 0, 0)))
        out[c] = J
    return out


def cell(name, J, yaw):
    wear, tool, _, skin, size, eyes = PEOPLE[name]
    F.MAT['skin'], F.MAT['teal'] = [F.hx(c) for c in skin.split()], F.MAT['soot']
    old, B.SCALE = B.SCALE, B.SCALE * size
    try:
        R = B.Raster()
        F.body(R, J, yaw)
        wear(R, J, math.radians(yaw))
        if 'weapon' in J:
            tool(R, J, math.radians(yaw))
        if 'flask' in J:
            R.ell(add(J['flask'], (0, 3, 1)), (2.6, 3.4, 2.6), math.radians(yaw), PROP + 20, 'wood', 1.5)
        B.grade(R)
        o, part, _ = R.draw(yaw in (0, 180))
        x, y = B.head_pixel(J, yaw)
    finally:
        B.SCALE = old
    for dx in LOOK.get(yaw, ()):
        for i in range(2):
            for j in range(3):
                if part[y + 1 + j, x + dx + i] == HEAD:
                    o[y + 1 + j, x + dx + i, :3] = F.hx(eyes[1] if j == 0 and i == 0 else eyes[0])
    return o


def build(name):
    o = np.zeros((B.CELL * len(B.YAWS), B.CELL * B.COLUMNS, 4), np.uint8)
    for r, yaw in enumerate(B.YAWS):
        drawn = {c: cell(name, J, yaw) for c, J in poses(name, yaw).items()}
        for c in range(B.COLUMNS):
            o[r * B.CELL:(r + 1) * B.CELL, c * B.CELL:(c + 1) * B.CELL] = drawn.get(c, drawn[32])
    return name, B.save('characters/people', name, o)


def write(tables):
    old = open(OUT).read() if os.path.exists(OUT) else ''
    lines = {n: m.group(1) for n in PEOPLE if (m := re.search(r'&"%s": PackedInt32Array\(\[([\d,\- ]+)\]' % n, old))}
    lines.update({n: ', '.join(map(str, flat)) for n, flat in tables.items()})
    body = '\n'.join('\t&"%s": PackedInt32Array([%s]),' % (n, lines[n]) for n in PEOPLE if n in lines)
    size = ', '.join('&"%s": %s' % (n, p[4]) for n, p in PEOPLE.items())
    open(OUT, 'w').write(f'''class_name PeopleFrames
## Lo escribe tools/characters/build_people.py; no editar a mano. Dónde está cada dibujo de cada vecino, como en CharacterFrames.

## Tamaño respecto a un jugador: sus mechones (RaceFlow) se cuelgan a esa altura.
const SIZE: Dictionary[StringName, float] = {{ {size} }}

static var AT: Dictionary[StringName, PackedInt32Array] = {{
{body}
}}
''')


if __name__ == '__main__':
    from sys import argv
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor() as pool:
        write(dict(pool.map(build, argv[1:] or list(PEOPLE))))
