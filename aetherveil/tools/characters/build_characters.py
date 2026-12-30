"""Genera las hojas de personajes y armas de Aetherveil. Requiere: pip install pillow numpy

  python3 tools/characters/build_characters.py

Esqueleto, sombreado y prendas base: figure.py de nb3-pixel-craft (código MIT, arte CC0). Aquí se definen las razas,
las armas y las poses de combate. Cada hoja tiene 5 filas (S, SE, E, NE, N; el oeste es el espejo) y las columnas de
COLUMNS, que deben coincidir con CharacterVisual.CLIPS. Cuerpo y arma usan la misma celda: se superponen sin ajustes.
Los rasgos (sombrero, orejas, corona…), accesorios y ojos van aparte: appearance.png y head_anchors.gd.
"""
import math
import os

import numpy as np
from PIL import Image

import figure as F
from figure import ARM, CHEST, HEAD, LEG, WAIST

CELL, SCALE = 80, .75
F.FOOT = 66.0                     # fila del suelo dentro de la celda
YAWS = (0, 45, 90, 135, 180)
ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets')
G = 100                           # partes de ropa y armas, como en figure.py

F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    cap='#7a1f3d #b0304a #dd5250 #ff8f6b #4d1430', spot='#d9b9a0 #f3dcc0 #fff2dc #ffffff #8d5a55',
    moss='#2c4a2e #44703a #6b9c48 #a3c963 #1c3324', bark='#3f2a2a #5f4036 #876049 #b38c65 #2a1a20',
    iron='#25232e #3a3946 #595a69 #878a98 #15131c', ember='#d8431f #f4752a #ffab3d #ffe27a #8a2018',
    night='#1f1a3a #322a5c #4c4187 #7466b5 #141029', gold='#8a5a24 #c48c34 #efc55a #fff0a0 #553216',
    violet='#5b2a86 #8a3fc0 #b968ec #e6a8ff #38195a', ice='#3f7fb5 #69b4dd #a6e4f5 #ecfeff #2a5486',
    frost='#7f93c4 #aebfe2 #dbe6f7 #ffffff #55659a', deep='#22406f #315f98 #4a8bc2 #82c1e6 #172a4d',
    steel='#4a5470 #7886a3 #b0bfd3 #eef6ff #2b3148', wood='#45291f #6b412b #93613b #c08f57 #2a1716',
    cyan='#1c8fa8 #2fc6d2 #7ff2ea #e0fffa #125a78', scarf='#7a2038 #b23048 #dd5a5a #ff9a80 #4d1430',
    trait='#ff0000 #ff0001 #ff0002 #ff0003 #ff0004').items()})
F.NAMES[:] = list(F.MAT)


class Raster(F.Raster):
    """El de figure.py, con toda la figura reducida para la vista de 480x270."""

    def __init__(self):
        super().__init__(CELL)

    def ell(self, c, r, yaw, part, mat, bias=0., **k):
        super().ell([q * SCALE for q in c], [q * SCALE for q in r], yaw, part, mat, bias, **k)


mix = F.part_of
add = lambda a, b, k=1.: [a[i] + b[i] * k for i in range(3)]


# ---------------------------------------------------------------- poses
def with_weapon(J, grip, axis, two_hands=False, blade=None):
    """Cierra la mano derecha (y la izquierda) sobre el asta y anota dónde va el arma."""
    u = np.array(axis, float)
    u /= np.linalg.norm(u)
    v = np.array(blade if blade is not None else (u[2], 0, -u[0]), float)
    v -= u * (v @ u)
    v /= np.linalg.norm(v) + 1e-9
    hands = [(1, grip)] + ([(0, add(grip, u, -6.5))] if two_hands else [])
    for i, hand in hands:
        s = 1 if i == 0 else -1
        shoulder = J['arm'][i][0]
        J['arm'][i] = (shoulder, *F.bend(shoulder, hand, F.A['upper'], F.A['fore'], (s * .7, -.6, -.5)))
    J['weapon'] = (J['arm'][1][2], u, v)
    return J


def outward(yaw):
    """Hacia dónde mira la hoja en reposo para que se vea de perfil y no tape la cara."""
    a = math.radians(yaw)
    return (-math.cos(a), 0, -math.sin(a)) if yaw <= 90 else (-.8, 0, .6)


def carry(J, yaw, dz=0.):
    v = outward(yaw)
    tilt = .3 if yaw in (45, 90) else .1
    return with_weapon(J, (-10.5, 24, (-2.5 if yaw in (45, 90) else 4.5) + dz), (v[0] * tilt, 1, v[2] * tilt), blade=v)


def walk(f, yaw):
    straight = yaw in (0, 180)
    J = F.step(f, straight)
    dip = -1.3 if f in (0, 1, 4, 5) else 0.
    feet, pitch = [l[2] for l in J['leg']], []
    for l in J['leg']:
        pitch.append(math.degrees(math.atan2(l[3][1] - l[2][1] + .35, l[3][2] - l[2][2])))
    K = F.joints(hip=(0, F.A['hip_y'] + dip, 0), lean=5, feet=feet, pitch=pitch)
    K['arm'] = [tuple((q[0], q[1] + dip, q[2]) for q in a) for a in J['arm']]
    K['sway'] = math.sin(f / 8 * 2 * math.pi)
    return carry(K, yaw, 1.2 * math.cos(f / 8 * 2 * math.pi))


def idle(dip, yaw):
    return carry(F.joints(hip=(0, F.A['hip_y'] + dip, 0), swing=((4, 22), (0, 10))), yaw)


STANCE = ((5.6, 3.1, 4.5), (-5.6, 3.1, -4.5))
LUNGE = ((4.6, 3.1, -6.5), (-4.6, 3.1, 7.5))


def strike(lean, feet, grip, axis, hip=19.6, **k):
    return with_weapon(F.joints(hip=(0, hip, 0), lean=lean, feet=feet), grip, axis, True, **k)


