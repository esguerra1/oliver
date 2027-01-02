"""Piezas de figura alta para la Corte del Caos: las mismas medidas y el mismo trato que boss_maitehk.py (cintura fina, telas en
pliegues, diagonales largas, cara pintada píxel a píxel). Unidades de su cuerpo: cadera 47, pecho 73, cabeza 103."""
import math
import numpy as np
import build_characters as B, figure as F
from creature import TAU, cos, sin, spike, tube
pi = math.pi
MAT = dict(seda='#6f5660 #b89c94 #ecdcc4 #fffaf0 #3c2836', pliegue='#4c3850 #8a6e7a #c8aea0 #f0e2d0 #2c1c30', luto='#171224 #2a2140 #483a66 #8f7cae #0c0814', azul='#121a34 #1f2d54 #365084 #84a8d8 #090e20',
           sangre='#2c0a1c #5a1428 #8c2038 #d85858 #1c0614', lino='#8a7070 #c8b0a0 #f2e6d0 #ffffff #4c3440', oro='#5c3418 #a06a28 #e2b050 #fff2c0 #301a14', oro2='#3c2420 #6c4630 #a87c48 #e8cc8c #22130f',
           hilo='#a01c3c #e03a4c #ff7a5c #ffe2b0 #5a0e2a', hilo2='#6c1230 #a82040 #dc4450 #ff9a70 #3c0a20', loza='#8d7c98 #c8b8c8 #f0e6e4 #ffffff #4a3c58', acero='#4a4a62 #8688a0 #c8ccd8 #ffffff #262638',
           hueco='#0c0612 #180c20 #2c1630 #5c2c4c #06030a', llama='#ff8a3c #ffc45c #fff0a8 #ffffff #b8442c', cera='#a88468 #dcc09c #f8ecd0 #ffffff #64483c',
           hierro='#1a1a2c #2c2e46 #4c5070 #98a0bc #0e0e1a', cuero='#2a1620 #4a2834 #744454 #b07c80 #180c14', cuarzo='#3a2870 #6448a8 #a088dc #f0e8ff #20143f', coral='#4c1a34 #7c3050 #bc6070 #ffc8bc #280e22', musgo='#1c3a34 #33604c #64946a #b4d08c #102420', bronce='#4c2a24 #86502e #c48a48 #f4d08c #28161a', palida='#46606c #7c9ca0 #bcd4cc #f0fff4 #263a46', helada='#5c78a0 #98b8d4 #d8ecf6 #ffffff #34466a', marmol='#6a5c70 #a4949c #dccfc8 #fffaf0 #3c3044', limo='#0f2230 #1d3c48 #33606a #7fb0a8 #091522', agua='#1c3e48 #2e6468 #58988c #b4e4cc #10262e', tinta='#8c2468 #e0488c #ff8cb8 #ffe0f0 #4c1040',
           madera='#2e2224 #54403a #846850 #c4a47c #1a1214', nieve='#7088b0 #acc4dc #e4f2fa #ffffff #40527c', reo='#4c4a54 #807c82 #b8b0ac #ece6da #28242e', brasa='#d0481c #ff8c2c #ffd05c #fff6c8 #7c1e14', sombra='#0e0c1c #1a1830 #2c2c54 #5c6cb0 #06050e', hielo='#50688e #88a8c8 #c8e0f0 #ffffff #2e3c5c')
INKS = {k: 'rg_' + k for k in MAT}
F.MAT.update({INKS[k]: [F.hx(c) for c in v.split()] for k, v in MAT.items()})
F.NAMES[:] = list(F.MAT)
add, mix = B.add, B.mix

