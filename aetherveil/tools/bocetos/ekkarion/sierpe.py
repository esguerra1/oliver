# Las dos sierpes de ceniza de la segunda fase: salen de los braseros. Mismo lenguaje que su amo: máscara de hueso y luna.
from jefe import *
M = 480
def sierpe(s, a, up):
    """s: lado; a: fase; up 0..1: cuánto ha salido."""
    F.FOOT = 400.; R = E.Raster(M, K); add = B.add; n = 26; pts = []
    C = np.array(((20, 60), (34, 78), (68, 84), (92, 104), (97, 136), (84, 164), (60, 172), (40, 168)), float)
    for i in range(n):
        u = i / (n - 1) * up; t = u * (len(C) - 3) + 1; j = min(int(t), len(C) - 3); f = t - j
        p0, p1, p2, p3 = C[j - 1:j + 3]
        x, h = .5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)
        pts.append((s * (x + 4 * u * sin(a + u * 5)), h + 4 * u * sin(a * 1 + u * 4 + 1), -26 + 34 * max(0, u - .5)))
    rad = [6. + 3.6 * sin(min(1, i / n * 1.15) * pi * .82) for i in range(n)]
    E.tube(R, 0, pts, rad, 3, 'carne2', 0., .10)
    E.tube(R, 0, [add(p, (-s * r * .42, -r * .25, r * .55)) for p, r in zip(pts, rad)], [r * .55 for r in rad], 20, 'pano2', .5)
    for i in range(3, n - 2, 2):                                     # púas del lomo y vetas
        p, q = pts[i], pts[i + 1]; d = np.subtract(q, p); d = d / (np.linalg.norm(d) + 1e-6); o = np.array((-d[1], d[0], 0)) * (1 if s < 0 else -1)
        R.cap(add(p, o, rad[i] * .8), add(p, o * (rad[i] + 8) - d * 5), 3., .5, 0, 30 + i % 2, 'obsid', .6)
        R.ell(add(p, (-s * rad[i] * .2, 0, rad[i] * .95)), (1.5, 2.6, 1.2), 0, 33, 'eter', 1.5)
    h = pts[-1]; f = np.array((-s * .74, -.34, .58)); gap = 4.5 + 2 * sin(a + 1)
    R.cap(add(h, f, -4), add(h, f, 12), 10.5, 9., 0, 1, 'carne2', .6)
    R.cap(add(h, f, 8), add(add(h, f, 30), (0, 3, 0)), 8.4, 4.4, 0, 101, 'hueso', 1.2)          # hocico de hueso
    R.cap(add(add(h, f, 4), (0, -gap - 3, 0)), add(add(h, f, 25), (0, -gap - 7, 0)), 6.2, 3.2, 0, 102, 'carne2', .5)
    R.cap(add(add(h, f, 8), (0, -gap, 1)), add(add(h, f, 24), (0, -gap, 1)), 4., 2.6, 0, 103, 'eter', .2)
    for j in range(4):
        R.cap(add(add(h, f, 13 + j * 5), (0, -4, 6)), add(add(h, f, 13 + j * 5), (0, -9 - (j == 3) * 3, 6)), 1.9, .4, 0, 104, 'hueso', 2.5)
    R.ell(add(add(h, f, 11), (s * 2., 6, 7)), (3.4, 2.2, 2.2), 0, 105, 'eter', 3.5)
    for k_, (w, l) in enumerate(((9, 30), (2, 22))):
        q = add(h, (s * 3, w, 0)); m = add(q, (s * l * .7, l * .35, -6)); R.cap(q, m, 5 - k_, 3.6 - k_ * .6, 0, 106 + k_, 'cuerno', .8); R.cap(m, add(m, (s * 2, l * .55, 0)), 3.6 - k_ * .6, .5, 0, 106 + k_, 'cuerno', .8)
        R.cap(F.part_of(q, m, .5), F.part_of(q, m, .62), 5 - k_, 4.9 - k_, 0, 108 + k_, 'oro', 1.)
    R.cuts = (-.16, .14, .9); o = R.draw()[0]; F.FOOT = float(FOOT); return o