def columns(yaw):
    v = outward(yaw)
    up = (v[0] * .35, 1, v[2] * .35)
    kneel = dict(hip=(0, 10.4, -3.5), feet=((4.6, 3.1, 1.6), (-4.6, 3.1, 1.6)), wide=3)
    yield from (walk(f, yaw) for f in range(8))                                          # 0-7   run
    yield from (idle(0, yaw), idle(-1.3, yaw))                                                          # 8-9   idle
    yield strike(-4, STANCE, (-9.5, 31, -3), (-.75, .55, -.5))                                # 10-13 attack
    yield strike(10, LUNGE, (-4, 27, 12), (-.6, .05, .85), hip=18.8)
    yield strike(12, LUNGE, (4, 24, 12), (.8, -.1, .6), hip=18.6)
    yield strike(5, LUNGE, (7, 25, 7), (.95, .15, -.3), hip=19.2)
    yield strike(10, STANCE, (-4, 25, 10), up, hip=17.8, blade=v)        # 14-16 cast
    yield strike(-6, STANCE, (-7, 45, 2), up, hip=20.6, blade=v)
    yield strike(14, STANCE, (-2, 25, 12), (0, .9, .5), hip=17.4, blade=v)
    dash = F.joints(hip=(0, 17.6, 2), lean=30, nod=.3, feet=((4.4, 5.6, -11), (-4.4, 4.2, 10)), pitch=(-35, 5), swing=((-60, 20), (-40, 10)))
    dash['sway'] = -2.2
    yield with_weapon(dash, (-9.5, 24, -2), (-.25, .3, -.9), blade=(0, -1, -.2))              # 17    dash
    yield F.joints(lean=44, nod=.9, hands=((6.5, 6, 13), (-6.5, 6, 13)), **kneel)             # 18    downed
    yield F.joints(lean=24, hands=((4, 13.5, 11), (-3, 12, 13)), **kneel)                     # 19    revive
    yield F.joints(hip=(0, 4.6, 6), lean=-84, nod=1., feet=((4.4, 3.4, 22), (-4.4, 3.4, 22)),
                   pitch=(60, 60), swing=((-88, 6), (-88, 6)))                                # 20    dead
    yield strike(-3, LUNGE, (8, 27, -1), (.9, .4, -.4), hip=19.2)                              # 21-24 attack_b: el revés
    yield strike(9, STANCE, (3, 26, 12), (.65, .05, .85), hip=18.6)
    yield strike(11, STANCE, (-6, 24, 11), (-.85, -.1, .5), hip=18.4)
    yield strike(3, STANCE, (-9, 26, 3), (-.95, .2, -.3), hip=19.4)
    yield strike(-10, STANCE, (-5, 44, -3), (-.1, .7, -.8), hip=21, blade=(0, -.7, -.7))       # 25-29 attack_c: remate por encima
    yield strike(-12, STANCE, (-3, 48, -1), (0, .85, -.6), hip=21.6, blade=(0, -.6, -.85))
    yield strike(20, LUNGE, (-2, 33, 15), (0, .35, .95), hip=17.6, blade=(0, -.95, .35))
    yield strike(26, LUNGE, (-1, 20, 16), (0, -.35, .95), hip=16.2, blade=(0, -.95, -.35))
    yield strike(18, LUNGE, (-2, 21, 13), (-.15, -.1, .95), hip=17.2, blade=(0, -1, 0))
    for lean, dip in ((-16, -1.5), (-9, -.8)):                                                 # 30-31 hurt
        yield carry(F.joints(hip=(0, F.A['hip_y'] + dip, -2), lean=lean, nod=1.3, feet=((5.4, 3.1, -3), (-5, 3.1, 4)), swing=((-34, 40), (0, 10))), yaw, -2)
    for q in range(4):                                                                         # 32-35 respirar
        yield idle((0, -.7, -1.4, -.7)[q], yaw)
    for g, a in (((-6, 32, 9), (-.5, .8, .4)), ((-2, 42, 3), (.3, .7, -.6)), ((-9, 34, -1), (-.3, .9, -.2))):      # 36-38 cambiar de arma
        yield with_weapon(F.joints(lean=4, feet=STANCE, swing=((20, 60), (0, 10))), g, a, blade=v)
    for h, lean in (((3, 40, 10), -4), ((2, 45, 8.5), -11)):                                   # 39-40 beber
        J = carry(F.joints(lean=lean, nod=1.2, feet=STANCE, hands=(h, (-9, 24, 4)), elbow=(1., -.3, .1)), yaw)
        J['flask'] = J['arm'][0][2]
        yield J
    base = F.A['hip_y']
    for hip, z, lean, sway in ((16.6, -2, 16, 1.2), (17.4, 3, 34, -2.6), (15.4, 1, 20, -.8)):              # 41-43 esquiva: impulso, vuelo, frenada
        feet = ((4.4, 3.1, -8), (-4.4, 3.1, 7)) if sway > 0 else ((4.4, 6.4, -11), (-4.4, 5.6, 9)) if sway < -2 else ((4.8, 3.1, 9), (-4.8, 3.1, -5))
        J = F.joints(hip=(0, hip, z), lean=lean, nod=.3, feet=feet, pitch=(-20, 0), swing=((-55, 20), (-40, 10)))
        J['sway'] = sway
        yield with_weapon(J, (-9.5, 24 - (hip < 16) * 3, -2), (-.25, .3, -.9), blade=(0, -1, -.2))
    yield F.joints(hip=(0, base - 1, -2), lean=-14, nod=1.2, feet=((5.4, 3.1, -3), (-5, 3.1, 4)), swing=((-40, 50), (40, 50)))      # 44-46 caer
    yield F.joints(hip=(0, 14.5, -2), lean=8, nod=1.0, feet=((4.8, 3.1, -4), (-4.8, 3.1, 4)), wide=2, swing=((-20, 30), (30, 40)))
    yield F.joints(lean=30, nod=1., hands=((7, 12, 10), (-7, 12, 10)), **kneel)
    yield strike(18, STANCE, (-6, 20, -4), (-.2, .5, -.8), hip=14.6, blade=(0, -.8, -.5))                   # 47-50 salto: agacharse, subir, cumbre, clavar
    yield strike(-6, ((4.6, 5.5, -6), (-4.6, 8.5, 5)), (-4, 45, -2), (-.1, .8, -.6), hip=21.5, blade=(0, -.6, -.8))
    yield strike(6, ((4.6, 9.5, -7), (-4.6, 10.5, 4)), (-2, 49, 3), (0, .95, -.2), hip=21.5, blade=(0, -.2, -.95))
    yield strike(30, LUNGE, (-1, 19, 12), (0, -.32, .95), hip=14.4, blade=(0, -.95, -.32))
    for h, lean, dip in ((36, 6, -1), (51, -12, .4), (49, -8, -.6)):                                       # 51-53 grito: alzar el arma
        J = F.joints(hip=(0, base + dip, 0), lean=lean, nod=1.1, feet=((7, 3.1, 2), (-7, 3.1, -2)), swing=((38, 75) if h > 40 else (10, 30), (0, 10)))
        yield with_weapon(J, (-8.5, h, 1), up, blade=v)
    for q, hop in enumerate((-1.6, 1.4, 1.8, 0)):                                                          # 54-57 celebrar
        lift = max(0, hop) * 1.6
        J = F.joints(hip=(0, base + hop, 0), nod=1., feet=((5.4, 3.1 + lift, 1), (-5.4, 3.1 + lift, 1)), hands=((10.5, 35 + 9 * (q > 0), 4), (-9, 24, 4)), elbow=(1.2, -.4, -.2))
        yield with_weapon(J, (-8.5, 30 + 16 * (q in (1, 2)) + 9 * (q == 3), 2), up, blade=v)
    for x in (13.8, 9.5):                                                                                 # 58-59 saludar
        yield carry(F.joints(lean=0, nod=.9, hands=((x, 50, 3), (-9, 24, 4)), elbow=(1.2, -.4, -.2)), yaw)
    yield strike(8, ((8, 3.1, 3), (-8, 3.1, -3)), (-9, 24, 9), (-.8, -.05, .6), hip=17.0)                     # 60    torbellino (gira cambiando de fila)
    yield carry(F.joints(lean=10, hands=((6, 28, 13), (-9, 24, 4))), yaw)                                    # 61-62 usar, recoger
    yield carry(F.joints(hip=(0, base - 3, 0), lean=22, hands=((6, 17, 14), (-9, 24, 4)), feet=STANCE), yaw)
    yield F.joints(lean=16, hands=((5, 13.5, 11), (-5, 13, 12)), **kneel)                                   # 63-65 levantarse
    yield carry(F.joints(hip=(0, 14.5, -1), lean=14, feet=STANCE, wide=2, swing=((10, 40), (0, 10))), yaw)
    yield carry(F.joints(hip=(0, base + .6, 0), lean=-5, nod=1.1, feet=STANCE, swing=((30, 60), (0, 10))), yaw)
    yield F.joints(hip=(0, 7.2, -2), lean=6, nod=.3, feet=((6.5, 3.1, 11), (-6.5, 3.1, 11)), wide=3, hands=((5, 14, 11), (-5, 14, 11)))   # 66-67 sentarse junto al fuego
    yield F.joints(hip=(0, 7.2, -2), lean=8, nod=.1, feet=((6.5, 3.1, 11), (-6.5, 3.1, 11)), wide=3, hands=((5, 13.4, 11), (-5, 13.4, 11)))
    for z, lean, feet, hip in ((-5, -6, STANCE, 19.4), (10, 12, LUNGE, 18.6), (14, 16, LUNGE, 18.2), (4, 4, LUNGE, 19.2)):   # 68-71 estocada
        yield strike(lean, feet, (-5, 26, z), (.12, .02, 1), hip=hip)


