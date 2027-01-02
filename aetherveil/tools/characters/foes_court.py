"""La Corte del Caos: gente que le pidió algo a Maitehk y a la que ella dijo que sí. Son los suyos, así que llevan su trato: figuras
altas, telas largas, careta pintada, y los hilos rojos que las mueven. Marfil, luto y oro; el rojo, solo donde manda ella."""
import numpy as np
import regalia as G
from regalia import B, F, TAU, add, arm, bodice, candle, cloak, collar, cos, face, gown, head, mix, needle, pi, sin, spike, tress, tube
from creature import drive


def start(R, clip, u):
    R.swap = G.INKS; R.cuts = (-.16, .14, .94); d = drive(clip, u); a = u * TAU
    return d, a, d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']


def L(a, b, t): return tuple(x + (z - x) * t for x, z in zip(a, b))


def vow_twin(R, y, clip, u):
    """La Prometida: pidió que no los separara nada. Novia de hilo con un abanico de agujas en cada mano; gira y el velo corta detrás."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += .1 - .7 * cr * (clip == 'windup') + 1.1 * hit
    dy = -3 * cr - 4 * hit - 27 * fall + .8 * d['breath'] + 1.2 * abs(sin(a)) * st; hip = (0, 47 + dy, 0); ln = 12 * hit - 5 * cr + 15 * fall; c = (0, 73 + dy * 1.05, ln * .8); w = (1.3 * hit - .5 * cr + .25 * sin(a) * st, -.9 * st - 1. * hit)
    gown(R, y, hip, a, 19 + 9 * hit + 3 * cr + 8 * fall, low=max(2.4, 2.4), slit=.93, wind=(w[0] * .8, w[1] * .5), spin=.3 * sin(a) * st, lift=5 * hit)
    gown(R, y, add(hip, (0, 2, 0)), a, 12 + 4 * hit, mats=('luto', 'sangre'), low=24 + dy, n=13, slit=.6, wind=(w[0] * .4, w[1] * .3), part=40, waist=9.)
    for i in range(9):                                                          # velo de novia, todo hilo, hasta el suelo
        t = (i / 8 - .5); wx = w[0] * 20 + 3 * sin(a - i * .6)
        tube(R, y, [(t * 9, c[1] + 39, c[2] - 2), (t * 24 + wx * .2, c[1] + 18, c[2] - 13), (t * 34 + wx * .6, c[1] - 18, c[2] - 20 + w[1] * 7), (t * 46 + wx, max(4, 3 + 5 * (i % 2)), c[2] - 26 + w[1] * 15)], (2.2, 3.1, 3.6, 1.), 22 + i % 2 * (abs(cos(y)) > .5), 'hilo2' if i % 2 and abs(cos(y)) > .5 else 'sangre', -1.4)
    bodice(R, y, hip, c, 'sangre'); hd = add(c, (1.5 * sin(a) * st, 29 - 3 * hit - 5 * fall, 3 + ln * .3)); head(R, y, hd, 'dama', add(c, (0, 9, 1)))
    R.ell(add(hd, (0, 3.4, -2.6)), (8, 7.6, 6.4), y, 101, 'luto', .1); tress(R, y, hd, a, 34, ('luto', 'azul'), 7, (w[0] * .6, w[1] * .6), part=110, r=.8)
    for i in range(9):                                                          # corona de agujas y azahar de oro
        g = -1.25 + i / 8 * 2.5; p = add(hd, (8 * sin(g), 7 + 2.4 * cos(g), 2.6 - 4 * (1 - cos(g)))); needle(R, y, p, add(p, (9 * sin(g) * (1 + .2 * (i % 2)), 13 + 8 * (i % 2) * cos(g), -4)), 1.05, 122 + i % 2, 'oro', .8); R.ell(p, (1.9, 1.9, 1.8), y, 125, 'lino' if i % 2 else 'hilo', 1.8)
    collar(R, y, c, 'lino', 11.5, rise=11)
    hands = []
    for i, s in enumerate((1, -1)):
        rest = (s * 25, 56 + dy, 11); ready = (s * (28 - 8 * (s > 0)), 88 + dy, -6) if s > 0 else (s * 20, 64 + dy, 18); blow = (s * (16 if s > 0 else 30), 64 + dy, 34 if s > 0 else -12)
        h = arm(R, y, c, L(L(rest, ready, min(cr, 1.1)), blow, min(hit, 1.1)), s, 'seda', part=70 + i * 8); hands.append(h)
        way = L((s * .75, -.45, .5), (s * .5, .85, -.1), cr); way = L(way, (s * .1, -.1, 1.) if s > 0 else (s * 1., .1, -.3), min(hit, 1.))
        side = np.cross(way, (0, 0, 1.) if abs(way[2]) < .8 else (0, 1., 0)); side /= np.linalg.norm(side) + 1e-6
        for q in range(5):                                                      # abanico de cinco agujas unidas por hilo
            g = (q - 2) * (.24 + .09 * cr + .1 * hit); v = np.array(way) * cos(g) + side * sin(g); tip = tuple(np.array(h) + v * (41 - 3 * abs(q - 2))); needle(R, y, tuple(np.array(h) + v * 3), tip, 1.35, 190 + i * 10 + q % 2, 'acero', 1.1)
            if q: tube(R, y, [tuple(np.array(h) + pv * 20), tuple(np.array(h) + v * 20)], (.8, .8), 196 + i * 10, 'hilo', 1.6)
            pv = v
        R.ell(h, (2.6, 2.6, 2.6), y, 198 + i * 10, 'oro', 1.5)


def fencer(R, y, clip, u):
    """El Duelista: pidió no perder nunca y lleva siglos sin que nadie quiera batirse con él. Casaca larga, media tijera por ropera."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += .35 * cr - .25 * hit
    dy = -5 * cr - 11 * hit - 25 * fall + .7 * d['breath'] + 1.5 * abs(sin(a)) * st; ln = 22 * hit - 9 * cr + 14 * fall; hip = (0, 47 + dy, ln * .1); c = (0, 75 + dy * 1.05, ln * .8); w = (.25 - .3 * cr, -.9 * st - 1.3 * hit)
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else pi); stp = (22 if s > 0 else -20) * hit + (9 if s > 0 else -11) * (cr + .45 * (1 - st)); f = (s * (5 + 3 * fall), 3.5 + 6 * max(0, sin(ph)) * st, 11 * cos(ph) * st + stp); k = (s * 7, (f[1] + hip[1]) * .5, f[2] * .55 + 6)
        R.cap((s * 5, hip[1], hip[2]), k, 5.8, 4.3, y, 7 + i, 'azul', -.2); R.cap(k, add(f, (0, 2, 0)), 4.4, 2.7, y, 9 + i, 'luto', .2); R.cap(mix(k, f, .15), mix(k, f, .27), 4.8, 4.6, y, 11 + i, 'oro', .7); R.cap(f, add(f, (0, -1.6, 9)), 3, 1.1, y, 13 + i, 'luto', .3)
    for i in range(12):                                                         # faldones de la casaca, abiertos por delante
        t = .5 * pi + .62 + i / 11 * (TAU - 1.24); wx = w[0] * 8 + 2 * sin(a - i * .5); wz = w[1] * 11; r = 10 + 2.5 * hit; lo = (hip[0] + (r + 9) * cos(t) + wx, 15 + dy * .6 + 5 * (i % 2) + 4 * hit, hip[2] + (r + 7) * sin(t) + wz); p = add(hip, (9 * cos(t), 4, 7.6 * sin(t)))
        m = add(mix(p, lo, .5), (2.5 * cos(t), 2, 2.5 * sin(t))); R.cap(p, m, 3.4, 4.4, y, 30 + i % 2, 'azul', .2 + .2 * (i % 2)); R.cap(m, lo, 4.4, 2.8, y, 30 + i % 2, 'azul', .2 + .2 * (i % 2)); R.cap(add(lo, (-2, 1.4, .6)), add(lo, (2, 1.4, .6)), 1.1, 1.1, y, 33, 'oro', 2.6)
    cloak(R, y, c, a, 13 + dy * .3, 23, 'sangre', (w[0] - .5, w[1]), x0=-19, n=6, hem=None)
    bodice(R, y, hip, c, 'azul', bust=0)
    for k in range(4): R.cap(add(c, (-4.5, 4 - k * 4.4, 9 - k * .5)), add(c, (4.5, 4 - k * 4.4, 9 - k * .5)), 1., 1., y, 66, 'oro', 2.4)
    R.cap(add(c, (0, 9, 5)), add(c, (0, 0, 10.6)), 4, 1.6, y, 67, 'lino', 1.9)
    hd = add(c, (0, 28 - 2 * hit - 5 * fall, 3 + ln * .25)); head(R, y, hd, 'duelo', add(c, (0, 9, 1))); tress(R, y, hd, a, 30, ('lino', 'loza'), 7, (w[0] * .6, w[1] * .8), r=.72)
    for i in range(22): t = i / 22 * TAU; rr = 15.5 + 1.5 * sin(2 * t); p = add(hd, (rr * cos(t), 7.6 + 2.6 * cos(t) ** 2, rr * .92 * sin(t) - 1)); R.cap(add(hd, (5 * cos(t), 8.4, 5 * sin(t) - 1)), p, 1.9, 1.5, y, 118, 'luto', 1.)      # chambergo
    for i in range(22): t = i / 22 * TAU; rr = 16.4 + 1.5 * sin(2 * t); R.ell(add(hd, (rr * cos(t), 8.2 + 2.6 * cos(t) ** 2, rr * .92 * sin(t) - 1)), (1.2, 1.1, 1.2), y, 119, 'oro', 1.6)
    R.ell(add(hd, (0, 11.5, -1.5)), (7.4, 5.6, 7), y, 120, 'luto', 1.1); R.ell(add(hd, (0, 9.4, -1.3)), (7.9, 1.5, 7.5), y, 121, 'sangre', 1.8)
    for j in range(3): tube(R, y, [add(hd, v) for v in ((6, 10, -2), (13 + j * 2, 20 + j * 4, -7), (15 + 2 * sin(a + j) + w[0] * 8, 31 - j * 4, -17 + w[1] * 5), (7 + 3 * sin(a - .6 + j) + w[0] * 16, 33 - j * 9, -29 + w[1] * 9))], (1.6, 3.2, 3.4, .5), 123 + j, 'hilo' if j == 1 else 'lino', .9)          # penacho
    collar(R, y, add(c, (0, 1, 0)), 'luto', 9, 13, 10)
    lh = L(L((-17, 47 + dy, 3), (-27, 84 + dy, -13), cr), (-33, 86 + dy, -20), min(hit, 1)); lh = arm(R, y, c, lh, -1, 'azul', part=78)
    rh = L(L((20, 57 + dy, 17), (19, 72 + dy, -8), cr), (6, 70 + dy, 45), min(hit, 1.1)); rh = arm(R, y, c, rh, 1, 'azul', part=70); R.ell(add(c, (15.5, 9, 0)), (6.6, 4.6, 6.2), y, 86, 'oro', 1.); spike(R, y, add(c, (17, 9, 0)), add(c, (26, 15, -4)), 2.8, 87, 'oro', 1.)
    way = L(L((-.15, .28, .95), (.12, -.05, 1.), cr), (-.06, -.12, 1.), min(hit, 1)); way = np.array(way) / np.linalg.norm(way); up = np.array((0, 1., 0)) - way * way[1]; at = lambda q, v=0.: tuple(np.array(rh) + way * q + up * v)
    for i in range(12): t = i / 12 * TAU; R.ell(tuple(np.array(at(-11)) + np.cross(way, up) * 5 * sin(t) + way * 5 * cos(t)), (1.5, 1.5, 1.5), y, 91, 'oro', 1.3)      # el ojal por pomo
    for i in range(12): t = i / 12 * TAU; R.ell(tuple(np.array(at(3.5)) + np.cross(way, up) * 6.4 * cos(t) + up * 6.4 * sin(t)), (1.3, 1.3, 1.3), y, 92, 'oro', 1.3)
    pts = [at(4 + 58 * q / 9, -5 * (q / 9) ** 2) for q in range(10)]; tube(R, y, pts, [2.5 - .2 * q for q in range(9)] + [.4], 93, 'acero', .9); tube(R, y, [add(p, (0, -1.3, .4)) for p in pts[1:]], [.9] * 8 + [.3], 94, 'hilo', 1.6)


