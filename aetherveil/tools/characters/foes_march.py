"""Las criaturas de las Ruinas del Eclipse, los Pantanos de Éter Negro y las Cumbres Escarchadas. Figuras altas hechas con regalia.py:
una silueta cada una, tres familias de color por mapa (ruinas: mármol, noche y oro; pantano: limo, cera y tinta; cumbres: hierro, nieve y sangre)."""
import numpy as np
import regalia as G
from creature import drive
from foes_court import L, start
from regalia import B, F, TAU, add, arm, bodice, candle, cloak, collar, cos, gown, head, helm, hood, legs, mix, needle, pi, plates, ring, sin, spike, tress, tube, wings


def reach(s, rest, ready, blow, cr, hit, dy=0.):
    k = lambda p: (p[0] * s, p[1] + dy, p[2]); return L(L(k(rest), k(ready), min(cr, 1.1)), k(blow), min(hit, 1.1))


def unit(v): v = np.array(v, float); return v / (np.linalg.norm(v) + 1e-6)


# ------------------------------------------------------------------------------------------------ Ruinas del Eclipse

def dusk_hound(R, y, clip, u):
    """Can de Penumbra: lebrel altísimo de sombra, careta de mármol, una luna rota por collar y el lomo ardiendo en azul."""
    d, a, st, cr, hit, fall = start(R, clip, u); run = a; b = 43 + 3 * sin(run * 2) * st + d['breath'] - 9 * cr - 2 * hit - 31 * fall; pit = .16 * sin(run) * st - .3 * hit + .2 * cr; at = lambda x, h, z: (x, max(2, b + h * cos(pit) - z * sin(pit)), z * cos(pit) + h * sin(pit) + 12 * hit - 6 * cr)
    for i, (s, z, back) in enumerate(((1, 21, 0), (-1, 21, 0), (1, -23, 1), (-1, -23, 1))):
        ph = run + (0, .5, pi, pi + .5)[i]; sw = 16 * cos(ph) * st + (17 if not back else -13) * hit + (-7 if not back else 5) * cr + 12 * fall * (1 if not back else -1); rt = at(s * 6.5, 0, z); ft = (s * (7 + 6 * fall), 2.6 + 9 * max(0, sin(ph)) * st, rt[2] + sw + (4 if not back else -5)); kn = (s * 8.5, rt[1] * .54 + ft[1] * .4, (rt[2] + ft[2]) * .5 + (-5 if not back else 6)); hk = add(mix(kn, ft, .55), (0, 1, -6 if back else -1))
        R.cap(rt, kn, 6.2 if back else 5.2, 3.1, y, 10 + i * 3, 'sombra', .2); R.cap(kn, hk, 2.9, 2., y, 11 + i * 3, 'sombra', .3); R.cap(hk, ft, 2., 1.8, y, 11 + i * 3, 'marmol', .3); R.cap(ft, add(ft, (0, -.6, 4.6)), 2.5, 1.4, y, 12 + i * 3, 'marmol', .5); R.ell(mix(hk, ft, .2), (2.6, 1.2, 2.6), y, 12 + i * 3, 'oro', .8)
    tube(R, y, [at(0, 0, -26), at(0, 4, -14), at(0, 3, 0), at(0, 1, 13), at(0, 3, 24)], (6.6, 7.2, 7.6, 10.4, 8.6), 3, 'sombra', .1); R.ell(at(0, -4, 15), (7.4, 9, 9.6), y, 3, 'sombra', .1)
    for i in range(6): z = -4 + i * 4.4; tube(R, y, [at(-8.6, 3, z), at(0, 11.4, z - 1), at(8.6, 3, z)], (.9, 1., .9), 5, 'marmol', 1.6)      # costillas por fuera
    nk = at(0, 7, 27); hd = add(at(0, 27 - 17 * hit - 6 * cr, 43 + 7 * hit), (0, 0, 0)); tube(R, y, [nk, mix(nk, add(hd, (0, 0, -6)), .55), add(hd, (0, 0, -5))], (7.4, 5.2, 4.6), 20, 'sombra', .2)
    R.ell(hd, (5.2, 5.4, 6.4), y, 30, 'sombra', .3); tube(R, y, [add(hd, (0, 1.6, 1)), add(hd, (0, .4, 9)), add(hd, (0, -1.6, 18))], (5, 3.4, 1.7), 31, 'marmol', .8); op = 1 + 5 * max(cr * .7, hit); tube(R, y, [add(hd, (0, -3, 2)), add(hd, (0, -4 - op * .6, 9)), add(hd, (0, -3.4 - op, 15))], (2.9, 2.1, .9), 32, 'marmol', .3)
    tube(R, y, [add(hd, (0, 5.6, 1)), add(hd, (0, 2, 15))], (1, .7), 33, 'oro', 2.)
    for s in (-1, 1):
        R.ell(add(hd, (s * 3.5, 2.2, 5.6)), (1.5, 1., 1.7), y, 34, 'brasa', 2.6); spike(R, y, add(hd, (s * 3.6, 4, -3)), add(hd, (s * 7, 18, -9)), 2.7, 35, 'sombra', .5); spike(R, y, add(hd, (s * 3.8, 5, -1)), add(hd, (s * 6.6, 14, -6)), 1.4, 36, 'tinta' if 0 else 'oro', .9)
    o = mix(nk, hd, .25); ring(R, y, add(o, (0, 7, -5)), 19, (1., -.25), 40, 'oro', 1.9, arc=TAU * .74, start=pi * .76); ring(R, y, add(o, (0, 7, -5)), 15.4, (1., -.25), 41, 'marmol', 1., arc=TAU * .7, start=pi * .8)      # media luna a la espalda
    for i in range(9): u_ = i / 8; r0 = at(0, 9 - 5 * u_, 22 - 48 * u_); w = 2.5 * sin(a * (1 + st) - i); tube(R, y, [r0, add(r0, (w * .4, 9, -5)), add(r0, (w, 15 - 5 * u_ + 4 * cr, -13 - 5 * st))], (3.2, 2.6, .4), 45 + i % 2, 'azul' if i % 2 else 'sombra', .6)
    tl = at(0, 3, -29); tube(R, y, [tl, add(tl, (3 * sin(a), 7, -11)), add(tl, (6 * sin(a - .6), 4 + 7 * cr, -23)), add(tl, (9 * sin(a - 1.2), 11 + 9 * cr, -35))], (3.1, 2.7, 3.2, .5), 50, 'azul', .4)


