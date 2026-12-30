"""Peces, sopa y plato dorado, dibujados aquí: python3 tools/ui/build_fish.py"""
import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui import ROOT, small  # noqa: E402

INK = '#17101f'


def outline(im):
    out = Image.new('RGBA', im.size)
    a = im.getchannel('A')
    dark = Image.new('RGBA', im.size, INK)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        moved = Image.new('L', im.size)
        moved.paste(a, (dx, dy))
        out.paste(dark, (0, 0), moved)
    out.alpha_composite(im)
    return out


def fish(dark, mid, light, glint, fin, fat=7.0, eel=False):
    """Mira a la izquierda, un poco inclinado."""
    im = Image.new('RGBA', (32, 32))
    px = im.load()
    c = [tuple(int(q[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for q in (dark, mid, light, glint, fin)]
    for y in range(32):
        for x in range(32):
            u, v = x - 14.0, y - 16.0
            u, v = u * .94 - v * .34, u * .34 + v * .94                                # morro hacia arriba
            if eel:
                v += 4.2 * math.sin(u / 4.3)
                half = 3.4 * min(1, (u + 14) / 3) * max(0, 1 - max(0, u + 2) / 17) + .4 if -14 < u < 15 else 0
            else:
                half = fat * math.sqrt(max(0, 1 - (u / 11.5) ** 2)) if abs(u) < 11.5 else 0
            tail = not eel and 8.5 < u < 16 and abs(v) < (u - 7.0) * .95 and not (u > 13 and abs(v) < (u - 12.5) * 1.3)
            top = not eel and -5 < u < 5 and -fat - 3.4 + abs(u + 1) * .5 < v < -half + 1
            low = not eel and -2 < u < 4 and half - 1 < v < fat + 2.6 - abs(u) * .4
            if half and abs(v) <= half:
                k = v / half
                px[x, y] = c[2] if k < -.35 else c[1] if k < .45 else c[0]
                if not eel and -.4 < k < .5 and u > -4 and (int(u) + (int(v) % 2) * 2) % 4 == 0:
                    px[x, y] = c[0]
                if -.85 < k < -.5 and -7 < u < 3:
                    px[x, y] = c[3]
                if not eel and abs(u + 5.2) < .6 and abs(k) < .6:
                    px[x, y] = c[0]
            elif tail or top or low:
                px[x, y] = c[4] if (x + y) % 3 else c[0]
    ex, ey = (3, 11) if eel else (7, 15)
    if eel:                                                                         # la cabeza sigue la onda
        ex, ey = next((x + 2, y + 2) for x in range(32) for y in range(32) if px[x, y][3])
    ImageDraw.Draw(im).rectangle((ex, ey, ex + 1, ey + 1), fill='#ffffff')
    px[ex, ey + 1] = (23, 16, 31, 255)
    return outline(im)


def bowl(rim, side, dark, broth, bits, steam):
    im = Image.new('RGBA', (32, 32))
    d = ImageDraw.Draw(im)
    d.pieslice((4, 6, 27, 29), 0, 180, fill=side)
    d.pieslice((4, 10, 22, 28), 60, 180, fill=dark)
    d.rectangle((11, 27, 20, 29), fill=dark)
    d.ellipse((3, 13, 28, 21), fill=rim)
    d.ellipse((5, 14, 26, 20), fill=broth)
    for i, (x, y) in enumerate(((9, 16), (14, 18), (18, 15), (22, 17), (13, 15))):
        d.rectangle((x, y, x + 1, y), fill=bits[i % len(bits)])
    im = outline(im)
    d = ImageDraw.Draw(im)
    for x in (11, 19):
        for y in range(3, 11):
            d.point((x + round(1.4 * math.sin(y * .9 + x)), y), fill=steam)
    return im


ICONS = dict(
    fish_silver=fish('#4f7391', '#8fb6cc', '#cfe8f2', '#ffffff', '#6f98b4', 5.6),
    fish_ember=fish('#a83a2a', '#ec7440', '#ffb066', '#fff0c0', '#ffcf5a', 7.4),
    fish_moon=fish('#4b3a86', '#8a6cd0', '#c9b2ff', '#ffffff', '#6ff0e4', eel=True),
    fish_gold=fish('#a86a14', '#f0b429', '#ffe27a', '#ffffff', '#fff2b8', 8.2),
    food_soup=bowl('#9ad0e0', '#3c7f9c', '#28607c', '#e9d9a0', ('#ff9a6e', '#8df0a0', '#ffffff'), '#e8f6ff'),
    food_eel=bowl('#c9b2ff', '#6a4fa8', '#4b3a86', '#5fe0d4', ('#ffffff', '#c9b2ff'), '#bffcf4'),
    food_feast=bowl('#fff2b8', '#f0b429', '#a86a14', '#ff9a6e', ('#fff2b8', '#8df0a0', '#ffe27a'), '#fff2b8'))
for name, im in ICONS.items():
    im.save(os.path.join(ROOT, 'icons', name + '.png'), optimize=True)
    small(im, 20).save(os.path.join(ROOT, 'icons', 'small', name + '.png'), optimize=True)
print(len(ICONS), 'iconos')
