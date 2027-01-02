"""Genera las hojas de los jefes. Requiere: pip install pillow numpy

  python3 tools/characters/build_bosses.py [nombre ...]

Cada jefe es una función que coloca sus piezas según una postura (P) y una tabla de posturas clave: con ellas salen solos los
dibujos intermedios de cada animación. Todos tienen las mismas columnas (ver COLUMNS), así el juego los trata igual.
Los dibujos se recortan a su silueta y se empaquetan juntos: caben casi tres veces más en poca más memoria.
Salen: assets/enemies/<jefe>.png, su última postura a la mitad (shatter, para romperse) y entities/enemies/boss_frames.gd.
"""
import math
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import build_characters as B
from atlas import halves, pack, trim
import creature as E
import figure as F
import ink
import boss_ekkarion, boss_maitehk, boss_morvath, boss_naerun  # noqa: E401

TAU, sin, cos, pi = math.tau, math.sin, math.cos, math.pi
Raster, shard = E.Raster, E.shard
ROOT = os.path.normpath(os.path.join(B.ASSETS, '..'))
CELL, FOOT = 288, 216                       # lienzo de trabajo: sobra sitio para saltos y brazos en alto
WIDE = 2560                                 # ancho de la hoja
ACTS = ('a', 'b', 'c', 'd', 'e')            # los cinco ataques de cada jefe, en el orden de su tabla
COLUMNS = dict(idle=(0, 6), walk=(6, 8), stun=(14, 3), roar=(17, 4), phase=(21, 6), death=(27, 10), wake=(37, 8))
FIRST, READY, HIT, REST = 45, 3, 3, 2       # cada ataque: preparación, golpe y recuperación
TOTAL = FIRST + len(ACTS) * (READY + HIT + REST)


def ease(u):
    return u * u * (3 - 2 * u)


def blend(p, q, t):
    """Entre dos posturas; t > 1 se pasa de largo (para el latigazo del golpe)."""
    out = {}
    for k in p:
        x, z = p[k], q.get(k, p[k])
        out[k] = tuple(i + (j - i) * t for i, j in zip(x, z)) if isinstance(x, tuple) else x + (z - x) * t
    return out


def poses(boss):
    """Las TOTAL posturas de un jefe: (postura, fase del ciclo, cuánto se deshace)."""
    N, K = boss['still'], boss['keys']
    key = lambda name: {**N, **K[name]}
    out = [({**N, 'br': 1.}, i / 6 * TAU, 0) for i in range(6)]
    out += [({**N, 'st': 1., 'br': .4}, i / 8 * TAU, 0) for i in range(8)]
    daze = key('stun')
    out += [({**daze, 'br': 1.}, i / 3 * TAU, 0) for i in range(3)]
    roar = key('roar')
    out += [(blend(N, roar, t), a, 0) for t, a in ((.55, 0), (1.08, 1.), (1., 2.4), (.6, 3.8))]
    curl, burst = key('curl'), key('burst')
    out += [(blend(N, curl, .6), 0, 0), (curl, .8, 0), ({**curl, 'core': curl['core'] * 1.35}, 1.6, 0), (blend(curl, burst, 1.12), 2.4, 0), (burst, 3.2, 0), (blend(burst, N, .45), 4., 0)]
    d1, d2, d3 = key('die1'), key('die2'), key('die3')
    out += [(blend(N, d1, .7), 0, 0), (d1, .6, 0), (blend(d1, d2, .55), 1.2, 0), (d2, 1.8, 0), ({**d2, 'core': d2['core'] * 1.7}, 2.4, 0),
            (blend(d2, d3, .6), 3., 0), (blend(d2, d3, 1.06), 3.4, 0), (d3, 3.6, .22), (d3, 3.8, .5), (d3, 4., .8)]
    # Despertar: dormido y a oscuras, se enciende, se sacude y se pone en pie.
    nap = key('sleep')
    out += [(nap, 0, 0), (blend(nap, curl, .4), .8, 0), (blend(nap, curl, .8), 1.6, 0), ({**curl, 'core': curl['core'] * 1.4, 'eye': 1.4}, 2.4, 0)]
    out += [({**blend(curl, N, t), 'tw': tw, 'core': 1.3, 'eye': 1.2}, a, 0) for t, tw, a in ((.45, .24, 3.2), (.65, -.24, 4.), (.85, .14, 4.8))] + [(N, 0, 0)]
    for name in ACTS:
        ready, hit, rest = ({**N, **q} for q in boss['acts'][name][1:4])
        out += [(blend(N, ready, .45), 0, 0), (blend(N, ready, .88), .7, 0), (ready, 1.4, 0)]
        out += [(blend(ready, hit, boss['acts'][name][4] if len(boss['acts'][name]) > 4 else .62), 2., 0), (blend(ready, hit, 1.08), 2.6, 0), (hit, 3.2, 0)]
        out += [({**rest, 'br': .45}, .6, 0), ({**rest, 'br': .45}, .6 + pi, 0)]
    assert len(out) == TOTAL
    return out


vein = lambda p, q, r: np.abs(np.sin(p * 2.3 + 1.4 * np.sin(q * 3.1 + r) + .6)) < .075


def mark(R, y, *points):
    """Puntos del cuerpo (cabeza, espalda) en píxeles desde los pies: de ahí cuelga el juego lo que ondea (BossFlow)."""
    q, w = sin(y), cos(y)
    R.marks = [v for x, h, z in points for v in (round((z * q + x * w) * R.k), round((-h * F.COS + (z * w - x * q) * F.SIN) * R.k))]


def tongues(R, c, y, part, mat, n, rx, rz, drop, flare, r0, r1, bias=.5, start=0., wave=0.):
    """Bajo en puntas grandes: musgo, placas, jirones."""
    for i in range(n):
        t = i / n * TAU + start
        p = (rx * cos(t), 0, rz * sin(t))
        R.cap(B.add(c, p), B.add(c, (p[0] * flare + wave, -drop * (1 - .3 * (i % 2)), p[2] * flare)), r0, r1, y, part, mat, bias)


# ---------------------------------------------------------------- los dos gigantes con brazos
def stand(y, P, a, tall):
    """Lo que comparten: giro, rebote del paso y centro del pecho."""
    st, br = P['st'], P['br'] * sin(a)
    body = tall + 2.6 * abs(sin(a)) * st - 1.8 * abs(cos(a)) * st + 1.5 * br + P['dy'] + P['hop']
    P = {**P, 'sway': P['sway'] + 3.4 * sin(a) * st}
    lean = P['ln'] + 3 * st
    return y + P['tw'], P, st, br, body, lean, sin(a - .9), (P['sway'], body + 11, 3 + lean * .7)


def feet(R, y, P, a, body, mat, part=7):
    """Piernas cortas, gruesas y abiertas. lift: patas recogidas (en el aire); wide: más abiertas."""
    out = []
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else pi)
        foot = (s * (16 + P['wide']), 5 + 6 * max(0, sin(ph)) * P['st'] + P['lift'] + P['hop'], 9 * cos(ph) * P['st'] - .5 * P['lift'] + (P['step'] if s > 0 else -.6 * P['step']) + 2 * s)
        knee = (s * (17 + P['wide'] * .8), (foot[1] + body) * .48, foot[2] * .6 + 5)
        R.cap((s * 8 + P['sway'], max(8, body - 8), 0), knee, 8.6, 8.0, y, part + i, mat, .1)
        R.cap(knee, foot, 7.4, 8.6, y, part + i, mat, .1)
        out.append(foot)
    return out


def arms(R, y, P, a, c, lean, late, span, upper, fore):
    """Hombro, codo y mano de cada brazo. Son largos: descansando, los puños llegan casi al suelo."""
    for i, s in enumerate((1, -1)):
        x, h, z = P['rh'] if s > 0 else P['lh']
        swing = -sin(a + (0 if s > 0 else pi)) * 12 * P['st']
        sh = B.add(c, (s * span, 6, -1))
        hand = (s * x * 1.16 + P['sway'], max(10 + P['hop'] * .8, h + P['hop'] + 1.2 * P['br'] * late), z + swing + lean * .4)
        e, hand = F.bend(sh, hand, upper, fore, (s * 1., -.1, -.4 if h < 50 else .1))
        yield i, s, h, sh, e, hand


