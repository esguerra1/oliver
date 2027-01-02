"""Iconos de la 10.3, dibujados aquí: huevos de mascota y de Eco, caldos, elixires, cosechas mutadas y sus semillas.

  python3 tools/ui/build_icons6.py
"""
import numpy as np
from PIL import Image

from build_fish import bowl
from build_looks import X, Y, egg, hx, paint, save



def icon(name, im):
    save(name, np.asarray(im.convert('RGBA')).astype(float))


def near(x, y, r):
    return np.hypot(X - x, Y - y) < r


def ray(x, y, angle, lo, hi, wide):
    """Franja que sale de (x, y): cuánto a lo largo y a lo ancho."""
    u = (X - x) * np.cos(angle) + (Y - y) * np.sin(angle)
    v = np.abs(-(X - x) * np.sin(angle) + (Y - y) * np.cos(angle))
    return (u > lo) & (u < hi) & (v < wide * (1 - (u - lo) / (hi - lo)) + .4)


# --- Huevos: el motivo del jefe en la cáscara ------------------------------------------------------------
egg('egg_moth', ('#1c5a5e', '#2f9a94', '#6fdccb', '#d4fff2'), '#fff3b0', lambda x, y: (np.hypot(np.abs(x) - 4, y + 2) < 2.6) & (np.hypot(np.abs(x) - 4, y + 2) > 1.2) | (np.hypot(np.abs(x) - 3, y - 4) < 1.5) | ((np.abs(x) < .8) & (np.abs(y) < 7)))
egg('egg_beast', ('#4a2c22', '#8a5638', '#c98a5a', '#f2c894'), '#8fd15a', lambda x, y: (np.abs(x - 1.6 * np.sin(y * .7)) < .9) | (np.hypot(x - 4, y + 3) < 1.7) | (np.hypot(x + 4, y - 3) < 1.9))
ECHO = dict(
    grove=(('#17382c', '#2c6a4a', '#57a86c', '#b8ecae'), '#f29bc8', lambda x, y: (np.hypot(x, y) < 3.4) & (y < 1) | (np.abs(x) < .9) & (y > 0) & (y < 6) | (np.hypot(np.abs(x) - 6, y + 4) < 1.2)),
    cinder=(('#1d1420', '#3b2430', '#6a3a38', '#a85a44'), '#ffb03a', lambda x, y: (np.abs(x - 2 * np.sin(y * .8)) < 1.0) | (np.abs(y - 3 - .5 * x) < .8) & (x > 0) | (np.abs(y + 3 + .6 * x) < .8) & (x < 0)),
    dunes=(('#6a4320', '#b07a3a', '#e6b866', '#fff0bc'), '#3a7f92', lambda x, y: (np.hypot(x, y) < 4.4) & (np.hypot(x, y) > 3.0) | (np.hypot(x, y) < 1.4) | (np.abs(y - 9) < .8)),
    sunken=(('#123a55', '#1f6c88', '#4fb4c4', '#c4f6f2'), '#ffe2ec', lambda x, y: (np.hypot(x, y + 1) < 2.8) | (np.abs(y - 6 - 1.4 * np.sin(x)) < .9)),
    quartz=(('#3a2468', '#6d48b0', '#b084ee', '#f0dcff'), '#ffe07a', lambda x, y: (np.abs(x) + np.abs(y) * .6 < 4.4) & (np.abs(x) + np.abs(y) * .6 > 2.8) | (np.abs(x) < .7)),
    eclipse=(('#1c1420', '#40283a', '#7a4a44', '#c48a5a'), '#ffcf5a', lambda x, y: (np.hypot(x, y) < 5.2) & (np.hypot(x - 1.4, y) > 4.0) | (np.hypot(x, y) < 7.4) & (np.hypot(x, y) > 6.6) & ((np.arctan2(y, x) * 4 % 3.14) < 1.5)),
    mire=(('#121a1e', '#26383a', '#466462', '#84a89c'), '#ff9cc4', lambda x, y: (np.hypot((x + 3) * 1.5, y) < 2.3) | (np.hypot((x - 3) * 1.5, y) < 2.3) | (np.abs(y - 6) < .8) & (np.abs(x) < 4)),
    peaks=(('#2c4a66', '#5a88a8', '#a4d0e4', '#f4ffff'), '#e0503c', lambda x, y: (np.abs(y + 2 - .35 * x) < 1.2) | (np.abs(y - 4 - .35 * x) < 1.2)),
    court=(('#7a6a72', '#b8a4a8', '#eadcd8', '#ffffff'), '#d8403a', lambda x, y: (np.abs(x - 2.4 * np.sin(y * .6)) < .9) | (np.hypot(x - 4, y + 4) < 1.3) | (np.hypot(x + 4, y - 4) < 1.3)))
