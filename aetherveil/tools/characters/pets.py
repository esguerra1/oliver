"""Las mascotas: quince criaturas, cada una con su cuerpo. Evolucionar es crecer dentro de su especie: la mariposa pequeña llega a gran
mariposa, la tortuguita a tortuga volcán. Cada función recibe la forma (0 cría, 1 adulta, 2 plena) y añade cuerpo, no adornos sueltos.

Clips: walk, idle, eat, sleep, joy. Unidades del modelo: x a su derecha, y arriba, z hacia delante. build_pets.py hace las hojas.
"""
import math

import numpy as np

import build_characters as B
from creature import SIDES, TAU, Melt, cos, shard, sin, tube


class Life:
    """En qué momento está: un solo sitio para el paso, el aliento, el brinco y el sueño."""
    def __init__(s, clip, u):
        s.a, s.u = u * TAU, u
        s.walk, s.sleep, s.eat, s.joy = (float(clip == n) for n in ('walk', 'sleep', 'eat', 'joy'))
        s.breath = sin(s.a) * (1 - s.walk)
        s.hop = 8 * max(0, sin(s.a)) * s.joy
        s.bite = (1. if int(u * 4) % 2 else .2) * s.eat
        s.step = lambda phase, size=5.: (size * cos(s.a + phase) * s.walk, size * .7 * max(0, sin(s.a + phase)) * s.walk)


def face(R, y, L, at, dx, r, eye, z=0., mouth=True):
    """Ojos grandes con su brillo; una raya al dormir y un arco al reír."""
    for s in SIDES:
        if L.sleep or L.joy:
            for q in (-1, -.5, 0, .5, 1):
                R.ell(B.add(at, (s * dx + q * r, (1 - abs(q)) * r * (.9 if L.joy else -.5), z)), (.9, .8, .9), y, 205, 'ink', 2.4)
        else:
            c = B.add(at, (s * dx, 0, z))
            R.ell(c, (r, r * 1.25, r * .7), y, 205, 'ink', 2.4)
            R.ell(B.add(c, (0, -r * .3, r * .45)), (r * .72, r * .8, r * .5), y, 206, eye, 2.6)
            R.ell(B.add(c, (-s * r * .1, r * .5, r * .75)), (r * .36, r * .4, r * .3), y, 207, 'cream', 4)
    if mouth:
        R.ell(B.add(at, (0, -r * 1.5, z + .6)), (1.2 + L.bite, .6 + 1.6 * (L.bite + L.joy * .6), .8), y, 208, 'maw', 2)


def wing(R, y, root, s, lift, span, chord, tone, part, tip=.35, back=.75, n=(15, 9), thick=1.25):
    """Ala: nace en `root`, se abre `lift` radianes sobre la horizontal y su cuerda cae hacia atrás, así se ve también de perfil.
    `chord(u)` da el ancho de la base a la punta y `tone(u, v)` el material."""
    out = (s * cos(lift), sin(lift), -tip)
    for i in range(n[0]):
        u = i / (n[0] - 1)
        w = chord(u)
        for j in range(n[1]):
            v = j / (n[1] - 1)
            k = (v - .5) * w
            mat = tone(u, v)
            if mat:
                R.ell((root[0] + out[0] * span * u, root[1] + out[1] * span * u - k * (1.1 - back * .2), root[2] + out[2] * span * u - k * back * .45), (thick, thick, thick), y, part, mat, .9)


def legs4(R, y, L, body, hips, top, mat, foot, r, part=7):
    for i, (x, z) in enumerate(hips):
        f, up = L.step((0, math.pi, math.pi, 0)[i], r)
        k = 1 - .75 * L.sleep
        R.cap((x, top, z), (x * 1.08, r * .8 + up + L.hop, z + f), r * 1.15, r * .9, y, part + i, mat)
        R.ell((x * 1.1, r * .6 + up + L.hop, z + f + r * .4), (r * 1.1, r * .62 * (k + .3), r * 1.35), y, part + 100 + i, foot, .4)


# ================================================================ las seis de siempre
def spore(R, y, L, n):
    """Seta: botón con patitas -> gran sombrero con dos hijuelas y brazos de raíz -> señor de las setas, con tres pisos de sombrero."""
    r = (8.5, 10, 11.5)[n]
    sq = 1 + .16 * sin(L.a) * L.walk + .04 * L.breath - .3 * L.sleep - .12 * L.bite
    lift = max(0, sin(L.a)) * 6 * L.walk + L.hop
    w = 1 / math.sqrt(sq)
    h = (8, 12, 16)[n] * sq
    for s in SIDES:
        R.ell((s * r * .62, 2 + lift * .7, 2), (r * .42, 2.3, r * .5), y, 7 + (s > 0), 'bark', .3)
    R.ell((0, lift + 2 + h * .55, 0), (r * w, h * .7, r * .95 * w), y, 3, 'cream')
    if n:
        for s in SIDES:                                                                  # brazos de raíz
            e = (s * (r + 5), lift + h * .5 + 2 * sin(L.a + s), 4 + 3 * L.eat)
            tube(R, y, ((s * r * .8, lift + h * .8, 1), e, B.add(e, (s * 1, -3 + 8 * L.joy, 3))), (2.4, 2, 1.5), 113 + (s > 0), 'bark', .4)
    if n == 2:
        for i in range(9):                                                               # barba de musgo
            t = (i - 4) / 4
            R.cap((t * r * .8, lift + h * .42, r * (.95 - .3 * t * t)), (t * r * .7, lift + h * .42 - (8 - 4 * abs(t)), r * .8 + 1), 1.9, .6, y, 120, 'moss', .7)
    top = lift + 2 + h
    R.ell((0, top - .6, 0), (r * 1.55 * w, 2., r * 1.35 * w), y, 101, 'spot' if n < 2 else 'glow', .5)
    spots = lambda p, q, r_: ((np.abs(p) - .45) ** 2 + (q - .55) ** 2 < .05) | (p * p + (q - .9) ** 2 < .03) | ((np.abs(p) - .8) ** 2 + (q - .25) ** 2 < .03)
    for i in range(n + 1):
        k, up = 1 - .27 * i, i * (r * .68) * sq
        R.ell((0, top + up, 0), (r * 1.75 * k * w, r * (.95 - .05 * i) * sq, r * 1.5 * k * w), y, 101 + i, ('fungus', spots, 'toxic'), .8, keep=lambda p, q, r_: q > -.05)
    if n:
        for j, (x, z, u) in enumerate(((1.25, 0, 1.), (-1.3, -2, .8), (.7, -9, .7), (-.6, 8, .6))[:2 * n]):                  # hijuelas
            p = (x * r * w, top + r * .35, z)
            q = B.add(p, (x * 2.5, 7 * u, 0))
            R.cap(p, q, 1.6, 1.4, y, 130 + j, 'cream', .9)
            R.ell(q, (4.6 * u, 3.8 * u, 4.4 * u), y, 134 + j, 'fungus', 1.3, keep=lambda p_, q_, r_: q_ > -.15)
    face(R, y, L, (0, lift + 2 + h * .62, 0), r * .45, 2.5 + .25 * n, 'glow', r * .93 * w)