def moss_colossus(R, y, P, a):
    """Coloso de Musgo: un gorila de raíces y peña, con un árbol a la espalda y una sola luz en el pecho."""
    y, P, st, br, body, lean, late, c = stand(y, P, a, 34)
    sway = P['sway']
    for i, foot in enumerate(feet(R, y, P, a, body, 'rootw')):
        R.ell(B.add(foot, (0, -.6, 2)), (10, 5, 11), y, 107 + i, 'slate', .3)
        for t in (-1, 0, 1):                                                         # raíces de los pies
            R.cap(B.add(foot, (t * 6, -1, 7)), B.add(foot, (t * 10, -4, 16)), 3.2, 1.2, y, 117 + i, 'rootw', .8)
    R.ell(B.add(c, (0, -14, -lean * .4)), (13, 10, 11), y, 4, 'rootw')
    R.ell(B.add(c, (0, -2, 0)), (19 + .5 * br, 14, 14), y, 3, 'rootw', .1)
    R.ell(B.add(c, (0, 5, 1)), (26 + .6 * br, 13 + .4 * br, 16), y, 13, ('slate', vein, 'toxic'), .1)
    R.ell(B.add(c, (0, 12, -5)), (26, 9.5, 15), y, 103, 'mossy', .7)                    # manto de musgo, que cuelga en lenguas
    tongues(R, B.add(c, (0, 12, -4)), y, 103, 'mossy', 11, 22, 13, 15, 1.22, 5.2, 1.4, .6, .2, 1.4 * late * (P['br'] + st))
    glow = P['core'] + .10 * P['br'] * sin(a + .5)
    R.ell(B.add(c, (0, -4, 13)), (8.4 * max(.8, glow), 8.6 * max(.8, glow), 4.4), y, 120, 'maw', .2)
    R.ell(B.add(c, (0, -4, 15.6)), (5.8 * glow, 6.2 * glow, 3.2), y, 119, 'toxic', 1.3)
    if glow > 1.1:
        R.ell(B.add(c, (0, -4, 17.6)), (3.2 * glow, 3.4 * glow, 2.4), y, 121, 'glow', 2.2)
    for s in (-1, 1):                                                                # costillas de raíz que abrazan la luz
        for h in (5, -3, -11):
            R.cap(B.add(c, (s * 15, h + 2, 11)), B.add(c, (s * 5.5, h - 2, 18)), 2.5, 1.0, y, 122, 'rootw', 1.2)
    k = P['crown']
    trunk = B.add(c, (3, 15, -11))                                                   # árbol del lomo, vencido hacia atrás
    crown = B.add(trunk, (7 + sway * .5 + 1.8 * late * (P['br'] + st) - 4 * P['tw'], 23 * k, -10 - .25 * P['ln']))
    R.cap(trunk, crown, 5.6, 3.2, y, 130, 'rootw', .4)
    R.cap(mid := F.part_of(trunk, crown, .55), B.add(mid, (-13, 13 * k, -2)), 3.0, 1.5, y, 130, 'rootw', .5)
    for j, (base, r) in enumerate((((crown, (0, 4, 0)), 13), ((mid, (-14, 15, -2)), 8.5), ((crown, (12, -3, 2)), 9))):
        rustle = .9 * sin(a - 1.2 - j) * (P['br'] + st)
        q = B.add(base[0], [v * k + (rustle if n == 0 else 0) for n, v in enumerate(base[1])])
        R.ell(B.add(q, (0, -.2 * r, 0)), (r * .9, r * .5 * k, r * .9), y, 131 + j, 'mossy', -.6)
        for t in range(13):                                                          # follaje por matas: abajo anchas, arriba pocas
            g, up = t * 2.4, (t % 13) / 12
            out = r * .78 * (1 - up) ** .6
            R.ell(B.add(q, (out * cos(g), r * (.9 * up - .12) * k, out * sin(g))), (r * .40, r * .34 * k, r * .40), y, 131 + j, 'mossy', .7)
    puff = P['puff']
    for (x, yy, z), r in (((-15, 16, -2), 7), ((-7, 18, -9), 5), ((18, 15, -4), 6)):     # setas: se hinchan antes de soltar esporas
        p = B.add(c, (x, yy, z))
        R.cap(p, B.add(p, (0, 6, 0)), 2.2, 1.9, y, 142, 'cream', .7)
        R.ell(B.add(p, (0, 6 + puff, 0)), (r * puff, r * .7 * puff, r * puff), y, 143, 'fungus', 1.2, keep=lambda p_, q_, r_: q_ > -.15)
    head = B.add(c, (0, 5 + P['hd'] + .8 * br, 20 + lean * .3))                      # la cabeza, baja y adelantada, entre los hombros
    R.ell(head, (9.6, 9.0, 8.4), y, 1, 'rootw', .9)
    R.cap(B.add(head, (0, 3, 6)), B.add(head, (0, -9, 8)), 6.4, 4.0, y, 101, 'wood', .7)  # careta de madera
    for s in (-1, 1):
        R.cap(B.add(head, (0, 2.6, 10.5)), B.add(head, (s * 9.5, 6.4, 6)), 2.8, 2.2, y, 109, 'rootw', 1.2)        # ceño
        if P['eye'] > .2:
            R.ell(B.add(head, (s * 4.4, .6, 11)), (2.9 * P['eye'], 1.9 * P['eye'], 2.0), y, 105, 'glow', 2.4)
        horn = [B.add(head, v) for v in ((s * 7, 6, -1), (s * 17, 12, -3), (s * 21, 25, -2), (s * 16, 35, 1))]
        for (p, q), r in zip(zip(horn, horn[1:]), (3.8, 3.0, 2.0)):                  # cornamenta grande, en curva
            R.cap(p, q, r, r * .72, y, 106, 'wood', .7)
        for p, q in ((1, (30, 19, 3)), (2, (30, 33, 0))):
            R.cap(horn[p], B.add(head, (s * q[0], q[1], q[2])), 2.0, .8, y, 106, 'wood', .7)
    jaw = 1.6 + P['jaw'] + .3 * br
    R.ell(B.add(head, (0, -5.5 - .3 * jaw, 10)), (5.0, 1.0 + jaw * .75, 3.0), y, 104, 'maw', 1.6)
    for i, s, h, sh, e, hand in arms(R, y, P, a, c, lean, late, 26, 25, 25):
        R.ell(sh, (14, 12.5, 13), y, 5 + i, 'slate', .5)
        R.ell(B.add(sh, (s * 1, 5, -1)), (14.2, 8.6, 13), y, 115 + i, 'mossy', .9)
        tongues(R, B.add(sh, (s * 1, 5, -1)), y, 115 + i, 'mossy', 7, 11.5, 10, 11, 1.2, 4.2, 1.2, .9, .3)
        R.cap(sh, e, 7.4, 6.6, y, 5 + i, 'rootw', .3)
        R.cap(e, hand, 7.6, 11.5, y, 5 + i, 'rootw', .4)
        R.cap(F.part_of(e, hand, .2), F.part_of(e, hand, .75), 9.4, 11.8, y, 135 + i, 'slate', .5)
        for u, g in ((.3, -.5), (.55, .5), (.78, -.2)):                              # lajas sueltas, con luz en la grieta
            q = B.add(F.part_of(e, hand, u), (s * 7.5, 1, 6 * g + 4))
            R.ell(B.add(q, (0, -1.6, 0)), (5.2, 4.6, 5.2), y, 137 + i, 'toxic', 1.)
            R.ell(q, (5.8, 4.8, 5.8), y, 139 + i, 'slate', 2.)      # coraza de peña
        R.ell(hand, (12.5, 11, 12.5), y, 125 + i, 'slate', .6)
        for t in (-1, 0, 1):                                                         # nudillos
            R.ell(B.add(hand, (t * 6.6, -2, 9)), (4.0, 5.0, 4.4), y, 145 + i, 'slate', 1.1)
        if h < 11 and P['core'] > 1.05:                                              # el puño hundido levanta raíces
            for t in range(5):
                g = t / 5 * TAU + .5
                R.cap(B.add(hand, (cos(g) * 11, -7, sin(g) * 11)), B.add(hand, (cos(g) * 20, 4 + 6 * (t % 2), sin(g) * 18)), 3.0, .9, y, 127 + i, 'rootw', .8)
    if P['br'] and P['eye'] > .8:                                                    # hojas y esporas que caen y suben a su alrededor
        for i in range(5):
            t = (a / TAU + i / 5) % 1
            q = (36 * cos(i * 2.4 + t), 78 - 58 * t if i % 2 else 26 + 64 * t, 26 * sin(i * 2.4 + t))
            R.ell(q, (1.7, 1.0, 1.7) if i % 2 else (1.3, 1.3, 1.3), y, 200 + i, 'mossy' if i % 2 else 'toxic', 1.)
    mark(R, y, head, B.add(c, (0, 12, -12)))