COLUMNS = 72


# ---------------------------------------------------------------- prendas compartidas
def boots(R, J, y, mat, high=.45):
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.cap(mix(f, k, high), f, 3.9, 3.5, y, LEG + G + i, mat, .2)
        R.cap(f, t, 3.7, 3.4, y, LEG + G + i, mat, .2)


def cape(R, J, y, mat, length, wide=8.):
    """Cuelga de los hombros hacia atrás; con lean o al caminar se abre."""
    sway, top = J.get('sway', 0.), J['chest']
    back = math.radians(J['lean'])
    for i in range(11):
        u = i / 10
        c = (top[0] + sway * .8 * u, max(2.5, top[1] + 3 - length * u), top[2] - 5.6 - 3.2 * u - max(0., math.sin(back)) * 14 * u)
        R.ell(c, (wide + 2.2 * u, 3.4, 2.5), y, WAIST + G, mat, -.2)


def belt(R, J, y, mat, buckle=None):
    c = mix(J['hip'], J['waist'], .55)
    R.ell(c, (8.3, 1.9, 7.2), y, WAIST + G + 1, mat, .5)
    if buckle:
        R.ell(add(c, (0, 0, 6.8)), (2.1, 1.9, 1.4), y, WAIST + G + 2, buckle, .7)


# ---------------------------------------------------------------- razas
def mycelid(R, J, y):
    boots(R, J, y, 'bark')
    F.skirt(R, J, y, 'moss', .62)
    F.sweater(R, J, y, 'moss', 'bark', .55)
    belt(R, J, y, 'bark', 'cyan')
    for s in (-1, 1):                                                       # hombreras de hongos
        R.ell(add(J['arm'][0 if s > 0 else 1][0], (s * 1.2, 2.2, 0)), (4.6, 2.4, 4.4), y, CHEST + G + 1, 'cap', .6)


def cinderforged(R, J, y):
    crack = lambda a, b, c: np.abs(np.sin(a * 4.1 + b * 3.3)) < .2
    boots(R, J, y, 'iron', .62)
    F.trousers(R, J, y, 'bark')
    R.ell(J['chest'], (9.0, 7.6, 7.7), y, CHEST + G, ('iron', crack, 'ember'), .2)
    R.ell(J['waist'], (8.0, 5.0, 6.8), y, CHEST + G, 'iron', .2)
    R.ell(add(J['chest'], (0, 1.2, 6.6)), (2.5, 2.7, 1.8), y, CHEST + G + 3, 'ember', .9)       # núcleo
    belt(R, J, y, 'leather', 'gold')
    for i, (sh, e, w) in enumerate(J['arm']):
        s = 1 if i == 0 else -1
        R.ell(add(sh, (s * 1.6, 1.4, 0)), (5.6, 4.7, 5.6), y, ARM + G + i, 'iron', .8)
        R.ell(add(sh, (s * 2.0, 5.2, 0)), (2.0, 2.4, 2.0), y, CHEST + G + 4, 'ember', 1.)
        R.cap(mix(e, w, .15), mix(e, w, .75), 3.9, 3.7, y, ARM + G + i, 'iron', .4)
    h = J['head']
    R.ell(add(h, (0, -6.4, 4.4)), (5.8, 3.4, 5.0), y, HEAD + G + 1, 'iron', .8)                 # barba de hierro