for zone, art in ECHO.items():
    egg('egg_echo_' + zone, *art)

# --- Caldos ----------------------------------------------------------------------------------------------
icon('food_broth_ember', bowl('#ffb27a', '#8a3a30', '#5a2028', '#ff7a2e', ('#fff0a0', '#c02f22', '#ffd27a'), '#ffd0a0'))
icon('food_broth_salt', bowl('#d8f2ff', '#4f7fa8', '#335a80', '#8ee0e8', ('#ffffff', '#ff9ab4', '#d8fbff'), '#e8fbff'))
icon('food_broth_sun', bowl('#ffe9a0', '#4c8a4a', '#2f5f3c', '#ffd23c', ('#8fd15a', '#ffffff', '#ff9a3d'), '#fff6c0'))


# --- Elixires: una redoma por cada cosecha rara ------------------------------------------------------------
def flask(ramp, mark, sign):
    body, neck, cork = near(15.5, 20, 9), (np.abs(X - 15.5) < 3) & (Y > 5) & (Y < 14), (np.abs(X - 15.5) < 2.5) & (Y > 2) & (Y < 7)
    a = paint(body | neck | cork, ('#4a5a78', '#7f95b4', '#b8cce0', '#eef8ff'), .95 - np.hypot(X - 11, Y - 12) / 22)
    juice = near(15.5, 20, 7.4) & (Y > 15 + .6 * np.sin(X))
    tone = np.clip(((.98 - np.hypot(X - 11, Y - 16) / 15) * 4).astype(int), 0, 3)
    a[juice, :3] = np.array([hx(c) for c in ramp])[tone][juice]
    a[juice & sign, :3] = hx(mark)
    a[cork, :3] = hx('#a86a42')
    a[cork & (X < 15), :3] = hx('#d89a62')
    a[near(11.5, 15.5, 1.5), :3] = 255
    return a


save('elixir_moon', flask(('#2a3470', '#4a5cb0', '#8698e6', '#d4dcff'), '#ffffff', near(16, 21, 4) & ~near(18, 19.6, 3.6)))
save('elixir_storm', flask(('#123a55', '#1f6f92', '#4fb4dc', '#c4f2ff'), '#fff6a0', (np.abs(X - 17 + (Y - 16) * .8) < 1.1) & (Y < 21) | (np.abs(X - 19 + (Y - 20) * .8) < 1.1) & (Y > 19.5) & (Y < 26) | (np.abs(Y - 20.5) < .8) & (X > 13) & (X < 19)))
save('elixir_sun', flask(('#8a3a10', '#e0801c', '#ffc23c', '#fff3a8'), '#ffffff', near(15.5, 21, 2.6) | (np.hypot(X - 15.5, Y - 21) > 3.6) & (np.hypot(X - 15.5, Y - 21) < 5) & ((np.arctan2(Y - 21, X - 15.5) * 4 % np.pi) < 1.3)))