# Careta de loza: p q s de la luz a la sombra, k línea, v rendija, r hilo, u d labios, o oro, H lo que la rodea.
FACES = dict(
    dama=dict(front='''
...HppppH...
..HppppppH..
.HppppppppH.
.HppppppqqH.
.pkkppppkkq.
.ppkkppkkqq.
.pvvkppkvvq.
.ppvppppvqq.
.pprpqsprqq.
.pprpppprqq.
..prpssprq..
..ppuddupq..
...pppqqq...
...pppqq....
....kkk.....''', quarter='''
..HHpppppH.
.HqppppppH.
.HqppppppH.
.HqppppppH.
.qqpkkppkk.
.qqppkkpkk.
.qqpvvkpvv.
.qqppvpppv.
.qqpprpsqr.
..qpprpppr.
..qqprpssr.
..qqqppudd.
...qqqppp..
....qqpp...
.....kkk...''', side='''
.HHpppH.
HqppppH.
HqppppH.
Hqppppp.
qqpppkk.
qqppkkp.
qqppvvv.
qqpppvp.
qqpprpps
qqpprpp.
.qqprpp.
.qqqpud.
..qqqpp.
...qqp..
....kk..'''),
    duelo=dict(front='''
...HHHHHH...
..HHppppHH..
.HoooooooooH
.Hooooooooo.
.okkooookko.
.okkkookkko.
.ovvvkkvvvo.
.oovvookkoo.
..oooqsooo..
..pppppqqq..
..pppssqqq..
..ppkkkkqq..
...pppqqq...
...kppqqk...
....kkkk....''', quarter='''
..HHHHHHH..
.HHppppppH.
.Hqoooooooo
.Hooooooooo
.qokkoookko
.qokkkookk.
.qovvvkkvv.
.qoovvooko.
.qqqooosqo.
..qqppppp..
..qqpppss..
..qqqpkkk..
...qqqppp..
...kqqpp...
....kkkk...''', side='''
.HHHHH..
HHpppH..
Hqqoooo.
Hqoooooo
qqookko.
qqookkk.
qqoovvv.
qqqoovo.
qqqqooos
.qqqpppp
.qqqppp.
.qqqqkk.
..qqqpp.
..kqqp..
...kkk..'''))
FACES = {k: {d: s.strip().split() for d, s in v.items()} for k, v in FACES.items()}
TONES = dict(H='#4a3c58', p='#fbf4ec', q='#d6c6d0', s='#9c88a4', k='#2c1630', v='#14081c', r='#e03a4c', u='#c83450', d='#8c1c3c', o='#e2b050')


# La misma careta en otra piel: qué material hay debajo y qué tonos cambian.
SKINS = dict(loza={}, palida=dict(p='#cfe4da', q='#8fb0b0', s='#5c7e86', r='#e0488c', u='#8c2468', d='#4c1040', H='#263a46', k='#122430'), helada=dict(p='#e6f4fc', q='#a8c4de', s='#6c88b0', r='#8c2038', u='#8c2038', d='#4c1028', H='#34466a', k='#1a2444'),
             marmol=dict(p='#f4ece4', q='#c4b4b4', s='#8c7c88', r='#e2b050', u='#a4949c', d='#6a5c70', H='#3c3044'))


def face(R, yaw, hd, kind, skin='loza'):
    """Apunta dónde va la careta; la pinta finish() con el dibujo ya hecho."""
    q, w = sin(yaw), cos(yaw)
    x, h, z = hd
    R.face = ((z * q + x * w) * R.k, (-h * F.COS + (z * w - x * q) * F.SIN) * R.k, yaw, kind, skin)


def finish(R, o, cell, foot):
    if getattr(R, 'face', None) is None:
        return
    x0, y0, yaw, kind, skin = R.face
    tones = {**TONES, **SKINS[skin]}
    ang = (yaw + pi) % TAU - pi
    far = abs(ang)
    if far > 1.95:
        return
    art = FACES[kind]['front' if far < .36 else 'quarter' if far < 1.2 else 'side']
    under = {tuple(c) for c in F.MAT[INKS[skin]]}
    wide, tall = len(art[0]), len(art)
    left, top = round(cell / 2 + x0 + 3.2 * sin(ang) - wide / 2), round(foot + y0 - 7)
    for j, line in enumerate(art):
        for i in range(wide):
            m = line[i if ang >= 0 else wide - 1 - i]
            h, x = top + j, left + i
            if m != '.' and 0 <= h < cell and 0 <= x < cell and o[h, x, 3] and tuple(o[h, x, :3]) in under:
                o[h, x, :3] = F.hx(tones[m])


def head(R, y, hd, kind, neck, skin='loza'):
    R.cap(neck, add(hd, (0, -5, 0)), 3.1, 2.8, y, 15, skin, .2)
    R.ell(hd, (7., 8.8, 7.2), y, 1, skin, .5); R.cap(add(hd, (0, -2, 2.6)), add(hd, (0, -9, 4)), 5.2, 2.2, y, 1, skin, .7)
    face(R, y, hd, kind, skin)


