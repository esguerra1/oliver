"""Criaturas de la Arboleda Susurrante: hongos, raíces, polillas y el gólem de hielo."""
import math

import numpy as np

import build_characters as B
import figure as F
from creature import SIDES, TAU, cos, drive, eyes, shard, sin, skin, spike, tube, worm_body
from melt import Melt


def sporeling(R, y, clip, u):
    """Seta saltarina: sombrero de campana con dos crías a los lados, como orejas. Se aplasta y se estira."""
    d = drive(clip, u)
    a = u * TAU
    hop = max(0., sin(a)) * 8 if clip == 'walk' else d['hit'] * 9
    sq = 1 + (.20 * sin(a) if clip == 'walk' else .05 * d['breath']) - .34 * d['crouch'] + .26 * d['hit'] - .25 * d['hurt'] - .62 * d['fall']
    w = 1 / math.sqrt(max(.3, sq))
    fwd = 9 * d['hit'] - 4 * d['crouch'] - 5 * d['hurt']
    base = hop + 2
    for s in SIDES:
        lift = max(0., sin(a + (0 if s > 0 else 1.2))) * 2 if clip == 'walk' else 0
        R.ell((s * 7, base + lift, fwd + 2 + 2 * (hop > 2)), (4.6, 2.8, 5.6), y, 7 + (s > 0), 'bark', .2)
    R.ell((0, base + 8.6 * sq, fwd), (10.4 * w, 9.6 * sq, 9.6 * w), y, 3, 'cream')
    top = base + 17.6 * sq
    tilt = 3 * d['hit'] - 4 * d['hurt']
    dots = lambda p, q, r: (p * p + (q - .62) ** 2 < .05) | ((np.abs(p) - .62) ** 2 + (q - .3) ** 2 < .035)
    R.ell((0, top - .8, fwd + tilt * .5), (17.5 * w, 2.2, 14 * w), y, 101, 'spot', .3)
    R.ell((0, top + .4, fwd + tilt), (20.5 * w, 9.6 * sq, 16 * w), y, 101, 'fungus', .8, keep=lambda p, q, r: q > -.06)      # ala ancha
    R.ell((0, top + 5 * sq, fwd + tilt), (12.8 * w, 14.5 * sq, 12.2 * w), y, 101, ('fungus', dots, 'toxic'), .9, keep=lambda p, q, r: q > -.1)
    for s in SIDES:                                                                     # las crías
        p = (s * 14.5 * w, top + 6 * sq, fwd + tilt - 1)
        q = B.add(p, (s * 4, 8 * sq, 0))
        R.cap(p, q, 2.4, 2.0, y, 110 + s, 'cream', .9)
        R.ell(q, (5.4, 1.4, 5.2), y, 113 + s, 'spot', 1.)
        R.ell(q, (6.2, 5.2 * sq, 5.8), y, 113 + s, 'fungus', 1.2, keep=lambda p_, q_, r: q_ > -.1)
        R.ell((s * 4.4 * w, base + 7.6 * sq, fwd + 9 * w), (2.6, 3 * sq, 1.6), y, 103, 'ink', 1.6)
        R.ell((s * 4.2 * w, base + 7.8 * sq, fwd + 10.4 * w), (1.6, 1.7, 1), y, 103, 'glow', 2.6)
    mouth = 1.2 + 3.2 * d['hit'] + 1.2 * d['crouch']
    R.ell((0, base + 3 * sq, fwd + 9 * w), (3, mouth, 1.3), y, 104, 'maw', 1.6)