def gnomon_guard(R, y, clip, u):
    """Centinela del Gnomon: guardia de mármol. Por escudo, un reloj de sol entero; por lanza, su aguja."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += .3 * hit - .25 * cr; dy = -2 * cr - 6 * hit - 25 * fall + .7 * d['breath'] + 1.3 * abs(sin(a)) * st; ln = 12 * hit - 6 * cr + 12 * fall; hip = (0, 48 + dy, 0); c = (0, 76 + dy, ln * .8); w = (.15, -.6 * st - .6 * hit)
    legs(R, y, hip, a, st, (13 * hit + 3, -11 * hit - 5), ('sombra', 'marmol', 'oro'), 8, 1.12); cloak(R, y, c, a, 4, 38, 'azul', w, x0=-19, n=8)
    for i in range(11): t = -.35 + i / 10 * (pi + .7); p = add(hip, (10.5 * cos(t), 3, 9 * sin(t))); e = add(hip, (14 * cos(t), -19 - 4 * (i % 2), 12 * sin(t) + w[1] * 4)); R.cap(p, e, 3.8, 3.2, y, 30 + i % 2, 'marmol' if i % 2 else 'azul', .5); R.cap(add(e, (-2.4, 0, 1)), add(e, (2.4, 0, 1)), 1., 1., y, 33, 'oro', 2.4)
    R.cap(add(hip, (0, 5, 0)), add(c, (0, -7, 0)), 8.6, 10.6, y, 4, 'sombra', .1); R.ell(add(c, (0, 1, 0)), (16, 11.6, 10.6), y, 3, 'marmol', .5); R.ell(add(c, (0, -.5, 8)), (7.4, 7, 4), y, 60, 'marmol', 1.1); [spike(R, y, add(c, (0, 1, 11)), add(c, (9.5 * cos(t), 1 + 9.5 * sin(t), 10)), 1.1, 62, 'oro', 1.6) for t in np.linspace(.3, pi - .3, 6)]; R.ell(add(c, (0, .6, 12)), (3, 3, 1.6), y, 63, 'brasa', 2.4); R.ell(add(hip, (0, 4, 0)), (11, 2.8, 9.4), y, 50, 'oro', .8)
    hd = add(c, (0, 27 - 3 * hit - 5 * fall, 4 + ln * .2)); R.cap(add(c, (0, 8, 1)), hd, 4.6, 4, y, 15, 'sombra', .1); helm(R, y, hd, 'marmol', 'oro', 'brasa')
    for t in np.linspace(.15, pi - .15, 11): needle(R, y, add(hd, (7 * cos(t), 6 + 7 * sin(t), -3)), add(hd, ((17 + 5 * (abs(t - pi / 2) < .9)) * cos(t), 6 + 20 * sin(t), -6)), 1.7, 120, 'oro', -.1)      # medio sol por cresta
    ring(R, y, add(hd, (0, 6, -4)), 11, (1., 0), 121, 'marmol', 1.5, arc=pi, start=0); plates(R, y, c, 'marmol', 'oro', 1.1)
    rh = arm(R, y, c, reach(1, (24, 58, 13), (25, 88, -13), (13, 72, 34), cr, hit, dy), 1, 'sombra', 'marmol', part=70, r=1.25); way = unit(L(L((.12, .95, .2), (.0, .3, .95), cr), (-.1, -.1, 1.), min(hit, 1.))); q = lambda v: tuple(np.array(rh) + way * v)
    R.cap(q(-32), q(38), 1.9, 1.9, y, 90, 'sombra', .8); needle(R, y, q(36), q(66), 3.7, 91, 'oro', .9); R.ell(q(37), (4.4, 4.4, 4.4), y, 92, 'marmol', .8); R.ell(q(-32), (2.8, 2.8, 2.8), y, 92, 'oro', .8)
    lh = arm(R, y, c, reach(-1, (19, 57, 19), (15, 64, 23), (27, 62, 5), cr, hit, dy), -1, 'sombra', 'marmol', part=78, r=1.25); o = add(lh, (-1, 1, 5)); nrm = unit((-.28, .05, 1.)); ux = unit(np.cross((0, 1., 0), nrm)); uy = np.cross(nrm, ux); P = lambda r, t, z=0.: tuple(np.array(o) + ux * r * cos(t) + uy * r * sin(t) + nrm * z)      # el reloj de sol
    R.ell(o, (20, 21, 5), y, 200, 'marmol', .5); [tube(R, y, [P(r, t, 3.4) for t in np.linspace(0, TAU, 25)], [wd] * 25, 201, m, 1.4) for r, wd, m in ((20, 1.8, 'oro'), (12.5, .9, 'azul'))]
    for i in range(12): t = i * TAU / 12; R.cap(P(14.6, t, 5), P(17.4, t, 4.6), 1. if i % 3 else 1.5, .9, y, 202, 'azul' if i % 3 else 'brasa', 2.4)
    R.cap(P(-7, pi / 2, 5.4), P(14, pi / 2 - .5 + .3 * sin(a * .5), 6), 1.8, .5, y, 203, 'oro', 3.); R.ell(P(0, 0, 6), (3.3, 3.3, 2.4), y, 204, 'brasa', 2.8)


def dawnless_lamplighter(R, y, clip, u):
    """Farolero sin Alba: flaco y altísimo, un abrigo de siete esclavinas y una pértiga con el sol negro dentro."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 4 * cr - 6 * hit - 29 * fall + d['breath'] + 1.4 * abs(sin(a)) * st; ln = 7 + 11 * hit - 9 * cr + 12 * fall; hip = (0, 52 + dy, 0); c = (0, 82 + dy, ln * .9); w = (.35 + .2 * sin(a), -.5 * st - .5 * hit)
    gown(R, y, hip, a, 12 + 3 * hit, ('sangre', 'luto'), 3, 15, .95, 'oro', (w[0], w[1] * .6), waist=8.5, lift=5); cloak(R, y, c, a, 7, 34, 'luto', w, x0=-17, n=8, torn=10, hem=None)
    R.cap(add(hip, (0, 4, 0)), add(c, (0, -6, 0)), 7.4, 9, y, 4, 'sangre', .2); R.ell(c, (13, 10, 9), y, 3, 'sangre', .3)
    for k in range(5): R.ell(add(c, (0, -4 - k * 6.4, 9.4 - k * .4)), (1.4, 1.4, 1.1), y, 66, 'oro', 2.4)
    for j in range(3):                                                          # esclavinas, una sobre otra
        for i in range(15): g = -2.8 + i / 14 * 5.6; r = 9 + j * 3.2; p = add(c, (r * sin(g), 12 - j * 4, r * .7 * cos(g) - 1)); R.cap(p, add(p, (4.4 * sin(g), -6.4 - 1.6 * (i % 2), 3.4 * cos(g))), 3.3, 1.5, y, 134 - j, ('luto', 'sangre', 'luto')[j], 1.2 - .3 * j)
    hd = add(c, (1.5 * sin(a) * st, 27 - 4 * hit - 6 * fall, 6 + ln * .2)); R.cap(add(c, (0, 9, 1)), hd, 3.4, 3.2, y, 15, 'hueco', .1); R.ell(hd, (6.6, 8.6, 7), y, 100, 'hueco', .9)
    for s in (-1, 1): R.ell(add(hd, (s * 2.7, .6, 6.8)), (1.5, 1., .9), y, 106, 'brasa', 3.6); tube(R, y, [add(hd, v) for v in ((s * 6.4, 4, 0), (s * 8, -6, 1), (s * 9 + 2 * sin(a), -19, 3))], (2.1, 2.1, .5), 108, 'nieve', .4)
    for i in range(24): t = i / 24 * TAU; rr = 14.6 + 1.2 * cos(2 * t); R.cap(add(hd, (5 * cos(t), 6.6, 5 * sin(t))), add(hd, (rr * cos(t), 5.4 - 1.6 * abs(sin(t)), rr * sin(t))), 2, 1.3, y, 118, 'luto', 1.2)
    R.ell(add(hd, (0, 11, 0)), (6.8, 7.8, 6.6), y, 120, 'luto', 1.3); R.ell(add(hd, (0, 7.6, 0)), (7.3, 1.5, 7.1), y, 121, 'oro', 1.9); ring(R, y, add(hd, (0, 28, -2)), 9.4, (1., 0), 122, 'oro', 1.9, arc=TAU * .72, start=pi * .78)      # la luna en el sombrero
    lh = arm(R, y, c, reach(-1, (17, 62, 14), (25, 74, 15), (21, 56, 16), cr, hit, dy), -1, 'sangre', 'hueco', part=78); [tube(R, y, [add(lh, (0, 0, 0)), add(lh, (-2 + j * 2, -9, 2)), add(lh, (-3 + j * 3 + sin(a), -14 - j * 2, 2))], (.7, .7, .7), 84, 'oro', 1.) for j in range(3)]
    rh = arm(R, y, c, reach(1, (21, 66, 15), (22, 92, 2), (15, 64, 30), cr, hit, dy), 1, 'sangre', 'hueco', part=70); way = unit(L(L((.2, .97, .05), (.25, .9, -.35), cr), (-.05, .35, .94), min(hit, 1.))); q = lambda v: tuple(np.array(rh) + way * v)
    low = -min(62, rh[1] / max(.3, way[1]) - 2) if way[1] > .3 else -34; R.cap(q(low), q(44), 1.6, 1.6, y, 90, 'oro2', .9); [R.ell(q(v), (2.3, 2.3, 2.3), y, 91, 'oro', 1.) for v in (-16, 16, 44)]
    top = np.array(q(44)); fw = unit((.55, 0, .85)); hk = [tuple(top + fw * x + np.array((0, h, 0))) for x, h in ((0, 0), (4, 8), (11, 11), (17, 7), (18, 1))]; tube(R, y, hk, (1.6, 1.7, 1.7, 1.5, 1.2), 92, 'oro', .9); o = add(hk[-1], (1.5 * sin(a), -14, 0)); tube(R, y, [hk[-1], add(o, (0, 9, 0))], (.8, .8), 93, 'oro', .5)
    R.ell(add(o, (0, 8.6, 0)), (5.6, 2.2, 5.6), y, 94, 'oro', .9); R.ell(add(o, (0, -8.4, 0)), (5.2, 1.8, 5.2), y, 94, 'oro', .9); R.ell(o, (5.4 + 1.4 * cr, 7 + 1.4 * cr, 5.4 + 1.4 * cr), y, 95, 'brasa', 1.2); R.ell(add(o, (0, 0, 2.6)), (3.1, 3.5, 3.4), y, 96, 'hueco', 2.6); [R.cap(add(o, (6 * cos(t), 8, 6 * sin(t))), add(o, (6 * cos(t), -8, 6 * sin(t))), .8, .8, y, 97, 'oro2', .8) for t in np.linspace(.4, TAU + .4, 6)[:-1]]