def noctalid(R, J, y):
    boots(R, J, y, 'night', .7)
    F.trousers(R, J, y, 'dark')
    F.sweater(R, J, y, 'dark', None, .35)
    belt(R, J, y, 'leather', 'gold')
    cape(R, J, y, 'night', 25)
    sway, hip = J.get('sway', .5), J['hip']                                                    # cola
    pts = [add(hip, (sway * 5 * u * u + 3 * math.sin(u * 3), -6 - 6 * u + 11 * u * u, -7 - 13 * u)) for u in np.linspace(0, 1, 7)]
    for a, b in zip(pts, pts[1:]):
        R.cap(a, b, 1.7, 1.7, y, WAIST + G + 3, 'skin', .1, n=6)
    h = J['head']
    hood = lambda a, b, c: ~((c > .22) & (b < .50 - .2 * np.abs(a)) & (b > -.86) & (np.abs(a) < .80))
    R.ell(add(h, (0, .8, -.6)), (10.9, 10.4, 10.4), y, HEAD + G, 'night', .6, keep=hood)
    R.ell(add(J['neck'], (0, .3, .4)), (6.2, 2.5, 6.0), y, CHEST + G + 1, 'violet', .6)


def galid(R, J, y):
    boots(R, J, y, 'deep')
    F.skirt(R, J, y, ('frost', lambda a, b, c: b < -.62, 'deep'), 1.05)
    F.sweater(R, J, y, 'frost', 'deep', .85)
    belt(R, J, y, 'deep', 'cyan')
    sway, n = J.get('sway', .4), J['neck']                                                     # bufanda
    R.ell(add(n, (0, .4, .3)), (6.4, 2.7, 6.2), y, CHEST + G + 1, 'deep', .7)
    R.cap(add(n, (3, 0, -5)), add(n, (5 + sway * 3, -13, -13 - abs(sway))), 2.6, 1.7, y, CHEST + G + 1, 'deep', .5)
    h = J['head']
    F.hair_bob(R, J, y, 'ice')


# ---------------------------------------------------------------- rasgos: cuatro por raza, sujetos a la cabeza
# Se pintan aparte (assets/characters/appearance.png) y el juego los pone encima del cuerpo: así una raza no necesita otra hoja
# entera por cada sombrero. 'trait' es el tono que elige el jugador; lo demás lleva su color.
T = 300                           # partes de los rasgos
spikes = lambda R, h, y, mat, bias, *rows: [R.cap(add(h, a), add(h, b), ra, rb, y, T, mat, bias) for a, b, ra, rb in rows]


def trait_mycelid(R, J, y, style):
    h = J['head']
    dots = lambda a, b, c: (np.sin(a * 5.2 + 1.1) * np.sin(c * 5.2 + .4) > .52) & (b < .93)
    if style == 0:                                                          # clásico
        R.ell(add(h, (0, 5.0, -.5)), (11.4, 1.9, 11.0), y, T + 1, 'spot', .3)
        R.ell(add(h, (0, 6.4, -.9)), (14.2, 9.2, 13.6), y, T, ('trait', dots, 'spot'), .9, keep=lambda a, b, c: b > -.05)
    elif style == 1:                                                        # campana alta, torcida en la punta
        R.ell(add(h, (0, 4.4, -.5)), (11.8, 1.8, 11.4), y, T + 1, 'spot', .3)
        for i in range(12):
            u = i / 11
            R.ell(add(h, (2.6 * u * u, 5.4 + 13 * u, -1 - 1.5 * u)), (12.2 * (1 - u) ** .8 + 2.2, 3.4, 11.8 * (1 - u) ** .8 + 2.2), y, T, ('trait', lambda a, b, c: np.sin(a * 6 + 1) * np.sin(c * 6) > .7, 'spot') if i < 6 else 'trait', .9)
    elif style == 2:                                                        # racimo de setas
        for x, z, t, w in ((0, 0, 9.5, 7.4), (-7.2, 1.5, 5.4, 5.4), (7.2, 0, 6.4, 5.0), (3.2, 5.4, 4.8, 4.4), (-3, -6.5, 6.6, 5.4)):
            R.cap(add(h, (x * .8, 5, z)), add(h, (x, 6 + t, z)), 2.0, 1.7, y, T + 1, 'spot', .6)
            R.ell(add(h, (x, 6.4 + t, z)), (w, w * .72, w), y, T + (2 if x else 0), ('trait', dots, 'spot'), 1.2, keep=lambda a, b, c: b > -.2)
    else:                                                                   # sombrilla plana con gotas de luz
        R.ell(add(h, (0, 7.6, -.5)), (16.4, 4.6, 14.6), y, T, ('trait', lambda a, b, c: np.abs(np.hypot(a, c) - .62) < .07, 'spot'), 1.0, keep=lambda a, b, c: b > -.3)
        R.ell(add(h, (0, 10.6, -.5)), (4.6, 3.6, 4.6), y, T + 2, 'trait', 1.4)
        for q in range(8):
            a = q / 8 * 2 * math.pi + .2
            R.cap(add(h, (14.4 * math.cos(a), 6.2, 12.8 * math.sin(a) - .5)), add(h, (14.4 * math.cos(a), 3.4, 12.8 * math.sin(a) - .5)), 1.1, 1.3, y, T + 1, 'cyan', 1.2)


