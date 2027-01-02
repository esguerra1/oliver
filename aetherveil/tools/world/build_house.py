"""Pinta el interior de la cabaña, uno por nivel: pared de tablas o de yeso, ventanas al vacío estrellado, suelo de madera y alfombra.

  python3 tools/world/build_house.py      assets/world/house_{1,2,3}.png y su alfombra, house_rug_{1,2,3}.png

Los muebles son WorldProp y los coloca HomeGround (HomeState.ROOMS tiene las mismas medidas que SIZES).
"""
import os
import random

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
W, H = 720, 420
CX, CY = 360, 230                                                    # (0, 0): centro del suelo
SIZES = ((200, 116), (276, 140), (356, 168))                          # ancho y alto del suelo
WALL = 62
WINDOWS = ((-66,), (52,), (60,))                                        # donde no cuelga nada (Decor.ROOM_SPOTS) ni hay mueble alto
hx = lambda s: [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in s.split()]
INK = hx('#0d0a16 #17101f #241a30')
WOOD = hx('#3e2830 #6a4440 #8a5c4a #a87a5a #d0a578')
FLOOR = hx('#4a3038 #6e4a44 #845a4c #986c56 #b48a68')
PLASTER = hx('#5a4a60 #8a7480 #b09a98 #d0bcac #ece0c8')
RUGS = (hx('#5a2a52 #8a4468 #b8667a #ffd98a'), hx('#2f2a6a #5a48b8 #7f6be0 #8ff5e4'), hx('#1f4a5a #2f7a86 #5ab8b4 #ffd98a'))
SKY = hx('#171634 #2e2b5e #5a48b8 #8ff5e4')

