"""Prepara iconos, efectos, sonidos y marcos de la interfaz. Requiere: pip install pillow numpy

  python3 tools/ui/build_ui.py CARPETA_PACKS

Los packs originales (todos CC0) y sus autores están en CREDITS.md. Solo se copian los archivos que usa el juego.
Los marcos de la interfaz se dibujan aquí.
"""
import glob
import math
import os
import shutil
import sys

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets')
PACKS = sys.argv[1] if len(sys.argv) > 1 else ''

# nombre en el juego: archivo de "496 pixel art icons for medieval/fantasy RPG"
ICONS = dict(
    scythe_1='S_Wind03', scythe_2='S_Shadow08', scythe_ult='S_Shadow07',
    axe_1='S_Earth05', axe_2='S_Buff12', axe_ult='S_Earth06', staff_1='S_Ice09', staff_2='S_Holy01', staff_ult='S_Light02',
    basic_scythe='S_Sword20', basic_axe='S_Sword16', basic_staff='S_Sword19',
    race_mycelid='S_Poison09', race_cinderforged='S_Fire06', race_noctalid='S_Shadow16', race_galid='S_Ice06',
    chest_bark='A_Armour01', chest_ash='A_Armor05', chest_salt='A_Armour02', chest_plain='A_Clothing02', chest_gold='A_Armour03',
    cape_bark='I_WolfFur', cape_ash='I_FoxTail', cape_salt='I_Fabric', cape_plain='I_BatWing',
    nexus_bark='Ac_Medal03', nexus_ash='Ac_Necklace01', nexus_salt='Ac_Necklace07', nexus_plain='Ac_Medal02', nexus_prism='Ac_Medal04',
    potion='P_Red02', ether='P_Blue05', bomb='P_Orange06', amber='P_Yellow01', coin='I_GoldCoin', tears='I_Sapphire', fragments='I_Opal',
    rune_echo='S_Magic06', rune_blood='I_Ruby', rune_gravity='I_Amethist', rune_rescue='I_Jade', rune_haste='I_Agate', rune_ember='I_Crystal02',
    food_stew='I_C_Meat', food_bread='I_C_Bread', food_pie='I_C_Pie', food_fish='I_C_Fish', food_mush='I_C_Mushroom', food_berry='I_C_Mulberry',
    t_power='S_Sword15', t_crit='S_Dagger04', t_bleed='S_Sword07', t_execute='S_Shadow15', t_cleave='S_Sword17',
    t_health='S_Holy03', t_armor='E_Metal08', t_regen='S_Poison03', t_thorns='S_Poison08', t_second='S_Holy07',
    t_haste='S_Magic02', t_ult='S_Thunder01', t_element='S_Magic11', t_dash='S_Wind07', t_echo='S_Light01',
    dash='A_Shoes07', map='I_Map', chest='I_Chest02', scroll='I_Scroll', key='I_Key05', book='W_Book06')

FX = dict(hit='10_weaponhit', magic='5_magickahit', fire='16_sunburn', frost='19_freezing', spore='17_felspell', casting='4_casting',
          nebula='12_nebula', phantom='14_phantom', circle='8_protectioncircle', flame='6_flamelash', vortex='13_vortex', midnight='18_midnight')

SFX80 = dict(swing_1='blade_01', swing_2='blade_02', swing_3='blade_03', hit_1='creature_hurt_01', hit_2='creature_hurt_02', die='creature_die_01', roar='creature_roar_02', growl='creature_monster_03',
             slime='creature_slime_02', slime_2='creature_slime_04', coin='item_coins_01', coin_2='item_coins_03', gem='item_gem_02', gem_2='item_gem_04', pick='item_misc_03', stone='stones_02', stone_2='stones_04',
             spell='spell_01', spell_2='spell_02', fire='spell_fire_03', fire_2='spell_fire_06', forge='metal_02', forge_2='metal_03', ui='misc_01', open='book_02', close='book_04', lock='lock_02', wood='wood_03', chain='chain_02')


def small(im, size):
    """Reducción por áreas con borde limpio: los iconos pequeños del HUD."""
    a = np.asarray(im.convert('RGBA')).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    b = np.stack([np.asarray(Image.fromarray(a[..., i].astype(np.float32)).resize((size, size), Image.BOX)) for i in range(4)], -1)
    alpha = b[..., 3:]
    rgb = np.where(alpha > 0, b[..., :3] / np.maximum(alpha, 1) * 255, 0)
    mean = rgb.mean((0, 1), keepdims=True)
    rgb = np.clip((rgb - mean) * 1.12 + mean, 0, 255)
    return Image.fromarray(np.concatenate([rgb, np.where(alpha > 110, 255, 0)], -1).astype(np.uint8))