def blind_astronomer(R, y, clip, u):
    """Astrónomo Ciego: flota entre los aros de su esfera. Venda de oro, barba hasta la cintura y un manto con las estrellas que ya no ve."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 11 + 2.5 * sin(a) + 8 * cr - 5 * hit - 38 * fall; ln = 7 * hit - 4 * cr + 12 * fall; hip = (0, 47 + dy, 0); c = (0, 74 + dy, ln * .8); w = (.2 * sin(a), -.5 * st - .5 * hit); o = add(c, (0, 4, 0)); big = 36 + 7 * cr - 5 * fall
    for k, (tl, m, sp) in enumerate((((.34, .94), 'oro', 1.), ((.86, -.5), 'oro2', -1.))):
        ring(R, y, o, big + 4 * k, tl, 240 + k, m, 1.5, turn=0); t = a * .25 * sp + k * 2; p = add(o, ((big + 4 * k) * cos(t), (big + 4 * k) * tl[0] * sin(t), (big + 4 * k) * tl[1] * sin(t))); R.ell(p, (4.2, 4.2, 4.2), y, 244, ('brasa', 'azul')[k], .9); t += 2.6; p = add(o, ((big + 4 * k) * cos(t), (big + 4 * k) * tl[0] * sin(t), (big + 4 * k) * tl[1] * sin(t))); R.ell(p, (2.6, 2.6, 2.6), y, 245, 'marmol', .9)
    gown(R, y, hip, a, 14 + 3 * cr, ('azul', 'sombra'), max(3, hip[1] - 47), 15, 1., 'oro', (w[0], w[1]), waist=8.5, lift=-3 if 0 else 6); cloak(R, y, c, a, max(3, dy + 1), 36, 'sombra', w, x0=-18, n=8, torn=8)
    for i in range(12): g = i * 2.4; R.ell(add(hip, (12 * sin(g), -6 - 3 * i, 11 + .25 * i * 1.2 * cos(g))), (1., 1., .8), y, 38, 'nieve' if i % 3 else 'brasa', 3.4)
    R.cap(add(hip, (0, 4, 0)), add(c, (0, -6, 0)), 7.2, 9, y, 4, 'azul', .2); R.ell(add(c, (0, 1, 0)), (13.6, 10.4, 9.2), y, 3, 'azul', .3); R.ell(add(hip, (0, 4, 0)), (9.6, 2.4, 8.2), y, 50, 'oro', .8)
    hd = add(c, (0, 28 - 3 * hit - 5 * fall, 4)); R.cap(add(c, (0, 9, 1)), hd, 3.4, 3, y, 15, 'marmol', .2); R.ell(hd, (6.8, 8.8, 7.2), y, 1, 'marmol', .5); R.ell(add(hd, (0, -1.4, 7)), (1.5, 2.9, 1.8), y, 2, 'marmol', 1.2); tube(R, y, [add(hd, v) for v in ((-7.4, 2, 0), (-5, 1.6, 5.6), (0, 1.4, 7.6), (5, 1.6, 5.6), (7.4, 2, 0))], (2, 2.3, 2.3, 2.3, 2), 105, 'oro', 1.6); [tube(R, y, [add(hd, (6.6, 2, -3)), add(hd, (10 + j * 2, -4, -8)), add(hd, (12 + 3 * sin(a + j), -15, -13))], (1.3, 1.9, .5), 104, 'oro', .4) for j in range(2)]
    R.ell(add(hd, (0, 5.6, -1.6)), (7.8, 6.2, 7.2), y, 101, 'azul', .6); tube(R, y, [add(hd, (0, 9, -2)), add(hd, (0, 20, -6)), add(hd, (2 * sin(a), 27, -15))], (6, 3.6, .6), 101, 'azul', .6); R.ell(add(hd, (0, 4.4, -.6)), (8, 1.5, 7.8), y, 102, 'oro', 1.5)
    for j in range(7): u_ = j / 6 * 2 - 1; tube(R, y, [add(hd, v) for v in ((u_ * 4.6, -5, 5), (u_ * 6 + sin(a - j), -17, 9), (u_ * 3.4 + 2 * sin(a - .6 - j * .4), -33 + 6 * abs(u_), 10))], (2.5, 2.7, .5), 110 + j % 2, 'nieve', 1.4 - .3 * (j % 2))
    collar(R, y, c, 'marmol', 12, 15, 11)
    for i, s in enumerate((1, -1)):
        h = arm(R, y, c, reach(s, (26, 66, 15), (31, 98, 3), (20, 70, 29), cr, hit, dy), s, 'azul', 'marmol', part=70 + i * 8); [tube(R, y, [add(h, (-s * 3, 1, -2)), add(h, (-s * (3 + j), -12, -5)), add(h, (-s * (5 + 2 * j) + 2 * sin(a + j), -25 - 3 * j, -8))], (3.2, 4, .8), 88 + i * 4 + j % 2, 'azul' if j % 2 else 'sombra', .2) for j in range(3)]; R.ell(add(h, (s * 1, 9, 2)), (3 + 2.4 * cr, 3 + 2.4 * cr, 3 + 2.4 * cr), y, 96, 'brasa' if s > 0 else 'nieve', 2.2)


# ------------------------------------------------------------------------------------------------ Pantanos de Éter Negro

def reed_heron(R, y, clip, u):
    """Garza de Juncal: se queda quieta entre los juncos y nadie la ve hasta que baja el pico. Capa de plumas, máscara de hueso."""
    d, a, st, cr, hit, fall = start(R, clip, u); b = 55 + 2 * sin(a * 2) * st + d['breath'] - 9 * cr - 9 * hit - 43 * fall; c = (0, b, 7 * hit - 4 * cr)
    for i, s in enumerate((1, -1)): ph = a + (0 if s > 0 else pi); f = (s * (6 + 7 * fall), 1.4 + 12 * max(0, sin(ph)) * st, 12 * cos(ph) * st + 3 + 7 * hit * s); k = (s * 6.5, b * .47 + 4 * max(0, sin(ph)) * st, f[2] * .5 - 9); R.cap(add(c, (s * 5, -5, -2)), k, 3.3, 1.9, y, 7 + i, 'agua', .1); R.ell(k, (2.6, 2.6, 2.6), y, 9 + i, 'limo', .5); R.cap(k, f, 1.8, 1.4, y, 9 + i, 'madera', .5); [needle(R, y, f, add(f, (v * 5, -.6, 7 - 1.4 * abs(v))), 1.2, 11, 'madera', .6) for v in (-1, 0, 1)]
    R.ell(add(c, (0, 0, -3)), (11, 11, 16), y, 3, 'limo', .1); R.ell(add(c, (0, 1, 7)), (8.6, 9.4, 8.6), y, 3, 'agua', .3); op = .25 + .1 * st * abs(sin(a)) + .95 * cr + .35 * hit
    for s in (-1, 1):
        for j in range(3):
            for i in range(7): v = i / 6; root = add(c, (s * 9, 6 - j * 3, 6 - v * 13)); R.cap(root, add(root, (s * (7 + 30 * op * (1 - .2 * j)) * (.6 + .5 * v), -8 - 7 * j + 30 * op * (1 - .35 * j) - 5 * v, -11 - 15 * v)), 3.3, .9, y, 20 + j * 2 + i % 2 + 8 * (s > 0), ('limo', 'agua', 'azul')[(i + j) % 3], .6 - .3 * j)
    for i in range(7): u_ = (i - 3) / 3; tube(R, y, [add(c, (u_ * 7, 2, -14)), add(c, (u_ * 10 + 2 * sin(a - i), -11, -27)), add(c, (u_ * 12 + 3 * sin(a - i), -24, -33))], (3, 2.9, .5), 40 + i % 2, 'agua' if i % 2 else 'limo', .2)
    for i in range(9): g = -1.2 + i * .3; R.cap(add(c, (8 * sin(g), 4, 9 + 5 * cos(g))), add(c, (10 * sin(g), -13 - 3 * (i % 2), 9 + 4 * cos(g))), 2.3, .5, y, 44 + i % 2, 'palida', 1.)
    hd = add(c, L(L((0, 43, 13), (0, 34, -7), cr), (0, 11, 42), min(hit, 1.05))); tube(R, y, [add(c, (0, 5, 10)), add(c, L((0, 15, 23), (0, 11, 24), hit)), add(c, L((0, 29, 15), (0, 15, 31), hit)), add(hd, (0, -1, -3))], (6, 4, 3.3, 3.2), 50, 'palida', .5)
    R.ell(hd, (4.8, 5, 6), y, 60, 'limo', .5); R.ell(add(hd, (0, 1, 3)), (4.3, 4.3, 5), y, 61, 'seda', .9); needle(R, y, add(hd, (0, .4, 6)), add(hd, (0, -4 - 1 * hit, 34)), 2.6, 62, 'seda', 1.); needle(R, y, add(hd, (0, -1.6, 6)), add(hd, (0, -6 - 5 * cr, 30)), 1.6, 63, 'madera', .4)
    for s in (-1, 1): R.ell(add(hd, (s * 3.3, 1.8, 5.4)), (1.5, 1.5, 1.5), y, 64, 'tinta', 2.8)
    for i in range(5): u_ = (i - 2) / 2; tube(R, y, [add(hd, (u_ * 2.4, 4, -1)), add(hd, (u_ * 6, 11 + 3 * cr, -9)), add(hd, (u_ * 9 + 2 * sin(a - i), 9 + 11 * cr, -21))], (1.5, 1.6, .4), 66 + i % 2, 'tinta' if i == 2 else 'limo', .5)
    ring(R, y, add(c, (0, 11, 15)), 6, (.25, .97), 70, 'oro2', 1.3); R.ell(add(c, (0, 5, 23)), (2.6, 3, 2.6), y, 71, 'oro', 1.3)


def wax_drowned(R, y, clip, u):
    """Ahogada de Cera: vino a pedir un nombre y se quedó velando. El traje chorrea, la cera le ha cubierto media cara y sigue encendida."""
    d, a, st, cr, hit, fall = start(R, clip, u); sway = 2.5 * sin(a); dy = -3 - 2 * cr - 5 * hit - 27 * fall + .8 * d['breath']; ln = 9 + 11 * hit - 11 * cr + 11 * fall; hip = (sway * .4, 46 + dy, 0); c = (sway, 73 + dy, ln * .9); w = (.15 * sin(a), -.7 * st - .4 * hit)
    gown(R, y, hip, a, 16 + 4 * hit, ('agua', 'limo'), 2.2, 15, 1., None, (w[0], w[1]), waist=8.6)
    for i in range(17): t = i / 17 * TAU; R.ell((hip[0] + 23 * cos(t) + w[0] * 9, 1.6, 21 * sin(t) + w[1] * 8), (5.6, 1.7, 5.2), y, 36, 'cera', .2)      # charco
    for i in range(6): g = -1. + i * .4; p = (hip[0] + 21 * sin(g), 2.4, 20 * cos(g) + w[1] * 6); (candle(R, y, p, a + i, 4 + 3 * (i % 3), 1.5, 160) if i % 2 == 0 else None)
    bodice(R, y, hip, c, 'limo', 'tinta', 'cera'); hd = add(c, (-sway * .5 + 1.5, 28 - 3 * hit - 6 * fall, 4 + ln * .2)); head(R, y, hd, 'dama', add(c, (0, 9, 1)), 'palida')
    R.ell(add(hd, (0, 4.4, -2)), (8, 7.4, 7), y, 101, 'cera', .5)
    for j in range(9): u_ = j / 8 * 2 - 1; Lg = 14 + 9 * ((j * 5) % 3); tube(R, y, [add(hd, v) for v in ((u_ * 6.4, 6, 1.5 - 2 * abs(u_)), (u_ * 9.4, -3, -1), (u_ * 10.6, -Lg, -3))], (2.9, 2.5, .9), 110 + j % 2, 'cera', .6 - .3 * (j % 2))
    R.cap(add(hd, (5.4, 6, 3)), add(hd, (6.4, -7, 5.4)), 2.5, .7, y, 112, 'cera', 1.9)
    for i, (x, z, t_) in enumerate(((-5, -1, 7), (0, 0, 14), (4.6, -2, 9), (1, -5, 6))): candle(R, y, add(hd, (x, 9 - abs(x) * .4, z)), a + i, t_, 1.9, 150, 1 + .6 * cr)
    for s in (-1, 1):
        for i in range(5): p = add(c, (s * (8 + i * 2.6), 11 - i * 1.5, 4 - i)); R.cap(p, add(p, (s * 2, -9 - 5 * (i % 2), 2)), 3.1, .8, y, 131 + i % 2, 'cera', .9)
        candle(R, y, add(c, (s * 15, 10, -1)), a + s, 5 + 2 * s, 1.7, 156, 1 + .5 * cr)
    for i, s in enumerate((1, -1)): h = arm(R, y, c, reach(s, (19, 40, 19), (26, 92, 4), (11, 56, 38), cr, hit, dy), s, 'limo', 'palida', 'cera', part=70 + i * 8); [R.cap(add(h, (v * 1.6, 0, 1)), add(h, (v * 1.8, -7 - 3 * (v == 0), 1)), 1.1, .3, y, 90 + i, 'cera', .9) for v in (-1, 0, 1)]


def ferryman(R, y, clip, u):
    """Barquero sin Orilla: cobra un nombre por pasar y no hay otra orilla. Una proa por espalda, una guadaña de remo, un farol rosa."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += .35 * hit - .3 * cr; dy = 2 - 2 * cr - 7 * hit - 29 * fall + d['breath'] + 1.3 * abs(sin(a)) * st; ln = 12 + 12 * hit - 10 * cr + 12 * fall; hip = (0, 52 + dy, 0); c = (0, 83 + dy, ln * .9); w = (.15, -.5 * st - .5 * hit)
    gown(R, y, hip, a, 18, ('limo', 'agua'), 2.4, 17, 1., None, w, waist=11, lift=4); cloak(R, y, c, a, 4, 44, 'sombra', w, x0=-22, n=9, torn=10, hem=None)
    for s in (-1, 1):                                                           # costillas de barca que le salen de la espalda y se juntan en la proa
        for i in range(5): v = i / 4; tube(R, y, [add(c, (0, -14 + 15 * i, -13 - 3 * v)), add(c, (s * (23 - 8 * v), -9 + 16 * i, -12)), add(c, (s * (28 - 15 * v), 2 + 16 * i, -4 + 4 * v))], (2.1, 2.1, 1.1), 24 + (s > 0), 'madera', -.8)
        tube(R, y, [add(c, v) for v in ((s * 16, -27, -14), (s * 28, 2, -9), (s * 25, 31, -8), (s * 11, 55, -6), (0, 74, 5))], (2.6, 3, 2.8, 2.4, 1.6), 27, 'madera', -.5)
    tube(R, y, [add(c, v) for v in ((0, -18, -15), (0, 25, -19), (0, 55, -13), (0, 75, 5), (0, 71, 14))], (3, 3.4, 3, 2.6, 1.2), 28, 'madera', -.7)
    R.cap(add(hip, (0, 4, 0)), add(c, (0, -6, 0)), 10.6, 12.6, y, 4, 'limo', .2); R.ell(c, (18, 12.4, 11.6), y, 3, 'limo', .3); [tube(R, y, [add(c, (-15 + 3 * k, 8 - k * 9, 8)), add(c, (0, 1 - k * 9, 12.4)), add(c, (15 - 3 * k, 8 - k * 9, 8))], (1.3, 1.4, 1.3), 64, 'madera', 1.8) for k in range(3)]
    for i in range(6): p = add(hip, (-12 + i * 4.8, 1 - 3 * (i % 2), 11)); R.cap(p, add(p, (0, -7, 1.6)), 2.6, 2.3, y, 66, 'madera', 1.4); R.cap(add(p, (-1, -4, 3.6)), add(p, (1, -5.4, 3.6)), .7, .7, y, 67, 'tinta', 2.8)      # los nombres cobrados
    hd = add(c, (0, 25 - 4 * hit - 6 * fall, 11 + ln * .15)); hood(R, y, hd, 'sombra', a, (0, 12, -13), 'tinta', 1.12); R.ell(add(hd, (0, -1, 6)), (4.4, 6.6, 4), y, 104, 'palida', 1.5); [R.ell(add(hd, (s * 1.9, .8, 9.4)), (1.3, 1.5, 1.2), y, 105, 'hueco', 3.) for s in (-1, 1)]; [R.ell(add(hd, (s * 1.9, .8, 10.6)), (.75, .75, .7), y, 106, 'tinta', 4.) for s in (-1, 1)]; R.cap(add(hd, (0, -5.6, 9.2)), add(hd, (0, -18, 8)), 2.8, .6, y, 107, 'palida', 1.4)
    rh = arm(R, y, c, reach(1, (26, 62, 17), (19, 97, -5), (10, 62, 37), cr, hit, dy), 1, 'limo', 'palida', 'madera', part=70, r=1.3); way = unit(L(L((.18, .97, .1), (.35, .8, -.5), cr), (-.35, .15, .92), min(hit, 1))); q = lambda v, k=0.: tuple(np.array(rh) + way * v + sd * k); sd = unit(np.cross(way, (0, 1., .3) if abs(way[1]) < .8 else (.3, 0, 1.)))
    low = -min(60, rh[1] / max(.3, way[1]) - 2) if way[1] > .3 else -36; R.cap(q(low), q(48), 2, 2, y, 90, 'madera', .9); [R.ell(q(v), (2.8, 2.8, 2.8), y, 91, 'oro2', 1.) for v in (-20, 22, 47)]; pts = [q(48 + 9 * sin(t * 1.9), 36 * t ** 1.1) for t in np.linspace(0, 1, 10)]; tube(R, y, pts, [4.2 - .36 * i for i in range(10)], 92, 'acero', .8); tube(R, y, [add(p, (0, -1.6, .6)) for p in pts], [1.1] * 9 + [.3], 93, 'tinta', 1.5)
    lh = arm(R, y, c, reach(-1, (26, 74, 17), (29, 88, 13), (29, 66, 7), cr, hit, dy), -1, 'limo', 'palida', 'madera', part=78, r=1.3); o = add(lh, (1.5 * sin(a), -17, 1)); tube(R, y, [lh, add(o, (0, 8, 0))], (.9, .9), 95, 'oro2', 1.); R.ell(add(o, (0, 7, 0)), (5.4, 2, 5.4), y, 96, 'madera', 1.); R.ell(add(o, (0, -6.6, 0)), (5, 1.6, 5), y, 96, 'madera', 1.); R.ell(o, (4.8, 6, 4.8), y, 97, 'tinta', 1.8)


