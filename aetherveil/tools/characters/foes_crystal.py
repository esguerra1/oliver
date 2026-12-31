"""Criaturas del Desierto de Cristal: prisma, vidrio y sol."""
import math

import numpy as np

import build_characters as B
import figure as F
from creature import SIDES, TAU, cos, drive, eyes, shard, sin, skin, spike, tube, worm_body
from melt import Melt


def quartz_scorpion(R, y, clip, u):
    """Escorpión de Cuarzo: ariete acorazado. Abanico de cristal en el lomo, pinzas de martillo, cuerno frontal y cola baja que barre."""
    d = drive(clip, u)
    a = u * TAU
    st, cr, hit, fall, ro = d['step'], d['crouch'], d['hit'], d['fall'], d['roar']
    h = 11 + .6 * d['breath'] + .8 * abs(sin(a)) * st - 3 * cr + 2 * ro - 6 * fall
    z = -7 * cr + 9 * hit - 4 * d['hurt']
    for i in range(6):                                                             # seis patas gruesas en punta
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 10, h, z + 7 - j * 8)
        foot = (s * (22 + 4 * fall), 1.2 + 5 * max(0, sin(ph)) * st, base[2] + 3 - j * 4 + 6 * cos(ph) * st)
        knee = B.add(B.mix(base, foot, .5), (s * 2, 9 - 5 * fall, 0))
        R.cap(base, knee, 3.2, 2.8, y, 10 + i, 'robe', .1)
        R.cap(knee, foot, 2.8, .7, y, 10 + i, 'prism', .4)
    m = Melt(R, y, 3)                                                               # coraza tallada
    for i in range(4):
        m.ball((0, h + .5, z + 8 - i * 7.2), (15.5 - abs(i - 1) * 1.6, 8.6, 6.6), 3, 'robe')
    m.paint(0, facet=1.3)
    k = 1 + .2 * cr + .2 * ro - .3 * fall
    for i in range(7):                                                              # abanico: el del centro, el más alto
        x = i - 3
        t = math.radians(90 - x * 23)
        q = (x * 2.6, h + 5, z - 3 - abs(x))
        far = (27, 22, 18, 14)[abs(x)] * k
        spike(R, y, q, B.add(q, (cos(t) * far, sin(t) * far, -8)), 4.4 - .4 * abs(x), 60 + i, 'prism' if x % 2 == 0 else 'amet', .2)
    head = (0, h + 1.5 - 3 * cr, z + 17)
    m = Melt(R, y, 2)
    m.ball(head, (9.6, 6.6, 7.4), 1, 'robe')
    m.limb(B.add(head, (-7, 4.6, 1)), B.add(head, (7, 4.6, 1)), 2.6, 2.6, 1, 'amet')
    m.paint(.7, facet=1.3)
    spike(R, y, B.add(head, (0, 7, 0)), B.add(head, (0, 23 + 3 * cr - 14 * hit, 5 + 17 * hit)), 3.2, 102, 'solar', 1.4)
    eyes(R, y, head, 4.4, -.6, 7.2, 2.6, 'red')
    for i, s in enumerate(SIDES):
        claw = (s * (23 + 3 * cr + 3 * ro - 8 * hit), max(6, h - 2 + 11 * ro + 3 * cr), z + 17 + 9 * hit)
        R.cap(B.add(head, (s * 8, 0, -3)), claw, 3.4, 4.4, y, 30 + i, 'robe', .4)
        m = Melt(R, y, 1)                                                           # martillo de cuarzo
        m.limb(B.add(claw, (0, 0, -4)), B.add(claw, (0, 0, 7)), 7, 7.6, 33 + i, 'amet')
        m.paint(.8, facet=1.1)
        R.ell(B.add(claw, (0, 0, 14)), (4, 4, 1.4), y, 36 + i, 'prism', 1.4)
    pts = [(0, h, z - 18)]                                                         # cola baja
    for i in range(1, 6):
        t = i / 5
        p = pts[-1]
        pts.append((3.6 * sin(a + t * 3) * t * st, max(3, h - 2 + 9 * cr * t + 6 * ro * t - 6 * fall * t), p[2] - 5.4))
    tube(R, y, pts, [5.4 - i * .4 for i in range(6)], 40, ('robe', lambda t: t > .6, 'gold'), .3)
    tip = pts[-1]
    for i in range(5):                                                              # maza de puntas
        t = math.radians(-18 + 54 * i)
        spike(R, y, tip, B.add(tip, (9 * cos(t), max(-tip[1] + 1, 9 * sin(t)), -4)), 3, 50 + i, 'solar', .2)