def chandelier(R, y, clip, u):
    """El Serafín de Cera: pidió que la fiesta no acabara, y arde desde entonces. Seis alas, un aro de velas, y nada debajo de la falda."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 15 + 3 * sin(a) + 11 * cr - 9 * hit - 42 * fall; ln = 9 * hit - 5 * cr + 10 * fall; hip = (0, 47 + dy, 0); c = (0, 73 + dy, ln * .7); op = .8 + .1 * sin(a) + .35 * cr + .1 * hit - .45 * fall; w = (.2 * sin(a), -.5 * st - .7 * hit)
    for s in (-1, 1):
        for j, (turn, far, n) in enumerate(((.62, 78, 8), (1.25, 66, 7), (2.05, 52, 6))):       # alas: plumas de loza largas, con la punta de oro
            root = add(c, (s * 7, 7 - j * 5, -8))
            for i in range(n):
                t = turn * op + (i / (n - 1) - .5) * .62 * op + .05 * sin(a - j); Lg = far * (1 - .5 * (i / (n - 1)) ** 1.3); m = add(root, (s * sin(t) * Lg * .5, cos(t) * Lg * .5 + 6 * op, -6)); tip = add(root, (s * sin(t) * Lg, cos(t) * Lg, -10 - 3 * j))
                R.cap(root, m, 2.2, 3.1, y, 300 + j * 2 + i % 2 + 8 * (s > 0), 'seda' if i % 2 else 'pliegue', -2. + .3 * (i % 2)); R.cap(m, tip, 3.1, .8, y, 300 + j * 2 + i % 2 + 8 * (s > 0), 'seda' if i % 2 else 'pliegue', -2. + .3 * (i % 2)); R.cap(mix(m, tip, .72), tip, 1.5, .4, y, 320 + j, 'oro', -1.4)
    for i in range(13):                                                         # la falda se deshace en cabos sueltos
        t = (i + .5) / 13 * TAU; rr = 14 + 3 * cr; e = (hip[0] + rr * 1.1 * cos(t) + 3 * sin(a - i) + w[0] * 9, max(3, hip[1] - 42 - 9 * (i % 3) + 24 * fall), rr * sin(t) + w[1] * 16); m = add(hip, (rr * cos(t), -19, rr * .85 * sin(t) + w[1] * 5)); R.cap(add(hip, (8.6 * cos(t), 3, 7.4 * sin(t))), m, 3.2, 4.6, y, 30 + i % 2, 'seda' if i % 2 else 'luto', .2); R.cap(m, e, 4.6, .7, y, 30 + i % 2, 'seda' if i % 2 else 'hilo2', .2)
    bodice(R, y, hip, c, 'luto', 'llama'); R.cap(add(c, (0, 3, 9)), add(c, (0, -7, 9)), 2.4 + 1.4 * cr, 1.2, y, 64, 'llama', 2.6)
    hd = add(c, (0, 29 - 3 * hit - 4 * fall, 3)); head(R, y, hd, 'dama', add(c, (0, 9, 1))); R.ell(add(hd, (0, 4, -2.4)), (8, 7.4, 6.6), y, 101, 'cera', .2)
    for j in range(7): u_ = j / 6 * 2 - 1; tube(R, y, [add(hd, v) for v in ((u_ * 6, 7, 1), (u_ * 9.4, 0, -2), (u_ * 11, -13 - 5 * (j % 2), -4))], (2.8, 2.6, .8), 110 + j % 2, 'cera', .2)      # cera que le cae por pelo
    o = add(hd, (0, 11, -7)); rr = 21 + 3 * cr                                  # el aro de velas
    tube(R, y, [add(o, (rr * cos(t), rr * .5 * sin(t) + 4, -rr * .35 * sin(t))) for t in np.linspace(0, TAU, 25)], [1.4] * 25, 140, 'oro', .4); tube(R, y, [add(o, (rr * .7 * cos(t), rr * .35 * sin(t) + 4, -rr * .25 * sin(t))) for t in np.linspace(0, TAU, 19)], [.9] * 19, 141, 'oro2', .3)
    for i in range(9): t = i / 9 * TAU + a * .11; candle(R, y, add(o, (rr * cos(t), rr * .5 * sin(t) + 5, -rr * .35 * sin(t))), a + i, 6 + 3 * (i % 2), 1.7, 150 + 3 * (sin(t) < 0), 1 + .6 * cr)
    collar(R, y, c, 'lino', 10.5, 15, 11)
    for i, s in enumerate((1, -1)): arm(R, y, c, L(L((s * 4.5, 73 + dy, 16), (s * 33, 92 + dy, 4), cr), (s * 24, 50 + dy, 26), min(hit, 1)), s, 'luto', part=70 + i * 8)


def signing_hand(R, y, clip, u):
    """La Notaria: pidió que nadie pudiera desdecirse. Dama de luto sobre ocho patas de aguja; firma por ti y cose lo firmado."""
    d, a, st, cr, hit, fall = start(R, clip, u); dy = 20 + 1.5 * sin(a * 2) * st + d['breath'] + 7 * cr - 9 * hit - 32 * fall; ln = 15 * hit - 7 * cr + 12 * fall; hip = (0, 47 + dy, -2); c = (0, 73 + dy, ln * .8); w = (.15 * sin(a), -.4 * st - .5 * hit)
    for i, s in enumerate((1, -1) * 4):                                         # ocho patas largas: rodilla por encima de la cadera
        k = i // 2; ph = a + k * 1.7 + (0 if s > 0 else pi); lift = 9 * max(0, sin(ph)) * st; zf = (34, 14, -10, -33)[k]; xf = (33, 50, 50, 34)[k] + 10 * fall
        if k == 0: lift += 42 * cr * (s > 0) ; zf += 20 * hit * (s > 0)
        ft = (s * xf, 1 + lift, zf + 9 * cos(ph) * st); kn = (s * (xf * .62 + 3), 66 + dy * .8 - 5 * k + 10 * cr * (k == 0) - 12 * fall, zf * .62); rt = add(hip, (s * 7, -3 - 2 * k, (6, 2, -3, -7)[k])); q = 8 * (s > 0) + k * 2
        R.cap(rt, kn, 3.3, 2.5, y, 200 + q, 'luto', -.2); R.ell(kn, (3.4, 3.4, 3.4), y, 201 + q, 'oro', .5); spike(R, y, kn, add(kn, (s * 5, 9, 0)), 2., 201 + q, 'oro', .5); R.cap(kn, mix(kn, ft, .7), 2.7, 2., y, 202 + q, 'loza', .1); needle(R, y, mix(kn, ft, .66), ft, 1.8, 203 + q, 'acero', .6)
    for i in range(14): t = (i + .5) / 14 * TAU; p = add(hip, (9 * cos(t), 3, 8 * sin(t))); m = add(hip, (19 * cos(t), -11, 17 * sin(t))); e = add(hip, (17 * cos(t) + 2 * sin(a - i), -27 - 5 * (i % 2), 15 * sin(t) + w[1] * 8)); R.cap(p, m, 3.4, 4.6, y, 30 + i % 2, 'luto', .6); R.cap(m, e, 4.6, 1., y, 30 + i % 2, 'luto' if i % 2 else 'sangre', .6); R.ell(m, (1.7, 1.7, 1.7), y, 33, 'oro', 2.4)      # guardainfante de luto
    bodice(R, y, hip, c, 'luto'); hd = add(c, (0, 30 - 2 * hit - 6 * fall, 3 + ln * .25)); head(R, y, hd, 'dama', add(c, (0, 9, 1)))
    R.ell(add(hd, (0, 3.6, -2.6)), (8, 7.6, 6.4), y, 101, 'luto', .1)
    for s in (-1, 1): R.ell(add(hd, (s * 7.6, 8.6, -4)), (6, 7.4, 5.6), y, 102, 'luto', .2); R.ell(add(hd, (s * 7.6, 3.4, -2.4)), (3.3, 1.6, 3.3), y, 103, 'oro', 1.)
    for i in range(7): g = -1.2 + i * .4; needle(R, y, add(hd, (5 * sin(g), 9, -5)), add(hd, (24 * sin(g), 12 + 21 * cos(g), -8)), 1.1, 124 + i % 2, 'oro' if i % 2 else 'acero', -.2)      # agujas del moño
    collar(R, y, c, 'lino', 12.5, 21, 13); collar(R, y, add(c, (0, 4, 0)), 'lino', 9, 15, 11)
    rh = arm(R, y, c, L(L((21, 66 + dy, 19), (23, 101 + dy, -4), cr), (11, 54 + dy, 39), min(hit, 1)), 1, 'luto', part=70); way = L(L((-.1, .75, .65), (.2, .9, -.3), cr), (0, -.5, .9), min(hit, 1)); q = lambda v: tuple(np.array(rh) + np.array(way) * v)
    needle(R, y, q(-8), q(34), 1.8, 90, 'acero', 1.2); [tube(R, y, [q(-4 - j * 2), add(q(-14 - j * 3), (4 - j * 3, 3, -2)), add(q(-26), (9 - j * 7, 2 * sin(a + j), -4))], (1.4, 3., .5), 91 + j, 'lino', 1.) for j in range(3)]      # pluma y aguja a la vez
    lh = arm(R, y, c, L(L((-19, 61 + dy, 20), (-27, 76 + dy, 14), cr), (-23, 56 + dy, 23), min(hit, 1)), -1, 'luto', part=78)     # el contrato, que no acaba nunca
    for s_, e in ((0, 0),): tube(R, y, [add(lh, (-7, 2, 2)), add(lh, (7, 2, 2))], (2.4, 2.4), 96, 'oro', 1.6)
    for i in range(5): x = -5 + i * 2.5; tube(R, y, [add(lh, (x, 0, 3)), add(lh, (x + 1, -15, 7)), add(lh, (x + 3 * sin(a) - 3, -32, 2)), (lh[0] + x - 9 + 2 * sin(a), max(3, lh[1] - 52), -2)], (1.8, 2, 2, 1.8), 97, 'seda', .9)
    for i in range(6): p = add(lh, (-.5 - i * .5, -6 - i * 4.4, 8.6 - .8 * abs(i - 2))); R.cap(add(p, (-3 + (i % 2), 0, 0)), add(p, (3 - (i % 3), 0, 0)), .5, .5, y, 98, 'hilo2', 2.4)


def patchling(R, y, clip, u):
    """El Remendado: pidió no morir. Cada mundo puso una pieza: cuarzo, coral, bronce, musgo y hielo, cosidas con su hilo. Cae y se levanta."""
    d, a, st, cr, hit, fall = start(R, clip, u); y += -.4 * cr * (clip == 'windup') + .35 * hit; dy = -4 * cr - 9 * hit - 27 * fall + d['breath'] + 2 * abs(sin(a)) * st; ln = 9 + 16 * hit - 13 * cr + 15 * fall; hip = (0, 46 + dy, 0); c = (0, 77 + dy, ln * .8); w = (.3 - .5 * cr + .8 * hit, -.5 * st - .4 * hit)
    cloak(R, y, add(c, (0, 5, -3)), a, 3, 46, 'sangre', (w[0], w[1]), x0=-23, n=10, torn=9, hem=None)
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else pi); f = (s * (13 + 4 * hit), 4 + 7 * max(0, sin(ph)) * st, 11 * cos(ph) * st + s * (6 * hit + 2)); k = (s * 13, (f[1] + hip[1]) * .5, f[2] * .5 + 6); m, m2 = (('hierro', 'oro2'), ('hierro', 'hielo'))[i]
        R.cap((s * 8, hip[1], 0), k, 8.6, 6.6, y, 7 + i, 'luto', -.2); R.cap(k, add(f, (0, 2, 0)), 7.2, 5.6, y, 9 + i, m, .2); spike(R, y, add(k, (0, -4, 5)), add(k, (0, 11, 8)), 5.2, 11 + i, m2, 1.); R.cap(f, add(f, (0, -1.4, 9)), 5.2, 2.6, y, 13 + i, m2, .3)
        for q in range(2): p = mix(k, f, .35 + .3 * q); R.cap(add(p, (-5, 1, 6)), add(p, (5, -1, 6)), .8, .8, y, 14, 'hilo', 1.8)
    for i in range(11):                                                         # faldar: tiras de cinco ropas
        t = -.5 + i / 10 * (pi + 1.) ; p = add(hip, (13 * cos(t), 2, 10 * sin(t))); e = (16 * cos(t) + 2 * sin(a - i), 17 + dy * .5 + 6 * (i % 2), 14 * sin(t) + w[1] * 5); R.cap(p, e, 4.4, 2.4, y, 30 + i % 2, ('luto', 'pliegue', 'sangre', 'azul', 'seda')[i % 5], .5)
    R.cap(add(hip, (0, 4, 0)), add(c, (0, -7, 0)), 11.5, 14, y, 4, 'luto', .1); R.ell(add(c, (0, 2, 0)), (21, 14, 14), y, 3, 'hierro', .2); R.ell(add(c, (-8, 1, 7)), (11.5, 10.5, 8.6), y, 60, 'hierro', .5); R.ell(add(c, (8.4, 0, 7)), (11, 10.4, 8.4), y, 61, 'hierro', .6); R.ell(add(c, (2, -11, 7)), (10.5, 7, 7), y, 62, 'cuero', .6)
    for p, q, n in (((0, 11, 14), (0, -6, 16), 6), ((-12, -7, 12), (12, -7, 13), 7)):       # costuras a la vista
        tube(R, y, [add(c, p), add(c, q)], (.9, .9), 66, 'hilo2', 2.4)
        for i in range(n): m = add(c, mix(p, q, (i + .5) / n)); v = (2.6, .8, 0) if p[0] == 0 else (.8, 2.6, 0); R.cap(add(m, (-v[0], -v[1], .6)), add(m, (v[0], v[1], .6)), .85, .85, y, 67, 'hilo', 2.8)
    R.ell(add(hip, (0, 5, 0)), (14, 3.4, 11.4), y, 50, 'oro2', .8); R.ell(add(hip, (0, 5, 11)), (5, 5, 2.4), y, 51, 'oro', 1.8); R.ell(add(hip, (0, 5, 13)), (2.3, 2.3, 1.6), y, 52, 'hilo', 2.8)
    hd = add(c, (0, 25 - 3 * hit - 5 * fall, 9 + ln * .15)); R.cap(add(c, (0, 10, 4)), hd, 6, 5, y, 15, 'luto', .1); R.ell(add(hd, (0, 2, 0)), (8.8, 10.4, 9.4), y, 101, 'hierro', 1.); R.cap(add(hd, (0, 11, 4)), add(hd, (0, -7, 10.6)), 1.8, 1.5, y, 104, 'oro', 1.7)      # yelmo cerrado
    for s in (-1, 1):
        R.cap(add(hd, (s * 1.6, 1.4, 9.6)), add(hd, (s * 7, 3, 6.4)), 1.25, 1., y, 105, 'hueco', 2.4); R.ell(add(hd, (s * 3.8, 2.1, 9.8)), (1.5, .95, .9), y, 106, 'hilo', 3.6)
        for k in range(3): R.cap(add(hd, (s * (2.4 + k * 1.8), -2.4, 9.3 - k * .9)), add(hd, (s * (2.2 + k * 1.4), -6, 8.9 - k)), .55, .55, y, 107, 'hueco', 2.2)
        tube(R, y, [add(hd, v) for v in ((s * 7, 8, 0), (s * 15, 14, -3), (s * 19, 25, -5), (s * 15, 36, -3))] if s > 0 else [add(hd, v) for v in ((s * 7, 8, 0), (s * 14, 13, -3), (s * 17, 20, -4))], (3.4, 3.2, 2.5, .4) if s > 0 else (3.4, 3.2, 2.6), 110 + (s > 0), 'oro2' if s < 0 else 'seda', .8)      # un cuerno entero y otro roto
    for i in range(17): g = -2.7 + i / 16 * 5.4; p = add(c, (17 * sin(g), 14, 10 * cos(g) - 2)); R.cap(p, add(p, (6 * sin(g), -5 - 3 * (i % 2), 4.6 * cos(g))), 4.6, 1.1, y, 131 + i % 3, 'lino', .7 + .4 * (i % 2))
    hs = []
    for i, s in enumerate((1, -1)):
        rest = (s * (30 if s > 0 else 27), 50 + dy, 11); ready = (17, 102 + dy, -14) if s > 0 else (-4, 97 + dy, -10); blow = (12, 46 + dy, 38) if s > 0 else (-7, 52 + dy, 33); sh = add(c, (s * 22, 8, 0)); e, h = F.bend(sh, L(L(rest, ready, min(cr, 1.05)), blow, min(hit, 1.05)), 22, 21, (s, -.2, -.4)); hs.append(h); m, m2 = ('cuarzo', 'hierro') if s > 0 else ('coral', 'hierro')
        R.cap(sh, e, 6.8, 5.8, y, 70 + i * 8, 'luto', .3); R.cap(mix(e, h, .05), mix(e, h, .86), 6.2, 6.8, y, 71 + i * 8, m2, .7); spike(R, y, add(e, (0, -3, 0)), add(e, (s * 11, 6, -5)), 4.6, 72 + i * 8, 'oro2', .9); R.cap(mix(e, h, .78), mix(e, h, .88), 7.2, 7.4, y, 74 + i * 8, 'oro', 1.); R.ell(h, (5.2, 5, 5.2), y, 73 + i * 8, 'luto', 1.)
        for j in range(3): R.ell(add(sh, (s * (1.5 + j * 2.4), 4 - j * 5, 0)), (12 - j * 1.2, 7.4, 10.6 - j), y, 86 + i * 6 - j, 'hierro', 1. - .2 * j, keep=lambda p, q, r: q > -.5); R.cap(add(sh, (s * (-5 + j * 2.4), -j * 5, 9.4 - j)), add(sh, (s * (10 + j * 2.4), -j * 5 - 1, 5 - j)), 1.05, 1.05, y, 89 + i * 6, 'oro', 2.2)
        for j in range(5): spike(R, y, add(sh, (s * (j * 3.4 - 3), 8 - j * 1.2, -2 + 3 * (j % 2))), add(sh, (s * (-1 + j * 7.4), (31, 23, 25, 15, 12)[j], -7 + 6 * (j % 2))), 3. - .3 * j, 187 + i * 6 + j % 2, m, .7)
    way = L(L((.2, -.88, .45), (.35, .8, -.5), cr), (-.1, -.45, .9), min(hit, 1)); way = np.array(way) / np.linalg.norm(way); side = np.cross(way, (.3, .3, .9)); side /= np.linalg.norm(side); at = lambda q, v=0.: tuple(np.array(hs[0]) + way * q + side * v)
    R.cap(at(-22), at(12), 2.6, 2.6, y, 200, 'luto', 1.)                         # mandoble: media tijera de sastre, del tamaño de un hombre
    for i in range(16): t = i / 16 * TAU; R.ell(at(-30 + 9 * cos(t), 7 * sin(t)), (2.4, 2.4, 2.2), y, 201, 'oro', 1.)
    pts = [at(12 + 62 * q / 11, 7 * (q / 11) ** 2) for q in range(12)]; pts = [p for p in pts if p[1] > 0]; n = len(pts)
    if n > 2:
        rad = [5.4 - .22 * q for q in range(n)]; rad[-1] = .6 if n == 12 else rad[-1]; tube(R, y, pts, rad, 202, 'acero', .8); tube(R, y, [tuple(np.array(p) - side * r * .8 + (0, 0, .6)) for p, r in zip(pts, rad)], [1.3] * (n - 1) + [.5], 203, 'hilo', 1.6)
        for q in range(1, n - 2, 2): R.cap(tuple(np.array(pts[q]) + side * 2 + (0, 0, 4)), tuple(np.array(pts[q + 1]) - side * 2 + (0, 0, 4)), .8, .8, y, 204, 'oro2', 2.4)
    R.ell(at(12), (5.6, 5.6, 5), y, 205, 'oro', 1.6); R.ell(add(at(12), (0, 0, 4)), (2.2, 2.2, 2), y, 206, 'hilo', 2.8)


def thread_spindle(R, y, clip, u):
    """Huso: aguja de catedral clavada en el suelo; en su ojal late el ovillo. Cose a Maitehk mientras gire."""
    R.swap = G.INKS; R.cuts = (-.16, .14, .94); d = drive(clip, u); a = u * TAU; fall = d['fall']; sh = 2 * d['hurt'] * sin(a * 3); hh = 1 - .55 * fall; at = lambda x, h, z=0: (x + sh * h / 60 + 16 * fall * h / 90, h * hh, z)
    for i in range(6): t = i / 6 * TAU + .3; tube(R, y, [at(3 * cos(t), 20, 3 * sin(t)), at(9 * cos(t), 11, 8 * sin(t)), at(18 * cos(t), 1, 15 * sin(t))], (2.2, 2.4, .8), 2 + i % 2, 'oro2', .1)
    R.cap(at(0, 0), at(0, 28), 2.2, 3, y, 1, 'acero', .2)
    for s in (-1, 1):                                                           # el ojal, apuntado como una ventana
        tube(R, y, [at(0, 24), at(s * 13, 38), at(s * 14, 56), at(s * 8, 74), at(0, 88)], (3, 2.8, 2.6, 2.4, 2), 10 + (s > 0), 'oro', .5); tube(R, y, [at(s * 11, 42, 1), at(s * 11, 56, 1), at(0, 80, 1)], (1, 1, .8), 12, 'seda', 1.2)
        for h in (40, 56, 70): needle(R, y, at(s * (13.5 - .2 * abs(h - 48)), h), at(s * (25 - .3 * abs(h - 48)), h + 9), 1.3, 14, 'oro2', .3)
    needle(R, y, at(0, 86), at(0, 118), 2.6, 15, 'acero', .8); R.ell(at(0, 88), (4, 3.4, 4), y, 16, 'oro', 1.)
    for i in range(13):                                                         # el ovillo
        t = i / 13 * pi; r = 9.4 * (1 + .06 * sin(a)) * (1 - .4 * fall); g = t + a * .5; R.cap(at(r * cos(g), 52 + r * sin(t) * (1 if i % 2 else -1), r * .5 * sin(g)), at(-r * cos(g), 52 - r * .8 * sin(t) * (1 if i % 2 else -1), r * .6), 1.9, 1.9, y, 20 + i % 3, 'hilo' if i % 3 else 'hilo2', .6)
    R.ell(at(0, 52, 4), (4.4, 4.4, 4), y, 24, 'llama', 1.8 - 3 * fall)
    for i in range(4): t = i * 1.7 + a; tube(R, y, [at(9 * cos(t), 46), at(16 * cos(t), 30, 6), at(20 * cos(t + .4), 4, 12 * sin(t))], (1, .9, .6), 26 + i, 'hilo', .4)


FOES = dict(vow_twin=(vow_twin, 264, 200, .98), fencer=(fencer, 272, 200, .98), chandelier=(chandelier, 288, 224, .98), signing_hand=(signing_hand, 288, 220, .98), patchling=(patchling, 296, 216, .98), thread_spindle=(thread_spindle, 160, 132, .9))
