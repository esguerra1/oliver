"""Pinta los tres cuadros de la entrada (ui/opening.gd), por capas: el fondo, lo que va detrás de la gente y lo que va delante.

  python3 tools/story/build_opening.py      assets/story/<cuadro>_<capa>.png

valley: el Velo se llevaba a los que morían. table: aquel invierno sobraba un plato. tear: alguien lo rasgó.
Las personas no están aquí: son las del juego, en silueta. Requiere: pip install pillow numpy
"""
import os
import random

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'story')
W, H = 720, 270                                                # más ancho que cualquier celular: la cámara pasea
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] + [255] for c in s.split()], np.uint8)
Y, X = np.mgrid[0:H, 0:W].astype(float)
SKY = hx('#0b0a1a #100f26 #171634 #211f47 #2e2b5e #443f7c #665a9a')
BLUE = hx('#0d1424 #152036 #1e2f4a #2b4462 #3f6080 #6f93a8')
WOOD = hx('#150d14 #23151c #372128 #4f3030 #6e4636 #96663f #c8924f')
STONE = hx('#0c0a16 #171426 #252138 #37324f #524b6b #766d8c')
SNOW = hx('#3a4a72 #5f76a0 #93aecb #d2e6f0')
WARM = hx('#7a3a22 #c06a2c #f0a845 #ffe08a #fff6cf')
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
DITHER = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]


def noise(cell, seed, stretch=1.0):
    cy, cx = cell, cell * stretch
    g = np.random.default_rng(seed).uniform(-1, 1, (int(H / cy) + 3, int(W / cx) + 3))
    y, x = Y / cy, X / cx
    i, j = y.astype(int), x.astype(int)
    v, u = y - i, x - j
    v, u = v * v * (3 - 2 * v), u * u * (3 - 2 * u)
    return (g[i, j] * (1 - u) + g[i, j + 1] * u) * (1 - v) + (g[i + 1, j] * (1 - u) + g[i + 1, j + 1] * u) * v


def ridge(base, tall, seed, step=90):
    """Perfil de montañas: varias ondas quebradas."""
    r = np.random.default_rng(seed)
    y = np.full(W, float(base))
    for k in range(4):
        n = int(W / (step / 2 ** k)) + 3
        p = r.uniform(-1, 1, n)
        y += np.interp(np.arange(W), np.linspace(0, W, n), p) * tall / 2 ** k
    return np.round(y)


def ramp(pal, t, grain=0.35):
    """Tono continuo 0..1 a una rampa corta, con una trama mínima en los bordes de banda."""
    n = len(pal) - 1
    q = np.clip(t, 0, 1) * n
    i = np.floor(q + .5 + (DITHER - .5) * grain).astype(int)
    return pal[np.clip(i, 0, n)]


def blank():
    return np.zeros((H, W, 4), np.uint8)