def name_choir(R, y, clip, u):
    """Coro de Nombres: tres veladas en una sola túnica que cantan lo que se hundió. Las tablillas giran a su alrededor."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 13 + 2.5 * sin(a) + 7 * cr - 5 * hit - 40 * fall; ln = 6 * hit + 10 * fall; hip = (0, 44 + dy, 0); c = (0, 70 + dy, ln * .7); w = (.15 * sin(a), -.5 * st)
    for i in range(15): t = (i + .5) / 15 * TAU; p = add(hip, (11 * cos(t), 5, 8 * sin(t))); m = add(hip, (16 * cos(t), -19, 12 * sin(t))); e = (17 * cos(t) + 4 * sin(a - i), max(2, hip[1] - 44 - 8 * (i % 3)), 14 * sin(t) + w[1] * 14); R.cap(p, m, 4, 4.6, y, 30 + i % 2, 'limo' if i % 2 else 'sombra', .2); R.cap(m, e, 4.6, .6, y, 30 + i % 2, 'limo' if i % 2 else 'agua', .2)
    for k, (x, h, z, tl) in enumerate(((0, 33, 4, 0), (-17, 20, 0, .35), (17, 20, 0, -.35))):
        hd = add(c, (x * (1 - .3 * fall), h - 9 * fall + 1.5 * sin(a + k * 2), z + 3 * hit)); nk = add(c, (x * .55, 4, z - 2)); tube(R, y, [add(hip, (x * .35, 4, 0)), nk, add(hd, (0, -6, -1))], (9, 7.6, 4), 4 + k, ('limo', 'agua', 'agua')[k], .2)
        for i in range(13): g = -2.9 + i / 12 * 5.8; p = add(hd, (6.6 * sin(g), 4, 6 * cos(g) - 2)); R.cap(p, add(p, (6 * sin(g) + 1.5 * sin(a - i), -25 - 5 * (i % 2), 4 * cos(g) - 3)), 3.2, .8, y, 110 + k * 3 + i % 2, 'palida' if i % 2 else 'agua', -.5)
        if k == 0: head(R, y, hd, 'dama', nk, 'palida')
        else:
            R.ell(hd, (6.2, 7.8, 6.4), y, 20 + k, 'palida', .5); [R.cap(add(hd, (s * 1.3, .8, 6)), add(hd, (s * 4, 1.6 + tl * s, 5)), .8, .7, y, 24, 'hueco', 2.8) for s in (-1, 1)]
            R.ell(add(hd, (0, -4.4, 5)), (1.6, 1.6 + 2 * max(cr, hit), 1.2), y, 24, 'hueco', 2.6)
        R.ell(add(hd, (0, 4.6, -1.6)), (7.6, 6.2, 7), y, 101 + k, 'sombra', .5); [needle(R, y, add(hd, (6 * sin(g), 7 + 2 * cos(g), -2)), add(hd, (13 * sin(g), 10 + 10 * cos(g), -5)), 1.1, 122, 'oro2', .6) for g in np.linspace(-1.1, 1.1, 5 if k == 0 else 3)]
    o = add(c, (0, 11, 0)); big = 37 + 9 * cr + 5 * hit
    for i in range(7): t = i / 7 * TAU + a * (1 / 7 if 1 else 0); p = add(o, (big * cos(t), 13 * sin(t) * .6 + 3 * sin(a + i), big * .8 * sin(t))); k = 1 - .25 * fall; R.cap(add(p, (0, 4.6 * k, 0)), add(p, (0, -4.6 * k, 0)), 4., 3.5, y, 200 + i, 'madera', .7); [R.cap(add(p, (-1.9, 3 - q * 2.8, 3.6)), add(p, (1.9 - q % 2, 3 - q * 2.8, 3.6)), .65, .65, y, 210, 'tinta', 3.) for q in range(3)]
    for i, s in enumerate((1, -1)): arm(R, y, add(c, (0, 4, 2)), reach(s, (6, 62, 17), (27, 84, 15), (22, 62, 28), cr, hit, dy), s, 'limo', 'palida', 'oro2', part=70 + i * 8)


# ------------------------------------------------------------------------------------------------ Cumbres Escarchadas

def sack(R, y, hd, part, tilt=0., red=1.):
    R.ell(hd, (7., 8.8, 7.2), y, part, 'reo', .5); R.cap(add(hd, (tilt * 3, 7, -1)), add(hd, (tilt * 6, 13, -3)), 3, 1, y, part, 'reo', .4); R.ell(add(hd, (0, -7.4, 0)), (5.6, 1.9, 5.6), y, part + 1, 'hilo2', 1.2)
    for s in (-1, 1): R.ell(add(hd, (s * 2.8, 1.4 + tilt * s, 6.2)), (1.7, 2., 1.2), y, part + 2, 'hueco', 2.2); R.ell(add(hd, (s * 2.8, 1.2 + tilt * s, 7.2)), (.7, .7, .6), y, part + 3, 'hilo', 3.8)
    R.cap(add(hd, (-3.6, -3.6, 6.4)), add(hd, (3.6, -3.2 + tilt, 6.4)), .55, .55, y, part + 2, 'hilo', 2.6); [R.cap(add(hd, (x, -4.8, 6.6)), add(hd, (x + .4, -2.2, 6.6)), .5, .5, y, part + 2, 'hilo2', 2.8) for x in (-2.6, -.4, 1.8)]


def bound_ones(R, y, clip, u):
    """Los Cosidos: dos presos en un solo uniforme. Uno anda y el otro, a su espalda, alarga los brazos por encima."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = -4 - 4 * cr - 7 * hit - 26 * fall + d['breath'] + 2 * abs(sin(a)) * st; ln = 15 + 13 * hit - 13 * cr + 9 * fall; hip = (0, 46 + dy, 0); c = (2 * sin(a) * st, 71 + dy, ln)
    legs(R, y, hip, a, st, (11 * hit + 4, -9 * hit - 6), ('reo', 'reo', 'hierro'), 7, .9, 3)
    for i, s in enumerate((1, -1)): ph = a + (0 if s > 0 else pi); f = (s * 7, 6 + 6 * max(0, sin(ph)) * st, 11 * cos(ph) * st + (4 if s > 0 else -6)); R.ell(f, (4.3, 2, 4.3), y, 16, 'hierro', .9); tube(R, y, [f, add(f, (s * 4, -3, -6)), add(f, (s * 5, -4.6, -15))], (1., 1, 1), 17, 'acero', .2)
    for i in range(11): t = (i + .5) / 11 * TAU; p = add(hip, (9 * cos(t), 5, 8 * sin(t))); R.cap(p, add(p, (4 * cos(t) + sin(a - i), -22 - 6 * (i % 2), 4 * sin(t) - 3 * st)), 3.8, 1.4, y, 30 + i % 2, 'reo' if i % 3 else 'sangre', .2)
    tube(R, y, [hip, mix(hip, c, .5), c], (8, 7.6, 10), 3, 'reo', .1); [tube(R, y, [add(mix(hip, c, v), (-9, 1, 2)), add(mix(hip, c, v), (0, -1, 9.6)), add(mix(hip, c, v), (9, 1, 2))], (1., 1.1, 1.), 5, 'hierro', 1.5) for v in (.2, .45, .7, .95)]
    R.ell(add(c, (0, -4, 9)), (5, 6, 3), y, 61, 'sangre', 1.); [R.cap(add(c, (-2.8 * s, 1 - j * 5, 11.4)), add(c, (2.8 * s, -2.4 - j * 5, 11.4)), .75, .75, y, 62, 'hilo', 2.6) for j in range(2) for s in (-1, 1)]
    b = add(c, (-5, 20 - 4 * fall, -11)); tube(R, y, [add(hip, (-2, 10, -7)), add(c, (-4, 4, -11)), b], (7, 8.4, 8.6), 20, 'reo', -.6); [R.cap(add(c, (-9 + j * 4, 5 + j, -4 - j)), add(c, (-5 + j * 4, 12 - j, -5 - j)), .85, .85, y, 21, 'hilo', 1.6) for j in range(5)]      # el de detrás, cosido al hombro
    sack(R, y, add(c, (3, 19 - 3 * hit, 7)), 100, .5); sack(R, y, add(b, (-4, 19 - 2 * hit - 3 * fall, 4 + 3 * hit)), 110, -.8)
    for i, s in enumerate((1, -1)): h = arm(R, y, c, reach(s, (17, 40, 24), (22, 52, 9), (13, 44, 40), cr, hit, dy), s, 'reo', 'reo', 'hierro', part=70 + i * 8, r=.95); tube(R, y, [h, add(h, (s * 2, -8, 0)), add(h, (s * 4, -19, -3))], (1, 1, 1), 95, 'acero', .3)
    for i, s in enumerate((1, -1)): arm(R, y, b, reach(s, (29, 84, 15), (31, 118, -5), (19, 69, 47), cr, hit, dy), s, 'reo', 'reo', 'hilo2', part=170 + i * 8, r=.95, pole=(s, .7, -.2))


