#!/usr/bin/env python3
"""El escenario de la ficha de personaje (ui/character_stage.gd): arco de piedra, cielo del Velo, islas lejanas y la tarima donde se está de pie.
    python3 tools/ui/build_stage.py [--look salida.png]"""
import math, os, random, sys
from PIL import Image, ImageDraw

W, H = 128, 152
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
hexa = lambda c: tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
SKY = [hexa(c) for c in ('#120e24', '#1b1638', '#29204f', '#3b2c66', '#573c7c')]
STONE = [hexa(c) for c in ('#1b1728', '#2c2740', '#423b5b', '#5e5678', '#857c9c')]
GOLD = [hexa(c) for c in ('#6a4226', '#b07a3a', '#f0c06a', '#fff0c0')]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
R = random.Random(11)


def main():
    im = Image.new('RGBA', (W, H))
    px = im.load()
    # Cielo a bandas con trama corta entre una y otra.
    for y in range(H):
        for x in range(W):
            t = y / 116 * 4 + (BAYER[y % 4][x % 4] / 16 - .5) * .35
            px[x, y] = SKY[max(0, min(4, int(t)))]
    for _ in range(46):
        x, y = R.randrange(18, W - 18), R.randrange(8, 92)
        px[x, y] = hexa(R.choice(['#8f86c8', '#cfe6ff', '#fff3c8']))
    for x, y in ((36, 30), (94, 44), (80, 20)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            px[x + dx, y + dy] = hexa('#eef4ff')
    d = ImageDraw.Draw(im)
    # Islas a lo lejos, a contraluz.
    for cx, cy, w in ((34, 78, 17), (98, 66, 13), (88, 96, 20)):
        for i in range(w // 2 + 3):
            half = w * (1 - (i / (w / 2 + 3)) ** 1.6) + R.randrange(-1, 2)
            d.line([(cx - half, cy + i), (cx + half, cy + i)], fill=hexa('#241c44' if i else '#4c4a86'))
        d.rectangle([cx - 3, cy - 6, cx - 2, cy], fill=hexa('#241c44'))
        d.ellipse([cx - 7, cy - 12, cx + 2, cy - 5], fill=hexa('#302858'))
    # Suelo y tarima redonda.
    for y in range(116, H):
        for x in range(W):
            t = (y - 116) / 36
            px[x, y] = STONE[1 if t > .55 or BAYER[y % 4][x % 4] / 16 < t else 0]
    for ry, shade in ((21, 0), (19, 3), (17, 2), (13, 1), (12, 2)):
        rx = int(ry * 2.55)
        d.ellipse([64 - rx, 134 - ry // 1 + 2, 64 + rx, 134 + ry - 6], fill=STONE[shade])
    for i in range(24):
        a = i * math.tau / 24
        x, y = 64 + math.cos(a) * 38, 132 + math.sin(a) * 11.4
        d.rectangle([int(x), int(y), int(x) + 1, int(y)], fill=GOLD[1 if i % 3 else 2])
    # El arco: dos columnas y las dovelas, con luz desde arriba a la izquierda.
    def block(x0, y0, x1, y1, lit):
        d.rectangle([x0, y0, x1, y1], fill=STONE[2 if lit else 1])
        d.line([(x0, y0), (x1, y0)], fill=STONE[4 if lit else 3])
        d.line([(x0, y0), (x0, y1)], fill=STONE[3 if lit else 2])
        d.line([(x0, y1), (x1, y1)], fill=STONE[0])
        d.line([(x1, y0), (x1, y1)], fill=STONE[0])
        for _ in range(3):
            x, y = R.randrange(x0 + 1, x1), R.randrange(y0 + 1, max(y0 + 2, y1))
            px[x, y] = STONE[1 if lit else 0]
    for side in (0, 1):
        x0 = 3 if side == 0 else W - 17
        for k, y in enumerate(range(50, 118, 12)):
            block(x0 + k % 2, y, x0 + 13 - k % 2, y + 11, side == 0)
        block(x0 - 3, 118, x0 + 16, 124, side == 0)
        block(x0 - 2, 44, x0 + 15, 49, side == 0)
        d.line([(x0 - 2, 47), (x0 + 15, 47)], fill=GOLD[1])
    for y in range(0, 50):
        for x in range(W):
            dx, dy = x + .5 - 64, y + .5 - 50
            r, a = math.hypot(dx, dy * 1.12), math.atan2(-dy, dx)
            if 47 <= r < 61:
                k = a / math.pi * 11
                edge = k - int(k) < .09
                lit = a > math.pi * .45
                px[x, y] = STONE[0] if edge or r >= 60 or r < 48 else STONE[4 if r >= 58.6 else 3 if r >= 57.5 else 2 if lit else 1]
                if 51.5 <= r < 53.2 and not edge:
                    px[x, y] = GOLD[1 if (int(k * 3) % 2) else 0]
            elif r >= 61:
                px[x, y] = STONE[0] if (x * 3 + y * 5) % 23 else STONE[1]
    for x in list(range(0, 3)) + list(range(W - 3, W)):
        for y in range(H):
            if px[x, y][:3] in [c[:3] for c in SKY]:
                px[x, y] = STONE[0]
    # Clave del arco: el ojo del Velo.
    d.polygon([(56, 0), (72, 0), (69, 13), (59, 13)], fill=STONE[3], outline=STONE[0])
    d.polygon([(64, 2), (68, 6), (64, 11), (60, 6)], fill=hexa('#8ff5e4'), outline=GOLD[2])
    px[63, 5] = (255, 255, 255, 255)
    # Hiedra y faroles.
    for x, y0, n in ((15, 50, 26), (111, 50, 18)):
        for i in range(n):
            xx = x + int(math.sin(i * .6) * 2)
            px[xx, y0 + i] = hexa('#3f7a4a')
            if i % 3 == 0:
                d.rectangle([xx - 1, y0 + i, xx + 1, y0 + i + 1], fill=hexa('#6fb35a' if i % 2 else '#4f9350'))
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'assets/ui/stage.png')
    (im.resize((W * 4, H * 4), 0) if len(sys.argv) > 2 else im).save(out)


main()