def ember(R, y, L, n):
    """Llama: chispa con cara -> diablillo de fuego con manos y cuernos -> elemental, torso de roca fundida y melena de llamas."""
    up = max(0, sin(L.a)) * 5 * L.walk + L.hop + 1.5 + L.breath
    low = 1 - .22 * L.sleep
    lick = lambda k: sin(L.a * (1 if L.sleep else 2) + k)
    r = (9, 9.5, 11)[n]
    c = (0, up + (9, 17, 26)[n] * low, 0)
    if n == 2:                                                                           # cola de fuego en vez de piernas, y pecho de roca
        for i in range(6):
            t = i / 5
            R.ell((2.5 * sin(L.a + t * 4) * t, up + 15 * low * (1 - t) + 2, -2 * t), (9 * (1 - t * .8), 4, 8 * (1 - t * .8)), y, 3, 'flame' if i % 2 else 'lava', .4)
        R.ell((0, up + 17 * low, 0), (11, 8, 8.5), y, 4, ('basalt', lambda p, q, r_: np.abs(np.sin(p * 6 + q * 3) + np.sin(q * 7)) < .28, 'lava'), .3)
    elif n == 1:
        for s in SIDES:
            f, e = L.step(0 if s > 0 else math.pi, 4)
            R.cap((s * 4, up + 8, 0), (s * 5, 2 + e + up * .6, f + 1), 3.2, 2.8, y, 7 + (s > 0), 'char', .3)
        R.ell((0, up + 9 * low, 0), (7.5, 6.5, 6.5), y, 4, 'lava', .4)
    else:
        for s in SIDES:
            R.ell((s * 4.6, up * .8 + 1, 2), (3, 1.7, 3.6), y, 107, 'char', .4)
    if n:
        for s in SIDES:                                                                  # brazos y manos
            sh = (s * (8 + 3 * n), up + (11, 19)[n - 1] * low, 1)
            hand = B.add(sh, (s * (4 + n), -4 + 3 * sin(L.a + s) + 11 * L.joy, 5 + 3 * L.eat))
            tube(R, y, (sh, B.add(B.mix(sh, hand, .5), (s * 2, -1, 0)), hand), (2.6 + n, 2.2 + n * .6, 2 + n * .5), 113 + (s > 0), 'basalt' if n == 2 else 'lava', .3)
            R.ell(hand, (2.6 + n, 2.6 + n, 2.6 + n), y, 115 + (s > 0), 'flame', 1.2)
    R.ell(c, (r, r * .95, r * .92), y, 1, 'flame', .3)
    for i, (x, z, h, w) in enumerate(((0, -1, 20, 7), (-6, -2, 13, 5.5), (6, -2, 14, 5.5), (-3, -6, 17, 5), (4, -7, 16, 5), (-9, -4, 9, 4), (9, -4, 10, 4), (0, -9, 22, 5))[:4 + 2 * n]):
        k = (.85, 1., 1.25)[n] * (1 - .35 * L.sleep)
        tube(R, y, (B.add(c, (x, 3, z)), B.add(c, (x * 1.15 + 1.5 * lick(i), 3 + h * .6 * k, z - 2)), B.add(c, (x * 1.25 + 3.4 * lick(i + 1.2), 3 + h * k, z - 4))), (w, w * .6, .6), 1, 'flame' if i % 3 else 'lava', .5)
    if n:
        for s in SIDES:
            tube(R, y, [B.add(c, q) for q in ((s * r * .7, 5, 2), (s * (r + 3), 9 + n, 3), (s * (r + 2), 14 + 3 * n, 5))], (2.2, 1.7, .5), 117 + (s > 0), 'char' if n == 1 else 'basalt', .8)
    R.ell(B.add(c, (0, -1.8, r * .55)), (r * .62, r * .55, r * .42), y, 104, 'cream', .5)
    face(R, y, L, B.add(c, (0, .6, 0)), r * .42, 2.4 + .2 * n, 'lava', r * .9)


def shade(R, y, L, n):
    """Murciélago de sombra: bolita con alitas -> murciélago de orejas grandes -> señor de la noche, alas rasgadas y capa hecha jirones."""
    flap = sin(L.a * (1 if not L.walk else 2)) * (1 - .85 * L.sleep)
    r = (8.5, 9, 9.5)[n]
    c = (0, 17 + 4 * n + 1.6 * flap + L.hop - 7 * L.sleep, 0)
    span = (15, 24, 31)[n]
    ribs = 2 + n
    def chord(u):
        return (10, 15, 21)[n] * (1 - .62 * u) * (1 - .22 * abs(math.sin(u * math.pi * ribs)))
    for s in SIDES:
        up = .35 + .5 * flap if not L.sleep else -.9
        root = B.add(c, (s * r * .55, 3, -2))
        tone = lambda u, v: None if n == 2 and v > .82 and (u * ribs * 2) % 1 > .55 else 'shade' if (u * ribs + .08) % 1 < .16 or v < .12 else 'night' if v < .7 else 'velvet'
        wing(R, y, root, s, up, span, chord, tone, 113 + (s > 0))
        R.cap(root, B.add(root, (s * cos(up) * span, sin(up) * span + 2, -.35 * span)), 1.9, .9, y, 115 + (s > 0), 'shade', 1.)
        R.cap(B.add(root, (s * cos(up) * span * .5, sin(up) * span * .5 + 2, -.17 * span)), B.add(root, (s * cos(up) * span * .5, sin(up) * span * .5 + 7, -.17 * span)), 1.2, .4, y, 117, 'linen', 1)
    if n:
        R.ell(B.add(c, (0, -8, -1)), (6 + n, 8 + n, 5.5), y, 3, 'shade')
        R.ell(B.add(c, (0, -6, 2)), (6.5 + n, 4, 5), y, 103, 'night' if n == 1 else 'red', .6)
    if n == 2:
        for i in range(7):                                                               # jirones
            t = (i - 3) / 3
            R.cap(B.add(c, (t * 7, -12, -2)), B.add(c, (t * 9 + 1.5 * sin(L.a + i), -22 + 3 * (i % 2), -5)), 2.6, .6, y, 120, 'velvet', .5)
    R.ell(c, (r, r * .92, r * .9), y, 1, 'shade', .5)
    for s in SIDES:
        e = (7, 11, 13)[n]
        R.cap(B.add(c, (s * 5, 5, 0)), B.add(c, (s * (7 + n), 5 + e, -2)), 3.4, .8, y, 111 + (s > 0), 'shade', .7)
        R.cap(B.add(c, (s * 5.4, 6, 1.6)), B.add(c, (s * (6.8 + n), 3 + e, 0)), 1.8, .5, y, 109 + (s > 0), 'red', .4)
        R.cap(B.add(c, (s * 2, -4.4, r * .8)), B.add(c, (s * 2, -7.4, r * .8)), .9, .4, y, 209, 'cream', 2)
        if n == 2:
            tube(R, y, [B.add(c, q) for q in ((s * 3, 7, 2), (s * 4, 13, 0), (s * 1.6, 18, -3))], (1.9, 1.5, .5), 121 + (s > 0), 'bark', .8)
    face(R, y, L, B.add(c, (0, .5, 0)), 4.1, 2.6, 'red', r * .84, False)


def drop(R, y, L, n):
    """Agua viva: gota -> gota con aletas y cola que nada en el aire -> espíritu de la marea: corona de salpicadura, velo y runas que giran."""
    wob = .09 * sin(L.a) + .2 * L.sleep
    r = (9.5, 10, 9.5)[n]
    c = (0, (11, 19, 29)[n] + 1.8 * sin(L.a) * (1 - L.sleep) + L.hop - (0, 4, 6)[n] * L.sleep, 0)
    if n:
        for i in range(5 + n * 2):                                                       # cola
            t = i / (4 + n * 2)
            R.ell(B.add(c, (3 * n * sin(L.a + t * 3.5) * t, -(5 + (9, 19)[n - 1] * t), -5 * t)), (r * (1 - t * .78) * (1 + .35 * (n == 2) * math.sin(t * 3)), 4, r * .9 * (1 - t * .78)), y, 3, 'drop', .2)
        for s in SIDES:
            flap = .3 + .4 * sin(L.a + .6) + .6 * L.joy
            wing(R, y, B.add(c, (s * r * .7, -3, -1)), s, flap, (9, 14)[n - 1], lambda u: (9, 13)[n - 1] * (.5 + .7 * u) * (1 - .8 * max(0, u - .75) * 4 * .5), lambda u, v: 'aqua' if v < .18 or u > .86 else 'drop', 113 + (s > 0), n=(10, 7))
    R.ell(c, (r * (1 + wob), r * (1 - wob), r * .95 * (1 + wob)), y, 3 if not n else 1, 'drop', .3)
    R.cap(B.add(c, (0, 5, 0)), B.add(c, (1.8 * sin(L.a), (17, 15, 13)[n] * (1 - .3 * L.sleep), -2)), r * .66, .7, y, 3 if not n else 1, 'drop', .3)
    if n == 2:
        for i in range(8):                                                               # corona de salpicadura
            t = i / 8 * TAU + L.a * .1
            p = (r * .85 * cos(t), 5, r * .85 * sin(t))
            q = (r * 1.35 * cos(t), 13 + 1.5 * sin(L.a + i * 2), r * 1.35 * sin(t))
            R.cap(B.add(c, p), B.add(c, q), 2., .9, y, 110, 'drop', .8)
            R.ell(B.add(c, q), (1.7, 1.7, 1.7), y, 111, 'aqua', 1.6)
    for i in range((0, 2, 4)[n]):                                                        # runas
        t = L.a * (1 if L.walk else .25) + i * TAU / (2 * n)
        o = B.add(c, ((r + 7 + n * 2) * cos(t), -5 + 2 * sin(t * 2), (r + 7 + n * 2) * sin(t)))
        R.cap(B.add(o, (0, -2, 0)), B.add(o, (0, 2, 0)), 1.9, 1.2, y, 130 + i, 'glow' if i % 2 else 'aqua', 1.6)
    R.ell(B.add(c, (-r * .42, r * .5, r * .55)), (2.1, 2.7, 1.6), y, 104, 'cream', 1.6)
    face(R, y, L, B.add(c, (0, -.6, 0)), r * .42, 2.5, 'spirit', r * .86)


