"""Mascotas con cuerpo propio (las demás son crías de un enemigo)."""
import math

import build_characters as B
from creature import TAU, cos, drive, sin


def flame_pet(R, y, clip, u):
    """Brasita: una llama con cara que da brincos."""
    d = drive(clip, u)
    a = u * TAU
    hop = max(0., sin(a)) * 7 if clip == 'walk' else 1.5 + d['breath']
    sq = 1 + (.16 * sin(a) if clip == 'walk' else .04 * d['breath'])
    c = (0, hop + 10 * sq, 0)
    R.ell(c, (11 / sq, 10.5 * sq, 10.4 / sq), y, 3, 'flame', .2)
    for i, (x, z, h) in enumerate(((0, 0, 19), (-6, -2, 12), (6, -1, 13), (1, -7, 11))):
        lick = 1.6 * sin(a * 2 + i * 1.7)
        R.cap(B.add(c, (x, 3, z)), B.add(c, (x * 1.1 + lick, h, z - 2)), 6.4 - i * .7, .8, y, 3, 'flame' if i else 'lava', .4)
    R.ell(B.add(c, (0, -2.4, 6.6)), (6.4, 5.6, 4.2), y, 104, 'cream', .6)
    for s in (-1, 1):
        R.ell(B.add(c, (s * 4, 1.6, 9.2)), (2, 3, 1.6), y, 105, 'ink', 2.4)
        R.ell(B.add(c, (s * 3.4, 3, 10.4)), (.9, .9, .9), y, 106, 'cream', 4)
        R.ell((s * 6, hop + .8, 2), (3.6, 1.8, 4.2), y, 107, 'char', .4)


def drop_pet(R, y, clip, u):
    """Gotita rúnica: agua viva con una runa dentro; flota."""
    d = drive(clip, u)
    a = u * TAU
    wob = .10 * sin(a * (1 if clip == 'walk' else 1))
    h = 15 + 2 * sin(a)
    c = (0, h, 0)
    R.ell(c, (11.5 * (1 + wob), 11 * (1 - wob), 11 * (1 + wob)), y, 3, 'drop', .2)
    R.cap(B.add(c, (0, 5, 0)), B.add(c, (1.5 * sin(a), 21 - 40 * wob * .1, -1)), 7.6, .8, y, 3, 'drop', .2)
    R.ell(B.add(c, (-4.4, 5.4, 6.2)), (2.2, 3, 1.8), y, 104, 'cream', 1.6)
    for s in (-1, 1):
        R.ell(B.add(c, (s * 4, .6, 9.6)), (1.9, 2.7, 1.5), y, 105, 'ink', 2.4)
        R.ell(B.add(c, (s * 3.5, 1.8, 10.8)), (.9, .9, .9), y, 106, 'cream', 4)
    R.ell(B.add(c, (0, -4.6, 9.4)), (2.2, 1.1, 1.2), y, 106, 'glow', 2)
    for i in range(3):                                                                # runas que orbitan
        t = a + i * TAU / 3
        R.ell(B.add(c, (15 * cos(t), 2 * sin(t * 2), 15 * sin(t))), (2.1, 2.1, 2.1), y, 107 + i, 'aqua', 1)