def vulcanor(R, y, P, a):
    """Vulcanor, Señor de la Fragua: hierro negro, hombreras de bronce, un horno por vientre y un yunque por martillo."""
    y, P, st, br, body, lean, late, c = stand(y, P, a, 37)
    sway = P['sway']
    veins = lambda p, q, r: np.abs(np.sin(p * 3.6 + q * 4.4 + .6)) < .10 * (.6 + .5 * P['core'])
    for i, foot in enumerate(feet(R, y, P, a, body, 'soot')):
        R.ell(B.add(foot, (0, 0, 3)), (9.4, 5.4, 11), y, 107 + i, 'brass', .2)
        R.cap(B.add(foot, (0, 6, 1)), B.add(foot, (0, 15, 2)), 8.6, 9.6, y, 117 + i, 'soot', .9)
        R.ell(B.add(foot, (0, 16, 2)), (10.2, 2.0, 10.2), y, 127 + i, 'brass', .7)
    R.ell(B.add(c, (0, -14, -lean * .4)), (13, 10, 11), y, 4, 'soot')
    R.ell(B.add(c, (0, -3, 0)), (17.5, 14, 14), y, 3, ('soot', veins, 'lava'), .1)
    R.ell(B.add(c, (0, 6, 0)), (25 + .5 * br, 12.5 + .4 * br, 15.5), y, 13, ('basalt', veins, 'lava'), .2)
    for i in range(9):                                                              # faldón de placas
        t = i / 9 * TAU + .2
        p = B.add(c, (13 * cos(t), -15, 11 * sin(t)))
        R.cap(p, B.add(p, (6 * cos(t) + late * (st + P['br']), -12, 5 * sin(t))), 4.6, 3.8, y, 150 + i, 'soot' if i % 2 else 'basalt', .6)
        R.ell(B.add(p, (6.6 * cos(t) + late * (st + P['br']), -15, 5.5 * sin(t))), (4.0, 1.5, 4.0), y, 160 + i, 'brass', .8)
    heat = P['core'] + .08 * P['br'] * sin(a + .6)
    R.ell(B.add(c, (0, -4, 11)), (12, 11, 5.4), y, 118, 'brass', .5)                 # boca del horno, con marco
    R.ell(B.add(c, (0, -4, 13.4)), (9.8, 9.0, 4.4), y, 123, 'maw', .7)
    R.ell(B.add(c, (0, -5.5, 15.4)), (8.2 * heat, 6.8 * heat, 3.6), y, 119, 'lava', 1.2)
    if heat > 1.05:
        R.ell(B.add(c, (0, -5.5, 17.2)), (5.2 * heat, 4.4 * heat, 3), y, 121, 'flame', 2.)
    for t in (-1, 0, 1):                                                            # dientes de la reja
        R.cap(B.add(c, (t * 6, 7, 17)), B.add(c, (t * 5, -1, 18.4)), 2.4, .8, y, 120, 'soot', 2.4)
        R.cap(B.add(c, (t * 6, -15, 17)), B.add(c, (t * 5, -8, 18.4)), 2.4, .8, y, 120, 'soot', 2.4)
    k = P['crown']
    for s in (-1, 1):                                                               # chimeneas del lomo: la llama crece con el calor
        p = B.add(c, (s * 11, 13, -11))
        top = B.add(p, (s * 5, 19 * k, -5))
        R.cap(p, top, 5.4, 4.6, y, 130, 'soot', .5)
        R.ell(top, (6.0, 2.0, 6.0), y, 133, 'brass', .9)
        tall = int(4 * P['puff'] + .5)
        if tall > 1:                                                                # la llama es una lengua, no bolas apiladas
            E.tube(R, y, [B.add(top, (1.9 * sin(a * 2 + i * 1.4), 1 + 4.8 * i, -i)) for i in range(tall + 1)], [4.6 * (1 - i / tall) + .5 for i in range(tall + 1)], 131 + s, 'flame', .8)
    head = B.add(c, (0, 11 + P['hd'] + .7 * br, 15 + lean * .3))
    R.ell(head, (9.0, 9.4, 8.6), y, 1, 'soot', .8)
    for s in (-1, 1):                                                               # yelmo: dos placas que bajan en punta
        R.cap(B.add(head, (s * 5.4, 6, 4)), B.add(head, (s * 3.6, -9, 8.4)), 4.6, 2.2, y, 101, 'brass', 1.2)
    R.ell(B.add(head, (0, .8, 7.0)), (7.4, 2.5, 3.4), y, 104, 'maw', 1.8)
    R.cap(B.add(head, (0, 11, 3)), B.add(head, (0, -2, 10.4)), 2.2, 1.6, y, 102, 'brass', 2.0)
    jaw = 1 + P['jaw']
    R.ell(B.add(head, (0, -6 - .3 * jaw, 8)), (4.2, 1 + jaw * .8, 3), y, 106, 'lava', 1.8)
    for s in (-1, 1):
        if P['eye'] > .2:
            R.ell(B.add(head, (s * 3.9, .8, 9.6)), (2.6 * P['eye'], 1.8 * P['eye'], 1.8), y, 105, 'flame', 2.6)
        horn = [B.add(head, v) for v in ((s * 7, 5, -1), (s * 19, 7, -2), (s * 27, 17, 2), (s * 25, 31, 8))]
        for (p, q), r in zip(zip(horn, horn[1:]), (5.0, 4.2, 2.8)):                  # cuernos de toro
            R.cap(p, q, r, r * .66, y, 107, 'basalt' if r > 3 else 'crust', .8)
    hands = []
    for i, s, h, sh, e, hand in arms(R, y, P, a, c, lean, late, 25, 24, 24):
        R.cap(sh, e, 7.2, 6.4, y, 5 + i, ('basalt', veins, 'lava'), .3)
        big = 1.18 if s > 0 else 1.                                                 # la hombrera del brazo libre, mayor
        R.ell(B.add(sh, (s * 2, 3, 0)), (14.5 * big, 11.5 * big, 13.5 * big), y, 115 + i, 'brass', .7, keep=lambda p, q, r: q > -.45)
        R.ell(B.add(sh, (s * 2.4, -2, 0)), (14.8 * big, 3.0, 13.8 * big), y, 135 + i, 'soot', .9)
        R.ell(B.add(sh, (s * 2.6, -4.6, 0)), (14.6 * big, 2.0, 13.6 * big), y, 167 + i, 'lava', 1.)
        R.ell(B.add(sh, (s * 3, 9, 0)), (9.6 * big, 6.4 * big, 9.0 * big), y, 169 + i, 'brass', 1.5)
        for z, hh in ((-6, 15), (6, 18)) if s > 0 else ((0, 13),):
            R.cap(B.add(sh, (s * 7, 9, z)), B.add(sh, (s * 15, hh + 6, z * 1.5)), 3.8, .8, y, 145 + i, 'soot', 1.2)
        R.cap(e, hand, 7.4, 10.0, y, 5 + i, 'soot', .4)
        R.cap(F.part_of(e, hand, .25), F.part_of(e, hand, .8), 9.6, 11.4, y, 147 + i, 'brass', .5)
        R.ell(F.part_of(e, hand, .5), (11.6, 2.2, 11.6), y, 149 + i, 'lava', .9)
        R.ell(hand, (10.5, 9.4, 10.5), y, 125 + i, 'basalt', .7)
        for t in (-1, 0, 1):
            R.ell(B.add(hand, (t * 5.4, -1, 7.6)), (3.4, 4.2, 3.6), y, 155 + i, 'soot', 1.2)
        hands.append(hand)
    if P['held'] > .5:
        ax = np.array(P['ax'], float); ax /= np.linalg.norm(ax) + 1e-6
        w = hands[1]
    else:                                                                            # al morir se le cae al suelo
        ax = np.array((1., .1, .3)); ax /= np.linalg.norm(ax)
        w = (-40, 8, 18)
    R.cap(B.add(w, ax, -18), B.add(w, ax, 22), 2.9, 2.9, y, 140, 'soot', .8)
    top = B.add(w, ax, 27)
    side = np.cross(ax, (0, 1, .2)) if abs(ax[1]) < .9 else np.array((1., 0, 0))
    side = side / (np.linalg.norm(side) + 1e-6)
    deep = np.cross(ax, side)
    edge = lambda u, h, d: B.add(B.add(B.add(top, side, u), ax, h), deep, d)
    for h, d in ((-4.5, -4.5), (-4.5, 4.5), (4.5, -4.5), (4.5, 4.5), (0, 0)):        # cabeza de yunque: un bloque, con una cara de bronce y un pico
        R.cap(edge(-13, h, d), edge(13, h, d), 6.6, 6.6, y, 141, 'soot', 1.)
        R.cap(edge(14, h * 1.1, d * 1.1), edge(21, h * 1.1, d * 1.1), 8.0, 8.0, y, 144, 'brass', 1.)
        R.cap(edge(-13, h, d), edge(-33, h * .1 + 6, d * .1), 5.6, 1.2, y, 145, 'basalt', 1.)
        R.cap(edge(-8, h * 1.1, d * 1.1), edge(-5.5, h * 1.1, d * 1.1), 6.9, 6.9, y, 142, 'lava', 1.3)
        R.cap(edge(6, h * 1.1, d * 1.1), edge(8.5, h * 1.1, d * 1.1), 6.9, 6.9, y, 143, 'lava', 1.3)
    mark(R, y, head, B.add(c, (0, 12, -12)))