def gown(R, y, hip, a, flare, mats=('seda', 'pliegue'), low=2.4, n=17, slit=.9, hem='oro', wind=(0, 0), part=30, waist=9.5, spin=0., lift=0.):
    """Falda de pliegues: cintura mínima y mucho vuelo, con cenefa."""
    for i in range(n):
        t = (i + .5) / n * TAU + spin; f = sin(t)
        if sin(t) > slit: continue
        fl = flare * (1 + .12 * sin(i * 2.3)); wx, wz = wind[0] * 9 + 2 * sin(a - i * .4), wind[1] * 9
        m = add(hip, (fl * .7 * cos(t) + wx * .35, -(hip[1] - low) * .45, fl * .6 * f + wz * .35)); lo = (hip[0] + fl * 1.25 * cos(t) + wx, low + lift * (i % 2), hip[2] + fl * 1.1 * f + wz)
        c = mats[i % len(mats)]; R.cap(add(hip, (waist * cos(t), 3, waist * .85 * f)), m, 3.2, 4.4, y, part + i % 2, c, .1 + .3 * (i % 2)); R.cap(m, lo, 4.4, 5., y, part + i % 2, c, .1 + .3 * (i % 2))
        if hem and i % 2: R.cap(add(lo, (-3.6 * f, .8, 3.6 * cos(t))), add(lo, (3.6 * f, .8, -3.6 * cos(t))), 1.3, 1.3, y, part + 3, hem, 3.6)


def cloak(R, y, c, a, low=4., wide=33., mat='sangre', wind=(0, 0), part=20, x0=-17., hem='oro', n=8, torn=6.):
    seam = []; fold = abs(cos(y)) > .5                # de perfil las tiras se montan: ahí va de una pieza
    for i in range(n):
        u = i / (n - 1); wx, wz = wind[0] * 13 + 3 * sin(a - 1 - i * .5), wind[1] * 13
        p = add(c, (x0 + wide * u, 9 - 2 * abs(u - .5), -8)); q = add(p, ((u - .5) * 20 + wx * .5, -36, -12 + wz * .6)); e = (q[0] + (u - .5) * 14 + wx, low + torn * (i % 2), q[2] - 9 + wz); seam.append(e)
        k = part + i % 2 * fold; R.cap(p, q, 4.4, 6.4, y, k, mat, -1.); R.cap(q, e, 6.4, 2.2 + 1.6 * (i % 2), y, k, mat, -1.)
    if hem:
        for i in range((n - 1) * 2 + 1):
            u = i / 2; k = min(n - 2, int(u)); R.ell(add(mix(seam[k], seam[k + 1], u - k), (0, 3.4, -1.5)), (1.3, 1.3, 1.1), y, part + 4, hem, .4)


def bodice(R, y, hip, c, mat='luto', gem='hilo', trim='oro', bust=1.):
    R.cap(add(hip, (0, 5, 0)), add(c, (0, -7, 0)), 6.6, 8.4, y, 4, mat, .2); R.ell(add(c, (0, 1, 0)), (12.8, 10.4, 9), y, 3, mat, .3)
    for s in (-1, 1):
        if bust: R.ell(add(c, (s * 5, -.5, 5.4)), (5.8, 5.6, 4.6), y, 60 + (s > 0), mat, .9)
        for k in range(3): R.cap(add(c, (s * (10 - k * 2.4), -3 - k * 4, 7)), add(c, (s, -9 - k * 5, 8.8)), .95, .8, y, 62, trim, 1.9)
    R.ell(add(hip, (0, 4, 0)), (9.6, 2.6, 8), y, 50, trim, .8); R.ell(add(hip, (0, 4, 8)), (3, 3, 1.8), y, 51, trim, 2.); R.ell(add(hip, (0, 4, 9.6)), (1.5, 1.5, 1.2), y, 52, gem, 2.8)
    R.cap(add(c, (0, 5, 9.6)), add(c, (0, -4, 10)), 1., .7, y, 65, gem, 3.)


def collar(R, y, c, mat='lino', out=12., n=19, rise=12.):
    for j in range(n):
        g = -2.9 + j / (n - 1) * 5.8; p = add(c, (out * sin(g), rise - 2 * max(0, cos(g)), 7.6 * cos(g) - 1.5)); R.cap(p, add(p, (5 * sin(g), -4 - 2 * (j % 2), 3.6 * cos(g) + .5)), 3.6, .9, y, 131 + j % 3, mat, .7 + .4 * (j % 2))