def moth(R, y, L, n):
    """Mariposa: dos alitas redondas -> cuatro alas con ocelos -> gran mariposa de éter, colas de golondrina, cenefa y antenas de pluma."""
    flap = sin(L.a * (2 if L.walk or L.joy else 1))
    c = (0, 17 + 4 * n + 1.5 * flap * (1 - L.sleep) + L.hop - 5 * L.sleep, 0)
    long = (6, 8, 10)[n]
    lift = (.62 + .42 * flap) if not L.sleep else 1.35
    span = (14, 22, 29)[n]
    def fore(u):
        return (13, 17, 22)[n] * math.sin(min(1, .22 + u * .95) * math.pi * .62) * (1 - .25 * max(0, u - .8) * 5)
    def tone(u, v):
        eye = math.hypot((u - .62) * 1.3, (v - .5) * 1.)
        if u > .9 or v < .1 or v > .9:
            return 'velvet' if not n else 'plum'
        if n and eye < .09:
            return 'ink'
        if eye < (.2 if n else .16):
            return 'glow'
        if n and eye < .29:
            return 'aqua'
        if n == 2 and (u > .8 and (v * 7) % 1 < .5):
            return 'cream'
        return 'wing' if not (n and (v * 5) % 1 < .14 and u > .15) else 'amet'
    def hind(u):
        return (0, 13, 17)[n] * math.sin(min(1, .25 + u * .8) * math.pi * .75)
    for s in SIDES:
        root = B.add(c, (s * 2, 1, 2))
        wing(R, y, root, s, lift, span, fore, tone, 113 + (s > 0), .1, .7, (17, 11))
        if n:
            low = B.add(c, (s * 2, -1, -3))
            a2 = lift - .38
            wing(R, y, low, s, a2, span * .72, hind, lambda u, v: 'plum' if u > .86 or v > .9 else 'aqua' if (u - .6) ** 2 + (v - .6) ** 2 < .03 else 'fungus' if u > .68 else 'wing', 115 + (s > 0), .55, .8, (13, 9))
            if n == 2:                                                                   # colas de golondrina
                t = B.add(low, (s * cos(a2) * span * .62, sin(a2) * span * .62 - 3, -span * .5))
                tube(R, y, (t, B.add(t, (s * 2, -6, -5)), B.add(t, (s * (4 + sin(L.a)), -12, -6))), (2.2, 1.5, 1.9), 117 + (s > 0), 'plum', .8)
    tube(R, y, (B.add(c, (0, 0, 3)), B.add(c, (0, -1.5, -long * .6)), B.add(c, (0, -4 + .8 * L.breath, -long * 1.5))), (3.6 + .3 * n, 3.2 + .3 * n, 1.2), 3, ('plum', lambda h: (h * 5) % 1 < .3, 'mustard') if False else 'plum', .5)
    for i in range(n * 2):
        R.ell(B.add(c, (0, -1 - i * .9, -2 - i * 3)), (3.9 - i * .4, 3.5 - i * .4, .9), y, 104, 'glow', .8)
    R.ell(B.add(c, (0, 1, 4)), (4.6 + .5 * n, 4 + .5 * n, 3.6), y, 103, 'cream', .8)      # cuello de pelusa
    head = B.add(c, (0, 3, 7))
    R.ell(head, (5.6, 5.2, 5), y, 1, 'plum', 1.)
    for s in SIDES:
        p = [B.add(head, q) for q in ((s * 2, 4, 1), (s * 5, 9 + n, 2), (s * (8 + 2 * n), 12 + 2 * n + sin(L.a), 1))]
        tube(R, y, p, (1, .8, .7), 119 + (s > 0), 'mustard', 1)
        if n == 2:
            for k in (.35, .55, .75, .95):
                q = B.mix(p[1], p[2], k)
                R.cap(q, B.add(q, (s * .6, 3.4 * (1.2 - k), 0)), .8, .4, y, 119 + (s > 0), 'mustard', 1)
        else:
            R.ell(p[2], (1.6, 1.6, 1.6), y, 121, 'glow', 1.6)
    face(R, y, L, head, 2.9, 2.2, 'aqua', 3.8, False)
    if n == 2:
        for i in range(5):                                                               # polvo de alas
            t = (L.u + i / 5) % 1
            R.ell(B.add(c, (16 * sin(i * 2.4), -4 - 14 * t, -6 + 6 * cos(i * 3))), (1, 1, 1), y, 131, 'glow', 3)


def beast(R, y, L, n):
    """Ciervo de raíces: cervatillo con brotes -> ciervo de cornamenta -> ciervo anciano, con medio bosque a cuestas."""
    k = (1., 1.12, 1.28)[n]
    top = ((13, 17, 20)[n] + .6 * L.breath + 1.2 * abs(sin(L.a)) * L.walk) * (1 - .6 * L.sleep) + L.hop
    legs4(R, y, L, None, ((4.4 * k, 6 * k), (-4.4 * k, 6 * k), (4.2 * k, -7 * k), (-4.2 * k, -7 * k)), max(4, top - 2), 'hide', 'bark', 2.5 + .3 * n)
    m = Melt(R, y, 4)
    m.limb((0, top, 6 * k), (0, top - 1, -7 * k), 6.2 * k, 5.6 * k, 3, 'hide')
    m.paint()
    if n:
        m = Melt(R, y, 3)
        m.limb((0, top + 4 * k, 4 * k), (0, top + 3.4 * k, -7 * k), 4.8 * k, 4.2 * k, 103, 'moss')
        m.paint(.4)
    neck = (0, top + (7, 9, 10)[n] * (1 - 1.5 * L.eat) * (1 - .9 * L.sleep), 11 * k + 2 * L.sleep)
    head = B.add(neck, (0, 4 - 4 * L.sleep + 2 * L.bite, 4))
    if L.eat:
        head = (0, 7 + 2.5 * L.bite, 18 * k)
    R.cap((0, top + 1, 7 * k), head, 4.6 * k, 4 * k, y, 2, 'hide', .2)
    R.ell(head, (5.6 * k, 5.4 * k, 5.8 * k), y, 1, 'hide', .5)
    R.ell(B.add(head, (0, -2 * k, 5 * k)), (3.4 * k, 2.8 * k, 3.6 * k), y, 101, 'linen', .7)
    R.ell(B.add(head, (0, -1 * k, 8.3 * k)), (1.5, 1.1, .9), y, 102, 'ink', 1.5)
    if n == 2:
        for i in range(7):                                                               # barba de musgo
            t = (i - 3) / 3
            R.cap(B.add(head, (t * 3.6, -4, 2)), B.add(head, (t * 3.6, -11 + 3 * abs(t), 1)), 1.6, .5, y, 104, 'moss', .6)
    for s in SIDES:
        R.cap(B.add(head, (s * 4 * k, 3 * k, -1)), B.add(head, (s * 9.5 * k, 4 * k, -2)), 2, .8, y, 109 + (s > 0), 'hide', .8)
        if n == 0:
            R.cap(B.add(head, (s * 2.4, 5, 0)), B.add(head, (s * 3.4, 9, 0)), 1.1, .8, y, 111 + (s > 0), 'bark', .8)
            R.ell(B.add(head, (s * 4.4, 10, 0)), (2.2, 1.2, 1.4), y, 113, 'moss', 1.2)
        else:
            q = [B.add(head, (s * a, b, c)) for a, b, c in ((2.6, 5, 0), (8 + 2 * n, 10 + n, -2), (11 + 3 * n, 17 + 3 * n, -3), (8 + 3 * n, 20 + 3 * n, -2))[:3 + (n == 2)]]
            tube(R, y, q, (2.2, 1.9, 1.5, .5)[:len(q)], 111 + (s > 0), 'bark', .6)
            for j in range(1, len(q)):
                R.cap(q[j - 1] if j > 1 else B.mix(q[0], q[1], .6), B.add(q[j], (s * (-4 if j % 2 else 4), 4, 2)), 1.4, .5, y, 111 + (s > 0), 'bark', .7)
                if n == 2:
                    R.ell(B.add(q[j], (0, 2, 0)), (3.2, 2.6, 3), y, 115 + j, 'moss', 1.1)
    for i in range((0, 2, 5)[n]):                                                        # setas del lomo
        p = (((3, -3, 0, 4, -4)[i]) * k * .8, top + 8.6 * k, (2, -4, -9, -7, 4)[i])
        R.cap(B.add(p, (0, -3, 0)), p, 1.3, 1.1, y, 121, 'cream', .8)
        R.ell(p, (3.4 - .3 * i, 2.8, 3.2 - .3 * i), y, 123 + i, 'fungus', 1.3, keep=lambda a, b, c: b > -.2)
    R.ell((1.2 * sin(L.a) * L.walk, top + 2, -12 * k), (2.6 * k, 3.4 * k, 2.4 * k), y, 4, 'linen', .5)
    face(R, y, L, B.add(head, (0, 1.2 * k, 0)), 4 * k, 2.1 + .1 * n, 'glow', 4.2 * k, False)