def sapro_beast(R, y, clip, u):
    """Bestia de carroña: hombros enormes, cabeza baja y una cornamenta de raíces. Galope, encogida y salto con mordisco."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], d['crouch'], d['hit'], d['fall']
    front = 21 + 2.6 * st * sin(a) + .7 * d['breath'] - 6.5 * cr + 7 * hit - 13 * fall
    rear = 18 + 2.6 * st * sin(a + 2.2) + .4 * d['breath'] - 1.5 * cr + 2 * hit - 11 * fall
    z = -5 * cr + 11 * hit - 5 * d['hurt']
    for i, (s, hip) in enumerate(((1, 11), (-1, 11), (1, -13), (-1, -13))):
        ph = a + (0, .7, math.pi + .3, math.pi + 1.)[i]
        fwd = 8.5 * cos(ph) * st + (13 if hip > 0 else -9) * hit + (4 if hip > 0 else -2) * cr + (6 if hip > 0 else -6) * fall
        lift = max(0., sin(ph)) * 6 * st + 7 * hit * (hip > 0)
        big = hip > 0
        top = (s * (9.5 if big else 6), (front if big else rear) - 1, hip + z)
        foot = (s * ((11 if big else 7.5) + 5 * fall), 2.6 + lift, hip + fwd + z * (.15 if big else 0))
        k, foot = F.bend(top, foot, 10.5, 10., (0, .1, -1. if big else 1.))
        R.cap(top, k, 6.4 if big else 5.0, 4.4 if big else 3.4, y, 7 + i, 'rot', .1)
        R.cap(k, foot, 4.2 if big else 3., 3.4 if big else 2.4, y, 7 + i, 'rot', .12)
        R.ell(B.add(foot, (0, -.3, 1.8)), (4.4 if big else 3.4, 2.4, 4.8), y, 107 + i, 'bark', .3)
    chest, rump = (0, front, 8 + z), (0, rear, -13 + z)
    m = Melt(R, y, 5)
    m.ball(chest, (13.5, 11, 11), 3, 'rot')
    m.limb(chest, rump, 9.4, 6.8, 3, 'rot')
    m.paint()
    m = Melt(R, y, 4)                                                                   # capa de musgo sobre los hombros
    m.limb(B.add(chest, (-7, 5, 0)), B.add(chest, (7, 5, 0)), 7.4, 7.4, 103, 'moss')
    m.limb(B.add(chest, (0, 5, 0)), B.add(rump, (0, 3.4, 0)), 6.4, 4.6, 103, 'moss')
    m.paint(.3)
    for i, t in enumerate((.02, .42, .82)):                                             # hongos por parejas
        for s in SIDES:
            p = B.add(B.mix(chest, rump, t), (s * (8.5 - 3 * t), 12 - 2.4 * t, 0))
            R.cap(B.add(p, (0, -3, 0)), p, 1.8, 1.6, y, 110 + i, 'cream', .8)
            r = 4.8 - .8 * i
            R.ell(p, (r, r * .75, r), y, 120 + i + 3 * (s > 0), 'fungus', 1.4, keep=lambda p_, q, r_: q > -.2)
    nod = 2 * st * sin(a + .5) + d['breath'] - 4 * cr + 3 * hit - 5 * fall + 9 * d['roar']
    head = (0, front + 1 + nod, 22 + z + 3 * hit)
    R.cap(B.add(chest, (0, 1, 3)), head, 8, 6, y, 2, 'rot', .2)
    R.ell(head, (8, 7.2, 8.2), y, 1, 'rot', .6)
    jaw = 1.2 + 5.5 * hit + 2.5 * cr + 4 * d['roar']
    R.ell(B.add(head, (0, -1.8 + .2 * jaw, 8)), (5, 3.4, 6.2), y, 105, 'rot', .8)
    R.ell(B.add(head, (0, -4 - .35 * jaw, 7.4)), (4.2, 1.7, 5.4), y, 106, 'maw', .7)
    for s in SIDES:
        R.cap(B.add(head, (s * 3.2, -3, 12)), B.add(head, (s * 4, -8, 12)), 1.3, .5, y, 108, 'cream', 1.6)
        R.ell(B.add(head, (s * 4.4, 2.4, 6.4)), (2.1, 1.7, 1.8), y, 109, 'glow', 2.2)
        p = [B.add(head, q) for q in ((s * 5, 5, 0), (s * 13, 9 - 3 * cr, -3 - 3 * cr), (s * 19, 17 - 4 * cr, -4), (s * 17, 25 - 5 * cr, -3))]      # raíces por cuernos
        tube(R, y, p, (3.2, 2.7, 1.9, .7), 111 + (s > 0), 'bark', .6)
        R.cap(p[1], B.add(p[1], (s * 1, 10, -1)), 2., .6, y, 111 + (s > 0), 'bark', .6)
        R.cap(p[2], B.add(p[2], (s * 6, 3, 2)), 1.6, .6, y, 111 + (s > 0), 'bark', .6)
    sway = 5 * sin(a) * st
    tube(R, y, (B.add(rump, (0, 2, -4)), (sway * .5, rear + 6 - 4 * fall, -25 + z), (sway, rear + 3 + 7 * cr - 5 * fall, -33 + z)), (3.6, 2.8, 1.), 4, 'moss')


def thorn_shaman(R, y, clip, u):
    """Chamán de zarza: dos ramas curvas le nacen de la espalda y enmarcan la máscara; entre las manos lleva la semilla."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    bob = 1.4 * abs(sin(a)) * st + .8 * d['breath'] + 2 * cr - 3 * hit - 14 * fall
    lean = 2 * st - 4 * cr + 9 * hit - 7 * d['hurt'] + 8 * fall
    ragged = lambda p, q, r: np.sin(np.arctan2(p, r) * 7) > .55
    chest = (0, 30 + bob, lean * .7)
    for s in SIDES:                                                                     # pies de raíz
        ph = a + (0 if s > 0 else math.pi)
        R.ell((s * 5, 2.6 + 3 * max(0, sin(ph)) * st, 6 + 5 * cos(ph) * st), (4.2, 2.8, 5), y, 7 + (s > 0), 'bark', .4)
    for i in range(14):                                                                 # manto acampanado de hojas
        t = i / 13
        R.ell((1.2 * t * sin(a + t * 2) * st, max(3.5, chest[1] - (27 + bob) * t), chest[2] * (1 - t) - t), (8 + 9 * t ** 1.4, 3, 7 + 6 * t ** 1.4), y, 103, ('moss', ragged, 'bark'), .1)
    R.ell(B.add(chest, (0, 1, 0)), (12.5, 4.6, 8), y, 113, 'moss', .7)
    for i, s in enumerate(SIDES):                                                       # ramas en lira, con espinas hacia fuera
        k = 1 - .35 * fall
        q = [B.add(chest, (s * x * (1 + .12 * cr), h * k, zz)) for x, h, zz in ((5, 0, -6), (16, 8, -8), (20, 22, -8), (13, 36, -7))]
        tube(R, y, q, (3.4, 3., 2.3, .7), 120 + i, 'bark', .2)
        for j, (x, h) in enumerate(((8, 1), (8, 5), (6, 8))):
            c = B.mix(q[j], q[j + 1], .7)
            R.cap(c, B.add(c, (s * x, h, 0)), 1.7, .5, y, 120 + i, 'bark', .3)
    seed = (0, 21 + bob + 7 * cr - 1 * hit - 3 * fall, 13 + 9 * hit + 2 * cr + lean * .5)
    for i, s in enumerate(SIDES):
        sh = B.add(chest, (s * 9, 0, 1))
        hand = B.add(seed, (s * (5.5 + 1.5 * cr), -1, -1))
        e, hand = F.bend(sh, hand, 9, 9, (s * 1., -.4, -.2))
        R.cap(sh, e, 3.4, 2.8, y, 5 + i, 'bark', .5)
        R.cap(e, hand, 2.8, 2.4, y, 5 + i, 'wood', .6)
    r = 3.8 + 2.4 * cr + 1.2 * hit
    R.ell(seed, (r, r, r), y, 109, 'toxic', 2.)
    h = B.add(chest, (0, 13 - 2 * hit, 3 + lean * .3))
    m = Melt(R, y, 3)                                                                   # máscara alargada con cresta
    m.ball(h, (8.4, 8.6, 7.4), 1, 'wood')
    m.limb(h, B.add(h, (0, -9, 3)), 5.6, 2.6, 1, 'wood')
    m.limb(B.add(h, (0, 5, 0)), B.add(h, (0, 17, -3)), 4.6, .7, 1, 'wood')
    m.paint(.6)
    for s in SIDES:
        R.ell(B.add(h, (s * 3.8, .4, 6.6)), (2.8, 2, 1.6), y, 104, 'maw', 1.4)
        R.ell(B.add(h, (s * 3.7, .3, 7.8)), (1.7, 1.3, 1.1), y, 105, 'toxic', 2.6)