def arm(R, y, c, hand, s, sleeve='luto', fore='loza', cuff='oro', part=70, r=1., pole=None):
    """Brazo de muñeca fino: manga, rótula de oro y dedos."""
    sh = add(c, (s * 14.5, 7, 0)); e, hand = F.bend(sh, hand, 20, 20, pole or (s * 1., -.4, -.3))
    R.cap(sh, e, 4. * r, 3.1 * r, y, part, sleeve, .3); R.ell(e, (3.2 * r,) * 3, y, part + 1, cuff, .7); R.cap(mix(e, hand, .12), hand, 2.9 * r, 2.1 * r, y, part + 2, fore, .7); R.cap(mix(e, hand, .76), mix(e, hand, .84), 3.2 * r, 3.2 * r, y, part + 3, cuff, .9)
    d = np.subtract(hand, e); d = d / (np.linalg.norm(d) + 1e-6)
    for f in range(4): g = (f - 1.5) * .34; R.cap(hand, tuple(np.array(hand) + d * 6.5 * cos(g) * r + np.array((-d[1], d[0], .4)) * 6.5 * sin(g) * r), 1.2, .5, y, part + 4, fore, .9)
    return hand


def tress(R, y, hd, a, long=60., mats=('hilo', 'hilo2'), n=11, wind=(0, 0), rise=0., part=110, r=1.):
    for j in range(n):
        u = j / (n - 1) * 2 - 1; root = add(hd, (u * 5.8, 5 - 2.4 * abs(u), -2.4)); L = (long - 10 * abs(u) + 7 * (j % 3)); pts = [root]
        for q in range(1, 8):
            v = q / 7; curl = sin(a - v * 5 + j * 1.3) * (1 + 3.6 * v); pts.append(add(root, (u * (3 + 9 * v + rise * 30 * v) + wind[0] * 22 * v ** 1.3 + curl * .8, -L * v ** 1.15 + rise * 24 * sin(v * 2.6) + curl * .5, -6 - 2 * v + wind[1] * 20 * v)))
        pts = [(x, max(3., h), z) for x, h, z in pts]; tube(R, y, pts, [k * r for k in (2.9, 3.8, 4, 3.6, 3, 2.3, 1.5, .5)], part + j % 3, mats[j % len(mats)], -.6 + .25 * (j % 2))


def needle(R, y, a, b, r=1.5, part=180, mat='acero', bias=1.):
    R.cap(a, mix(a, b, .8), r, r * .8, y, part, mat, bias); R.cap(mix(a, b, .8), b, r * .8, .25, y, part, mat, bias)


def candle(R, y, p, a, tall=8., r=1.9, part=150, big=1.):
    R.ell(p, (r * 1.7, .9, r * 1.7), y, part, 'oro', .5); R.cap(p, add(p, (0, tall, 0)), r, r * .9, y, part + 1, 'cera', .6); q = add(p, (0, tall + 1.4, 0)); R.cap(q, add(q, (.8 * sin(a * 2 + p[0]), 5.5 * big, 0)), 1.7 * big, .3, y, part + 2, 'llama', 1.6)


def legs(R, y, hip, a, st, step=(0, 0), mats=('luto', 'hierro', 'oro'), wide=6., r=1., wound=0.):
    for i, s in enumerate((1, -1)):
        ph = a + (0 if s > 0 else pi); f = (s * wide + hip[0] * .2, 3.5 + 6 * max(0, sin(ph)) * st, 11 * cos(ph) * st + step[i]); k = (s * (wide + 1.5), (f[1] + hip[1]) * .5, f[2] * .55 + 6 + wound)
        R.cap((s * 5 + hip[0], hip[1], hip[2]), k, 5.8 * r, 4.3 * r, y, 7 + i, mats[0], -.2); R.cap(k, add(f, (0, 2, 0)), 4.5 * r, 2.8 * r, y, 9 + i, mats[1], .2); spike(R, y, add(k, (0, -3, 3)), add(k, (0, 9, 6)), 3.2 * r, 11 + i, mats[2], .9); R.cap(f, add(f, (0, -1.5, 8.5)), 3.1 * r, 1.2, y, 13 + i, mats[1], .3)