def save(name, img):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(img).quantize(64, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert('RGBA').save(os.path.join(OUT, name + '.png'), optimize=True)


def stars(img, count, seed, low):
    r = random.Random(seed)
    for _ in range(count):
        x, y = r.randrange(2, W - 2), int(r.random() ** 1.5 * low) + 2
        c = r.choice((SKY[5], SKY[6], BLUE[5]))
        img[y, x] = c
        if r.random() < .08:
            img[y, x] = (255, 250, 235, 255)
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                img[y + dy, x + dx] = SKY[6]


def rect(img, x, y, w, h, c):
    img[max(0, int(y)):int(y + h), max(0, int(x)):int(x + w)] = c


def valley():
    sky = ramp(SKY, .10 + .72 * (Y / H) ** 1.5 + .10 * noise(46, 1, 3.2) + .05 * noise(18, 2, 4))
    stars(sky, 260, 4, 170)
    save('valley_back', sky)
    mid = blank()
    for base, tall, seed, tone, lit in ((158, 34, 11, 3, 4), (186, 24, 12, 2, 3), (206, 14, 13, 1, 2)):
        top = ridge(base, tall, seed)
        on = Y >= top[None, :]
        depth = Y - top[None, :]
        slope = np.gradient(top)[None, :] + .25 * noise(9, seed + 40)
        face = np.where((slope > .18) & (depth < 42 + 14 * noise(12, seed + 50)), lit, tone)
        mid[on] = SKY[face][on] if tone > 1 else BLUE[np.where(slope > .1, 2, 1)][on]
        rim = on & (depth < 1.2)
        mid[rim] = SKY[min(lit + 1, 6)]
    # la aldea al fondo, con las ventanas encendidas
    r = random.Random(8)
    for k in range(13):
        x = 236 + k * 19 + r.randrange(-5, 6)
        y = 222 + r.randrange(-7, 6)
        w, h = r.randrange(11, 17), r.randrange(8, 12)
        rect(mid, x, y - h, w, h + 24, BLUE[0])
        for q in range(w // 2 + 2):
            rect(mid, x - 2 + q, y - h - q * .8 - 1, w + 4 - 2 * q, 1, SNOW[0] if q > 1 else BLUE[1])
        rect(mid, x + 3, y - h + 3, 2, 3, WARM[2])
        if r.random() < .6:
            rect(mid, x + w - 5, y - h + 3, 2, 3, WARM[1])
    save('valley_mid', mid)
    hill = blank()
    top = np.round(232 - 22 * np.exp(-((np.arange(W) - 360) / 210.0) ** 2) + 2.5 * np.sin(np.arange(W) / 23.0) + 1.5 * np.sin(np.arange(W) / 7.3))
    on, depth = Y >= top[None, :], Y - top[None, :]
    hill[on] = STONE[np.clip(np.where(depth < 2, 3, np.where(depth < 7 + 4 * noise(10, 60), 2, np.where(noise(7, 61) > .55, 1, 0))), 0, 5)][on]
    for _ in range(420):                                       # hierba en el filo
        x = r.randrange(1, W - 1)
        for q in range(r.randrange(2, 7)):
            yy = int(top[x]) - q
            hill[yy, min(W - 1, x + (q // 3) * r.choice((-1, 1)))] = STONE[3 if q > 2 else 2]
    save('valley_front', hill)


def table():
    plank = (X // 34).astype(int)
    t = .30 + .05 * ((plank * 7919) % 5 - 2) / 2 + .05 * noise(26, 21, .25)
    for cx in (226, 494):                                      # la luz de las velas en la pared
        t = t + .34 * np.exp(-(((X - cx) / 128) ** 2 + ((Y - 150) / 92) ** 2))
    wall = ramp(WOOD, t * (1 - .35 * (Y < 26)))
    wall[(X % 34 < 1.4)] = WOOD[0]
    knots = (noise(8, 23, .6) > .78) & (X % 34 > 4)
    wall[knots] = WOOD[1]
    rect(wall, 0, 20, W, 9, WOOD[1])
    rect(wall, 0, 20, W, 2, WOOD[3])
    # ventana: la noche, nevando (los copos caen en el juego)
    rect(wall, 306, 44, 108, 84, WOOD[0])
    rect(wall, 309, 47, 102, 78, WOOD[4])
    rect(wall, 313, 51, 94, 70, BLUE[1])
    pane = (X >= 313) & (X < 407) & (Y >= 51) & (Y < 121)
    wall[pane] = ramp(BLUE, .28 + .30 * (Y - 51) / 70 + .10 * noise(20, 24, 2))[pane]
    far = ridge(106, 8, 25, 50)
    wall[pane & (Y > far[None, :])] = SNOW[0]
    wall[pane & (np.abs(Y - far[None, :]) < 1)] = SNOW[1]
    for x in (359,):
        rect(wall, x, 51, 3, 70, WOOD[4])
    rect(wall, 313, 84, 94, 3, WOOD[4])
    drift = pane & (Y > 117 - 3 * np.sin(X / 13.0))
    wall[drift] = SNOW[2]
    rect(wall, 303, 124, 114, 5, WOOD[5])
    for x, pots in ((120, 4), (540, 4)):                       # estantes
        rect(wall, x, 92, 84, 4, WOOD[4])
        rect(wall, x, 96, 84, 2, WOOD[0])
        for q in range(pots):
            a, h = x + 7 + q * 20, 9 + (q * 5) % 8
            rect(wall, a, 92 - h, 10, h, STONE[2])
            rect(wall, a, 92 - h, 3, h, STONE[3])
            rect(wall, a + 2, 90 - h, 6, 2, STONE[1])
    save('table_back', wall)
    front = blank()
    rect(front, 96, 200, 528, 15, WOOD[4])
    board = (X >= 96) & (X < 624) & (Y >= 200) & (Y < 215)
    front[board] = ramp(WOOD, .62 + .10 * noise(5, 30, 9) - .012 * np.abs(Y - 203))[board]
    rect(front, 96, 199, 528, 1, WOOD[6])
    rect(front, 96, 215, 528, 4, WOOD[1])
    rect(front, 96, 219, 528, 51, WOOD[0])
    cloth = (X >= 300) & (X < 420) & (Y >= 200) & (Y < 226 + 2 * np.sin(X / 6.0))
    front[cloth] = ramp(hx('#3a2130 #5b2f3c #83424a #ab6058'), .55 + .2 * np.sin(X / 7.0) - .25 * (Y > 215))[cloth]
    r = random.Random(3)
    for k, x in enumerate((150, 232, 360, 488, 570)):          # un plato por cabeza, y uno de más
        empty = k == 2
        plate = ((X - x) / 19) ** 2 + ((Y - 205) / 4.6) ** 2 < 1
        front[plate] = STONE[4] if not empty else STONE[5]
        inner = ((X - x) / 13) ** 2 + ((Y - 204.5) / 2.6) ** 2 < 1
        front[inner] = STONE[3] if empty else WARM[1]
        front[plate & (Y < 202.5)] = SNOW[3] if empty else STONE[5]
        if not empty:
            for _ in range(7):
                front[204 + r.randrange(-1, 2), x + r.randrange(-9, 10)] = WARM[3]
    for x in (196, 524):                                       # velas
        rect(front, x - 2, 184, 5, 17, WARM[4])
        rect(front, x + 1, 184, 2, 17, WARM[3])
        rect(front, x - 5, 200, 11, 3, STONE[4])
    for x in (288, 428):                                       # pan y jarra
        loaf = ((X - x) / 12) ** 2 + ((Y - 200) / 6) ** 2 < 1
        front[loaf & (Y < 204)] = WARM[1]
        front[loaf & (Y < 197)] = WARM[2]
    save('table_front', front)


def hood(img, cx, foot):
    """Quien lo rasgó: capucha y capa, de espaldas, con el filo de la luz. Sin nada que lo delate."""
    for y in range(44):
        v = y / 43
        half = (3.5 + 4.5 * (1 - (1 - min(v / .2, 1)) ** 2)) if v < .28 else 7 + 8.5 * ((v - .28) / .72) ** 1.3
        half = round(max(2, half if y > 1 else 2) + (.8 * np.sin(y * .9) if v > .85 else 0))
        sway = round(2.5 * max(0, v - .5) ** 1.5 * 2)
        yy = foot - 43 + y
        rect(img, cx - half + sway, yy, half * 2, 1, STONE[0])
        rect(img, cx - half + sway, yy, 1, 1, BLUE[4])
        rect(img, cx + half - 1 + sway, yy, 1, 1, BLUE[4])
        if .34 < v < .97:
            for fold in (-.45, .1, .55):
                rect(img, cx + half * fold + sway, yy, 1, 1, STONE[1])


def tear():
    d = np.abs(X - 360) / 360
    sky = ramp(SKY, .58 - .50 * d + .14 * noise(52, 31, .7) + .06 * noise(16, 32, .6) - .12 * (Y / H))
    stars(sky, 120, 9, 200)
    save('tear_back', sky)
    front = blank()
    top = np.round(226 + 5 * np.sin(np.arange(W) / 31.0) + ridge(0, 5, 35, 60))
    on, depth = Y >= top[None, :], Y - top[None, :]
    lit = np.clip(1.25 - np.abs(X - 360) / 190, 0, 1)
    slab = np.floor((X + 30 * noise(30, 36)) / 26) + np.floor((Y + 8 * noise(18, 37)) / 9) * 7
    shade = np.clip(lit * 3.4 - depth / 15 + (slab % 3) * .5, 0, 5).astype(int)
    front[on] = STONE[shade][on]
    front[on & (depth < 1.4)] = STONE[5]
    r = random.Random(6)
    for _ in range(26):                                        # lo que quedó de una aldea
        x = r.choice((r.randrange(20, 250), r.randrange(470, 700)))
        h, w = r.randrange(8, 38), r.randrange(4, 9)
        y0 = int(top[x]) + 3
        rect(front, x, y0 - h, w, h, STONE[1])
        side = x if x > 360 else x + w - 1
        rect(front, side, y0 - h, 1, h, STONE[4])
        rect(front, x - 1, y0 - h, w + 2, 2, STONE[2])
    hood(front, 360, 236)
    save('tear_front', front)


for paint in (valley, table, tear):
    paint()