def trait_cinderforged(R, J, y, style):
    h = J['head']
    if style == 0:                                                          # melena de llamas
        F.hair_short(R, dict(head=h), y, 'trait')
        spikes(R, h, y, 'trait', .6, *[((x, 7, z), (x * 1.15, 8.5 + t, z - 2.5), 3.4, 1.1) for x, z, t in ((0, 3, 6), (-3.4, 0, 5), (3.4, 0, 5), (0, -4, 6.5))])
    elif style == 1:                                                        # cresta
        spikes(R, h, y, 'trait', .8, *[((0, 6.5 - abs(z) * .12, z), (0, 12.5 + t, z - 3.4), 3.0, .9) for z, t in ((6.6, 1.5), (3, 4.5), (-1, 6), (-5, 4), (-8, 0))])
    elif style == 2:                                                        # cuernos de brasa con aro de hierro
        R.ell(add(h, (0, 4.2, -.4)), (10.2, 1.9, 9.9), y, T + 1, 'iron', 1.)
        for s in (-1, 1):
            pts = [add(h, (s * (7.5 + 6.5 * math.sin(u * 2.2)), 5.5 + 12.5 * u, 1.5 - 1.5 * u)) for u in np.linspace(0, 1, 8)]
            for i, (a, b) in enumerate(zip(pts, pts[1:])):
                R.cap(a, b, 3.1 - i * .34, 2.8 - i * .34, y, T, 'trait', 1.0, n=5)
    else:                                                                   # corona de forja
        R.ell(add(h, (0, 6.6, -.4)), (10.0, 2.6, 9.7), y, T + 1, 'iron', 1.)
        for q in range(8):
            a = q / 8 * 2 * math.pi + math.pi / 2
            p = (9.2 * math.cos(a), 0, 8.9 * math.sin(a) - .4)
            R.cap(add(h, (p[0], 7, p[2])), add(h, (p[0] * 1.08, 12.5 + (q % 2 == 0) * 2.4, p[2] * 1.08)), 2.2, .9, y, T + 1, 'iron', 1.)
            if q % 2 == 0:
                R.ell(add(h, (p[0] * 1.08, 7.4, p[2] * 1.08)), (2.0, 2.0, 2.0), y, T, 'trait', 2.4)


def trait_noctalid(R, J, y, style):
    h = J['head']
    for s in (-1, 1):
        if style == 0:                                                      # orejas en punta
            R.cap(add(h, (s * 6.4, 7, -.5)), add(h, (s * 10.6, 17, -2.5)), 3.7, .9, y, T + 1, 'night', .7)
            R.cap(add(h, (s * 7.0, 8.6, 1.4)), add(h, (s * 9.6, 14, -.6)), 1.7, .6, y, T, 'trait', 1.4)
        elif style == 1:                                                    # largas y caídas
            pts = [add(h, (s * (5.5 + 9.5 * u), 8.5 + 10 * math.sin(u * 2.7), -1 - 2 * u)) for u in np.linspace(0, 1, 9)]
            for i, (a, b) in enumerate(zip(pts, pts[1:])):
                R.cap(a, b, 3.2 - .08 * i, 3.2 - .1 * i, y, T + 1, 'night', .7, n=4)
                if 1 < i < 8:
                    R.cap(add(a, (0, 0, 2.6)), add(b, (0, 0, 2.6)), 1.4, 1.4, y, T, 'trait', 1.4, n=4)
        elif style == 2:                                                    # anchas, de zorro, con mechón
            for t in np.linspace(-1, 1, 5):
                R.cap(add(h, (s * (7.2 + 3.4 * t), 6.4 - abs(t), -.5)), add(h, (s * 9.4, 16.5, -1.5)), 2.6, .9, y, T + 1, 'night', .7)
                R.cap(add(h, (s * (7.6 + 1.7 * t), 7.6, 1.6)), add(h, (s * 9.0, 13, .4)), 1.5, .6, y, T, 'trait', 1.5)
            R.cap(add(h, (0, 9, 5)), add(h, (0, 13, 3)), 2.2, .7, y, T, 'trait', 1.2)
        else:                                                               # cuernos lunares
            pts = [add(h, (s * (5.2 + 7.6 * math.sin(u * 2.6)), 7.5 + 13 * u, 1 - 4 * u)) for u in np.linspace(0, 1, 9)]
            for i, (a, b) in enumerate(zip(pts, pts[1:])):
                R.cap(a, b, 2.9 - .27 * i, 2.7 - .27 * i, y, T + (i % 2), 'trait' if i % 2 == 0 else 'night', 1.0, n=4)


def trait_galid(R, J, y, style):
    h = J['head']
    if style == 0:                                                          # corona de hielo
        spikes(R, h, y, 'trait', .8, *[(a, b, 2.3, .8) for a, b in (((-4, 7, 3), (-7, 15, 1)), ((0, 8.5, 3.4), (0, 18.5, 2)), ((4, 7, 3), (7, 15, 1)), ((0, 7, -5), (0, 14, -9)))])
    elif style == 1:                                                        # astas de escarcha
        for s in (-1, 1):
            spikes(R, h, y, 'trait', 1., ((s * 5, 8, 0), (s * 8.4, 13, -1), 2.0, 1.7), ((s * 8.4, 13, -1), (s * 8.8, 20, -2), 1.7, .8), ((s * 8, 12.4, -1), (s * 13.6, 15.4, 0), 1.5, .8), ((s * 8.5, 16, -1.4), (s * 12, 19.6, -1), 1.3, .7))
    elif style == 2:                                                        # diadema con gema
        R.ell(add(h, (0, 5.0, -.2)), (11.0, 1.6, 10.6), y, T + 1, 'gold', 1.4)
        R.ell(add(h, (0, 6.4, 10.0)), (2.9, 3.6, 2.0), y, T, 'trait', 3.)
        for s in (-1, 1):
            R.ell(add(h, (s * 7.4, 6.0, 7.6)), (1.8, 2.2, 1.8), y, T, 'trait', 2.4)
            spikes(R, h, y, 'trait', 1., ((s * 10, 5.5, 0), (s * 13.4, 12.5, -4), 2.2, .7))
    else:                                                                   # halo de cristales que flota tras la cabeza
        for q in range(9):
            a = math.pi * (q / 8)
            c, s = math.cos(a), math.sin(a)
            R.cap(add(h, (c * 11.5, 1.5 + s * 10.5, -5)), add(h, (c * (15 + 2.4 * (q % 2 == 0)), 1.5 + s * (14.4 + 3 * (q % 2 == 0)), -6.5)), 1.9, .7, y, T, 'trait', .6)