def wings(R, y, c, a, op, rows, mats, tip, part=300, bend=6.):
    """Alas de plumas largas. rows: (giro, largo, cuántas)."""
    for s in (-1, 1):
        for j, (turn, far, n) in enumerate(rows):
            root = add(c, (s * 7, 7 - j * 5, -8)); q = part + j * 2 + 8 * (s > 0)
            for i in range(n):
                t = turn * op + (i / (n - 1) - .5) * .62 * op + .05 * sin(a - j); L = far * (1 - .5 * (i / (n - 1)) ** 1.3); m = add(root, (s * sin(t) * L * .5, cos(t) * L * .5 + bend * op, -6)); e = add(root, (s * sin(t) * L, cos(t) * L, -10 - 3 * j)); w = mats[i % len(mats)]
                R.cap(root, m, 2.2, 3.1, y, q + i % 2, w, -2. + .3 * (i % 2)); R.cap(m, e, 3.1, .8, y, q + i % 2, w, -2. + .3 * (i % 2)); R.cap(mix(m, e, .72), e, 1.5, .4, y, part + 20 + j, tip, -1.4)


def hood(R, y, hd, mat, a, peak=(0, 16, -9), eyes=None, r=1.):
    """Capucha con el hueco a oscuras y dos brasas al fondo."""
    R.ell(add(hd, (0, 2, -1.5)), (9.6 * r, 11 * r, 9.6 * r), y, 101, mat, .2); tube(R, y, [add(hd, (0, 7, -2)), add(hd, mix((0, 8, -3), peak, .6)), add(hd, peak)], (7.4 * r, 4.4 * r, .8), 101, mat, .2)
    R.ell(add(hd, (0, 0, 4.4 * r)), (6 * r, 7.6 * r, 5. * r), y, 102, 'hueco', 1.1)
    for i in range(15): g = -2.5 + i / 14 * 5.; R.ell(add(hd, (7. * r * sin(g), 1 + 8.6 * r * cos(g), 6.4 * r - 1.6 * (1 - cos(g)))), (1.7, 1.7, 1.7), y, 103, mat, 1.5)
    if eyes:
        for s in (-1, 1): R.ell(add(hd, (s * 2.7, .8, 9 * r)), (1.35, .95, .9), y, 106, eyes, 3.8)


def helm(R, y, hd, mat='hierro', trim='oro', eyes='hilo', r=1.):
    """Yelmo cerrado: quilla, rendija con dos brasas y respiraderos."""
    R.ell(add(hd, (0, 1, 0)), (7.9 * r, 9.6 * r, 8.4 * r), y, 101, mat, .8); R.cap(add(hd, (0, 9.6 * r, 3)), add(hd, (0, -7, 9.4 * r)), 1.5, 1.2, y, 104, trim, 1.7)
    for s in (-1, 1):
        R.cap(add(hd, (s * 1.4, .8, 8.6 * r)), add(hd, (s * 6.2, 2.2, 5.6 * r)), 1.15, .9, y, 105, 'hueco', 2.4); R.ell(add(hd, (s * 3.3, 1.4, 8.8 * r)), (1.3, .85, .8), y, 106, eyes, 3.6); tube(R, y, [add(hd, v) for v in ((s * 7.6, 4, 1), (s * 7.2, -4, 3), (s * 4, -9, 4.6))], (1.3, 1.4, .8), 107, trim, 1.2)
        for k in range(3): R.cap(add(hd, (s * (2 + k * 1.6), -2.6, 8.4 * r - k * .8)), add(hd, (s * (1.9 + k * 1.2), -5.6, 8 * r - k)), .5, .5, y, 108, 'hueco', 2.2)


def plates(R, y, c, mat='hierro', trim='oro', r=1., drop=4.4):
    """Hombreras en tres hojas."""
    for i, s in enumerate((1, -1)):
        for j in range(3): R.ell(add(c, (s * (17 + j * 2.) * (.5 + .5 * r), 9 - j * drop, 0)), ((8.6 - j * .8) * r, 5.4 * r, 8 * r), y, 86 + i * 6 - j, mat, 1. - .2 * j, keep=lambda p, q, r_: q > -.5); R.cap(add(c, (s * (12 + j * 2.), 6.6 - j * drop, 7 * r)), add(c, (s * (23 + j * 2.) * (.6 + .4 * r), 6 - j * drop, 3)), .95, .95, y, 89 + i * 6, trim, 2.)


def ring(R, y, o, r, tilt, part, mat, rad=1.2, turn=0., arc=TAU, start=0., n=26):
    """Aro inclinado en el aire; tilt: (cuánto sube, cuánto va al fondo)."""
    return tube(R, y, [add(o, (r * cos(t + turn), r * tilt[0] * sin(t + turn), r * tilt[1] * sin(t + turn))) for t in np.linspace(start, start + arc, n)], [rad] * n, part, mat, .4)