# ================================================================ los Ecos
def grove(R, y, L, n):
    """Coloso de Musgo, de niño: un canto con ojos y brote -> golem con puños -> coloso con un árbol en flor por cabello."""
    step = abs(sin(L.a)) * L.walk
    low = 1 - .3 * L.sleep
    r = (9.5, 10, 12)[n]
    base = (0, 9, 11)[n] * low
    c = (0, base + r * .95 * low + step + L.hop + .4 * L.breath, 0)
    for s in SIDES:
        f, up = L.step(0 if s > 0 else math.pi, 4)
        R.ell((s * r * .55, 2.6 + up + L.hop, f + 1), (r * .38, 2.8 + base * .22, r * .46), y, 7 + (s > 0), 'stone', .3)
        if n:
            R.cap((s * r * .5, base + 3 + L.hop, 0), (s * r * .55, 4 + up + L.hop, f), 3.6 + .5 * n, 4 + .5 * n, y, 7 + (s > 0), 'stone', .2)
    m = Melt(R, y, 2.5)
    m.ball(c, (r, r * .95 * low, r * .88), 3, 'stone')
    m.ball(B.add(c, (r * .3, r * .3, -2)), (r * .7, r * .6, r * .7), 3, 'stone')
    m.paint(facet=1.5)
    if n:
        for s in SIDES:                                                                  # brazos sueltos, unidos por raíces
            f = 4 * sin(L.a + (0 if s > 0 else math.pi)) * L.walk
            sh, fist = B.add(c, (s * (r + 1), r * .35, 0)), B.add(c, (s * (r + 5 + n), -r * .75 * low + 14 * L.joy, f + 3 + 3 * L.eat))
            tube(R, y, (sh, B.add(B.mix(sh, fist, .5), (s * 3, 0, 0)), fist), (2.6, 2.2, 2.6), 113 + (s > 0), 'bark', .3)
            m = Melt(R, y, 1.5)
            m.ball(sh, (4.4 + n, 4 + n, 4.4 + n), 115 + (s > 0), 'stone'), m.ball(fist, (4.6 + n * 1.2, 4.6 + n * 1.2, 4.8 + n * 1.2), 117 + (s > 0), 'stone')
            m.paint(facet=1.4)
            R.ell(B.add(sh, (0, 3, 0)), (5 + n, 2.6, 4.6 + n), y, 119 + (s > 0), 'moss', .8)
    R.ell(B.add(c, (0, r * .42, 0)), (r * 1.02, r * .62, r * .92), y, 103, 'moss', .5, keep=lambda p, q, k: q > .12 + .16 * np.sin(np.arctan2(p, k) * 6))
    top = B.add(c, (0, r * .95, 0))
    if n == 0:
        R.cap(top, B.add(top, (.8 * sin(L.a), 6, 0)), 1., .8, y, 121, 'moss', .8)
        for s in SIDES:
            R.ell(B.add(top, (s * 3.2, 7, 0)), (3, 1.4, 1.8), y, 122, 'moss', 1.5)
    else:
        h = (8, 11)[n - 1]
        tube(R, y, (top, B.add(top, (1, h * .6, -1)), B.add(top, (0, h, -1))), (2.4 + n * .6, 2, 1.8), 121, 'bark', .5)
        for i, (x, yy, z, q) in enumerate(((0, 5, -1, 6.5), (-6, 2, 0, 5), (6, 2.6, -1, 5.2), (0, 2, 5, 4.6), (0, 1, -6, 5), (-4, 7, -2, 4.4), (4, 7.6, 0, 4.2))[:3 + 4 * (n - 1)]):
            k = (1, 1.15)[n - 1]
            R.ell(B.add(top, (x * k, h + yy * k, z * k)), (q * k, q * .8 * k, q * k), y, 122, 'moss' if n == 1 else ('rose' if i % 2 else 'fungus'), .8)
    if n:
        R.ell(B.add(c, (0, -r * .45, r * .78)), (2 + n, 2.4 + n, 1.4), y, 130, 'glow', 2)     # corazón encendido
    face(R, y, L, B.add(c, (0, .5, 0)), r * .42, 2.5 + .2 * n, 'glow', r * .9, n == 0)