# accesorios: 0 ninguno; los pequeños (cicatriz, gafas) son píxeles sueltos porque a este tamaño una forma redonda los emborrona
def scarf(R, J, y):
    h = J['head']
    R.ell(add(h, (0, -.4, .2)), (10.2, 9.7, 9.9), y, T + 1, ('scarf', lambda a, b, c: np.abs(b + .62) < .07, 'cream'), 3., keep=lambda a, b, c: (b < -.02 - .12 * c) & (b > -.95) & (c > -.55))


def earrings(R, J, y):
    for s in (-1, 1):
        R.ell(add(J['head'], (s * 10.4, -5.0, 1.0)), (1.6, 1.6, 1.6), y, T + 1, 'gold', 4.)
        R.ell(add(J['head'], (s * 10.8, -8.2, 1.0)), (1.8, 2.2, 1.8), y, T + 2, 'gold', 4.)


PIXELS = {                        # respecto al centro de la cabeza: (x, y, color)
    'scar': {0: [(-5, -1, 0), (-4, -1, 1), (-5, 0, 1), (-4, 0, 0), (-3, 3, 0), (-2, 3, 1), (-3, 4, 1), (-2, 4, 0), (-2, 5, 0), (-1, 5, 1), (-1, 6, 0)], 45: [(-1, -1, 0), (0, -1, 1), (-1, 0, 1), (0, 0, 0), (1, 3, 0), (2, 3, 1), (1, 4, 1), (2, 4, 0), (2, 5, 0), (3, 5, 1), (3, 6, 0)], 90: []},
    'glasses': {0: [(x + d, r, 2) for x in (-5, 1) for d in range(4) for r in (0, 4)] + [(x, r, 2) for x in (-6, -1, 0, 5) for r in (1, 2, 3)] + [(-2, 1, 4), (4, 1, 4), (-5, 3, 3), (1, 3, 3)],
                45: [(x + d, r, 2) for x in (-1, 4) for d in range(3) for r in (0, 4)] + [(x, r, 2) for x in (-2, 2, 3, 7) for r in (1, 2, 3)] + [(-3, 1, 2), (-4, 1, 2), (6, 1, 4)],
                90: [(3 + d, r, 2) for d in range(4) for r in (0, 4)] + [(2, r, 2) for r in (1, 2, 3)] + [(x, 1, 2) for x in range(-5, 2)] + [(6, 1, 4)]}}
PIXEL_COLORS = ('#8a3340', '#f0a49c', '#3a2432', '#7ff0ff', '#ffffff')
TRAITS = dict(mycelid=trait_mycelid, cinderforged=trait_cinderforged, noctalid=trait_noctalid, galid=trait_galid)
ANCHOR, BOX = (24, 30), 48        # dónde queda la cabeza en cada casilla de appearance.png


def head_pixel(J, yaw):
    q, w = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
    h = [c * SCALE for c in J['head']]
    return int(round(CELL / 2 + h[2] * q + h[0] * w)), int(round(F.FOOT - h[1] * F.COS + (h[2] * w - h[0] * q) * F.SIN))


def layer(race, yaw, put):
    """Lo que cambia en la cabeza al poner una prenda, con sus bordes: el cuerpo de la raza hace de molde."""
    def draw(extra):
        J = idle(0, yaw)
        R = Raster()
        F.MAT['skin'], F.MAT['teal'] = [F.hx(c) for c in RACES[race][1].split()], F.MAT[RACES[race][2]]
        F.body(R, J, yaw)
        RACES[race][0](R, J, math.radians(yaw))
        if extra:
            put(R, J, math.radians(yaw))
        o, part, _ = R.draw(yaw in (0, 180))
        return o, part, head_pixel(J, yaw)
    bare, _, _ = draw(False)
    full, part, (x, y) = draw(True)
    full[~((part >= T) | (bare != full).any(-1))] = 0
    x0, y0 = x - ANCHOR[0], y - ANCHOR[1]
    return full[y0:y0 + BOX, x0:x0 + BOX]


def appearance():
    """appearance.png: por raza, 4 rasgos + pañuelo + cicatriz + gafas + aretes + busto; 5 filas de direcciones."""
    out = np.zeros((BOX * len(YAWS), BOX * 9 * len(RACES), 4), np.uint8)
    for i, race in enumerate(RACES):
        for r, yaw in enumerate(YAWS):
            cells = [layer(race, yaw, lambda R, J, y, q=q: TRAITS[race](R, J, y, q)) for q in range(4)] + [layer(race, yaw, scarf)]
            for kind in ('scar', 'glasses'):
                c = np.zeros((BOX, BOX, 4), np.uint8)
                for x, y, k in PIXELS[kind].get(yaw, ()):
                    c[ANCHOR[1] + 1 + y, ANCHOR[0] + x] = (*F.hx(PIXEL_COLORS[k]), 255)
                cells.append(c)
            cells.append(layer(race, yaw, earrings))
            J = idle(0, yaw)
            o = race_cell(RACES[race][0])(J, yaw)
            x, y = head_pixel(J, yaw)
            cells.append(o[y - ANCHOR[1]:y - ANCHOR[1] + BOX, x - ANCHOR[0]:x - ANCHOR[0] + BOX])
            for q, c in enumerate(cells):
                out[r * BOX:(r + 1) * BOX, (i * 9 + q) * BOX:(i * 9 + q + 1) * BOX] = c
    path = os.path.normpath(os.path.join(ASSETS, 'characters', 'appearance.png'))
    Image.fromarray(out).save(path, optimize=True)
    print(os.path.relpath(path), out.shape)