def prism_golem(R, y, clip, u):
    """Gólem de Prisma: un rombo que flota sin piernas, un ojo de lente, dos losas por hombros y dos puños sueltos."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, ro = d['crouch'], d['hit'], d['fall'], d['roar']
    up = max(cr, ro)
    h = 9 + 2 * sin(a) * (1 - fall) + 3 * up - 7 * fall
    lean = 5 * d['step'] + 7 * hit - 5 * cr - 7 * d['hurt']
    q = 1 - .5 * fall
    at = lambda t, x=0., z=0.: (x, h + 58 * t * q, lean * t + z)
    m = Melt(R, y, .8)                                                              # el rombo: ancho a media altura, en punta arriba y abajo
    m.limb(at(0), at(.42), .6, 16, 3, 'amet')
    m.limb(at(.42), at(.66), 16, 11.5, 3, 'amet')
    m.limb(at(.66), at(1.02), 11.5, .6, 3, 'amet')
    m.paint(0, facet=1.05)
    for t0, t1, r0, r1 in ((.13, .17, 6.4, 7.6), (.74, .78, 9.4, 8)):                  # dos aros de oro
        R.cap(at(t0), at(t1), r0, r1, y, 4, 'gold', .6)
    eye = at(.5, 0, 14)
    R.ell(eye, (8 + 1.4 * up, 8 + 1.4 * up, 2.6), y, 101, 'gold', 1.)
    R.ell(B.add(eye, (0, 0, 2.2)), (5.8 + 1.4 * up, 5.8 + 1.4 * up, 1.8), y, 102, 'solar' if up or hit else 'prism', 2.4)
    R.ell(B.add(eye, (0, 0, 3.8)), (1.7, 3.4, 1), y, 103, 'cream' if up or hit else 'ink', 3.4)
    for i, s in enumerate(SIDES):
        c = at(.72, s * (21 + 4 * up), 0)
        c = (c[0], c[1] - 20 * fall + 1.2 * sin(a - .8) * (1 - fall), c[2])
        m = Melt(R, y, 1)                                                           # losa inclinada
        m.limb(B.add(c, (s * -3, 5, 0)), B.add(c, (s * 6, -6, 0)), 7, 5.4, 40 + i, 'robe')
        m.paint(.3, facet=1.05)
        spike(R, y, B.add(c, (s * 0, 7, -1)), B.add(c, (s * 7, 24 * q, -4)), 4.4, 44 + i, 'prism', .4)
        spike(R, y, B.add(c, (s * 7, 0, 0)), B.add(c, (s * 17, 8 * q, -2)), 3.2, 46 + i, 'prism', .4)
        f = (s * (27 + 1 * up - 13 * hit), max(8, h + 11 + 27 * up - 3 * hit + 1.6 * sin(a - 1.4) * (1 - fall) - 8 * fall), 7 + 15 * hit + lean * .5)
        m = Melt(R, y, 1)                                                           # puño: prisma que apunta al suelo
        m.limb(B.add(f, (0, 5, 0)), B.add(f, (0, -1, 0)), 6, 7, 50 + i, 'robe')
        m.limb(B.add(f, (0, -1, 0)), B.add(f, (0, -11 + 5 * up + 3 * hit, 2 + 5 * hit)), 7, 1., 50 + i, 'robe')
        m.paint(.5, facet=1.05)
        R.ell(B.add(f, (0, 1, 6.4)), (3.2, 3.2, 1.8), y, 53 + i, 'solar' if up else 'prism', 1.8)


def glass_wasp(R, y, clip, u):
    """Avispa de Cristal: cuatro alas de cuchilla en aspa, cintura de hilo y un aguijón que cuelga por delante."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']
    h = 29 + 1.6 * sin(a) + 4 * cr - 3 * hit - 22 * fall
    z = -4 * cr + 9 * hit - 4 * d['hurt']
    chest = (0, h + 2, z)
    beat = sin(a * 4 + (.6 if clip == 'windup' else 0)) * (1 - fall)
    for i, s in enumerate(SIDES):
        for j, (deg, lg, wd, back) in enumerate(((34, 35, 5, 3), (-14, 27, 4.2, 5))):      # cuchillas
            t = math.radians(deg + (13 if j == 0 else -9) * beat - 26 * fall * (j == 0))
            way, out = np.array((s * cos(t), sin(t), -.28)), np.array((s * -sin(t), cos(t), 0))
            def at(u_, v_):
                w = wd * min(1, u_ * 2.2 + .2) * min(1, (1 - u_) * 2.6 + .04)
                return B.add(B.add(B.add(chest, way, 4 + lg * u_), out, (v_ - .4) * 2 * w), (0, 0, -back))
            skin(R, y, at, 19, 5, 1.5, 60 + i + 2 * j, lambda u_, v_: 'solar' if v_ > .9 else 'cream' if .4 < v_ < .6 else 'prism', .2 - .4 * j)
    R.ell(chest, (7.4, 6.4, 7), y, 3, 'chitin', .4)
    R.ell(B.add(chest, (0, 3.2, 1)), (6.4, 3.4, 6), y, 103, 'solar', .7)
    head = B.add(chest, (0, 5 - 2 * hit, 8))
    R.ell(head, (6, 5.2, 5), y, 1, 'chitin', .9)
    for i, s in enumerate(SIDES):
        R.ell(B.add(head, (s * 4, .8, 2.6)), (2.9, 3.8, 2.8), y, 105 + i, 'red', 1.8)
        tube(R, y, [B.add(head, q) for q in ((s * 1.8, 4, 2), (s * 5, 11, 5), (s * 9, 12, 8))], (1.1, .9, .6), 108 + i, 'solar', .8)
        R.cap(B.add(head, (s * 2, -4, 4)), B.add(head, (s * .8, -7, 7)), 1.4, .6, y, 112, 'gold', 1.4)
        for k in range(3):                                                          # patas recogidas
            p = B.add(chest, (s * 5, -3, 3 - k * 4))
            tube(R, y, (p, B.add(p, (s * 6, -2 - cr, 1)), B.add(p, (s * 6, -9 - 2 * cr, 2 - k))), (1.4, 1.2, .6), 70 + k + 3 * i, 'amet', .2)
    curl = .55 * cr + 1. * hit                                                      # abdomen que cuelga y se dobla para clavar
    p, ang = [B.add(chest, (0, -4, -4))], 1.1
    for i in range(5):
        p.append(B.add(p[-1], (0, -4.6 * sin(ang), -4.6 * cos(ang))))
        ang += .22 + .3 * curl
    p = [(x, max(3, v), zz) for x, v, zz in p]
    tube(R, y, p, (2.4, 6, 6.6, 5.4, 3.8, 2), 5, ('solar', lambda t: t > .5, 'chitin'), .3)
    tip = B.add(p[-1], (0, -14 * sin(ang) if p[-1][1] > 15 else -2, -14 * cos(ang) + 8 * hit))
    spike(R, y, p[-1], tip, 2.8, 80, 'prism', 1.2)