def bell_warden(R, y, clip, u):
    """Celador de la Campana: toca a recuento y nadie falta. Una campana por yelmo, llaves de cada celda y el badajo con cadena."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += .35 * hit - .3 * cr; dy = -2 * cr - 6 * hit - 26 * fall + .8 * d['breath'] + 1.4 * abs(sin(a)) * st; ln = 7 + 12 * hit - 8 * cr + 12 * fall; hip = (0, 49 + dy, 0); c = (0, 79 + dy, ln * .85); w = (.15, -.5 * st - .5 * hit)
    legs(R, y, hip, a, st, (12 * hit + 4, -11 * hit - 5), ('sombra', 'hierro', 'acero'), 9, 1.3); cloak(R, y, c, a, 5, 46, 'sombra', w, x0=-23, n=9, torn=9, hem=None)
    for i in range(13): t = -.5 + i / 12 * (pi + 1.); p = add(hip, (12.6 * cos(t), 3, 10 * sin(t))); e = add(hip, (17 * cos(t), -27 - 5 * (i % 2), 14 * sin(t) + w[1] * 4)); R.cap(p, e, 4.2, 3, y, 30 + i % 2, 'hierro' if i % 2 else 'sangre', .5)
    R.cap(add(hip, (0, 5, 0)), add(c, (0, -7, 0)), 11, 13, y, 4, 'sombra', .1); R.ell(add(c, (0, 1, 0)), (19, 13, 12.4), y, 3, 'hierro', .4); [R.cap(add(c, (x, 7, 11 - abs(x) * .2)), add(c, (x * .7, -11, 11.4 - abs(x) * .2)), 1.2, 1.2, y, 60, 'acero', 1.4) for x in (-9, -4.5, 0, 4.5, 9)]; R.ell(add(hip, (0, 4, 0)), (13.4, 3.2, 11), y, 50, 'oro2', .8)
    for i in range(5): p = add(hip, (-14 + i * 2.6, 1, 9 + i * .6)); R.cap(p, add(p, (-1 + sin(a + i), -11 - 2 * (i % 2), 1)), .85, .85, y, 64, 'oro', 1.6); R.ell(p, (1.9, 1.9, 1.3), y, 64, 'oro', 1.7); R.cap(add(p, (-1, -10, 1)), add(p, (2, -10.5, 1)), 1, 1, y, 64, 'oro', 1.7)
    hd = add(c, (1.5 * sin(a) * st, 23 - 4 * hit - 5 * fall, 5 + ln * .2)); prof = ((-9, 13.8), (-7, 12), (-2, 10.4), (5, 9.6), (11, 8.2), (15, 5), (17, 1.4)); tube(R, y, [add(hd, (0, h, 0)) for h, _ in prof], [r for _, r in prof], 101, 'hierro', .7); [ring(R, y, add(hd, (0, h, 0)), r, (0, 1.), 102, 'oro2', 1.3) for h, r in ((-8.6, 14), (6, 9.8))]      # la campana
    R.ell(add(hd, (0, -9.6, 0)), (11.6, 2, 11.6), y, 103, 'hueco', .6); ring(R, y, add(hd, (0, 20, 0)), 4, (1., 0), 104, 'oro2', 1.4); [R.cap(add(hd, (x, 2.6, 10.4 - abs(x) * .3)), add(hd, (x, -4.6, 11.6 - abs(x) * .3)), .85, .85, y, 105, 'hueco', 2.6) for x in (-6, -3, 0, 3, 6)]; [R.ell(add(hd, (s * 3, .6, 11)), (1.6, 1.1, 1), y, 106, 'hilo', 3.4) for s in (-1, 1)]
    tube(R, y, [add(hd, v) for v in ((5, 15, 5), (7.4, 8, 7), (5.4, 3, 9.4), (9, -5, 9))], (.6, .8, .7, .5), 107, 'hilo', 2.2); [R.cap(add(c, (s * (11 + 3 * j), 13 - 2 * j, 4 - 3 * j)), add(c, (s * (14 + 4 * j), 9 - 3 * j, 7 - 3 * j)), 3.6, 1.6, y, 131, 'nieve', 1.4) for s in (-1, 1) for j in range(4)]
    plates(R, y, c, 'hierro', 'acero', 1.4, 5.); lh = arm(R, y, c, reach(-1, (26, 52, 14), (30, 64, 9), (27, 60, 2), cr, hit, dy), -1, 'sombra', 'hierro', 'acero', part=78, r=1.5); R.ell(add(lh, (0, -1, 3)), (4, 4, 4), y, 84, 'hierro', 1.)
    rh = arm(R, y, c, reach(1, (28, 57, 16), (23, 108, -11), (13, 60, 35), cr, hit, dy), 1, 'sombra', 'hierro', 'acero', part=70, r=1.5); e = add(rh, L(L((9 + 2 * sin(a), -37, 7), (17, 19, -25), cr), (-7, -38, 32), min(hit, 1))); e = (e[0], max(9, e[1]), e[2]); R.cap(add(rh, (0, -5, -2)), add(rh, (0, 9, 2)), 2.3, 2.3, y, 90, 'madera', .8); m = add(mix(rh, e, .5), (4, -5 + 9 * cr, 0)); [R.ell(mix(mix(rh, m, v), mix(m, e, v), v), (1.9, 1.9, 1.9) if k % 2 else (1.3, 2.5, 1.3), y, 91 + k % 2, 'acero', .5) for k, v in enumerate(np.linspace(.05, .95, 13))]
    R.ell(e, (9, 9, 9), y, 94, 'hierro', .8); [spike(R, y, tuple(np.array(e) + unit(v) * 6), tuple(np.array(e) + unit(v) * 16), 2.5, 95, 'acero', .6) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (.6, .6, .6), (-.6, .6, .6), (.6, -.6, .6), (-.6, -.6, .6))]


def seamstress(R, y, clip, u):
    """La Costurera: cose a los que se deshacen para que aguanten otra noche. Larguísima, sin ojos que abrir, con una aguja por dedo."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 5 + 3 * cr - 8 * hit - 31 * fall + d['breath']; ln = 9 + 13 * hit - 9 * cr + 14 * fall; hip = (0, 51 + dy, 0); c = (1.5 * sin(a), 83 + dy, ln); w = (.2 * sin(a), -.5 * st - .4 * hit)
    gown(R, y, hip, a, 15, ('sangre', 'luto'), 2.4, 17, .88, None, w, waist=7.6, lift=5); gown(R, y, add(hip, (0, 1, 0)), a, 9, ('reo', 'lino'), 19 + dy, 11, 1., None, w, part=40, waist=7.4, lift=7)      # delantal manchado
    bodice(R, y, hip, c, 'luto', 'hilo', 'hilo2'); hd = add(c, (-1.5 * sin(a) + 2.5 * cr, 29 - 4 * hit - 7 * fall, 5 + ln * .2)); head(R, y, hd, 'dama', add(c, (0, 9, 1)), 'helada'); R.ell(add(hd, (0, 4, -2.4)), (7.8, 7.2, 6.6), y, 101, 'hueco', .4)
    for i in range(11): t = i / 10 - .5; tube(R, y, [add(hd, (t * 13, 11 - 9 * t * t, -1.5)), add(hd, (t * 27, -7, -6)), add(hd, (t * 38 + w[0] * 12 + 2 * sin(a - i * .6), -37 - 6 * (i % 2), -11 + w[1] * 12))], (2.9, 3, .7), 112 + i % 2, 'luto' if i % 2 else 'sombra', -.3)
    [needle(R, y, add(hd, (5 * sin(g), 10, -3)), add(hd, (19 * sin(g), 11 + 13 * cos(g), -6)), 1., 124, 'acero', .5) for g in np.linspace(-1.1, 1.1, 5)]; collar(R, y, c, 'nieve', 10, 13, 11); hs = []
    for i, s in enumerate((1, -1)):
        h = arm(R, y, c, reach(s, (23, 49, 23), (35, 100, 9), (13, 52, 45), cr, hit, dy), s, 'luto', 'helada', 'hilo2', part=70 + i * 8, r=.9); hs.append(h); way = unit(L(L((s * .15, -1, .3), (s * .5, .8, .3), cr), (0, -.4, 1.), min(hit, 1)))
        for f in range(4): g = (f - 1.5) * .3; v = way * cos(g) + np.cross(way, unit((0, .3, 1))) * sin(g); needle(R, y, h, tuple(np.array(h) + v * 19), 1.3, 90 + i, 'acero', 1.)
    for k in range(3): p, q = add(hs[0], (0, -5 - k * 5, 3)), add(hs[1], (0, -5 - k * 5, 3)); tube(R, y, [p, add(mix(p, q, .5), (2 * sin(a + k), -7 - 4 * k + 9 * cr, 5)), q], (.75, .75, .75), 96 + k, 'hilo', 1.8)
    R.ell(add(hip, (-9, -3, 8)), (4.6, 4.6, 4.2), y, 99, 'hilo', 1.6)