def anchors():
    """head_anchors.gd: dónde está la cabeza en cada fotograma y qué ojos quedan a la vista (bit 1 izquierdo, bit 2 derecho)."""
    at, seen = [], {race: [] for race in RACES}
    for yaw in YAWS:
        for J in columns(yaw):
            x, y = head_pixel(J, yaw)
            at += [x, y]
            for race, (wear, skin, under, _) in RACES.items():
                R = Raster()
                F.body(R, J, yaw)
                wear(R, J, math.radians(yaw))
                part, bits = R.draw(yaw in (0, 180))[1], 0
                for bit, dx in ((1, {0: -4, 45: 0}.get(yaw)), (2, {0: 2, 45: 4, 90: 4}.get(yaw))):
                    if dx is not None and (part[y + 1:y + 4, x + dx:x + dx + 2] == HEAD).sum() >= 4:
                        bits |= bit
                seen[race].append(bits)
    lines = ['class_name HeadAnchors', 'extends RefCounted', '## Generado por tools/characters/build_characters.py: no se edita a mano.', '## Cabeza de cada fotograma (x, y en su celda, fila a fila) y ojos a la vista por raza (1 izquierdo, 2 derecho).', '',
             'static var AT: PackedByteArray = PackedByteArray([%s])' % ', '.join(map(str, at)), 'static var EYES: Dictionary[StringName, PackedByteArray] = {']
    lines += ['	&"%s": PackedByteArray([%s]),' % (race, ', '.join(map(str, bits))) for race, bits in seen.items()] + ['}', '']
    open(os.path.join(ASSETS, '..', 'entities', 'player', 'head_anchors.gd'), 'w').write('\n'.join(lines))


# piel, ropa interior y ojos (color, brillo) de cada raza; los ojos los pinta el juego (Appearance), aquí quedan de referencia
RACES = dict(
    mycelid=(mycelid, '#a8907c #d2bba0 #f0dfc4 #fff6e4 #7c5f5a', 'moss', ('#2e1824', '#2e1824')),
    cinderforged=(cinderforged, '#3a2830 #58404a #7b5c62 #a68484 #22161f', 'iron', ('#ffb23d', '#fff0a0')),
    noctalid=(noctalid, '#4d3c70 #6d5a98 #9280bd #bcabdd #2e2348', 'night', ('#ffd84a', '#fffbd0')),
    galid=(galid, '#7fa3cc #a9cbe6 #d3ebf7 #f5feff #557aa8', 'deep', ('#1f4f9c', '#7ff2ea')))


# ---------------------------------------------------------------- armas
def shaft(R, J, y, mat, up, down, r=1.35):
    g, u, _ = J['weapon']
    R.cap(add(g, u, -down), add(g, u, up), r, r, y, 201, mat, .5, n=40)


def aether_scythe(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'night', 25, 17)
    top = add(g, u, 24)
    for i in range(24):
        t = i / 23
        p = add(add(top, v, 19 * t - 2), u, 3.2 * math.sin(t * 2.4) - 8.5 * t * t)
        R.ell(p, [2.7 * (1 - t) + .9] * 3, y, 202, 'cyan', .8)
    R.ell(top, (2.4, 2.4, 2.4), y, 203, 'gold', 1.)


def seismic_axe(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'wood', 23, 15, 1.5)
    top = add(g, u, 20)
    for side in (1, -1):
        for d in np.linspace(2, 9.5, 8):
            for k in np.linspace(-1, 1, 9):
                p = add(add(top, v, side * (d - 1.2 * k * k)), u, k * (1.6 + .72 * d))
                R.ell(p, (1.2, 1.2, 1.2), y, 202, 'steel' if d < 8.5 else 'frost', .8)
    R.ell(top, (3.0, 3.0, 3.0), y, 203, 'ember', 1.2)


def prismatic_staff(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'wood', 22, 18)
    for s in (-1, 1):
        a, b, c = add(g, u, 21), add(add(g, u, 25), v, s * 5), add(add(g, u, 32), v, s * 3.6)
        R.cap(a, b, 1.4, 1.3, y, 203, 'gold', .6)
        R.cap(b, c, 1.3, .9, y, 203, 'gold', .6)
    for t in np.linspace(-1, 1, 11):                                                           # cristal en rombo
        R.ell(add(add(g, u, 29), u, t * 5.4), [3.5 * (1 - abs(t)) + .5] * 3, y, 202, 'violet' if t < 0 else 'cyan', 1.)


# Armas de linaje: una por raza
def germinal_crook(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'bark', 22, 17, 1.7)
    for k, d in enumerate((-12, -3, 7, 15)):                                                   # hiedra
        R.ell(add(add(g, u, d), v, 1.6 * (-1) ** k), (1.7, 1.7, 1.7), y, 202, 'moss', .9)
    for d, w in ((21, 8.4), (23, 8.0), (25, 6.8), (27, 4.8), (28.6, 2.4)):                       # sombrero de seta
        for t in np.linspace(-1, 1, 9):
            R.ell(add(add(g, u, d - 1.6 * t * t), v, t * w), (2.0, 2.0, 2.0), y, 203, 'cap', .9)
    for d, t in ((25, -4), (27, 1.5), (23.5, 5)):
        R.ell(add(add(g, u, d), v, t), (1.9, 1.9, 1.9), y, 204, 'spot', 1.6)
    R.ell(add(g, u, 18.6), (3.2, 1.6, 3.2), y, 202, 'spot', .8)


def forge_maul(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'leather', 17, 17, 1.7)
    top = add(g, u, 18.5)
    for side in np.linspace(-10, 10, 15):
        for k in np.linspace(-4.6, 4.6, 6):
            edge = abs(side) > 8
            R.ell(add(add(top, v, side), u, k * (1.12 if edge else .9)), (2.3, 2.3, 2.3), y, 202, 'gold' if edge else 'iron', .8)
    for side in (-4.5, 0, 4.5):                                                                # grietas de brasa
        for k in (-2.5, 0, 2.5):
            R.ell(add(add(top, v, side + k * .4), u, k), (2.7, 2.7, 2.7), y, 203, 'ember', 1.5)
    R.ell(add(g, u, -15), (2.4, 2.4, 2.4), y, 203, 'gold', .8)


