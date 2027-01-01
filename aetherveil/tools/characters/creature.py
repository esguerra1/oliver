"""Lo que comparten todas las criaturas: paleta, lienzo que funde los miembros, curvas de los clips y piezas sueltas.
Los dibujos están por zona en foes_*.py; build_enemies.py y build_bosses.py hacen las hojas.
"""
import math

import numpy as np

import build_characters as B
import figure as F
from melt import Melt

TAU, sin, cos = math.tau, math.sin, math.cos
SIDES = (1, -1)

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
    # Cuerpos de los jefes: casi negros, para que mande su único color encendido.
    rootw='#1f1a24 #33282e #4e3c3a #7d6150 #140f18', slate='#272c3c #3c4456 #5b6678 #93a2ac #171a28', mossy='#1c3a30 #2f5a38 #4f8440 #93bd55 #122622',
    soot='#1a141d #2a2029 #41313a #6a525a #110c14', shell='#2c1a30 #47283c #6c3f48 #a86a58 #1b0f20', plate='#4a2f38 #7a4c40 #b07a50 #ecc07a #2a1824',
    brass='#2a2838 #454659 #6b6f86 #b9bfd2 #181724', abyss='#101f38 #19365a #27577c #4f98ac #0a1426', velvet='#1d1740 #2e2460 #463889 #7c6cc4 #120d2a',
    wing='#56408c #8566c4 #b99bea #e8d6ff #35265c').items()})
F.NAMES[:] = list(F.MAT)


class Raster(F.Raster):
    def __init__(s, cell, scale):
        super().__init__(cell)
        s.k = scale
        s.swap = {}                 # cambia materiales: la misma criatura con otro aspecto
        s.soft = {}                 # miembros por fundir

    def ell(s, c, r, yaw, part, mat, bias=0., **k):
        w = lambda m: s.swap.get(m, m) if isinstance(m, str) else m
        mat = tuple(w(m) for m in mat) if isinstance(mat, tuple) else w(mat)
        super().ell([q * s.k for q in c], [q * s.k for q in r], yaw, part, mat, bias, **k)

    def cap(s, a, b, ra, rb, yaw, part, mat, bias=0., n=0):
        """Un miembro de una pieza, no una fila de bolas (n ya no hace falta)."""
        s.soft.setdefault((part, yaw), []).append((a, b, ra, rb, part, mat, bias))

    def draw(s, **k):
        for (_, yaw), limbs in s.soft.items():        # las piezas de la misma parte se funden entre sí
            m = Melt(s, yaw, unit=True)
            for limb in limbs:
                m.limb(*limb)
            m.paint()
        s.soft = {}
        return super().draw(**k)


def tube(R, y, pts, rad, part, mat, bias=0., flare=0.):
    """Cuerpo largo de una pieza. flare: cada tramo se abre por la base y monta sobre el siguiente, como las placas de una coraza."""
    m = Melt(R, y, 1.2, unit=True)       # los tramos ya se tocan: más mezcla solo lo engordaría
    for i in range(len(pts) - 1):
        m.limb(pts[i], pts[i + 1], rad[i] * (1 + flare), rad[i + 1] * (1 - flare), part, mat)
    m.paint(bias, floor=0.)


def worm_body(R, y, pts, rad):
    """Gusano: placas que se montan, con el borde claro, y vientre surcado."""
    at = list(range(0, len(pts), 2))
    tube(R, y, [pts[i] for i in at], [rad[i] for i in at], 3, ('hide', lambda h: h > .42, 'dune'), .2, .11)
    tube(R, y, [B.add(pts[i], (0, 0, rad[i] * .58)) for i in range(len(pts))], [r * .66 for r in rad], 20, ('linen', lambda h: h < .26, 'dune'), .6)


def ease(u):
    return u * u * (3 - 2 * u)


# Dibujos por animación: 34 por lado y 170 por enemigo. Se gastan en las poses que se leen (aviso, golpe, daño, muerte);
# lo de en medio (temblor, aplastar, retroceso, estela) lo pone EnemyVisual.gd.
CLIPS = (('walk', 8), ('idle', 4), ('windup', 4), ('strike', 5), ('hurt', 2), ('death', 6), ('roar', 3), ('cast', 2))
# Una cifra por dibujo.
CURVES = dict(
    windup=dict(crouch=(.45, .85, 1.14, 1.04)),                                         # se encoge, se pasa un poco y aguanta
    strike=dict(hit=(1.18, 1.04, .78, .4, .1)),                                         # sale de golpe y vuelve despacio
    hurt=dict(hurt=(1., .45)),
    death=dict(fall=(.18, .5, .85, 1.03, .93, 1.), hurt=(.9, .5, 0, 0, 0, 0)),          # cae, rebota y se queda
    roar=dict(roar=(.45, .9, 1.14)),                                                    # se abre del todo
    cast=dict(roar=(1.15, .6), hit=(.6, .2)))                                           # suelta el conjuro con los brazos en alto


def drive(clip, u):
    """Curvas comunes: b = fase del paso, crouch = anticipación, hit = golpe, fall = caída."""
    d = dict(step=0., crouch=0., hit=0., fall=0., breath=0., hurt=0., roar=0.)
    if clip == 'walk':
        d['step'] = 1.
    elif clip == 'idle':
        d['breath'] = sin(u * TAU)
    for name, line in CURVES.get(clip, {}).items():
        d[name] = line[min(len(line) - 1, round(u * len(line)))]
    return d


def spike(R, y, a, b, r, part, mat='ice', bias=.4):
    """cristal: prisma tallado que acaba en punta"""
    m = Melt(R, y, .5)
    c = B.mix(a, b, .62)
    m.limb(a, c, r, r * .86, part, mat)
    m.limb(c, b, r * .86, .3, part, mat)
    m.paint(bias, facet=1.1)


def shard(R, y, p, q, r, mat, part, bias=.4, n=9):
    """Prisma de cristal entre dos puntos: una cara clara y otra oscura."""
    for i in range(n + 1):
        t = i / n
        w = r * (.55 + .9 * t if t < .5 else 2. * (1 - t)) + .35
        c = B.mix(p, q, t)
        R.ell(B.add(c, (-w * .3, 0, 0)), (w * .75, w * .9 + .7, w * .7), y, part, mat, bias - .5)
        R.ell(B.add(c, (w * .4, 0, .4)), (w * .6, w * .8 + .7, w * .6), y, part, mat, bias + .6)


def dressed(draw, **swap):
    def f(R, y, clip, u):
        R.swap = swap
        draw(R, y, clip, u)
    return f


def skin(R, y, at, nu, nv, r, part, mat, bias=.4):
    """Superficie fina (ala, velo, hoja): at(u, v) da el punto; mat puede ser un material o una función de (u, v)."""
    for i in range(nu):
        for j in range(nv):
            u, v = i / (nu - 1), j / (nv - 1)
            R.ell(at(u, v), (r, r, r), y, part, mat if isinstance(mat, str) else mat(u, v), bias)


def eyes(R, y, head, x, h, z, r, mat, part=105):
    for s in SIDES:
        R.ell(B.add(head, (s * x, h, z)), (r, r * .8, r * .7), y, part, mat, 2.6)


def dissolve(o, amount, seed):
    """La muerte termina en motas: borra píxeles en grupos de dos por dos."""
    n = o.shape[0]
    noise = np.random.default_rng(seed).random((n // 2, n // 2)).repeat(2, 0).repeat(2, 1)
    o[noise < amount] = 0
    return o