def cinder(R, y, L, n):
    """Tortuga de la fragua: caparazón tibio -> caparazón con cráter -> tortuga volcán, tres bocas y ríos de lava."""
    k = (1., 1.2, 1.42)[n]
    h = (6.5 * k + .8 * abs(sin(L.a)) * L.walk + .4 * L.breath) * (1 - .35 * L.sleep) + L.hop
    legs4(R, y, L, None, ((7 * k, 6 * k), (-7 * k, 6 * k), (7 * k, -7 * k), (-7 * k, -7 * k)), h - 1, 'basalt', 'char', 2.9 * k)
    R.ell((0, h, 0), (10 * k, 3.6 * k, 11 * k), y, 3, 'crust', .2)
    veins = lambda p, q, r: np.abs(np.sin(p * 5.5 + np.sin(q * 5) * .8) * np.sin(r * 5.5 + .6)) < (.10 + .05 * n)
    R.ell((0, h + 1, -.5), (11 * k, 9.5 * k, 11.6 * k), y, 103, ('basalt', veins, 'lava'), .4, keep=lambda p, q, r: q > 0)
    cones = ((0, 0, 1.),) if n < 2 else ((0, 1, 1.15), (6.5, -5, .7), (-6.5, -4, .62))
    for i, (x, z, s) in enumerate(cones):
        foot = (x * k, h + 6.5 * k - abs(x) * .35, z * k)
        tall = (2, 5.5, 7)[n] * k * s
        if n:
            for j in range(7):
                t = j / 6
                R.ell(B.add(foot, (0, tall * t, 0)), ((6.4 - 3.4 * t) * k * s, 1.6 * k, (6.4 - 3.4 * t) * k * s), y, 110 + i, ('basalt', lambda p, q, r: np.sin(np.arctan2(p, r) * 4) > .86, 'lava'), .3)
        R.ell(B.add(foot, (0, tall + 1.2, 0)), ((2.4, 3, 3)[n] * k * s, 1.3, (2.4, 3, 3)[n] * k * s), y, 120 + i, 'lava', 1.6)
        if n and not L.sleep:
            for j in range(3):                                                           # bocanadas
                t = (L.u + j / 3 + i * .2) % 1
                R.ell(B.add(foot, (2.4 * sin(j * 2 + L.a) * t, tall + 3 + 9 * t * s, -1)), (2.6 * (1 - t) + .6,) * 3, y, 124, 'flame' if t < .6 else 'char', 1.4)
    head = (0, h + (3.5 - 4 * L.eat + 2 * L.bite - 3 * L.sleep) * k, (14 - 3 * L.sleep) * k)
    R.cap((0, h, 8 * k), head, 3.8 * k, 4 * k, y, 2, 'basalt')
    R.ell(head, (5.4 * k, 4.9 * k, 5.4 * k), y, 1, 'basalt', .7)
    R.ell(B.add(head, (0, -2 * k, 2.6 * k)), (4.2 * k, 2.4 * k, 3.6 * k), y, 101, 'crust', .8)
    for s in SIDES:
        if n:
            R.cap(B.add(head, (s * 3.4 * k, 3 * k, -1)), B.add(head, (s * 6.4 * k, 7.5 * k, -3)), 1.9, .5, y, 111 + (s > 0), 'bronze', .9)
    R.cap((0, h, -10 * k), (2 * sin(L.a), h + 1, -16 * k), 2.6 * k, .8, y, 4, 'basalt', .3)
    if n == 2:
        R.ell((2 * sin(L.a), h + 2, -17 * k), (3.4, 3.4, 3.4), y, 131, 'lava', 1)
    face(R, y, L, B.add(head, (0, .8 * k, 0)), 3.3 * k, 2.1 + .2 * n, 'flame', 4 * k)


def dunes(R, y, L, n):
    """Gusano de arena: larva que asoma -> gusano de placas -> devorador, boca de cuatro pétalos y corona de púas."""
    r = (6.5, 7.6, 9)[n]
    count = (4, 6, 8)[n]
    rise = (11, 19, 27)[n] * (1 - .62 * L.sleep) * (1 - .35 * L.eat)
    R.ell((0, 1.4, -2), (r * 2.1, 2.6, r * 1.8), y, 2, 'sand', .3)                       # el montón de arena del que sale
    for i in range(7):
        t = i / 7 * TAU
        R.ell((r * 2 * cos(t), 1.4 + abs(sin(t * 2 + L.a)) * (1 + 2 * L.walk), -2 + r * 1.7 * sin(t)), (2.6, 1.8, 2.4), y, 102, 'sand', .7)
    sway = lambda t: (3 * sin(L.a + t * 2.2) * t, 2 + rise * (1 - (1 - t) ** 1.5) + L.hop * t, -4 + (4 + 10 * t * t + 9 * L.eat * t) + 2.2 * cos(L.a + t * 2) * t * L.walk)
    for i in range(count):
        t = i / (count - 1)
        c = sway(t)
        q = r * (1.12 - .22 * t)
        R.ell(c, (q, r * .78, q), y, 3 + i, 'hide', .2)
        R.ell(B.add(c, (0, r * .25, -q * .12)), (q * 1.1, r * .55, q * 1.06), y, 103 + i, 'dune', .5 + .4 * (i % 2), keep=lambda p, a, z: z < .55)
        if n and i:
            for s in SIDES:
                R.cap(B.add(c, (s * q * .9, 1, -q * .3)), B.add(c, (s * (q * 1.15 + 2 + n), 4 + n, -q * .7)), 1.6, .4, y, 130, 'linen', 1)
    head = B.add(sway(1.), (0, r * .5, 2))
    R.ell(head, (r * 1.06, r * .95, r * 1.06), y, 1, 'hide', .5)
    R.ell(B.add(head, (0, r * .2, -1)), (r * 1.14, r * .9, r * 1.1), y, 101, 'dune', .8, keep=lambda p, a, z: (a > .18) | (z < -.1))
    gape = .35 + .65 * max(L.bite, L.joy) if n else .2
    mouth = B.add(head, (0, -r * .42, r * .86))
    R.ell(mouth, (r * .42, r * (.18 + .25 * gape), 1.6), y, 104, 'maw', 1.2)
    if n:
        for i in range(2 * n + 0):
            t = i / (2 * n) * TAU + math.pi / (4 if n == 2 else 1) * (1 if n == 2 else 0)
            d = (cos(t) * r * (.5 + .5 * gape), sin(t) * r * (.42 + .4 * gape), 0)
            R.cap(B.add(mouth, (d[0] * .7, d[1] * .7, 0)), B.add(mouth, (d[0] * 1.3, d[1] * 1.3, 4 + n)), 1.9 + .2 * n, .5, y, 132 + i, 'linen', .9)
    if n == 2:
        for i in range(7):
            t = math.pi * (i / 6)
            R.cap(B.add(head, (r * cos(t), r * .7 * sin(t) + 2, -3)), B.add(head, (r * 1.75 * cos(t), r * 1.5 * sin(t) + 4, -8)), 2., .5, y, 140, 'gold', .8)
    face(R, y, L, B.add(head, (0, r * .2, 0)), r * .52, 2.4 + .15 * n, 'solar', r * .88, False)