def twin_fangs(R, J, y):
    g, u, v = J['weapon']
    left = J['arm'][0][2]
    for hand, way in ((g, 1), (left, -1)):                                                     # la izquierda, en agarre inverso
        R.cap(add(hand, u, -3 * way), add(hand, u, 2.5 * way), 1.5, 1.5, y, 201, 'dark', .6)
        for s in (-1, 1):
            R.ell(add(add(hand, u, 3 * way), v, s * 2.4), (1.7, 1.4, 1.7), y, 203, 'gold', 1.)
        for i in range(14):
            t = i / 13
            R.ell(add(add(hand, u, (4 + 15 * t) * way), v, 4.2 * math.sin(t * 2.2) * way), [2.3 * (1 - t) + .7] * 3, y, 202, 'violet' if t < .45 else 'steel', 1.2)


def boreal_trident(R, J, y):
    g, u, v = J['weapon']
    shaft(R, J, y, 'deep', 19, 20)
    R.ell(add(g, u, 17), (2.6, 2.6, 2.6), y, 203, 'gold', 1.)
    for s in (-1, 0, 1):
        for i in range(12):
            t = i / 11
            side = s * 6.2 * min(1, t * 3.2)
            R.ell(add(add(g, u, 17 + (15 if s == 0 else 12) * t), v, side), [1.9 * (1 - t) + .8] * 3, y, 202, 'cyan' if t < .5 else 'ice', 1.2)


def plasma_gauntlets(R, J, y):
    """Puños acorazados con el núcleo de plasma en el dorso: siguen a las dos manos."""
    g, u, v = J['weapon']
    left = J['arm'][0][2]
    for hand in (g, left):
        R.ell(hand, (6.0, 5.6, 6.0), y, 201, 'steel', 1.)
        R.ell(add(hand, (0, -5, 0)), (5.0, 2.6, 5.0), y, 204, 'gold', .8)
        R.ell(add(hand, (0, 1.6, 3.8)), (3.0, 3.0, 3.0), y, 202, 'cyan', 2.2)
        for s in (-1, 0, 1):
            R.ell(add(hand, (s * 3.5, 4.8, 1.8)), (1.7, 2.0, 1.7), y, 203, 'ice', 1.6)


WEAPONS = dict(plasma_gauntlets=plasma_gauntlets, aether_scythe=aether_scythe, seismic_axe=seismic_axe, prismatic_staff=prismatic_staff,
               germinal_crook=germinal_crook, forge_maul=forge_maul, twin_fangs=twin_fangs, boreal_trident=boreal_trident)


# ---------------------------------------------------------------- hojas
def sheet(cell):
    o = np.zeros((CELL * len(YAWS), CELL * COLUMNS, 4), np.uint8)
    for r, yaw in enumerate(YAWS):
        poses = list(columns(yaw))
        assert len(poses) == COLUMNS
        for c, J in enumerate(poses):
            o[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = cell(J, yaw)
    return o


def race_cell(wear):
    def f(J, yaw):
        R = Raster()
        F.body(R, J, yaw)
        wear(R, J, math.radians(yaw))
        if 'flask' in J:
            R.ell(add(J['flask'], (0, 3, 1)), (2.3, 3.2, 2.3), math.radians(yaw), 190, 'cap', 1.5)
        return R.draw(yaw in (0, 180))[0]
    return f


def weapon_cell(put):
    """Solo los píxeles del arma que el cuerpo no tapa, con su contorno."""
    def f(J, yaw):
        R = Raster()
        if 'weapon' not in J:
            return np.zeros((CELL, CELL, 4), np.uint8)
        F.body(R, J, yaw)
        put(R, J, math.radians(yaw))
        o, part, ring = R.draw()
        mine = part > 200
        o[~(mine | (ring & np.logical_or.reduce([F.roll(mine, d) for d in F.NEAR4])))] = 0
        return o
    return f


def check(name, o):
    """Nada puede tocar el borde de su celda: estaría cortado."""
    a = o[..., 3].reshape(len(YAWS), CELL, COLUMNS, CELL).transpose(0, 2, 1, 3) > 0
    cut = a[..., 0, :].any(-1) | a[..., -1, :].any(-1) | a[..., 0].any(-1) | a[..., -1].any(-1)
    if cut.any():
        print('  CORTADO', name, [tuple(map(int, q)) for q in np.argwhere(cut)])


def save(folder, name, o):
    check(name, o)
    path = os.path.normpath(os.path.join(ASSETS, folder, name + '.png'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(o).save(path, optimize=True)
    print(os.path.relpath(path), '%d x %d' % (o.shape[1], o.shape[0]))


def icon(name):
    """El arma sola, en diagonal y ampliada, sobre el tamaño de los demás iconos."""
    global SCALE
    from sys import path
    path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ui'))
    from build_ui import small
    old, SCALE = SCALE, .72
    R = Raster()
    d = math.sqrt(.5)
    J = dict(weapon=((0, 36, 0), np.array((d, d, 0)), np.array((d, -d, 0))), arm=[(0, 0, (5, 31, 6)), (0, 0, (0, 36, 0))])
    WEAPONS[name](R, J, 0.)
    im = Image.fromarray(R.draw()[0])
    SCALE = old
    im = im.crop(im.getbbox())
    side = max(im.size)
    big = Image.new('RGBA', (side, side))
    big.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    out = os.path.join(ASSETS, 'icons')
    ref = Image.open(os.path.join(out, 'scythe.png')).size[0]
    big.resize((ref, ref), Image.NEAREST).save(os.path.join(out, name + '.png'))
    s = Image.open(os.path.join(out, 'small', 'scythe.png')).size[0]
    small(big, s).save(os.path.join(out, 'small', name + '.png'))


def build(name):
    if name in ('appearance', 'anchors'):
        return globals()[name]()
    if name in RACES:
        wear, skin, under, color = RACES[name]
        F.MAT['skin'] = [F.hx(c) for c in skin.split()]
        F.MAT['teal'] = F.MAT[under]
        save('characters', name, sheet(race_cell(wear)))
    else:
        save('weapons', name, sheet(weapon_cell(WEAPONS[name])))
        if name in ('germinal_crook', 'forge_maul', 'twin_fangs', 'boreal_trident', 'plasma_gauntlets'):
            icon(name)


if __name__ == '__main__':
    from sys import argv
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor() as pool:
        list(pool.map(build, argv[1:] or [*RACES, 'appearance', 'anchors', *WEAPONS]))