def packs():
    src = glob.glob(os.path.join(PACKS, '496*', 'x_*', '**', 'W_Axe013.png'), recursive=True)[0]
    os.makedirs(os.path.join(ROOT, 'icons', 'small'), exist_ok=True)
    for name, file in ICONS.items():
        im = Image.open(os.path.join(os.path.dirname(src), file + '.png')).convert('RGBA')
        im = im.crop((1, 1, 33, 33)) if im.size == (34, 34) else im
        im.save(os.path.join(ROOT, 'icons', name + '.png'), optimize=True)
        small(im, 20).save(os.path.join(ROOT, 'icons', 'small', name + '.png'), optimize=True)
    for name, file in FX.items():
        im = Image.open(glob.glob(os.path.join(PACKS, 'free-pixel-effects-pack', 'x_*', file + '_spritesheet.png'))[0]).convert('RGBA')
        im.save(os.path.join(ROOT, 'vfx', 'fx_' + name + '.png'), optimize=True)
        n = im.width // 100
        a = np.asarray(im)[..., 3].reshape(im.height // 100, 100, n, 100).any((1, 3)).reshape(-1)
        print('fx', name, n, 'x', im.height // 100, 'cuadros', int(np.nonzero(a)[0].max()) + 1)
    for name, file in SFX80.items():
        shutil.copy(glob.glob(os.path.join(PACKS, '80-cc0-rpg-sfx', 'x_*', file + '.ogg'))[0], os.path.join(ROOT, 'sfx', name + '.ogg'))


def weapons():
    """Iconos de las armas, dibujados con el mismo modelo que lleva el personaje en la mano."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'characters'))
    import build_characters as B
    import figure as F
    F.FOOT = 40.
    for name, put, c in (('scythe', B.aether_scythe, (-7, -4)), ('axe', B.seismic_axe, (-7, -6)), ('staff', B.prismatic_staff, (-8, -9))):
        R = F.Raster(64)
        cell, k = R.ell, .62
        R.ell = lambda p, r, *a, **q: cell([v * k for v in p], [v * k for v in r], *a, **q)
        put(R, dict(weapon=((c[0], 14 + c[1], 0), np.array((.62, .78, 0)), np.array((-.78, .62, 0)))), 0.)
        o = R.draw()[0]
        ys, xs = np.nonzero(o[..., 3])
        cy, cx = (ys.min() + ys.max()) // 2, (xs.min() + xs.max()) // 2
        im = Image.fromarray(np.pad(o, ((20, 20), (20, 20), (0, 0)))).crop((cx + 4, cy + 4, cx + 36, cy + 36))
        im.save(os.path.join(ROOT, 'icons', name + '.png'), optimize=True)
        small(im, 20).save(os.path.join(ROOT, 'icons', 'small', name + '.png'), optimize=True)


# ---------------------------------------------------------------- marcos
hx = lambda c: tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
INK, DARK, MID, LIGHT, GOLD, PALE = map(hx, ('#120e1e', '#1c1830', '#2b2546', '#4a3f70', '#c79a4b', '#f3d9a0'))


def frame(size, fill, border, hi, corner=None, inner=None):
    a = np.zeros((size, size, 4), np.uint8)
    a[:] = INK
    a[1:-1, 1:-1] = border
    a[1, 2:-2] = hi
    a[2:-2, 1] = hi
    a[2:-2, 2:-2] = inner or INK
    a[3:-3, 3:-3] = fill
    for y in (0, -1):
        for x in (0, -1):
            a[y, x] = 0
    if corner:
        for y, x in ((1, 1), (1, -2), (-2, 1), (-2, -2)):
            a[y, x] = corner
        for y in (2, 3, -3, -4):
            for x in (2, 3, -3, -4):
                a[y, x] = corner if (abs(y) in (2, 3) and abs(x) in (2, 3)) else a[y, x]
    return a


def save(name, a):
    Image.fromarray(a).save(os.path.join(ROOT, 'ui', name + '.png'), optimize=True)


def frames():
    # Un solo marco para todas las ventanas: borde doble (oro fuera, pizarra dentro) sobre #121521.
    panel = frame(24, hx('#121521'), GOLD, PALE, PALE)
    panel[4, 4:-4] = panel[-5, 4:-4] = hx('#2f3650')
    panel[4:-4, 4] = panel[4:-4, -5] = hx('#2f3650')
    save('panel', panel)
    save('box', frame(16, hx('#0c0e17'), hx('#3a4262'), hx('#525c84')))
    save('slot', frame(16, hx('#1a1e2e'), hx('#2f3650'), hx('#46507a')))
    save('button', frame(16, hx('#3a3160'), LIGHT, hx('#8a7cc0')))
    save('button_hover', frame(16, hx('#524684'), GOLD, PALE))
    save('button_pressed', frame(16, hx('#241d40'), GOLD, GOLD))
    save('button_disabled', frame(16, hx('#221d36'), hx('#332c4e'), hx('#3a3258')))
    ring = frame(16, (0, 0, 0, 0), (255, 255, 255, 255), (255, 255, 255, 255), inner=(255, 255, 255, 90))      # se tiñe con la rareza
    save('ring', ring)
    bar = np.zeros((10, 16, 4), np.uint8)                                                 # hueco de barra
    bar[:] = INK
    bar[1:-1, 1:-1] = hx('#3b2f58')
    bar[1, 1:-1] = hx('#6d5f9e')
    bar[2:-2, 2:-2] = hx('#0d0a16')
    for y, x in ((0, 0), (0, -1), (-1, 0), (-1, -1)):
        bar[y, x] = 0
    save('bar', bar)
    fill = np.zeros((6, 4, 4), np.uint8)                                                  # en grises, se tiñe
    for y, v in enumerate((255, 225, 195, 195, 160, 125)):
        fill[y] = (v, v, v, 255)
    save('fill', fill)
    n = 48                                                                                # retrato
    a = np.zeros((n, n, 4), np.uint8)
    y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2
    d = np.maximum(np.maximum(abs(x), abs(y)), (abs(x) + abs(y)) * .74)
    for lim, c in ((23.6, INK), (22.6, GOLD), (21, hx('#7d5a2c')), (20, INK), (19, hx('#2d3557'))):
        a[d <= lim] = c
    a[(d <= 22.6) & (d > 21.6) & (x + y < 0)] = PALE
    save('portrait', a)
    mask = np.zeros((n, n, 4), np.uint8)
    mask[d <= 19] = 255
    save('portrait_mask', mask)
    c = np.zeros((15, 15, 4), np.uint8)                                                   # puntero
    for i in range(15):
        if abs(i - 7) > 2:
            for q in ((i, 7), (7, i)):
                c[q] = (255, 244, 214, 255)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = (min(14, max(0, q[0] + dy)), min(14, max(0, q[1] + dx)))
                    if not c[p][3]:
                        c[p] = INK
    c[7, 7] = (255, 110, 90, 255)
    Image.fromarray(c).resize((45, 45), 0).save(os.path.join(ROOT, 'ui', 'cursor.png'), optimize=True)
    # emote_friends y emote_chat (botones sociales) se dibujaron igual, a 16 px.
    names = 'wave heart skull help laugh star go wait'.split()                                      # emotes de 16 px
    art = dict(
        wave=('....#..#........', '..#.#..#.#......', '..#.#..#.#......', '..########..#...', '..########.##...', '..##########....', '..#########.....', '...#######......', '....#####.......'),
        heart=('..###..###......', '.##########.....', '.##########.....', '.##########.....', '..########......', '...######.......', '....####........', '.....##.........'),
        skull=('...######.......', '..########......', '..#..##..#......', '..#..##..#......', '..########......', '...##..##.......', '...######.......', '...#.##.#.......'),
        help=('.....##.........', '.....##.........', '.....##.........', '.....##.........', '.....##.........', '................', '.....##.........', '.....##.........'),
        laugh=('...######.......', '..########......', '..#.####.#......', '..########......', '..#......#......', '..##....##......', '...######.......'),
        go=('.....##.........', '.....####.......', '.########.......', '.#########......', '.########.......', '.....####.......', '.....##.........', '................'),
        wait=('..########......', '..#......#......', '...#.##.#.......', '....####........', '.....##.........', '...#.##.#.......', '..########......', '..########......'),
        star=('.....##.........', '.....##.........', '...######.......', '.##########.....', '..########......', '...######.......', '..###..###......', '..#......#......'))
    tint = dict(wave='#ffd9a0', heart='#ff6b81', skull='#eceaf5', help='#ffb23d', laugh='#ffe27a', star='#8ff5e4', go='#8df0a0', wait='#b9a4ff')
    for k in names:
        e = np.zeros((16, 16, 4), np.uint8)
        for j, r in enumerate(art[k]):
            for i, q in enumerate(r[:14]):
                if q == '#':
                    e[j + 3, i + 2] = hx(tint[k])
        on = e[..., 3] > 0
        edge = np.logical_or.reduce([np.roll(on, s, ax) for s in (1, -1) for ax in (0, 1)]) & ~on
        e[edge] = INK
        save('emote_' + k, e)


if __name__ == '__main__':
    for f in ('icons', 'ui', 'sfx', 'vfx'):
        os.makedirs(os.path.join(ROOT, f), exist_ok=True)
    frames()
    if PACKS:
        packs()
    weapons()
