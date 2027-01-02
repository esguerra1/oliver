"""Objetos de La Raíz Flotante: la casa con porche, el granero, la huerta, los muebles y lo que solo crece en casa.

  python3 tools/world/build_props.py cabin_1 well barn_1 ...      (los dibuja el mismo guion que el resto)
"""
import math
import random

import build_props as P
from build_props import F, Scene, block, roof

F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    moss='#2c4a34 #4a7340 #7ba452 #b9d472 #1c3226', barnred='#5a2430 #8a3a3c #b85c4c #e39272 #3a1824', thatch='#7a5430 #b0813e #dcb35c #f7e09a #4e3424',
    moonleaf='#33407a #5a6cb8 #93a6e6 #e6ecff #222a54', storm='#2a5a8c #3f8fc8 #82d2f2 #f2fdff #1a3a60', sunny='#a86a18 #e8a428 #ffd95a #fff8c4 #6a3c14',
    paper='#a88f6c #d4bd92 #f0e2bc #fffbe8 #7a6450', water='#1d5a80 #2c86a8 #56b8c4 #c2f4ee #143e5c').items()})
F.NAMES[:] = list(F.MAT)


def lilies():
    """Nenúfares del estanque."""
    s = Scene(70, foot=40)
    for i, (x, z, r) in enumerate(((-12, 2, 7), (4, -6, 6), (11, 8, 7.4), (-2, 13, 5.4))):
        s.ball(x, 1, z, (r, 1.2, r * .8), 'grass', 1 + i, .6, keep=lambda p, q, r_: abs(math.atan2(0, 1)) >= 0)
    for x, z in ((-12, 2), (11, 8)):
        for k in range(5):
            a = k / 5 * math.tau
            s.ball(x + math.cos(a) * 2, 4, z + math.sin(a) * 1.6, (2, 2.4, 1.6), 'coral', 10, .9)
        s.ball(x, 5.4, z, 1.4, 'gold', 11, 2)
    return s.image()


def rowboat():
    s = Scene(110, foot=70)
    for i in range(30):
        u = i / 29 * 2 - 1
        w = 11 * math.sqrt(max(.02, 1 - u * u * .92))
        s.ball(u * 32, 5 + 5 * u * u, 0, (2.6, 4.4, w), 'plank', 1, -.1)
        s.ball(u * 29, 9 + 5 * u * u, 0, (2.4, 1.4, w * .72), 'trunk', 2, -.4)
    for x in (-9, 9):
        s.rod((x, 11, -8), (x, 11, 8), 1.8, 1.8, 'paper', 3)
    s.rod((-22, 14, 10), (20, 11, 14), 1.1, 1.1, 'paper', 4)
    s.ball(23, 11, 14, (5, 1.4, 2.4), 'paper', 4)
    return s.image()


# ---------------------------------------------------------------- por dentro


import numpy as np  # noqa: E402

HOME = dict(
    lilies=lilies, rowboat=rowboat)