GIANT = dict(tw=0., dy=0., ln=0., sway=0., hop=0., lift=0., wide=0., step=0., lh=(32., 17., 9.), rh=(32., 17., 9.), jaw=0., core=1., puff=1., hd=0., eye=1., crown=1., st=0., br=0.)
COLOSSUS = dict(draw=moss_colossus, scale=1.42, still=GIANT, keys=dict(
    sleep=dict(dy=-26., ln=24., hd=-9., lh=(25., 9., 18.), rh=(25., 9., 18.), core=.45, eye=0., wide=8., puff=.6, crown=.8),
    stun=dict(dy=-6., ln=12., hd=-5., lh=(27., 9., 14.), rh=(29., 9., 12.), jaw=3., core=.7, eye=.5, tw=.12),
    roar=dict(dy=3., ln=-9., hd=4., lh=(43., 42., 2.), rh=(43., 42., 2.), jaw=6.5, core=1.4, wide=3.),
    curl=dict(dy=-11., ln=14., hd=-6., lh=(12., 26., 22.), rh=(12., 26., 22.), core=1.25, eye=.4, wide=3., puff=.8),
    burst=dict(dy=6., ln=-12., hd=6., lh=(44., 66., -6.), rh=(44., 66., -6.), jaw=8., core=1.8, eye=1.5, puff=1.4, wide=6.),
    die1=dict(dy=-1., ln=-12., hd=4., lh=(40., 40., 10.), rh=(38., 52., 0.), jaw=6., core=1.4, eye=1.2),
    die2=dict(dy=-15., ln=10., hd=-3., lh=(28., 9., 18.), rh=(24., 20., 22.), jaw=3., core=1.2, eye=.7, wide=6., crown=.9),
    die3=dict(dy=-25., ln=20., hd=-9., lh=(42., 9., 12.), rh=(40., 9., 20.), jaw=5., core=.5, eye=0., wide=12., crown=.55, puff=.7)),
    acts=dict(
    a=('Barrido de raíces', dict(tw=.72, dy=-3., ln=-5., rh=(37., 42., -16.), lh=(16., 34., 24.), core=1.15, step=-5.),
       dict(tw=-.86, dy=-7., ln=12., rh=(17., 20., 34.), lh=(36., 34., -14.), jaw=4., core=1.2, step=8.),
       dict(tw=-.5, dy=-11., ln=15., rh=(20., 9., 28.), lh=(30., 14., 6.), hd=-4., jaw=2., core=.8, step=8., eye=.8)),
    b=('Golpe sísmico', dict(dy=6., ln=-11., rh=(15., 78., -4.), lh=(15., 78., -4.), jaw=3., core=1.3, hd=2.),
       dict(dy=-12., ln=19., rh=(13., 9., 31.), lh=(13., 9., 31.), jaw=6., core=1.4, wide=5.),
       dict(dy=-14., ln=17., rh=(16., 9., 29.), lh=(16., 9., 29.), hd=-5., jaw=2., core=.75, wide=5., eye=.8)),
    c=('Orbes de esporas', dict(dy=-10., ln=9., rh=(30., 14., 4.), lh=(30., 14., 4.), core=1.45, puff=1.6, hd=-4., wide=4.),
       dict(dy=4., ln=-13., rh=(42., 40., -10.), lh=(42., 40., -10.), core=1.7, puff=.75, jaw=6., hd=3., wide=4.),
       dict(dy=-5., ln=8., rh=(29., 10., 12.), lh=(29., 10., 12.), core=.7, puff=.7, jaw=2.5, hd=-3., eye=.8)),
    d=('Raíces', dict(dy=2., ln=-7., tw=.25, rh=(20., 76., 2.), lh=(27., 26., 16.), core=1.3),
       dict(dy=-16., ln=15., tw=-.2, rh=(14., 9., 30.), lh=(30., 24., 8.), core=1.5, jaw=3., hd=-3., wide=6., step=8.),
       dict(dy=-15., ln=16., tw=-.2, rh=(16., 9., 28.), lh=(28., 18., 10.), core=.8, hd=-5., wide=6., step=8., eye=.8)),
    e=('Gran salto', dict(dy=-15., ln=16., rh=(33., 12., -14.), lh=(33., 12., -14.), core=1.2, wide=6., hd=2.),
       dict(dy=-13., ln=14., rh=(30., 9., 22.), lh=(30., 9., 22.), jaw=6., core=1.3, wide=11.),
       dict(dy=-10., ln=12., rh=(27., 9., 18.), lh=(27., 9., 18.), jaw=2., core=.75, wide=8., hd=-4., eye=.8),
       dict(dy=5., ln=-4., hop=5., lift=9., rh=(27., 82., 4.), lh=(27., 82., 4.), jaw=5., core=1.3))))

SMITH = {**GIANT, 'lh': (30., 18., 10.), 'rh': (30., 18., 9.), 'ax': (.05, .75, .5), 'held': 1.}
VULCANOR = dict(draw=vulcanor, scale=1.42, still=SMITH, keys=dict(
    sleep=dict(dy=-26., ln=24., hd=-9., lh=(25., 9., 18.), rh=(25., 9., 18.), core=.45, eye=0., wide=8., puff=.6, crown=.8, ax=(.3, .5, .8)),
    stun=dict(dy=-6., ln=12., hd=-5., lh=(26., 14., 14.), rh=(28., 10., 12.), jaw=3., core=.7, eye=.5, puff=.5, ax=(.3, .5, .8), tw=.12),
    roar=dict(dy=3., ln=-9., hd=4., lh=(41., 44., 2.), rh=(41., 44., 2.), jaw=5.5, core=1.45, puff=1.6, wide=3., ax=(-.3, 1., .1)),
    curl=dict(dy=-10., ln=13., hd=-6., lh=(14., 24., 22.), rh=(12., 24., 22.), core=1.4, eye=.4, puff=.5, ax=(.2, .8, .5)),
    burst=dict(dy=6., ln=-12., hd=6., lh=(38., 68., -4.), rh=(44., 60., -4.), jaw=7., core=1.75, eye=1.5, puff=2.2, wide=6., ax=(-.3, 1., -.1)),
    die1=dict(dy=-1., ln=-12., hd=4., lh=(38., 40., 10.), rh=(38., 50., 0.), jaw=5., core=1.5, puff=1.6, ax=(-.8, .6, .2)),
    die2=dict(dy=-15., ln=10., hd=-3., lh=(26., 10., 18.), rh=(22., 22., 20.), jaw=3., core=1.3, eye=.7, wide=6., crown=.85, puff=.6, held=.2),
    die3=dict(dy=-25., ln=20., hd=-9., lh=(40., 9., 12.), rh=(38., 9., 20.), jaw=4., core=.5, eye=0., wide=12., crown=.5, puff=0., held=0.)),
    acts=dict(
    a=('Martillazo', dict(dy=5., ln=-11., tw=-.3, lh=(16., 76., -6.), rh=(16., 62., 0.), core=1.2, jaw=2., ax=(.1, .6, -1.)),
       dict(dy=-10., ln=19., tw=.1, lh=(10., 16., 30.), rh=(9., 22., 26.), core=1.35, jaw=5., wide=4., ax=(.05, -.45, 1.)),
       dict(dy=-10., ln=17., tw=.1, lh=(12., 15., 29.), rh=(26., 12., 14.), core=.75, hd=-5., jaw=2., wide=4., ax=(.05, -.45, 1.), eye=.8, puff=.6)),
    b=('Anillos de fuego', dict(dy=2., ln=-7., lift=0., lh=(38., 34., 4.), rh=(38., 34., 4.), core=1.5, puff=1.7, jaw=2., hd=2., ax=(-.4, 1., .2), step=9.),
       dict(dy=-10., ln=13., lh=(38., 14., 12.), rh=(38., 12., 12.), core=1.7, puff=2., jaw=5., wide=9., ax=(-.3, .9, .4)),
       dict(dy=-8., ln=12., lh=(29., 14., 14.), rh=(28., 10., 14.), core=.7, puff=.5, hd=-4., jaw=2., wide=8., eye=.8)),
    c=('Ola de lava', dict(dy=-3., ln=-4., tw=-.8, lh=(37., 42., -14.), rh=(8., 38., 22.), core=1.2, ax=(-.9, .5, -.6), step=-5.),
       dict(dy=-7., ln=12., tw=.85, lh=(16., 20., 32.), rh=(34., 32., -12.), core=1.35, jaw=4., ax=(-.1, .1, 1.), step=8.),
       dict(dy=-10., ln=14., tw=.5, lh=(20., 12., 26.), rh=(28., 14., 6.), core=.8, hd=-4., jaw=2., ax=(-.1, -.2, 1.), step=8., eye=.8)),
    d=('Ascuas', dict(dy=-9., ln=11., lh=(27., 20., 8.), rh=(18., 26., 20.), core=1.6, puff=.4, hd=-4., wide=4., eye=.7),
       dict(dy=4., ln=-13., lh=(40., 36., -8.), rh=(42., 40., -8.), core=1.85, puff=1.8, jaw=7., hd=3., wide=4., ax=(-.5, .9, 0.)),
       dict(dy=-5., ln=8., lh=(28., 14., 12.), rh=(27., 10., 12.), core=.65, puff=.4, jaw=2., hd=-3., eye=.8)),
    e=('Salto de yunque', dict(dy=-14., ln=15., lh=(32., 14., -10.), rh=(33., 12., -12.), core=1.25, wide=6., hd=2., ax=(-.4, .5, -.8)),
       dict(dy=-12., ln=17., lh=(9., 14., 30.), rh=(24., 9., 20.), core=1.4, jaw=5., wide=11., ax=(.05, -.5, 1.)),
       dict(dy=-10., ln=14., lh=(12., 14., 28.), rh=(26., 9., 16.), core=.75, jaw=2., wide=8., hd=-4., ax=(.05, -.5, 1.), eye=.8, puff=.6),
       dict(dy=5., ln=-5., hop=5., lift=9., lh=(16., 80., -4.), rh=(24., 74., 2.), jaw=4., core=1.3, ax=(.1, .7, -.9)))))