def frost_golem(R, y, clip, u):
    """Gólem Gálido: alto y encorvado, corona de hielo, barba de carámbanos y dos puños de cristal."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    body = 30 + 1.5 * abs(sin(a)) * st + d['breath'] + 2 * cr - 5 * hit - 23 * fall
    lean = 4 + 3 * st - 7 * cr + 12 * hit - 7 * d['hurt'] + 6 * fall
    sway = 2.4 * sin(a) * st
    crack = lambda p, q, r: np.abs(np.sin(np.abs(p) * .22 + q * .3 + .6)) < .16
    c = (sway, body + 4, lean * .6)
    m = Melt(R, y, 5)
    for i, s in enumerate(SIDES):
        ph = a + (0 if s > 0 else math.pi)
        foot = (s * (8.5 + 5 * fall), 4 + 4.5 * max(0, sin(ph)) * st, 7 * cos(ph) * st)
        knee = (s * 9 + sway * .5, max(6, (body - 7 + foot[1]) * .5), foot[2] * .5 + 2.5)
        m.limb((s * 5 + sway, max(7, body - 8), 0), knee, 5.4, 4.4, 7 + i, 'stone')
        m.limb(knee, foot, 4.4, 5.2, 7 + i, 'stone')
        m.ball(B.add(foot, (0, -1, 2)), (6.4, 3.6, 7.4), 7 + i, 'stone')
    snow = lambda p, q, r: q > 1.5 + 3 * np.cos((p - 13) * .62)
    m.ball(B.add(c, (0, -9, -lean * .3)), (8, 7, 7), 3, 'stone')
    m.ball(c, (12.5, 11, 10), 3, ('stone', crack, 'aqua'))
    m.limb(B.add(c, (-13, 8, -2)), B.add(c, (13, 8, -2)), 8, 8, 3, ('stone', snow, 'ice'))          # hombros con nieve que escurre
    m.limb(B.add(c, (-12, 13, -4)), B.add(c, (12, 13, -4)), 6, 6, 3, 'ice')
    head = B.add(c, (0, 7 - 3 * hit + 2 * d['roar'], 13 + lean * .25))
    m.limb(B.add(c, (0, 5, 4)), head, 6, 5, 3, 'stone')
    m.paint(facet=1.15)
    m = Melt(R, y, 2)
    m.ball(head, (6.6, 6.2, 5.6), 1, 'stone')
    m.limb(B.add(head, (-4.6, 2.8, 3)), B.add(head, (4.6, 2.8, 3)), 2.4, 2.4, 1, 'stone')
    m.paint(.6, facet=1.15)
    eyes(R, y, head, 2.9, .2, 5.8, 1.9, 'aqua')
    for x, l in ((-3.5, 7), (3.5, 7), (0, 11)):                                                 # barba de carámbanos
        spike(R, y, B.add(head, (x, -3.6, 3.6)), B.add(head, (x * .9, -4 - l * (1 - .6 * fall), 3)), 1.9, 130, 'ice', 1.4)
    k = 1 - .45 * fall
    crown = [((0, 13, -7), (0, 41, -14), 5.6)] + [((s * x, h, -6), (s * tx, ty, tz), r) for s in SIDES for x, h, tx, ty, tz, r in ((7, 13, 13, 32, -13, 4.8), (13, 12, 24, 23, -9, 3.8))]
    for i, (p, t, r) in enumerate(crown):
        spike(R, y, B.add(c, p), B.add(c, (t[0], t[1] * k, t[2])), r, 121 + i)
    for i, s in enumerate(SIDES):
        swing = -sin(a + (0 if s > 0 else math.pi)) * 8 * st
        sh = B.add(c, (s * 15, 6, 0))
        hand = (s * (22 - 8 * max(cr, hit) + 3 * fall) + sway, max(7, 12 + d['breath'] + 42 * cr - 6 * hit - 8 * fall), 5 + swing + 15 * hit + lean * .5)
        e, hand = F.bend(sh, hand, 14, 15, (s * 1., -.1, -.4 + .4 * cr))
        m = Melt(R, y, 4)
        m.ball(sh, (7, 6.8, 7.2), 5 + i, 'stone')
        m.limb(sh, e, 4.8, 4.2, 5 + i, 'stone')
        m.limb(e, hand, 4.8, 6, 5 + i, 'stone')
        m.paint(.3, facet=1.15)
        for j, (x, h, z, r) in enumerate(((3, -9, 3, 5.4), (9, -2, 0, 5), (7, 7, -2, 4.2), (-4, -6, 7, 4.2), (2, 1, 11, 5.2))):      # puño de cristal, abierto hacia fuera
            spike(R, y, hand, B.add(hand, (s * x * 1.2, max(h * 1.2, 2 - hand[1]), z * 1.15)), r, 140 + j + 6 * i, 'ice', .9)


def ether_moth(R, y, clip, u):
    """Polilla de éter: cuatro alas redondas con ojos dibujados y antenas de pluma."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    flap = sin(a * 2 + .5 if clip == 'walk' else a + .4) if clip in ('walk', 'idle') else (.9 * cr - 1. * hit - .5 * fall)
    h = 30 - 2 * flap - 23 * fall + 4 * cr - 2 * hit
    z = -4 * cr + 7 * hit - 5 * d['hurt']
    body = (0, h, z)
    fold = .35 + .45 * flap                                                         # cuánto se cierran hacia atrás
    for i, s in enumerate(SIDES):
        def wing(reach, tall, up, drop, back):
            def at(u_, v_):
                x = 3 + reach * u_
                half = tall * (.25 + .75 * sin(math.pi * min(1, .16 + .72 * u_)))
                return B.add(body, (s * x * cos(fold), up * u_ + (v_ - .5) * 2 * half + drop, -x * sin(fold) - back + (v_ - .5) * 5))
            return at

        def mark(cu, m1, m2, m3):
            def f(u_, v_):
                r = math.hypot((u_ - cu) * 1.5, v_ - .5)
                return m1 if r < .13 else m2 if r < .27 else 'plum' if u_ > .93 else m3
            return f
        skin(R, y, wing(19, 8, -9, -5, 4), 11, 9, 2.1, 121 + i, mark(.6, 'aqua', 'plum', 'fungus'), -.6)
        skin(R, y, wing(27, 12, 13, 3, 1), 15, 13, 2.2, 123 + i, mark(.62, 'glow', 'plum', 'wing'), .1)
    tube(R, y, (B.add(body, (0, -1, -2)), B.add(body, (0, -8 - 3 * cr, -4 + 4 * hit)), B.add(body, (0, -15 - 3 * cr + 4 * hit, -5 + 10 * hit))), (5, 4, 1.2), 3, ('mustard', lambda t: t > .55, 'plum'), .8)
    R.ell(body, (6.8, 5.6, 6), y, 103, 'cream', .9)
    head = B.add(body, (0, 6, 5))
    R.ell(head, (5.6, 5, 5), y, 1, 'plum', 1.)
    for i, s in enumerate(SIDES):
        R.ell(B.add(head, (s * 3.2, .6, 3.6)), (2.4, 2.6, 1.8), y, 105, 'aqua', 2.)
        p = [B.add(head, q) for q in ((s * 2, 4, 1), (s * 6, 11 - 3 * hit, 3), (s * 13, 15 - 4 * hit, 3))]
        tube(R, y, p, (1.2, 1.1, .7), 110 + i, 'mustard', 1.2)
        for t in (.25, .6, .95):
            q = B.mix(p[1], p[2], t)
            R.cap(q, B.add(q, (s * -1, 5 - 2 * t, 0)), .9, .6, y, 110 + i, 'mustard', 1.2)
