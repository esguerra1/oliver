"""Iconos de la versión 3: guanteletes, materiales, cosechas, isla y grietas.

  python3 tools/ui/build_icons3.py CARPETA_DEL_PACK

Salen del mismo pack CC0 que el resto («496 pixel art icons», véase CREDITS.md); algunos se tiñen para que la
familia de cada objeto se reconozca.
"""
import colorsys
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui import ROOT, small  # noqa: E402

# nombre en el juego: (archivo, tono 0..1 o None, saturación, brillo)
ICONS = dict(
    gauntlets_1=('S_Thunder02', None, 1, 1), gauntlets_2=('S_Physic01', None, 1, 1), gauntlets_3=('S_Thunder07', None, 1, 1),
    mat_wood=('S_Earth06', .47, .55, 1.15), mat_ore=('I_Rock05', None, 1, 1), mat_fiber=('S_Poison07', .88, .8, 1.1),
    seed_wheat=('I_C_Nut', .12, .8, 1.15), seed_glow=('I_C_Nut', .5, .8, 1.1), seed_salt=('I_C_Nut', .6, .35, 1.25),
    crop_wheat=('S_Magic07', .13, .85, 1.15), crop_glow=('I_C_Mushroo', .49, .75, 1.1), crop_salt=('S_Poison06', .53, .35, 1.3),
    chest_sand=('A_Armour01', .11, .75, 1.35), cape_sand=('I_Fabric', .1, .75, 1.0), nexus_sand=('Ac_Medal01', None, 1, 1),
    home=('S_Magic05', None, 1, 1), island=('I_Map', None, 1, 1), rift=('S_Shadow05', .78, .9, 1.35), portal=('S_Shadow02', .5, .8, 1.5),
    quest=('I_Scroll02', None, 1, 1), stall=('I_C_Pie', None, 1, 1), dummy=('S_Bow09', None, 1, 1), hammer=('S_Buff09', None, 1, 1), dish=('I_C_Meat', None, 1, 1), paw=('I_RabbitPaw', None, 1, 1),
    record=('I_Clock', None, 1, 1), mannequin=('A_Clothing01', None, 1, 1), volt=('S_Thunder01', None, 1, 1), wave=('S_Water03', None, 1, 1),
    # Versión 4: reliquias, pesca y Desierto de Cristal.
    relic=('S_Holy08', None, 1, 1), relic_giant=('S_Buff11', None, 1, 1), relic_thorns=('S_Earth04', None, 1, 1), relic_vital=('S_Holy01', None, 1, 1), relic_storm=('S_Thunder03', None, 1, 1),
    relic_ghost=('S_Wind06', None, 1, 1), relic_flame=('S_Fire07', None, 1, 1), relic_aegis=('S_Holy09', None, 1, 1), relic_breath=('S_Shadow07', None, 1, 1), relic_glass=('S_Ice04', None, 1, 1),
    rune_tide=('S_Water07', None, 1, 1), orb=('S_Shadow02', .76, 1.6, 1.7), rune=('S_Shadow13', None, 1, 1),
    mat_solar=('I_Crystal01', .12, .95, 1.35),
    chest_quartz=('A_Armour03', .76, .6, 1.25), cape_quartz=('I_Fabric', .78, .7, 1.2), nexus_quartz=('I_Amethist', None, 1, 1),
    # Versión 5: conjuntos, Nexus especiales, consumibles, cultivos y pestañas.
    chest_dawn=('A_Armour03', .12, 1.1, 1.5), cape_dawn=('I_Fabric', .13, 1.0, 1.35), chest_veil=('A_Clothing02', .52, .9, 1.05), cape_veil=('I_Feather02', .5, .9, 1.15),
    nexus_magnet=('Ac_Ring02', None, 1, 1), nexus_phoenix=('I_Feather01', .05, 1.6, 1.2), nexus_sage=('W_Book03', None, 1, 1),
    tonic=('P_White01', .09, 1.0, 1.05), adrenaline=('P_Yellow05', None, 1, 1), elixir_fire=('P_Red04', None, 1, 1),
    seed_ember=('I_C_Nut', .02, 1.0, 1.15), seed_cactus=('I_C_Nut', .3, .8, 1.05),
    crop_ember=('S_Fire03', .98, 1, 1), crop_cactus=('I_C_GreenPepper', None, 1, 1),
    mat_dust=('S_Poison01', .24, .8, 1.3), mat_remains=('E_Bones02', None, 1, 1),
    tab_weapon=('W_Sword010', None, 1, 1), tab_armor=('A_Armour02', None, 1, 1), tab_use=('P_Red02', None, 1, 1), tab_material=('E_Wood04', None, 1, 1),
    gift=('I_Chest01', None, 1, 1), worker=('W_Axe004', None, 1, 1), rest=('S_Shadow08', None, 1, 1), kitchen=('I_C_Pie', None, 1, 1), alchemy=('I_Bottle03', None, 1, 1),
    water=('S_Magic03', None, 1, 1), stun=('S_Thunder05', None, 1, 1), shield=('E_Metal04', None, 1, 1), compass=('I_Telescope', None, 1, 1))


def tint(im, hue, sat, light):
    if hue is None:
        return im
    a = np.asarray(im).copy()
    for y, x in np.argwhere(a[..., 3] > 0):
        h, s, v = colorsys.rgb_to_hsv(*(a[y, x, :3] / 255))
        a[y, x, :3] = [int(255 * q) for q in colorsys.hsv_to_rgb(hue, min(1, max(s, .35 * (v > .2)) * sat), min(1, v * light))]
    return Image.fromarray(a)


pack = sys.argv[1]
for name, (file, *look) in ICONS.items():
    path = next(os.path.join(pack, f) for f in sorted(os.listdir(pack)) if f.startswith(file) and f.endswith('.png'))
    im = Image.open(path).convert('RGBA')
    im = im.crop((1, 1, 33, 33)) if im.size == (34, 34) else im
    im = tint(im, *look)
    im.save(os.path.join(ROOT, 'icons', name + '.png'), optimize=True)
    small(im, 20).save(os.path.join(ROOT, 'icons', 'small', name + '.png'), optimize=True)
print(len(ICONS), 'iconos')