# ---------------------------------------------------------------- las dos serpientes
def dune_devourer(R, y, P, a):
    """Shar-Khet: gusano gigante. Andando va enterrado y solo se ve el montículo."""
    y += P['tw']
    swim = P['st'] > .5
    out = 0. if swim else P['out']
    for i in range(12):                                                                 # montículo de arena, con surco
        t = i / 12 * TAU + a * .3
        r = (17 if out > .05 else 13) * (1 + .1 * sin(i * 3.1)) * P['heap']
        R.ell((cos(t) * r, 1.6, sin(t) * r * .9), (6, 3.4 + 1.6 * sin(t * 2 + a) ** 2, 5.4), y, 90, 'sand', -2.)
    if swim or out < .08:
        for i in range(5):
            R.ell((2.2 * sin(a + i * 1.3), 4.4 + 2.2 * abs(sin(a + i)), 9 - i * 6.5), (8 - abs(i - 1.5) * .8, 5.4 - .4 * i, 6), y, 91 + i % 2, 'dune' if i % 2 else 'sand', .4)
        R.ell((0, 9 + 1.6 * sin(a), 7), (2.4, 5.5, 4.6), y, 94, 'hide', .8)
        mark(R, y, (0, 8, 0), (0, 6, 0))
        return
    length, br, n, w = P['len'] * 1.12 * out, P['br'], 13, 11.5
    pts = []
    for i in range(n):
        t = i / (n - 1)
        s = ease(t)
        curve = 10 * sin(t * pi * 1.5 - .4) * (1 - .7 * P['dive'])                       # en S, como una cobra a punto de saltar
        pts.append((P['bow'] * s + 5 * sin(a - t * 1.6) * br * s, 1 + length * (t + P['arch'] * sin(t * pi)) * (1 - P['dive'] * s), P['hz'] * s - curve + 2. * sin(t * 5 + a) * (br + .4)))
    rad = [w * (1.12 - .30 * i / (n - 1)) * (1 + .13 * max(0, sin(a * 2 - i)) * P['gulp']) for i in range(n)]
    at = range(0, n, 2)
    E.tube(R, y, [pts[i] for i in at], [rad[i] * .93 for i in at], 3, 'spirit', -.5)          # la luz de dentro, entre placa y placa
    for i in at:                                                                         # placas anchas, montadas
        if i < n - 1:
            E.tube(R, y, [pts[i], F.part_of(pts[i], pts[i + 1], .9)], [rad[i] * 1.16, rad[i] * .94], 20 + i, ('shell', lambda h: h < -.55, 'plate'), .3)
    E.tube(R, y, [B.add(p, (0, 0, r * .66)) for p, r in zip(pts, rad)], [r * .55 for r in rad], 19, ('shell', lambda h: h < .3, 'plate'), 1.)
    for i in range(3, n, 2):                                                              # espolones a los lados
        for s in (-1, 1):
            q = B.add(pts[i], (s * rad[i] * .8, 1, -rad[i] * .4))
            R.cap(q, B.add(q, (s * 8, 6 + sin(a - i) * br, -5)), 2.8, .7, y, 40 + i, 'plate', .9, n=6)
    flare = .55 + .09 * P['gape'] + .1 * P['core'] + .06 * sin(a) * br                     # capucha de cobra: se abre con la boca
    for s in (-1, 1):
        for j in range(11):
            h, x, dz = -17 + 3.3 * j, 30 * sin((j + 1.6) / 13 * pi) ** .8, -1 - j
            tip = B.add(pts[-3], (s * x * flare, h + 2 + 5 * (flare - .6), dz))
            R.cap(B.add(pts[-3], (s * 4, h * .45, -5)), tip, 4.6, 3.4, y, 45, 'shell', .2)
            if j % 3 == 1:                                                                # manchas que brillan, como ojos
                R.cap(F.part_of(pts[-3], tip, .72), F.part_of(pts[-3], tip, .98), 2.9, 1.9, y, 47 + j, 'spirit', 2.6)
    top = pts[-1]
    face = np.array((0, P['up'], P['on'])); face /= np.linalg.norm(face) + 1e-6
    up = np.array((0, face[2], -face[1]))
    gape = max(.3, P['gape'] + .5 * (1 + sin(a)) * br)
    R.ell(B.add(top, face, 4), (w * .98, w * .72, w * .98), y, 50, 'shell', .8)
    c = B.add(top, face, 9.5)
    R.ell(c, (4 + gape * .8, 4 + gape * .6, 4 + gape * .8), y, 52, 'maw', 2.)
    if gape > 2.5:
        R.ell(B.add(c, face, -1), (2.5 + gape * .4,) * 3, y, 53, 'glow' if P['core'] > 1.3 else 'gum', 2.4)
    for i in range(6):                                                                  # mandíbulas en flor
        t = i / 6 * TAU + .3
        side = np.array((cos(t), 0, 0)) + up * sin(t)
        base = B.add(c, side, w * .62 - 1)
        tip = B.add(B.add(base, side, 1 + gape * 1.3), face, 12 - .5 * gape)
        R.cap(base, tip, 4.4, 1.0, y, 60 + i, 'plate', 1.6, n=8)
        R.cap(B.add(base, face, 2), B.add(tip, side, -1.6), 1.5, .6, y, 70 + i, 'cream', 3., n=6)
    for i in range(7):                                                                  # corona dorada del rey enterrado
        t = i / 7 * TAU
        p = B.add(pts[-2], (cos(t) * w * .95, 2.5, sin(t) * w * .95))
        R.cap(p, B.add(p, (cos(t) * 7, 15 * P['crown'], sin(t) * 7)), 2.8, .8, y, 80 + i, 'gold', 1.4, n=8)
    if P['eye'] > .2:
        for s in (-1, 1):
            for j in (4, 6, 8):
                k = P['eye'] * (.85 + .25 * P['core'] + .15 * sin(a - j) * br)
                R.ell(B.add(pts[j], (s * w * .62, 1.5, w * .72)), (1.8 * k, 1.8 * k, 1.6), y, 87, 'glow', 2.6)
    mark(R, y, top, pts[-4])


def salt_leviathan(R, y, P, a):
    """Leviatán de Sal: serpiente marina que asoma medio cuerpo del agua, con lomos que siguen por detrás."""
    y += P['tw']
    br, st, k_up = P['br'], P['st'], P['humps']
    for i in range(14):                                                                 # agua que hierve en la base
        t = i / 14 * TAU + a * .25
        r = 19 * (1 + .09 * sin(i * 2.3 + a)) * P['heap']
        R.ell((cos(t) * r, 1.4, sin(t) * r * .9), (5.6, 2.4 + 1.8 * sin(t * 2 + a) ** 2, 4.8), y, 90, 'aqua' if i % 2 else 'drop', -2.)
    for j, (x, z, h) in enumerate(((-17, -15, 13), (16, -18, 11), (25, -5, 7))):         # lomos que asoman
        k = k_up * (1 + .14 * sin(a + j * 1.6))
        arc = [(x + 8.5 * cos(i / 8 * pi), h * sin(i / 8 * pi) * k, z) for i in range(9)]
        E.tube(R, y, arc, [5.] * 9, 91 + j, ('abyss', lambda u: u < .2, 'volt'), -.4)
        for i, p in enumerate(arc):
            if 1 < i < 7:
                R.cap(B.add(p, (0, 3, 0)), B.add(p, (0, 8, -1)), 1.8, .6, y, 95 + j, 'fin', .4, n=5)
    head_z, pts, n = P['hz'] + 5 * st, [], 13
    for i in range(n):                                                                  # cuello en S
        t = i / (n - 1)
        s = ease(t)
        curve = 9 * sin(t * pi * 1.35 - .5) * P['coil']
        pts.append((P['bow'] * s + 3. * sin(a + t * 3) * (br + st), 1 + P['len'] * (t - P['dive'] * s + P['arch'] * sin(t * pi)), head_z * s - curve + 4))
    rad = [11.4 * (1 - .30 * i / (n - 1)) * (1 + .14 * max(0, sin(a * 2 - i * .8)) * P['gulp']) for i in range(n)]
    E.tube(R, y, pts, rad, 3, ('abyss', lambda u: u < .12, 'volt'), .2)                    # cuello liso, con franjas en el lomo
    E.tube(R, y, [B.add(p, (0, 0, r * .56)) for p, r in zip(pts, rad)], [r * .66 for r in rad], 20, ('scale', lambda u: u < .3, 'abyss'), 1.2)
    for i, (p, r) in enumerate(zip(pts, rad)):
        t = i / (n - 1)
        if i > 1:                                                                       # cresta dorsal, con retraso
            R.cap(B.add(p, (0, 1, -r * .8)), B.add(p, (1.6 * sin(a - i * .5) * br, 5, -r * .8 - 15 * (1 - .5 * abs(t - .6)))), 3.2, .7, y, 40 + i, 'fin', .6, n=6)
        if i % 3 == 1:                                                                  # costras de sal
            for s in (-1, 1):
                R.cap(B.add(p, (s * r * .8, 1, 0)), B.add(p, (s * (r * .8 + 5), 5, -1)), 2.3, .8, y, 60 + i, 'salt', .9, n=6)
    top = pts[-1]
    face = np.array((0, P['up'] + .05 * br * sin(a), 1.)); face /= np.linalg.norm(face)
    up = np.array((0, face[2], -face[1]))
    gape = 1.2 + P['gape'] + .5 * br * (1 + sin(a))
    skull = B.add(B.add(top, up, 4), face, 2)
    R.ell(skull, (9.8, 7.6, 10.4), y, 1, 'abyss', .8)
    snout = B.add(B.add(skull, face, 11), up, .6 + gape * .22)
    R.cap(skull, snout, 7.2, 4.6, y, 1, 'abyss', .9, n=8)
    R.ell(B.add(snout, up, 1.8), (4.4, 2.2, 5.4), y, 101, 'salt', 1.4)
    jaw = B.add(B.add(skull, face, 10), up, -3.4 - gape * .75)
    R.cap(B.add(skull, up, -3), jaw, 5.6, 3.6, y, 102, 'abyss', .7, n=8)
    R.ell(B.add(B.add(skull, face, 7), up, -1.6 - gape * .25), (5, 1.4 + gape * .42, 6), y, 103, 'gum' if P['core'] < 1.2 else 'volt', 1.2)
    if P['core'] > 1.5:                                                                 # la carga que trae en la boca
        R.ell(B.add(B.add(skull, face, 14), up, -1.6 - gape * .3), (3.2 * P['core'],) * 3, y, 109, 'volt', 2.)
    for s in (-1, 1):
        for k in (0, 5, 9):
            q = B.add(B.add(B.add(skull, face, 5 + k * .8), up, -.6), (s * (5.4 - k * .2), 0, 0))
            R.cap(q, B.add(q, up, -3.6), 1.3, .5, y, 104, 'cream', 3., n=5)
        R.ell(B.add(B.add(B.add(skull, face, 5.4), up, 3.4), (s * 6.2, 0, 0)), (2 * max(.6, P['eye']),) * 3, y, 105, 'glow' if P['eye'] > .3 else 'maw', 2.8)
        fin = B.add(skull, (s * 8, 1, -2))                                             # aletas de la cabeza en abanico
        for k in range(4):
            spread = P['fins'] + .08 * sin(a - k * .6) * br
            R.cap(fin, B.add(fin, (s * (24 - 2.5 * k) * spread, 17 - k * 9, -8)), 3.2, 1.0, y, 106, 'fin', .8, n=8)
        R.cap(B.add(B.add(skull, up, 5), (s * 4, 0, -1)), B.add(B.add(skull, up, 24), (s * 13, 0, -14)), 3.8, .9, y, 107, 'salt', 1.2, n=9)
    R.cap(B.add(skull, up, 6), B.add(B.add(skull, up, 20), face, 5), 3.4, .8, y, 108, 'salt', 1.4, n=8)
    mark(R, y, snout, B.add(pts[-3], (0, 2, -8)))


