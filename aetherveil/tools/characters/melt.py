"""Formas fundidas: las piezas de una criatura se unen como plastilina en vez de quedar como bolas en fila.

La unión suave de distancias viene de Inigo Quilez; la idea de usarla para modelar con código, de 3dbuildllm (o-bin, MIT).
Escribe en el mismo Raster que `ell` y `cap`, así que se pueden mezclar: misma luz, paleta, contorno y orden de profundidad.

    m = Melt(R, y, soft=5)
    m.ball(centro, radios, parte, material);  m.limb(a, b, radio_a, radio_b, parte, material)
    m.paint(facet=1.6)        # facet talla la superficie en planos, como piedra o hielo
"""
import math

import numpy as np

import figure as F

STEPS, NEAR = 44, .06


class Melt:
    def __init__(s, R, yaw, soft=4.):
        s.R, s.yaw, s.soft, s.bits = R, yaw, soft * R.k, []

    def ball(s, c, r, part, mat):
        k = s.R.k
        s.bits.append((np.array(c, float) * k, None, np.array(r, float) * k, 0, part, mat))

    def limb(s, a, b, ra, rb, part, mat):
        k = s.R.k
        s.bits.append((np.array(a, float) * k, np.array(b, float) * k, ra * k, rb * k, part, mat))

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
            e = s.far(bit, p)
            h = np.maximum(s.soft - np.abs(d - e), 0) / s.soft
            d = np.minimum(d, e) - h * h * s.soft / 4
        return d

    def paint(s, bias=0., facet=0., dark=0.):
        R, n = s.R, s.R.n
        q, w = math.sin(s.yaw), math.cos(s.yaw)
        v = np.array([-F.COS * q, F.SIN, F.COS * w])
        dx, dy = np.meshgrid(np.arange(n) + .5 - n / 2, np.arange(n) + .5 - F.FOOT)
        az = dy * F.SIN
        o = np.stack([dx * w - az * q, -dy * F.COS, dx * q + az * w], -1).reshape(-1, 3)
        t, live = np.full(len(o), 70.), np.arange(len(o))
        hit = np.zeros(len(o), bool)
        for _ in range(STEPS):                                  # desde quien mira hacia dentro
            d = s.all(o[live] + t[live, None] * v)
            hit[live[d < NEAR]] = True
            t[live] -= np.maximum(d, 0) * .92
            live = live[(d >= NEAR) & (t[live] > -70)]
            if not len(live):
                break
        at = np.flatnonzero(hit & (t + bias > R.z.reshape(-1)))
        if not len(at):
            return
        p = o[at] + t[at, None] * v
        g = np.stack([s.all(p + e) - s.all(p - e) for e in np.eye(3) * .35], -1)
        g /= np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9
        if facet:
            c = np.round(g * facet + (.21, .13, .3))
            c = np.where((c == 0).all(-1, keepdims=True), g, c)
            g = c / np.linalg.norm(c, axis=-1, keepdims=True)
        nx, nz = g[:, 2] * q + g[:, 0] * w, g[:, 2] * w - g[:, 0] * q
        tone = -.52 * nx + .62 * (g[:, 1] * F.COS - nz * F.SIN) + .58 * (nz * F.COS + g[:, 1] * F.SIN) - dark
        who = np.argmin([s.far(b, p) for b in s.bits], 0)
        part, mat = np.zeros(len(at), int), np.zeros(len(at), int)
        for i, bit in enumerate(s.bits):
            m = who == i
            part[m] = bit[4]
            mt = bit[5]
            if isinstance(mt, tuple):                           # (material, dónde, otro): `dónde` recibe el punto respecto a la pieza
                l = (p[m] - bit[0]) / R.k
                mat[m] = np.where(mt[1](l[:, 0], l[:, 1], l[:, 2]), F.NAMES.index(R.swap.get(mt[2], mt[2])), F.NAMES.index(R.swap.get(mt[0], mt[0])))
            else:
                mat[m] = F.NAMES.index(R.swap.get(mt, mt))
        R.z.reshape(-1)[at], R.tone.reshape(-1)[at] = t[at] + bias, tone
        R.part.reshape(-1)[at], R.mat.reshape(-1)[at] = part, mat