for level, (w, h) in enumerate(SIZES):
    rnd = random.Random(level + 3)
    img = np.zeros((H, W, 3), np.uint8)
    img[:] = INK[0]
    x0, x1, y0, y1 = CX - w // 2, CX + w // 2, CY - h // 2, CY + h // 2
    # suelo: tablas a lo largo con juntas y vetas
    for y in range(y0, y1):
        row, inside = divmod(y - y0, 9)
        shift = (row * 37) % 52
        for x in range(x0, x1):
            plank, along = divmod(x - x0 + shift, 52)
            t = 2 + ((row * 7 + plank * 13) % 5 == 0) - ((row * 5 + plank * 3) % 4 == 0)
            if inside == 0 or along == 0:
                t = 0
            elif inside == 1:
                t += 1
            elif (x * 3 + row * 29 + (y % 3) * 11) % 41 == 0:
                t -= 1
            img[y, x] = FLOOR[max(0, min(4, t))]
    img[y0:y0 + 5, x0:x1] = (img[y0:y0 + 5, x0:x1] * .62).astype(np.uint8)      # sombra de la pared
    # pared del fondo
    top = y0 - WALL
    for y in range(top, y0):
        v = y - top
        for x in range(x0, x1):
            u = x - x0
            if level == 0 or v > WALL - 20:                                  # tablas (zócalo si es de yeso)
                t = 0 if u % 13 == 0 else 3 if u % 13 == 1 else 2 - ((u // 13) % 3 == 0) + ((u * 7 + v * 5) % 47 == 0)
                c = WOOD[t]
            else:
                c = PLASTER[3 if (u * 5 + v * 11) % 53 else 2] if level == 1 else PLASTER[4 if (u // 9 + v // 9) % 2 else 3]
            img[y, x] = c
    img[y0 - 20:y0 - 18, x0:x1] = WOOD[4]
    img[y0 - 3:y0, x0:x1] = WOOD[0]
    img[top:top + 5, x0:x1] = WOOD[1]
    img[top + 4, x0:x1] = WOOD[0]
    for i in range(1, 3 + level):                                           # vigas verticales
        x = x0 + w * i // (3 + level)
        img[top:y0, x - 3:x + 3] = WOOD[1]
        img[top:y0, x - 3] = WOOD[3]
        img[top:y0, x + 2] = WOOD[0]
    # ventanas con vistas al vacío
    for at in WINDOWS[level]:
        x = CX + at - 13
        img[top + 10:top + 38, x - 2:x + 28] = WOOD[0]
        img[top + 11:top + 37, x - 1:x + 27] = WOOD[4]
        for yy in range(top + 13, top + 35):
            for xx in range(x + 1, x + 25):
                img[yy, xx] = SKY[1 if (yy + xx // 5) % 13 < 8 else 0]
        for _ in range(9):
            img[top + 13 + rnd.randrange(22), x + 1 + rnd.randrange(24)] = SKY[rnd.choice((2, 3))]
        img[top + 23:top + 25, x + 1:x + 25] = WOOD[3]
        img[top + 13:top + 35, x + 12:x + 14] = WOOD[3]
        cloth = RUGS[level]
        for yy in range(top + 11, top + 34):
            for side in (0, 1):
                for q in range(max(2, 8 - (yy - top - 11) // 4)):
                    xx = x - 1 + q if side == 0 else x + 26 - q
                    img[yy, xx] = cloth[1 + (q % 3 == 0)]
        img[top + 9:top + 11, x - 5:x + 31] = WOOD[4]
    # alfombra ovalada con cenefa
    Y, X = np.mgrid[0:H, 0:W]
    d = np.hypot((X - CX) / (w * .24), (Y - CY - 14) / (h * .27))
    a = np.arctan2((Y - CY - 14) / (h * .27), (X - CX) / (w * .24))
    rug = RUGS[level]
    bare = img.copy()
    for limit, color in ((1.0, 0), (.95, 1), (.82, 3), (.77, 1), (.5, 2), (.44, 1)):
        img[d < limit] = rug[color]
    img[(d < .72) & (d > .55) & (np.abs(np.sin(a * 6)) > .86)] = rug[3]
    img[(d < .3) & (np.abs(np.sin(a * 2)) < .5 - d)] = rug[3]
    # la alfombra va aparte: se quita al poner otra (Decor.ROOM)
    x2, y2, x3, y3 = int(CX - w * .24) - 1, int(CY + 14 - h * .27) - 1, int(CX + w * .24) + 2, int(CY + 14 + h * .27) + 2
    Image.fromarray(np.dstack([img, (d < 1.0) * np.uint8(255)])[y2:y3, x2:x3]).save(os.path.join(ROOT, 'assets', 'world', 'house_rug_%d.png' % (level + 1)), optimize=True)
    img = bare
    # paredes laterales y frontal, vistas de canto
    img[top - 6:y1 + 10, x0 - 8:x0] = WOOD[1]
    img[top - 6:y1 + 10, x1:x1 + 8] = WOOD[1]
    img[top - 6:top, x0 - 8:x1 + 8] = WOOD[3]
    img[y1:y1 + 10, x0 - 8:x1 + 8] = WOOD[1]
    img[y1:y1 + 2, x0:x1] = WOOD[3]
    img[top - 6:y1 + 10, x0 - 8] = WOOD[3]
    img[top - 6:y1 + 10, x1 + 7] = WOOD[0]
    img[y1 + 9, x0 - 8:x1 + 8] = WOOD[0]
    # puerta abierta al sur: felpudo y luz de fuera
    img[y1 - 1:y1 + 10, CX - 15:CX + 15] = SKY[2]
    img[y1 + 5:y1 + 10, CX - 13:CX + 13] = SKY[3]
    img[y1 - 12:y1 - 2, CX - 13:CX + 13] = rug[0]
    img[y1 - 11:y1 - 3, CX - 12:CX + 12] = rug[2]
    img[y1 - 9:y1 - 5, CX - 9:CX + 9:3] = rug[3]
    for x in (CX - 17, CX + 15):
        img[y1 - 2:y1 + 10, x:x + 2] = WOOD[4]
    Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', 'house_%d.png' % (level + 1)), optimize=True)
print('casas', len(SIZES))