WORM = dict(tw=0., out=1., heap=1., len=46., bow=0., arch=0., dive=0., hz=0., up=1., on=.35, gape=.5, gulp=0., core=1., eye=1., crown=1., st=0., br=0.)
DEVOURER = dict(draw=dune_devourer, scale=1.95, still=WORM, keys=dict(
    sleep=dict(out=.05, heap=1.2, eye=0.),
    stun=dict(len=34., bow=8., hz=16., up=.1, on=1., gape=3., arch=.18, eye=.5, crown=.8),
    roar=dict(len=52., hz=-6., up=.9, on=.7, gape=5.5, gulp=1., core=1.2),
    curl=dict(len=27., hz=13., up=-.3, on=1., gape=.4, arch=.35, heap=1.15, eye=.5),
    burst=dict(len=62., hz=-6., up=1., on=.5, gape=7.5, gulp=1., core=1.6, heap=1.35, eye=1.5),
    die1=dict(len=56., bow=-10., hz=-8., up=1., on=.2, gape=6., gulp=1., core=1.3),
    die2=dict(len=40., bow=12., hz=18., up=.2, on=1., gape=5., arch=.25, core=1.2, eye=.7),
    die3=dict(len=30., bow=16., hz=34., up=-.4, on=1., gape=4., dive=.72, arch=.1, eye=0., crown=.6, heap=1.3)),
    acts=dict(
    a=('Mordisco', dict(len=42., hz=-13., up=.9, on=.6, gape=2.6, arch=.1), dict(len=50., hz=33., up=.05, on=1., gape=6.5, dive=.45, arch=.18, core=1.1),
       dict(len=40., hz=27., up=-.25, on=1., gape=.6, dive=.5, arch=.2, eye=.8)),
    b=('Escupitajo', dict(len=44., hz=-10., up=1., on=.1, gape=.4, gulp=1.4, core=1.4), dict(len=52., hz=13., up=.35, on=1., gape=7., gulp=.8, core=1.5),
       dict(len=40., hz=11., up=.1, on=1., gape=2., arch=.1, eye=.8)),
    c=('Remolino', dict(len=52., hz=-3., up=1., on=.05, gape=6.5, gulp=1., core=1.45, heap=1.25), dict(len=44., hz=10., up=.6, on=1., gape=.3, core=1.2, heap=1.4),
       dict(len=36., hz=14., up=.1, on=1., gape=2.4, arch=.15, eye=.8)),
    d=('Emboscada', dict(out=.2, len=40., gape=1., heap=1.25, up=1., on=.1), dict(len=66., hz=2., up=1., on=.1, gape=7., core=1.2, heap=1.5),
       dict(len=42., bow=6., hz=10., up=.4, on=1., gape=2., eye=.8)),
    e=('Latigazo de dunas', dict(len=56., bow=-13., hz=-14., up=1., on=.3, gape=1.6, tw=.3), dict(len=48., bow=5., hz=39., up=-.5, on=1., gape=3., dive=.72, arch=.16, heap=1.35, tw=-.2),
       dict(len=42., bow=4., hz=34., up=-.4, on=1., gape=1., dive=.66, arch=.14, eye=.8))))

SNAKE = dict(tw=0., len=45., bow=0., arch=0., dive=0., hz=0., coil=1., up=.1, gape=0., gulp=0., core=1., eye=1., fins=.7, humps=1., heap=1., st=0., br=0.)
LEVIATHAN = dict(draw=salt_leviathan, scale=1.85, still=SNAKE, keys=dict(
    sleep=dict(len=20., hz=14., dive=.8, up=-.6, fins=.3, humps=.25, eye=0., coil=.3),
    stun=dict(len=34., bow=9., hz=10., up=-.45, gape=3., fins=.4, eye=.5, humps=.6),
    roar=dict(len=51., hz=-5., up=.6, gape=6., fins=1.25, core=1.2),
    curl=dict(len=28., hz=6., coil=1.7, up=-.5, fins=.35, eye=.5, humps=1.2, heap=1.15),
    burst=dict(len=60., hz=-6., coil=.4, up=.75, gape=7.5, fins=1.6, core=1.7, eye=1.5, humps=1.5, heap=1.4),
    die1=dict(len=56., bow=-10., hz=-8., up=.9, gape=6., fins=1.2, core=1.3),
    die2=dict(len=40., bow=12., hz=16., up=-.2, gape=4., fins=.6, humps=.6, eye=.7, core=1.25),
    die3=dict(len=38., bow=15., hz=30., dive=.84, up=-.3, gape=3.5, fins=.35, humps=.2, eye=0., heap=1.2)),
    acts=dict(
    a=('Mordisco', dict(len=43., hz=-14., coil=1.5, up=.3, gape=3.), dict(len=50., hz=27., coil=.3, up=-.35, gape=7., dive=.3, fins=1.),
       dict(len=42., hz=22., coil=.5, up=-.5, gape=.4, dive=.35, eye=.8)),
    b=('Abanico de agua', dict(len=47., hz=-9., coil=1.3, up=.75, gape=.2, gulp=1.4, core=1.55, fins=1.2), dict(len=50., hz=10., coil=.6, up=-.05, gape=6.5, gulp=1., core=2.1, fins=1.3),
       dict(len=41., hz=9., up=-.35, gape=2.5, fins=.5, eye=.8)),
    c=('Embestida', dict(len=30., hz=-12., coil=1.6, up=0., gape=1., fins=.4, humps=1.4, heap=1.2), dict(len=44., hz=18., coil=.6, up=.1, gape=4., fins=1., heap=1.4),
       dict(len=38., hz=13., up=-.3, gape=2., fins=.5, eye=.8), dict(len=32., hz=33., coil=0., up=.05, gape=6., dive=.35, fins=.3, humps=1.5, heap=1.4)),
    d=('Llamada de la marea', dict(len=57., hz=-4., coil=.4, up=1.5, gape=4., fins=1.5, core=1.4, humps=1.3), dict(len=54., hz=6., coil=.6, up=.3, gape=6., fins=1.6, core=1.7, humps=1.6, heap=1.3),
       dict(len=42., hz=7., up=-.3, gape=2., fins=.5, eye=.8)),
    e=('Coletazo', dict(len=56., bow=-13., hz=-10., coil=.6, up=.5, gape=2., tw=.45, fins=1.), dict(len=46., bow=9., hz=28., coil=.2, dive=.55, up=-.4, gape=3., tw=-.5, heap=1.5, humps=1.6),
       dict(len=42., bow=7., hz=24., coil=.4, dive=.5, up=-.45, gape=1., tw=-.35, eye=.8, humps=.7))))