def sunken(R, y, L, n):
    """Serpiente de mar: renacuajo con aleta -> serpiente de cresta -> leviatán enroscado, bigotes y vela de espinas."""
    count, r = ((7, 6.4), (12, 6.6), (18, 7.2))[n]
    lie = L.sleep
    def spot(t):                                                                         # t: 0 cabeza, 1 cola
        w = L.a - t * (4.2 + 1.6 * n)
        return ((3.5 + 4.5 * n * min(1, t * 2)) * sin(w) * (t > 0) * min(1, t * 3), ((12, 20, 27)[n] * (1 - t) ** 1.25 * (1 - .68 * lie) + 5 + 2.2 * sin(w + 1) * (1 - lie)) + L.hop, 9 - (22, 27, 30)[n] * t ** .8 + (1.6 * cos(w)))
    pts = [spot(i / (count - 1)) for i in range(count)]
    for i, p in enumerate(pts[1:], 1):
        t = i / (count - 1)
        q = r * (1 - .8 * t ** 1.4)
        R.cap(pts[i - 1], p, r * (1 - .8 * ((i - 1) / (count - 1)) ** 1.4) * .96, q * .96, y, 3 + i // 4, 'scale', .2)
        R.ell(B.add(p, (0, -q * .42, q * .35)), (q * .74, q * .6, q * .8), y, 103, 'salt', .2)
        if n and i % 2 == 0 and t < .9:                                                  # vela del lomo
            R.cap(B.add(p, (0, q * .6, -q * .3)), B.add(p, (0, q + (3.5 + 3 * n) * (1 - t * .5), -q - 2)), 1.8, .6, y, 110, 'fin', .9)
    for s in SIDES:                                                                      # aleta de la cola
        wing(R, y, pts[-1], s, .4 + .3 * sin(L.a), 7 + 3 * n, lambda u: (7 + 2 * n) * (.4 + .6 * u), lambda u, v: 'fin', 130 + (s > 0), .7, .7, (7, 5))
        wing(R, y, B.add(pts[min(2, count - 1)], (s * r * .7, 0, 0)), s, -.1 + .35 * sin(L.a + .5), 8 + 4 * n, lambda u: (8 + 3 * n) * (1 - .6 * u), lambda u, v: 'aqua' if v < .2 else 'fin', 113 + (s > 0), .5, .8, (8, 6))
    head = B.add(pts[0], (0, 3 - 9 * L.eat * (.4 + .6 * L.bite), 4))
    R.ell(head, (r * 1.12, r, r * 1.15), y, 1, 'scale', .6)
    R.ell(B.add(head, (0, -r * .35, r * .72)), (r * .72, r * .5, r * .72), y, 101, 'salt', .7)
    for s in SIDES:
        for i in range(1 + n):
            R.cap(B.add(head, (s * r * .85, 1.5 - i * 2.4, -2)), B.add(head, (s * (r + 7 + 2 * n - i * 2), 7 - i * 5 + sin(L.a), -7)), 1.9, .6, y, 115 + (s > 0), 'fin', .9)
        if n == 2:
            tube(R, y, [B.add(head, q) for q in ((s * 4, -3, r), (s * 10, -4 + sin(L.a), r + 3), (s * 15, 1 + 2 * sin(L.a), r))], (1., .8, .5), 117 + (s > 0), 'aqua', 1.2)
            tube(R, y, [B.add(head, q) for q in ((s * 3, 5, 0), (s * 6, 11, -3), (s * 5, 17, -6))], (2, 1.5, .5), 119 + (s > 0), 'salt', .8)
    R.cap(B.add(head, (0, r * .7, -1)), B.add(head, (0, r + 4 + 3 * n, -6)), 2.2, .6, y, 121, 'fin', .9)
    face(R, y, L, B.add(head, (0, 1, 0)), r * .58, 2.4 + .15 * n, 'aqua', r * .82, False)


def quartz(R, y, L, n):
    """Ojo del oráculo: ojo en su esquirla -> ojo con aro de prismas -> oráculo, mitra de cristal, dos aros y túnica de luz."""
    r = (8.5, 9.5, 10.5)[n]
    c = (0, (15, 19, 27)[n] + 1.8 * sin(L.a) * (1 - L.sleep) + L.hop - 5 * L.sleep, 0)
    if n == 2:
        for i in range(9):                                                               # túnica de esquirlas
            t = (i - 4) / 4
            shard(R, y, B.add(c, (t * 7, -7, -1 - abs(t))), B.add(c, (t * 11 + sin(L.a + i), -23 + 6 * abs(t), -2)), 2.6, 'amet' if i % 2 else 'prism', 120 + i, n=7)
    elif n == 0:
        shard(R, y, B.add(c, (0, -6, 0)), B.add(c, (0, -14, 0)), 3.6, 'prism', 120)
    else:
        for x in (-5, 0, 5):
            shard(R, y, B.add(c, (x, -7, 0)), B.add(c, (x * 1.2, -15 - (x == 0) * 4, 0)), 3, 'prism' if x else 'amet', 121 + x)
    for i in range((3, 5, 7)[n]):                                                        # mitra
        t = (i - (1, 2, 3)[n]) / (1, 2, 3)[n]
        shard(R, y, B.add(c, (t * r * .7, r * .6, -2)), B.add(c, (t * r * 1.35, r + (8, 11, 15)[n] * (1 - .45 * abs(t)), -4)), (2.8, 3, 3.3)[n], 'prism' if i % 2 else 'amet', 110 + i, n=8)
    R.ell(c, (r, r * .95, r * .9), y, 1, 'amet', .3)
    lid = .16 if L.sleep else .55 if L.joy else 1.
    R.ell(B.add(c, (0, 0, r * .32)), (r * .78, r * .66 * lid + .4, r * .7), y, 104, 'cream' if not L.sleep else 'shade', .8)
    if not L.sleep:
        look = 2 * sin(L.a) * (1 - L.walk)
        R.ell(B.add(c, (look, -1.5 * L.eat, r * .72)), (r * .46, r * .5 * lid, r * .36), y, 105, 'prism', 1.4)
        R.ell(B.add(c, (look, -1.5 * L.eat, r * .95)), (r * .2, r * .34 * lid, r * .2), y, 106, 'ink', 2.4)
        R.ell(B.add(c, (look - 2, 2.4 * lid, r * 1.06)), (1.5, 1.5, .9), y, 107, 'cream', 4)
    for ring in range(n + 1):
        m = (3, 6, 8)[n] - ring * 2
        for i in range(m):
            t = L.a * (.5 if not L.walk else 1) * (1 if ring % 2 == 0 else -1) + i * TAU / m
            R_ = r + 6 + 5 * ring
            o = B.add(c, (R_ * cos(t), (3 * sin(t) if ring % 2 else -3 * sin(t)) - 2 + 4 * ring, R_ * sin(t)))
            shard(R, y, B.add(o, (0, -3, 0)), B.add(o, (0, 3.6, 0)), 1.9 + .2 * n, ('prism', 'solar', 'amet')[ring], 140 + i + 10 * ring, n=5)


def eclipse(R, y, L, n):
    """Ave del sol: pollito con halo -> halcón dorado -> fénix del eclipse, cola de llamas y corona entera."""
    k = (1., 1.1, 1.25)[n]
    flap = sin(L.a * (2 if L.walk or L.joy else 1)) * (n > 0)
    c = (0, ((9, 14, 21)[n] + 1.5 * flap * (L.walk or n == 2)) * (1 - .25 * L.sleep) + L.hop + .5 * L.breath, 0)
    if n < 2:
        for s in SIDES:
            f, up = L.step(0 if s > 0 else math.pi, 3.5)
            R.cap((s * 3, c[1] - 5, 0), (s * 3.2, 1.4 + up + L.hop, f), 1.3, 1.1, y, 7 + (s > 0), 'gold', .6)
            R.ell((s * 3.4, 1.2 + up + L.hop, f + 1.4), (2, 1., 2.8), y, 9 + (s > 0), 'gold', .8)
    R.ell(c, (8 * k, 8.4 * k, 8 * k), y, 3, 'solar' if n == 0 else 'shade', .3)
    R.ell(B.add(c, (0, -1, 4 * k)), (6 * k, 6.6 * k, 5 * k), y, 103, 'cream' if n == 0 else 'gold', .8)
    head = B.add(c, (0, (8, 11, 12)[n] - 11 * L.eat * (.5 + .5 * L.bite) - 5 * L.sleep, 4 * k + 5 * L.eat))
    if n:
        R.cap(B.add(c, (0, 4, 2)), head, 5 * k, 4.4 * k, y, 2, 'shade', .4)
    hr = (7, 6, 6.4)[n]
    R.ell(head, (hr, hr * .95, hr), y, 1, 'solar' if n == 0 else 'shade', .6)
    R.cap(B.add(head, (0, -1.5, hr * .8)), B.add(head, (0, -2.6, hr + 4 + n)), 2, .6, y, 102, 'gold', 1)
    halo = (8.5, 10, 14)[n]
    for i in range(20):
        t = i / 20 * TAU
        q = B.add(head, (halo * cos(t), 4 + halo * sin(t), -4))
        if n == 2 or sin(t) > (-.25 if n else .1):
            R.ell(q, (1.3, 1.3, 1.1), y, 111, 'solar', 1.8)
            if i % (4 - n) == 0 and n:
                R.cap(q, B.add(head, ((halo + 3 + 2 * n) * cos(t), 4 + (halo + 3 + 2 * n) * sin(t), -5)), 1.3, .4, y, 112, 'gold', 1.4)
    span = (8, 20, 29)[n]
    for s in SIDES:
        up = -.8 + .2 * L.joy * 5 if n == 0 else (.35 + .55 * flap) if (L.walk or L.joy or n == 2) and not L.sleep else -1.05
        feathers = (3, 5, 6)[n]
        tone = lambda u, v: ('solar' if n == 0 else 'gold' if v < .3 else 'shade' if v < .62 else 'solar') if v < .8 or (u * feathers) % 1 < .62 else None
        wing(R, y, B.add(c, (s * 6 * k, 3 * k, 0)), s, up, span, lambda u: (8, 13, 19)[n] * (1 - .55 * u), tone, 113 + (s > 0), .3, .72, (15, 9))
    plumes = (1, 3, 7)[n]
    for i in range(plumes):
        t = (i - (plumes - 1) / 2)
        long = (6, 13, 23)[n] - abs(t) * 2
        q = (B.add(c, (t * 1.6, -2, -7 * k)), B.add(c, (t * 3.2 + sin(L.a + i), -2 + long * .1, -7 * k - long * .55)), B.add(c, (t * 4.4 + 2 * sin(L.a + i * .8), -5 - long * .35, -7 * k - long)))
        tube(R, y, q, (2.3, 2., 1.2), 120 + i, ('gold', 'solar', 'flame')[i % 3] if n else 'solar', .6)
        if n == 2:
            R.ell(q[2], (2.6, 2.6, 2.2), y, 130 + i, 'solar', 1.6), R.ell(B.add(q[2], (0, .4, -1.4)), (1.3, 1.3, 1.2), y, 138, 'shade', .5)
    for i in range(n and 3):
        R.cap(B.add(head, (0, hr * .7, -i * 1.6)), B.add(head, ((i - 1) * 2.5, hr + 5 + 2 * n, -4 - i * 2)), 1.5, .5, y, 115, 'flame', 1.2)
    face(R, y, L, B.add(head, (0, 1, 0)), hr * .55, 2.2 + .1 * n, 'solar' if n else 'red', hr * .78, False)


def mire(R, y, L, n):
    """Sapo de los nombres: sapito con una vela -> sapo con una lápida a cuestas -> gran sapo que carga un altar entero."""
    k = (1., 1.25, 1.5)[n]
    leap = max(0, sin(L.a)) * 6 * L.walk + L.hop
    h = (7 * k + .8 * L.breath) * (1 - .2 * L.sleep) + leap
    stretch = 2.5 * max(0, sin(L.a)) * L.walk
    for s in SIDES:
        R.ell((s * 8.5 * k, 4 * k + leap * .6, -4 * k - stretch), (4 * k, 4.4 * k, 6 * k), y, 7 + (s > 0), 'rot', .2)
        R.ell((s * 10 * k, 1.6 + leap * .5, 1 - stretch), (3 * k, 1.5, 5 * k), y, 9 + (s > 0), 'mossy', .7)
        R.cap((s * 7 * k, h - 2, 6 * k), (s * 8 * k, 1.8 + leap * .7, 8.5 * k + stretch), 2.5 * k, 1.9 * k, y, 11 + (s > 0), 'rot', .4)
        R.ell((s * 8.4 * k, 1.4 + leap * .7, 10 * k + stretch), (2.8 * k, 1.3, 2.8 * k), y, 13 + (s > 0), 'mossy', .8)
    warts = lambda p, q, r: (np.sin(p * 9 + 1) * np.sin(r * 8 + q * 3) > .78)
    R.ell((0, h, -1), (10.5 * k, 8 * k, 11 * k), y, 3, ('rot', warts, 'toxic'), .4)
    R.ell((0, h - 2.2 * k, 3.5 * k), (9 * k, 6 * k + 1.3 * max(0, L.breath), 8 * k), y, 103, 'linen', .2)
    for i in range(9):                                                                   # boca de oreja a oreja
        t = (i - 4) / 4 * 1.05
        R.ell((8.9 * k * sin(t), h + (.6 - 1.2 * cos(t)) * k - L.bite * 1.2, -1 + 11.2 * k * cos(t)), (1.5, .7 + 1.4 * L.bite, 1.2), y, 204, 'maw', 1.4)
    for s in SIDES:
        e = (s * 5.4 * k, h + 6.4 * k, 5 * k)
        R.ell(e, (3.7 * k, 3.6 * k, 3.5 * k), y, 104, 'rot', .8)
        if L.sleep or L.joy:
            for q in (-1, 0, 1):
                R.ell(B.add(e, (q * 1.8, (1 - abs(q)) * (1 if L.joy else -1), 3.3 * k)), (1.1, .8, .9), y, 205, 'ink', 2.4)
        else:
            R.ell(B.add(e, (0, .2, 1.6 * k)), (2.6 * k, 2.6 * k, 2.3 * k), y, 205, 'toxic', 1.6)
            R.ell(B.add(e, (0, 0, 3.4 * k)), (1.9 * k, .9 * k, .8 * k), y, 206, 'ink', 2.4)
            R.ell(B.add(e, (-.9, 1.3 * k, 3.6 * k)), (.8, .8, .6), y, 207, 'cream', 4)
    back = (0, h + 7 * k, -4 * k)
    def candle(at, tall):
        R.cap(at, B.add(at, (0, tall, 0)), 1.7, 1.5, y, 120, 'linen', 1)
        if not L.sleep:
            R.cap(B.add(at, (0, tall + 1.4, 0)), B.add(at, (.8 * sin(L.a * 2 + at[0]), tall + 5.4, 0)), 1.5, .4, y, 121, 'glow', 2)
    def slab_(at, w, tall):
        m = Melt(R, y, 1)
        m.limb(B.add(at, (-w * .5, 0, 0)), B.add(at, (-w * .5, tall, 0)), 2.2, 2.2, 122, 'stone'), m.limb(B.add(at, (w * .5, 0, 0)), B.add(at, (w * .5, tall, 0)), 2.2, 2.2, 122, 'stone')
        m.limb(B.add(at, (0, 0, 0)), B.add(at, (0, tall + w * .35, 0)), w * .5, w * .42, 122, 'stone')
        m.paint(.5)
        for j in range(2):
            R.ell(B.add(at, (0, tall * (.45 + .4 * j), w * .55)), (w * .36, .7, .8), y, 123, 'basalt', .2)
    if n == 0:
        candle(back, 4)
    elif n == 1:
        slab_(B.add(back, (0, -1, 0)), 8, 8), candle(B.add(back, (8, -2, 1)), 4), candle(B.add(back, (-8, -2, 1)), 3)
    else:
        R.ell(B.add(back, (0, -1, 0)), (11, 2.6, 8), y, 124, 'bark', .6)
        slab_(B.add(back, (0, 0, -3)), 9, 12), slab_(B.add(back, (9, -1, -1)), 5, 6), slab_(B.add(back, (-9, -1, -1)), 5, 7)
        for x, t in ((-6, 4), (5.4, 5), (12, 3), (-12.4, 3)):
            candle(B.add(back, (x, -1, 5 - abs(x) * .3)), t)
        for s in SIDES:                                                                  # cuerda con huesos y flores
            for j in range(5):
                R.ell((s * (3 + j * 2.6) * 1.1, h + 1.5 - 3.2 * sin(j / 4 * math.pi), (14 - j * 1.6)), (1.5, 1.9, 1.3), y, 125 + j, 'linen' if j % 2 else 'rose', 1.2)
    if n:
        for s in SIDES:
            R.ell((s * 8 * k, h + 3 * k, -6 * k), (4 * k, 2.4 * k, 4.4 * k), y, 126, 'moss', .6)


def peaks(R, y, L, n):
    """Yeti de la última celda: bolita de pelo con cuernos -> yeti con cuerda roja -> gran yeti, astas de hielo, cadenas y grilletes."""
    k = (1., 1.1, 1.24)[n]
    step = abs(sin(L.a)) * L.walk
    low = 1 - .3 * L.sleep
    hip = (4, 7, 9)[n] * low
    r = (10, 10, 11.5)[n]
    c = (0, hip + r * .9 * low + step * 1.5 + L.hop + .5 * L.breath, 0)
    for s in SIDES:
        f, up = L.step(0 if s > 0 else math.pi, 4.5)
        R.cap((s * 4.6 * k, hip + 2 + L.hop, 0), (s * 5 * k, 2.6 + up + L.hop, f), 3.9 * k, 3.5 * k, y, 7 + (s > 0), 'cream', .1)
        R.ell((s * 5.2 * k, 1.9 + up + L.hop, f + 2.4), (3.6 * k, 2, 4.6 * k), y, 9 + (s > 0), 'slate', .6)
    shag = lambda part, c_, rr, bias=0.: [R.cap(B.add(c_, (rr[0] * .86 * cos(t) * m, -rr[1] * .1 - rr[1] * .5 * j, rr[2] * .86 * sin(t) * m)), B.add(c_, (rr[0] * 1.06 * cos(t) * m, -rr[1] * .62 - rr[1] * .42 * j, rr[2] * 1.06 * sin(t) * m)), 2.1, .5, y, part, 'cream' if (i + j) % 2 else 'salt', bias)
                                           for j, m in ((0, 1.), (1, .8)) for i, t in enumerate(np.linspace(0, TAU, 13, False))]
    R.ell(c, (r, r * .95 * low, r * .88), y, 3, 'cream', .3)
    shag(3, c, (r, r * low, r * .88), .2)
    if n:
        for s in SIDES:                                                                  # brazos largos
            f = 5 * sin(L.a + (0 if s > 0 else math.pi)) * L.walk
            sh, el, ha = B.add(c, (s * r * .85, r * .4, 0)), B.add(c, (s * (r + 5), -r * .15 + 9 * L.joy, f * .5)), B.add(c, (s * (r + 4 + n), -r * .95 * low + 24 * L.joy + 3 * L.sleep, f + 4 + 4 * L.eat))
            tube(R, y, (sh, el, ha), (4.6 + .6 * n, 4.2 + .5 * n, 3.6 + .5 * n), 113 + (s > 0), 'cream', .3)
            R.ell(ha, (3.9 + .6 * n, 3.6 + .6 * n, 4 + .6 * n), y, 115 + (s > 0), 'slate', .6)
            if n == 2:                                                                   # grillete y cadena rota
                q = B.mix(el, ha, .62)
                R.ell(q, (5.6, 1.9, 5.6), y, 117 + (s > 0), 'brass', .9)
                for j in range(3):
                    R.ell(B.add(q, (s * (5.6 + .5 * j), -2.6 - 2.8 * j, 1)), (1.5, 1.7, 1.2), y, 119 + j, 'brass', 1.2)
    face_at = B.add(c, (0, r * .28 + (0, 3, 4)[n] - 4 * L.sleep, 0))
    if n:
        R.ell(face_at, (r * .8, r * .74, r * .8), y, 1, 'cream', .6)
        face_at = B.add(face_at, (0, 0, r * .0))
    z = r * .62
    R.ell(B.add(face_at, (0, -.6, z * .62)), (r * .6, r * .5, r * .42), y, 104, 'ice', .5)
    for s in SIDES:
        base = B.add(face_at, (s * r * .55, r * .5, 0))
        if n < 2:
            R.cap(base, B.add(base, (s * (2 + 2 * n), 5 + 4 * n, 0)), 2., .6, y, 111 + (s > 0), 'ice', .8)
        else:
            q = [B.add(base, v) for v in ((0, 0, 0), (s * 7, 5, -2), (s * 9, 13, -2), (s * 5, 20, 0))]
            tube(R, y, q, (2.6, 2.2, 1.7, .5), 111 + (s > 0), 'ice', .7)
            R.cap(q[1], B.add(q[1], (s * 6, 4, 2)), 1.6, .5, y, 111 + (s > 0), 'ice', .8), R.cap(q[2], B.add(q[2], (s * 5, 4, 2)), 1.4, .4, y, 111 + (s > 0), 'ice', .8)
    for i in range(14 if n else 0):                                                      # la cuerda roja
        t = i / 14 * TAU
        R.ell(B.add(c, (r * 1.02 * sin(t), r * .02 + 1.4 * cos(t) * -1, r * .94 * cos(t))), (2.1, 1.7 + .5 * n, 2.1), y, 121, 'red', .5 + .7 * (i % 2))
    if n:
        tube(R, y, (B.add(c, (r * .5, -1, r * .8)), B.add(c, (r * .62 + sin(L.a), -7, r * .92)), B.add(c, (r * .6 + 2 * sin(L.a), -12, r * .8))), (1.9, 1.7, 2.3), 122, 'red', .8)
    for s in SIDES:
        R.cap(B.add(face_at, (s * 2.6, -r * .44, z * 1.02)), B.add(face_at, (s * 2.8, -r * .44 + 2.6 + n, z * 1.1)), .9, .4, y, 209, 'cream', 2.4)
    face(R, y, L, face_at, r * .3, 2.2 + .1 * n, 'ice', z * 1.02, False)


def court(R, y, L, n):
    """Serafín de loza: una máscara con dos plumas -> máscara alada con aro -> serafín de seis alas, corona y los hilos que corta."""
    c = (0, (15, 20, 27)[n] + 1.8 * sin(L.a) * (1 - L.sleep) + L.hop - 5 * L.sleep, 0)
    r = (8.5, 8.6, 9)[n]
    beat = sin(L.a * (2 if L.walk or L.joy else 1)) * (1 - .8 * L.sleep)
    for pair in range(n + 1):
        lift = ((.3,), (.65, -.45), (.95, .12, -.7))[n][pair] + .32 * beat * (1 - .3 * pair) - .9 * L.sleep * (pair == 0)
        span = ((14,), (22, 15), (29, 25, 18))[n][pair]
        for s in SIDES:
            f = 4 + n
            tone = lambda u, v: None if v > .74 and (u * f) % 1 > .68 else 'gold' if v < .14 else 'cream' if v < (.42 if pair == 0 else .3) else 'red'
            wing(R, y, B.add(c, (s * r * .5, 1 - 2 * pair, -4 - pair)), s, lift, span, lambda u: (9, 12, 14)[n] * (1 - .5 * u) * (1 - .12 * pair), tone, 113 + 2 * pair + (s > 0), .25, .6, (15, 9))
    R.ell(B.add(c, (0, 0, -2)), (r, r * 1.1, r * .8), y, 3, 'red' if n else 'gold', .3)
    R.ell(B.add(c, (0, 0, .6)), (r * .9, r * 1.12, r * .82), y, 1, 'salt', .6, keep=lambda p, q, k: k > -.05)    # la máscara
    R.ell(B.add(c, (0, r * .55, r * .55)), (r * .5, 1.1, 1.2), y, 104, 'gold', 1)
    R.ell(B.add(c, (0, r * .62, r * .66)), (1.7, 2.2, 1.2), y, 105, 'red', 2)
    for s in SIDES:                                                                      # grieta dorada y lágrima
        R.cap(B.add(c, (s * r * .44, -r * .2, r * .74)), B.add(c, (s * r * .36, -r * .72, r * .58)), .7, .4, y, 106, 'gold' if s > 0 else 'red', 1.6)
    spikes = (3, 5, 9)[n]
    for i in range(spikes):
        t = (i - (spikes - 1) / 2) / max(1, (spikes - 1) / 2)
        a = t * (.9, 1.1, 1.5)[n]
        R.cap(B.add(c, (r * .95 * sin(a), r * 1.0 * cos(a), -1)), B.add(c, ((r + 5 + 3 * n) * sin(a), (r + 6 + 3.4 * n - 2 * (i % 2)) * cos(a) + 1, -3)), 1.5, .4, y, 110, 'gold', 1)
    if n:
        for i in range(24):                                                              # aro
            t = i / 24 * TAU
            o = (12.5, 16)[n - 1]
            R.ell(B.add(c, (o * cos(t), 3 + o * sin(t), -7)), (1.1, 1.1, .9), y, 111, 'gold', 1.5)
    for i in range((1, 3, 5)[n]):                                                        # hilos rojos
        x = (i - ((1, 3, 5)[n] - 1) / 2) * 3.4
        long = (7, 11, 17)[n] - abs(x)
        q = [B.add(c, (x * (.6 + .5 * t) + 2 * sin(L.a + i + t * 3) * t, -r * .9 - long * t, -2 * t)) for t in (0, .35, .7, 1)]
        tube(R, y, q, (1.5, 1.1, 1., .7), 120 + i, 'red', .7)
        R.ell(q[-1], (1.7, 1.9, 1.5), y, 126, 'gold', 1.4)
    face(R, y, L, B.add(c, (0, .2, 0)), r * .42, 2.3, 'red', r * .8)


# nombre: (función, altura a la que flota en reposo no cuenta aquí: la pone cada una)
PETS = dict(pet_spore=spore, pet_ember=ember, pet_shade=shade, pet_drop=drop, pet_moth=moth, pet_beast=beast, echo_grove=grove, echo_cinder=cinder, echo_dunes=dunes, echo_sunken=sunken,
            echo_quartz=quartz, echo_eclipse=eclipse, echo_mire=mire, echo_peaks=peaks, echo_court=court)