def sun_beetle(R, y, clip, u):
    """Escarabajo Solar: cuerno en Y, dos astas y un sol encendido en el lomo; se hace bola para rodar y estalla en luz al morir."""
    d = drive(clip, u)
    a = u * TAU
    cr, hit, fall, st = d['crouch'], d['hit'], d['fall'], d['step']
    if cr > .6 or hit:                                                              # hecho bola
        turn = a if clip == 'strike' else 2 * cr
        c = (0, 15 + 3 * hit, 3 * hit)
        seams = lambda p, q, r: (np.abs(np.sin(np.arctan2(q, r) * 3 + turn)) < .26) | (np.abs(p) < .09)
        R.ell(c, (14, 15, 15), y, 3, ('chitin', seams, 'gold'), .4)
        for s in SIDES:
            R.ell(B.add(c, (s * 12, 0, 0)), (4, 7, 7), y, 30, 'solar', .8)
        for i in range(7):
            t = i / 7 * TAU + turn
            spike(R, y, B.add(c, (0, 12 * sin(t), 12 * cos(t))), B.add(c, (0, 21 * sin(t), 21 * cos(t))), 3.4, 40 + i, 'solar', .9)
        return
    h = 10 + .8 * abs(sin(a)) * st + .5 * d['breath'] - 4 * fall - 3 * cr + 4 * d['roar']
    z = -3 * d['hurt'] - 3 * cr
    for i in range(6):
        s, j = (1 if i % 2 else -1), i // 2
        ph = a + (0 if (i % 2) == (j % 2) else math.pi)
        base = (s * 10, h - 2, z + 7 - j * 7)
        foot = (s * 21, 1.4 + 4 * max(0, sin(ph)) * st, base[2] + 3 - j * 3 + 5 * cos(ph) * st)
        k = B.add(B.mix(base, foot, .5), (0, 4, 0))
        R.cap(base, k, 2.8, 2.4, y, 10 + i, 'chitin', .2)
        R.cap(k, foot, 2.4, 1, y, 10 + i, 'chitin', .3)
    R.ell((0, h, z), (13, 7, 14), y, 4, 'chitin')
    split = .5 + 5 * d['roar'] + 3 * fall                                             # élitros que se abren
    line = lambda p, q, r: (np.abs(np.sin(p * 5)) < .2) & (q > 0)
    for i, s in enumerate(SIDES):
        R.ell((s * (5 + split), h + 5 + split * .6, z - 3), (10, 11, 13.5), y, 5 + i, ('chitin', line, 'gold'), .5, keep=lambda p, q, r: q > -.35)
    R.ell((0, h + 13, z + 2), (4.6, 4.6, 4.6), y, 26, 'solar', 2.2)                    # sol del lomo
    head = (0, h, z + 13)
    R.ell(head, (9.4, 6, 6.4), y, 1, 'chitin', .6)
    R.ell(B.add(head, (0, 5, -2)), (10.4, 3.4, 5), y, 101, 'gold', .7)
    top = B.add(head, (0, 26 + 1.5 * sin(a) * st - 9 * fall, 1))                           # cuerno de rinoceronte partido en dos
    tube(R, y, (B.add(head, (0, 3, 3)), B.add(head, (0, 14, 4)), top), (4., 3.4, 2.6), 102, 'chitin', 1.2)
    for i, s in enumerate(SIDES):
        tube(R, y, (top, B.add(top, (s * 6, 4, 0)), B.add(top, (s * 8, 10, 1))), (2.4, 2., .6), 102, 'solar', 1.2)
        tube(R, y, [B.add(head, q) for q in ((s * 9, 3, 0), (s * 18, 6, 2), (s * 21, 15, 3), (s * 15, 24, 2))], (3.4, 3, 2.3, .7), 106 + i, 'gold', .9)      # astas
        R.ell(B.add(head, (s * 4.6, .8, 6)), (3.1, 2.7, 1.6), y, 105, 'prism', 2.8)