# ---------------------------------------------------------------- el oráculo
def crystal_oracle(R, y, P, a):
    """Oráculo de Cristal: vidente gigante clavado en su estrado; halo de prismas, un solo ojo y dos manos que flotan."""
    br = P['br'] + .7 * P['st']
    sway, sink, lean = 1.8 * sin(a) * br + P['bow'], P['sink'], P['ln']
    prism = lambda p, q, r, mat, part, bias=.4: shard(R, y, p, q, r, mat, part, bias, 11)
    for i in range(11):                                                                 # corona de cristal en la base
        t = i / 11 * TAU
        r = 23 + 3 * sin(i * 5.)
        grow = P['bed'] * (1 + .08 * sin(a + i) * br)
        prism((cos(t) * r, 0, sin(t) * r * .8), (cos(t) * (r + 9), (12 + 5 * sin(i * 3.1)) * grow, sin(t) * (r + 7) * .8), 4.4, 'amet' if i % 3 else 'prism', 80 + i)
    y += P['tw']
    for i in range(15):                                                                  # manto que se abre hacia abajo
        t = i / 14
        r = 23 * (1 - t) ** 1.5 + 6.2 + 1.4 * sin(a + t * 5) * (br + .3)                 # cintura de avispa y cola ancha
        R.ell((sway * t, 3 + (40 + P['dy']) * t - sink * t, lean * t * .6), (r, 4.6, r * .84), y, 3, 'velvet', -.4)
    low = lambda t, u: (sway * (1 - u) + (7.5 + 20 * u ** 1.5) * cos(t), (36 + P['dy'] - sink) * (1 - u) + 1.5, lean * .5 * (1 - u) + (6.5 + 17 * u ** 1.5) * sin(t))
    for i in range(11):                                                                 # pliegues de la cintura al suelo, ribeteados de oro
        t = i / 11 * TAU + .14
        R.cap(low(t, 0), low(t, .55), 2.6, 3.8, y, 20, 'velvet', .6)
        R.cap(low(t, .55), low(t, 1), 3.8, 5.0, y, 20, 'velvet', .6)
        q = low(t, 1.06)
        R.cap(B.add(q, (-5 * sin(t), .3, 5 * cos(t))), B.add(q, (5 * sin(t), .3, -5 * cos(t))), 1.5, 1.5, y, 22, 'gold', 4.)
    R.cap((sway * .5, 34 + P['dy'] - sink * .8, 7 + lean * .4), (sway * .2, 6, 24), 3.4, 5.0, y, 23, 'robe', 1.)            # estola con runas
    for i in range(3):
        u = .25 + .27 * i
        R.ell((sway * .4, 34 - 28 * u + (P['dy'] - sink * .8) * (1 - u), 11 + 17 * u + lean * .4), (2.4, 2.0, 1.6), y, 24, 'prism', 2.)
    chest = (sway, 45 + P['dy'] - sink + .8 * br * sin(a), lean * .7)
    R.ell(chest, (14, 9, 10), y, 4, 'velvet', .4)
    R.ell(B.add(chest, (0, 5, 0)), (21, 5.0, 13), y, 5, 'velvet', .6)
    R.ell(B.add(chest, (0, 4.4, 0)), (21.6, 1.6, 13.6), y, 25, 'gold', .8)
    tongues(R, B.add(chest, (0, 3, 0)), y, 26, 'velvet', 9, 18, 11, 15, 1.2, 4.6, 1.4, .9, .2)
    k = P['core']
    prism(B.add(chest, (0, -7 * k, 11)), B.add(chest, (0, 6 * k, 12)), 4.4 * k, 'solar', 6, 1.6)          # corazón solar
    for s in (-1, 1):                                                                   # hombreras de cristal
        for j in range(3):
            prism(B.add(chest, (s * (11 + j * 3), 3, -3)), B.add(chest, (s * (24 + j * 9), (28 - j * 9) * P['crown'], -7)), 5.2 - j * .6, 'amet', 7 + j + (s > 0) * 4)
    head = B.add(chest, (sway * .3, 20 + P['hd'], 3 + lean * .25))
    R.cap(B.add(chest, (0, 6, 0)), B.add(head, (0, -5, 0)), 4.2, 3.8, y, 15, 'velvet', .3)
    R.ell(head, (9, 11.5, 9), y, 1, 'gold', .5)
    R.ell(B.add(head, (0, .6, 4.6)), (6.6, 8.6, 5.6), y, 101, 'maw', .8)
    wide = P['eye']
    if wide > .15:                                                                      # el ojo: abierto ataca, entornado descansa
        R.ell(B.add(head, (0, 1, 8.6)), (4.6, 2.6 * wide, 2.4), y, 102, 'cream', 2.2)
        R.ell(B.add(head, (0, 1, 10.6)), (2.0, min(3., 2.0 * wide), 1.2), y, 103, 'red' if wide > 1.2 else 'prism', 3.4)
    else:
        R.ell(B.add(head, (0, 1, 8.6)), (4.4, .9, 2.4), y, 102, 'shade', 2.2)
    for x, h in ((0, 26), (-6, 18), (6, 18)):                                            # mitra
        prism(B.add(head, (x, 7, 0)), B.add(head, (x * 1.5, 7 + h * P['crown'], -2)), 3.8, 'solar' if x == 0 else 'amet', 16 + x, .9)
    for i in range(10):                                                                 # halo de prismas que gira detrás
        t = i / 10 * TAU + a * .1 + P['spin']
        r = P['halo'] + 1.2 * sin(a + i * 2) * br
        c = B.add(head, (cos(t) * r, 2 + sin(t) * r - P['fall'] * (6 + 9 * (i % 3)), -9))
        c = (c[0], max(3., c[1]), c[2])
        e = (cos(t) * P['ray'], sin(t) * P['ray'], 0)
        prism(B.add(c, (-e[0] * .5, -e[1] * .5, 0)), B.add(c, e), 3.4, 'prism' if i % 2 else 'amet', 30 + i, .7)
    for s in (-1, 1):                                                                   # manos flotantes
        x, h, z, open_ = P['rh'] if s > 0 else P['lh']
        hand = (s * x, max(7, h + 2.2 * sin(a + s * 1.2) * br), z)
        R.ell(hand, (6.2, 6.6, 5.8), y, 45 + s, 'gold', .7)
        R.cap(hand, B.add(hand, (s * 2, -9 if open_ > 0 else 9, -3)), 5.0, 7.4, y, 43 + s, 'velvet', .2)          # puño de la túnica
        lit = P['lit'] > .5
        R.ell(B.add(hand, (0, 0, 5)), (3.4 * (1 + .6 * lit),) * 2 + (2.4,), y, 48 + s, 'solar' if lit else 'prism', 1.8)
        for j in range(4):
            q = (j - 1.5) * .42 * (.5 + abs(open_) * .6)
            d = 1 if open_ > 0 else -1
            tip = B.add(hand, (sin(q) * 14 + s * 1.5, cos(q) * 17 * d, 2 + (4 if lit else 0)))
            prism(B.add(hand, (sin(q) * 5, 4 * d, 2)), tip, 3.2, 'amet', 52 + j + (s > 0) * 5, .8)
    mark(R, y, head, B.add(chest, (0, 4, -8)))


SEER = dict(tw=0., dy=0., ln=0., bow=0., sink=0., hd=0., core=1., eye=1., halo=27., ray=9., spin=0., fall=0., crown=1., bed=1., lit=0., lh=(31., 33., 12., -1.), rh=(31., 33., 12., -1.), st=0., br=0.)
ORACLE = dict(draw=crystal_oracle, front=True, scale=1.6, still=SEER, keys=dict(
    sleep=dict(sink=24., ln=8., hd=-8., eye=0., halo=13., ray=5., core=.55, crown=.75, bed=.6, lh=(18., 20., 16., -.5), rh=(18., 20., 16., -.5)),
    stun=dict(ln=10., hd=-4., bow=3., eye=.3, core=.7, halo=22., fall=.5, lh=(33., 14., 14., -1.), rh=(31., 18., 14., -1.)),
    roar=dict(dy=5., ln=-4., eye=1.6, core=1.3, halo=34., spin=.5, lit=1., lh=(37., 64., 8., 1.4), rh=(37., 64., 8., 1.4)),
    curl=dict(dy=-6., ln=9., hd=-5., eye=.1, core=1.2, halo=17., spin=-.6, ray=6., lh=(12., 44., 20., 1.), rh=(12., 44., 20., 1.)),
    burst=dict(dy=8., ln=-6., hd=2., eye=2., core=1.7, halo=43., ray=14., spin=1.2, bed=1.7, lit=1., lh=(46., 66., 4., 1.8), rh=(46., 66., 4., 1.8)),
    die1=dict(ln=-8., hd=3., eye=1.9, core=1.4, halo=35., spin=.8, fall=.2, lh=(42., 52., 8., 1.), rh=(38., 62., 8., 1.)),
    die2=dict(ln=7., hd=-3., sink=12., eye=.6, core=1.3, halo=29., spin=1.4, fall=1.1, lh=(34., 14., 14., -1.), rh=(20., 34., 18., 1.)),
    die3=dict(ln=9., hd=-7., sink=33., eye=0., core=.6, halo=25., spin=1.8, fall=3., crown=.6, bed=.6, lh=(38., 7., 12., -1.), rh=(35., 7., 16., -1.))),
    acts=dict(
    a=('Abanico de prismas', dict(ln=-4., eye=1.5, halo=32., spin=.4, lit=1., core=1.2, lh=(14., 60., 16., 1.), rh=(14., 60., 16., 1.)), dict(ln=8., hd=-2., eye=1.8, halo=24., spin=-.3, lit=1., core=1.3, lh=(43., 30., 22., -1.6), rh=(43., 30., 22., -1.6)),
       dict(ln=6., hd=-3., eye=.45, halo=24., core=.75, lh=(33., 22., 16., -1.), rh=(33., 22., 16., -1.))),
    b=('Rayos', dict(dy=5., ln=-5., hd=2., eye=1.5, halo=36., spin=.7, lit=1., core=1.25, lh=(29., 78., 6., 1.4), rh=(29., 78., 6., 1.4)), dict(dy=-3., ln=8., hd=-2., eye=1.8, halo=25., spin=-.2, lit=1., core=1.35, lh=(26., 18., 24., -1.4), rh=(26., 18., 24., -1.4)),
       dict(dy=-2., ln=7., hd=-4., eye=.45, halo=23., core=.75, lh=(29., 16., 18., -1.), rh=(29., 16., 18., -1.))),
    c=('Cristales', dict(ln=5., hd=-2., eye=1.4, halo=22., spin=-.6, lit=1., core=1.3, lh=(30., 12., 22., -1.), rh=(30., 12., 22., -1.)), dict(dy=5., ln=-5., hd=2., eye=1.8, halo=33., spin=.5, bed=1.7, lit=1., core=1.3, lh=(32., 56., 16., 1.8), rh=(32., 56., 16., 1.8)),
       dict(ln=5., hd=-3., eye=.45, core=.75, lh=(33., 24., 14., -1.), rh=(33., 24., 14., -1.))),
    d=('Orbes del cénit', dict(tw=.22, ln=-3., eye=1.5, halo=31., spin=1., lit=1., core=1.5, rh=(9., 72., 14., 1.2), lh=(24., 34., 22., -.6)), dict(tw=-.3, ln=9., eye=1.8, halo=27., spin=.4, lit=1., core=1.2, rh=(22., 38., 32., .8), lh=(38., 40., 0., 1.)),
       dict(ln=6., hd=-3., eye=.45, core=.75, rh=(29., 22., 20., -1.), lh=(33., 24., 10., -1.))),
    e=('Repulsión', dict(dy=-3., ln=-8., eye=1.4, halo=21., spin=-1., lit=1., core=1.35, lh=(12., 46., 6., 1.), rh=(12., 46., 6., 1.)), dict(ln=11., eye=2., halo=40., ray=13., spin=.8, lit=1., core=1.5, bed=1.5, lh=(24., 42., 36., 1.8), rh=(24., 42., 36., 1.8)),
       dict(ln=7., hd=-3., eye=.45, core=.75, lh=(32., 22., 18., -1.), rh=(32., 22., 18., -1.)))))


