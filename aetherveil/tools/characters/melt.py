"""Formas fundidas: las piezas de una criatura se unen como plastilina en vez de quedar como bolas en fila.

La unión suave de distancias viene de Inigo Quilez; la idea de usarla para modelar con código, de 3dbuildllm (o-bin, MIT).
Escribe en el mismo Raster que `ell`: misma luz, paleta, contorno y orden de profundidad, así que se mezclan sin más.

build_enemies.Raster ya funde solo cada parte que lleve algún `cap`. A mano, para mandar en la mezcla o tallar piedra:

    m = Melt(R, y, soft=5)
    m.ball(centro, radios, parte, material);  m.limb(a, b, radio_a, radio_b, parte, material)
    m.paint(facet=1.6)        # facet talla la superficie en planos, como piedra o hielo
"""
import math

import numpy as np

import figure as F

STEPS, NEAR = 44, .06


class Melt:
    def __init__(s, R, yaw, soft=None, unit=False):
        """soft: cuánto se mezclan las piezas (sin él, según el grosor de cada una). unit: los dibujos de material reciben el punto en radios"""
        s.R, s.yaw, s.unit, s.bits = R, yaw, unit, []
        s.soft = soft and soft * R.k

    def ball(s, c, r, part, mat, bias=0.):
        k = s.R.k
        r = np.array(r, float) * k
        s.bits.append((np.array(c, float) * k, None, r, 0, part, mat, bias, s.soft or .8 * r.min()))

    def limb(s, a, b, ra, rb, part, mat, bias=0.):
        k = s.R.k
        a, b = np.array(a, float) * k, np.array(b, float) * k
        s.bits.append((a, b, ra * k, rb * k, part, mat, bias, s.soft or .35 * min(ra, rb) * k))

    @staticmethod
    def far(bit, p):
        """distancia de los puntos p a una pieza"""
        a, b, ra, rb = bit[:4]
        q = p - a
        if b is None:
            u = np.linalg.norm(q / ra, axis=-1)
            return u * (u - 1) / (np.linalg.norm(q / ra ** 2, axis=-1) + 1e-6)
        ba = b - a
        h = np.clip((q @ ba) / (ba @ ba + 1e-9), 0, 1)
        return np.linalg.norm(q - h[..., None] * ba, axis=-1) - (ra + (rb - ra) * h)

    def all(s, p):
        d = s.far(s.bits[0], p)
        for bit in s.bits[1:]:
            e, k = s.far(bit, p), bit[7]
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.minimum(d, e) - h * h * k / 4
        return d

    def frame(s, q, w):
        """lo que ocupan las piezas en el lienzo, y a qué distancia empiezan y acaban"""
        lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for a, b, ra, rb, *_ in s.bits:
            for c, r in ((a, np.max(ra)),) + (() if b is None else ((b, rb),)):
                wx, wz = c[2] * q + c[0] * w, c[2] * w - c[0] * q
                at = np.array((s.R.n / 2 + wx, F.FOOT - c[1] * F.COS + wz * F.SIN, wz * F.COS + c[1] * F.SIN))
                lo, hi = np.minimum(lo, at - r - 2), np.maximum(hi, at + r + 2)
        x0, y0 = np.maximum(lo[:2], 0).astype(int)
        x1, y1 = np.minimum(hi[:2] + 1, s.R.n).astype(int)
        return x0, x1, y0, y1, lo[2], hi[2]

    def paint(s, bias=0., facet=0., dark=0., floor=None):
        """floor: altura del suelo; lo que queda enterrado no se dibuja"""
        R = s.R
        s.bits.sort(key=lambda b: -b[7])
        q, w = math.sin(s.yaw), math.cos(s.yaw)
        x0, x1, y0, y1, back, front = s.frame(q, w)
        if x0 >= x1 or y0 >= y1:
            return
        g_ = np.s_[y0:y1, x0:x1]
        old, shape = R.z[g_].reshape(-1), (y1 - y0, x1 - x0)
        v = np.array([-F.COS * q, F.SIN, F.COS * w])
        dx, dy = np.meshgrid(np.arange(x0, x1) + .5 - R.n / 2, np.arange(y0, y1) + .5 - F.FOOT)
        az = dy * F.SIN
        o = np.stack([dx * w - az * q, -dy * F.COS, dx * q + az * w], -1).reshape(-1, 3)
        t, live = np.full(len(o), front), np.arange(len(o))
        hit = np.zeros(len(o), bool)
        for _ in range(STEPS):                                  # desde quien mira hacia dentro
            d = s.all(o[live] + t[live, None] * v)
            hit[live[d < NEAR]] = True
            t[live] -= np.maximum(d, 0) * .92
            live = live[(d >= NEAR) & (t[live] > back)]
            if not len(live):
                break
        at = np.flatnonzero(hit)
        if not len(at):
            return
        p = o[at] + t[at, None] * v
        who = np.argmin([s.far(b, p) for b in s.bits], 0)
        z = t[at] + bias + np.array([b[6] for b in s.bits])[who]
        seen = z > old[at]
        if floor is not None:
            seen &= p[:, 1] > floor
        at, p, who, z = at[seen], p[seen], who[seen], z[seen]
        g = np.stack([s.all(p + e) - s.all(p - e) for e in np.eye(3) * .35], -1)
        g /= np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9
        if facet:
            c = np.round(g * facet + (.21, .13, .3))
            c = np.where((c == 0).all(-1, keepdims=True), g, c)
            g = c / np.linalg.norm(c, axis=-1, keepdims=True)
        nx, nz = g[:, 2] * q + g[:, 0] * w, g[:, 2] * w - g[:, 0] * q
        tone = -.52 * nx + .62 * (g[:, 1] * F.COS - nz * F.SIN) + .58 * (nz * F.COS + g[:, 1] * F.SIN) - dark
        part, mat = np.zeros(len(at), int), np.zeros(len(at), int)
        name = lambda m: F.NAMES.index(R.swap.get(m, m))
        for i, bit in enumerate(s.bits):
            m = who == i
            if not m.any():
                continue
            part[m], mt = bit[4], bit[5]
            if isinstance(mt, tuple) and mt[1].__code__.co_argcount == 1:       # `dónde` de un argumento: el avance por el miembro, de 0 a 1
                ba = bit[1] - bit[0]
                mat[m] = np.where(mt[1](np.clip((p[m] - bit[0]) @ ba / (ba @ ba + 1e-9), 0, 1)), name(mt[2]), name(mt[0]))
            elif isinstance(mt, tuple):                         # (material, dónde, otro): `dónde` recibe el punto respecto a la pieza
                l = (p[m] - bit[0]) / (bit[2] if s.unit else R.k)
                mat[m] = np.where(mt[1](l[:, 0], l[:, 1], l[:, 2]), name(mt[2]), name(mt[0]))
            else:
                mat[m] = name(mt)
        put = np.unravel_index(at, shape)
        for sheet, value in ((R.z, z), (R.tone, tone), (R.part, part), (R.mat, mat)):
            sheet[g_][put] = value