def snow_lure(R, y, clip, u):
    """El Señuelo: alguien pide ayuda en la ventisca con un farol en alto. De cintura para abajo, solo hay hielo esperando."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = -13 + 1.5 * sin(a) * .6 + d['breath'] - 7 * cr + 12 * hit - 21 * fall; ln = 5 + 11 * hit - 5 * cr + 9 * fall; hip = (0, 43 + dy, 0); c = (0, 69 + dy, ln); up = .25 + .9 * hit + .35 * cr
    for i in range(19): t = i / 19 * TAU; r = 25 + 4 * sin(i * 2.1); R.ell((r * cos(t), 2.4, r * .9 * sin(t)), (7.4, 3.6, 7), y, 5, 'nieve', .2)
    for k, (r, n, h) in enumerate(((27, 11, 26), (17, 9, 38))):
        for i in range(n): t = (i + k * .5) / n * TAU; hh = h * up * (1 + .35 * sin(i * 2.7)) + 5; spike(R, y, (r * cos(t), 1, r * .9 * sin(t)), ((r + 9 * (1 - k) + 2) * cos(t), hh, (r + 7 * (1 - k)) * .9 * sin(t)), 3.9, 7 + i % 2 + 2 * k, 'hielo' if i % 3 else 'sangre', .2)
    for i in range(13): t = (i + .5) / 13 * TAU; R.cap(add(hip, (8 * cos(t), 4, 7 * sin(t))), (15 * cos(t) + sin(a - i), 4, 14 * sin(t)), 3.6, 5, y, 30 + i % 2, 'azul' if i % 2 else 'nieve', .2)
    R.cap(add(hip, (0, 3, 0)), add(c, (0, -6, 0)), 6.8, 8.6, y, 4, 'azul', .2); R.ell(c, (12.6, 10, 9), y, 3, 'azul', .3); collar(R, y, c, 'nieve', 12, 19, 12); hd = add(c, (-2.5 + 2 * sin(a), 28 - 2 * hit - 6 * fall, 4)); head(R, y, hd, 'dama', add(c, (0, 9, 1)), 'helada')
    R.ell(add(hd, (0, 4.4, -2.2)), (8, 7, 6.8), y, 101, 'nieve', .5); tress(R, y, hd, a, 50, ('nieve', 'hielo'), 9, (.5 + .15 * sin(a), -.2), part=110, r=.95, rise=.3 * hit); [spike(R, y, add(hd, (6 * sin(g), 7 + 2 * cos(g), -1)), add(hd, (15 * sin(g), 10 + (11 + 5 * (k % 2)) * cos(g), -4)), 1.9, 122, 'hielo', .8) for k, g in enumerate(np.linspace(-1.2, 1.2, 7))]
    lh = arm(R, y, c, reach(-1, (17, 50, 20), (28, 84, 12), (19, 56, 33), cr, hit, dy + 13), -1, 'azul', 'helada', 'nieve', part=78); [needle(R, y, lh, add(lh, (v * 2.4 - 1, -9 + 2 * abs(v), 7)), 1.2, 84, 'hielo', 1.) for v in (-1, 0, 1)]
    rh = arm(R, y, c, reach(1, (21, 100, 11), (23, 90, 7), (21, 80, 27), cr, hit, dy + 7), 1, 'azul', 'helada', 'nieve', part=70, pole=(1, -.6, -.2)); o = add(rh, (3 + 2 * sin(a), -13, 4)); tube(R, y, [rh, add(rh, (2, 3, 3)), add(o, (0, 8, 0))], (1.1, 1.1, .9), 90, 'hierro', .9); R.ell(add(o, (0, 7, 0)), (5, 1.9, 5), y, 91, 'hierro', 1.); R.ell(add(o, (0, -6.4, 0)), (4.6, 1.5, 4.6), y, 91, 'hierro', 1.); glow = 'brasa' if max(cr, hit) < .3 else 'hilo'; R.ell(o, (4.4, 5.6, 4.4), y, 92, glow, 1.8); [R.cap(add(o, (5 * cos(t), 6.6, 5 * sin(t))), add(o, (5 * cos(t), -6, 5 * sin(t))), .7, .7, y, 93, 'hierro', .9) for t in (.8, 2.4, 3.9, 5.5)]


CITY = dict(dusk_hound=(dusk_hound, 248, 176, .98), gnomon_guard=(gnomon_guard, 240, 184, .86), dawnless_lamplighter=(dawnless_lamplighter, 248, 192, .84), blind_astronomer=(blind_astronomer, 232, 176, .84))
MIRE = dict(reed_heron=(reed_heron, 224, 160, .88), wax_drowned=(wax_drowned, 216, 164, .84), ferryman=(ferryman, 272, 216, .86), name_choir=(name_choir, 224, 172, .84))
PEAKS = dict(bound_ones=(bound_ones, 224, 168, .86), bell_warden=(bell_warden, 248, 184, .86), seamstress=(seamstress, 240, 184, .84), snow_lure=(snow_lure, 216, 160, .86))
FOES = {**CITY, **MIRE, **PEAKS}