def modelled(m, **size):
    """Los jefes de las Páginas Arrancadas: cada uno tiene su archivo con el dibujo y sus posturas."""
    def draw(R, y, P, a):
        head, back = m.draw(R, y, P, a)
        mark(R, y + P['tw'], head, back)
    return dict(draw=draw, still=m.STILL, keys=m.KEYS, acts=m.ACTS, finish=getattr(m, 'finish', None), **size)


EKKARION = modelled(boss_ekkarion, scale=1.3, cell=360, foot=280, front=True)
NAERUN = modelled(boss_naerun, scale=1.16, cell=400, foot=310, front=True)
MORVATH = modelled(boss_morvath, scale=.94, cell=440, foot=350, front=True)
MAITEHK = modelled(boss_maitehk, scale=1.28, cell=440, foot=330)
# *_2: la segunda forma de quien cambia de cuerpo (BossVisual la carga aparte al enfurecerse).
BOSSES = dict(moss_colossus=COLOSSUS, vulcanor=VULCANOR, dune_devourer=DEVOURER, salt_leviathan=LEVIATHAN, crystal_oracle=ORACLE,
              ekkarion=EKKARION, naerun=NAERUN, morvath=MORVATH, morvath_2={**boss_morvath.second(MORVATH), 'scale': .92}, maitehk=MAITEHK, maitehk_2={**boss_maitehk.second(MAITEHK), 'scale': 1.25})
size = lambda name: (BOSSES[name].get('cell', CELL), BOSSES[name].get('foot', FOOT))


def acts_with_air(boss):
    """Los ataques con vuelo traen una quinta postura: la del aire, que es su primer dibujo de golpe."""
    return {name: act[4] for name, act in boss['acts'].items() if len(act) > 4}


def row(job):
    name, r = job
    boss = BOSSES[name]
    cell, foot = size(name)
    F.FOOT = float(foot)
    air = acts_with_air(boss)
    plain = {**boss, 'acts': {k: v[:4] for k, v in boss['acts'].items()}}
    frames = poses(plain)
    for n, act in enumerate(ACTS):
        if act in air:
            frames[FIRST + n * (READY + HIT + REST) + READY] = ({**boss['still'], **air[act]}, 2., 0)
    out, cut, marks = [], False, []
    for P, a, gone in frames:
        R = Raster(cell, boss['scale'])
        boss['draw'](R, math.radians(B.YAWS[r]), P, a)
        R.cuts = (-.16, .14, .94)                                               # color plano, con la sombra de corte duro
        o = R.draw()[0]
        marks.extend(R.marks)
        if boss.get('finish'):
            boss['finish'](o, (cell / 2 + R.marks[0], foot + R.marks[1]), math.radians(B.YAWS[r]), P)
        if gone:
            E.dissolve(o, gone, 7)
        piece, edge = trim(o, foot)
        out.append(piece)
        cut |= edge
    return out, cut, marks


def side(boss, r, i):
    """Lado que se dibuja de verdad: despertar es siempre de frente, y nadie cae de espaldas."""
    if COLUMNS['wake'][0] <= i < sum(COLUMNS['wake']):
        return 0
    if COLUMNS['death'][0] <= i < sum(COLUMNS['death']) or boss.get('front'):
        return (0, 1, 2, 1, 0)[r]
    return r


def save(name, rows):
    cells = [rows[side(BOSSES[name], r, i)][0][i] for r in range(5) for i in range(TOTAL)]
    sheet, spots = pack([c[0] for c in cells], 4096 if name.endswith('_2') or name == 'maitehk' else WIDE)
    index, tones = ink.split(sheet)
    Image.fromarray(index).save(os.path.join(ROOT, 'assets', 'enemies', name + '.png'), optimize=True)
    # Lo que se rompe en pedazos al final: el último dibujo entero de cada lado, a la mitad y uno bajo otro.
    last = COLUMNS['death'][0] + 6
    small = halves([cells[r * TOTAL + last] for r in range(5)], *size(name))
    Image.fromarray(small).save(os.path.join(ROOT, 'assets', 'enemies', 'shatter', name + '.png'), optimize=True)
    flat = []
    for i, (o, ox, oy) in enumerate(cells):
        flat += [*spots[i], o.shape[1], o.shape[0], int(ox), int(oy)]
    print(name, sheet.shape[1::-1], '%.1f MB' % (index.size / 1e6), 'CORTADO' if any(q[1] for q in rows) else '')
    marks = [v for r in range(5) for i in range(TOTAL) for v in rows[side(BOSSES[name], r, i)][2][i * 4:i * 4 + 4]]
    return flat, marks, tones


def write(tables):
    """boss_frames.gd: dónde está cada dibujo. Conserva los jefes que no se han vuelto a generar."""
    path = os.path.join(ROOT, 'entities', 'enemies', 'boss_frames.gd')
    old = open(path).read() if os.path.exists(path) else ''
    lines = {n: re.findall(r'&"%s": PackedInt32Array\(\[([\d,\- ]+)\]' % n, old) for n in BOSSES}
    lines.update({n: [', '.join(map(str, flat)) for flat in both[:2]] for n, both in tables.items()})
    tones = dict(re.findall(r'&"(\w+)": "([0-9a-f]+)"', old))
    tones.update({n: both[2] for n, both in tables.items()})
    inks = '\n'.join('\t&"%s": "%s",' % (n, tones[n]) for n in BOSSES if n in tones)
    acts = '\n'.join('\t&"%s": [%s],' % (n, ', '.join('"%s"' % BOSSES[n]['acts'][k][0] for k in ACTS)) for n in BOSSES)
    sizes = ', '.join('&"%s": [%d, %d]' % (n, *size(n)) for n in BOSSES if size(n) != (CELL, FOOT))
    clips = ', '.join('&"%s": [%d, %d]' % (k, *v) for k, v in COLUMNS.items())
    body, marks = ('\n'.join('\t&"%s": PackedInt32Array([%s]),' % (n, lines[n][k]) for n in BOSSES if len(lines[n]) > k) for k in (0, 1))
    open(path, 'w').write(f'''class_name BossFrames
## Lo escribe tools/characters/build_bosses.py; no editar a mano. Dónde está cada dibujo de cada jefe en su hoja.

## Dibujos por lado; hay cinco lados (S, SE, E, NE, N), uno detrás de otro.
const COUNT: int = {TOTAL}
const CELL: int = {CELL}
const FOOT: int = {FOOT}
## Tonos de cada hoja, seis cifras cada uno: la imagen guarda su número, no el color (tools/characters/ink.py).
const INK: Dictionary[StringName, String] = {{
{inks}
}}
## Los que se dibujan en un lienzo más grande: [lado, pies].
const SIZES: Dictionary[StringName, Array] = {{ {sizes} }}
## animación -> [primer dibujo, cuántos]
const CLIPS: Dictionary[StringName, Array] = {{ {clips} }}
## Los cinco ataques (a–e) van después, cada uno con preparación, golpe y recuperación.
const FIRST: int = {FIRST}
const READY: int = {READY}
const HIT: int = {HIT}
const REST: int = {REST}
## Nombre de cada ataque, en orden (a–e).
const ACTS: Dictionary[StringName, Array] = {{
{acts}
}}
## Por dibujo: x, y, ancho y alto en la hoja; y desde los pies hasta su esquina.
static var AT: Dictionary[StringName, PackedInt32Array] = {{
{body}
}}
## Por dibujo: cabeza (x, y) y espalda (x, y) desde los pies; de ahí cuelga lo que ondea (BossFlow).
static var MARKS: Dictionary[StringName, PackedInt32Array] = {{
{marks}
}}
''')


if __name__ == '__main__':
    names = sys.argv[1:] or list(BOSSES)
    with ProcessPoolExecutor() as pool:
        rows = {n: [pool.submit(row, (n, r)) for r in range(5)] for n in names}
        write({n: save(n, [q.result() for q in rows[n]]) for n in names})