# --- Cosechas ----------------------------------------------------------------------------------------------
PI = np.pi
leaf = ray(16, 11, -PI * .75, 0, 9, 3) | ray(16, 11, -PI * .25, 0, 9, 3) | ray(16, 11, -PI * .5, 0, 10, 2.4)
root = near(15.5, 17, 7) | ray(15.5, 20, PI * .5, 0, 11, 5) | ray(12, 21, PI * .68, 0, 9, 2) | ray(19, 21, PI * .32, 0, 9, 2)
a = paint(root, ('#3c4684', '#7484c8', '#b4c2f4', '#f2f5ff'), .98 - np.hypot(X - 11, Y - 12) / 20)
a[near(17, 18, 3.4) & ~near(18.8, 17, 3.0), :3] = hx('#fff6c8')
top = paint(leaf, ('#1f4a5c', '#2f7a80', '#58b8a8', '#b4f0d4'), .98 - np.hypot(X - 10, Y - 2) / 18)
a = np.where((top[..., 3:] > 0) & (a[..., 3:] == 0), top, a)
save('crop_moonroot', a)

stalk = ray(16, 17, PI * .5, 0, 15, 1.6) | ray(16, 27, -PI * .15, 0, 9, 2.4) | ray(16, 25, -PI * .85, 0, 9, 2.4)
petals = np.zeros_like(stalk)
for i in range(6):
    petals |= ray(16, 13, i * PI / 3 + .26, 0, 12, 3.6)
a = paint(stalk, ('#1a4450', '#2a7468', '#52a87c', '#9fe0a0'), .95 - np.hypot(X - 12, Y - 18) / 18)
top = paint(petals, ('#1c3f78', '#2f74b4', '#62bcec', '#dcf8ff'), 1.0 - np.hypot(X - 13, Y - 9) / 17)
a = np.where(top[..., 3:] > 0, top, a)
a[near(16, 13, 2.8), :3] = hx('#ffe96a')
a[near(15.4, 12.4, 1.2), :3] = 255
save('crop_stormbloom', a)

heart = near(11, 13, 5.6) | near(20, 13, 5.6) | ((np.abs(X - 15.5) < 10.2 - (Y - 14) * .86) & (Y > 13) & (Y < 26))
a = paint(heart, ('#a83c10', '#ee8a1c', '#ffca3c', '#fff6b0'), 1.02 - np.hypot(X - 10, Y - 10) / 20)
a[near(15.5, 15.5, 3.4), :3] = hx('#ffffff')
a[near(15.5, 15.5, 2.1), :3] = hx('#ffe27a')
leaf = (ray(15.5, 7.5, -PI * .8, 0, 8, 2.2) | ray(15.5, 7.5, -PI * .2, 0, 8, 2.2) | ray(15.5, 8.5, -PI * .5, 0, 8, 1.4))
top = paint(leaf, ('#2c5a2c', '#4c8c3c', '#86c452', '#d0f08c'), .95 - np.hypot(X - 10, Y - 3) / 16)
save('crop_sunheart', np.where((top[..., 3:] > 0) & (a[..., 3:] == 0), top, a))


# --- Semillas raras: la bellota de siempre, encendida --------------------------------------------------------
def seed(ramp, spark):
    from build_ui import ROOT
    a = np.asarray(Image.open(ROOT + '/icons/seed_wheat.png').convert('RGBA')).astype(float).copy()
    light = a[..., :3].max(-1) / 255
    solid = (a[..., 3] > 0) & (light > .16)
    a[solid, :3] = np.array([hx(c) for c in ramp])[np.clip((light * 3.6 - .6).astype(int), 0, 3)][solid]
    for x, y, r in ((6, 25, 2.4), (26, 6, 2.0), (25, 27, 1.5)):
        star = np.abs(X - x) * np.abs(Y - y) < .8
        star &= (np.abs(X - x) + np.abs(Y - y)) < r + 1.2
        a[star] = (*hx(spark), 255)
    return a


save('seed_moonroot', seed(('#2f3a78', '#6878c0', '#a8b8f2', '#eef2ff'), '#ffffff'))
save('seed_stormbloom', seed(('#14466c', '#2f86b8', '#6fd0f4', '#dcfaff'), '#fff6a0'))
save('seed_sunheart', seed(('#9a4410', '#e88c1c', '#ffc83c', '#fff6b0'), '#ffffff'))
