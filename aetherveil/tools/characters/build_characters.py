"""Genera las hojas de personajes y armas de Aetherveil. Requiere: pip install pillow numpy

  python3 tools/characters/build_characters.py

Esqueleto, sombreado y prendas base: figure.py de nb3-pixel-craft (código MIT, arte CC0). Aquí se definen las razas,
las armas y las poses de combate. Cada hoja tiene 5 filas (S, SE, E, NE, N; el oeste es el espejo) y las columnas de
COLUMNS, que deben coincidir con CharacterVisual.CLIPS. Cuerpo y arma usan la misma celda: se superponen sin ajustes.
Los rasgos (sombrero, orejas, corona…), accesorios y ojos van aparte: appearance.png y head_anchors.gd.
"""
import math
import os
import re

import numpy as np
from PIL import Image

import figure as F
from atlas import pack, trim
from figure import ARM, CHEST, HEAD, LEG, WAIST

CELL, SCALE = 120, .83
FOOT = 96
F.FOOT = float(FOOT)                     # fila del suelo dentro de la celda
# Proporción heroica: piernas y torso más largos y hombros más anchos que los del maniquí; la cabeza no cambia, así que pesa menos.
LEG_UP, TORSO_UP = 5.2, 2.8
DOLL = dict(F.A)
F.A.update(hip_x=4.7, sh_x=9.4, thigh=F.A['thigh'] + 2.7, shin=F.A['shin'] + 2.5, upper=F.A['upper'] + 1.0, fore=F.A['fore'] + 1.0, hip_y=F.A['hip_y'] + LEG_UP,
           waist_y=F.A['waist_y'] + LEG_UP + .8, **{k: F.A[k] + LEG_UP + TORSO_UP for k in ('chest_y', 'sh_y', 'neck_y', 'head_y')})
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
    loam='#1f3a33 #2f5644 #4b7a52 #7ca865 #152722', leaf='#4f7a2e #7ba63c #aecb58 #e2f09a #2c4a22', umbra='#1c1a2e #2b2945 #3f3d61 #666491 #120f20',
    plate='#3d4258 #626a84 #949db2 #dbe2ea #232636', dusk='#29244d #3d366c #5a5196 #9d95d6 #181433',
    soil='#241a1e #33262a #453437 #66504f #180f14', soot='#1b151d #28202b #3a303e #5b4d5f #120c13', void='#15132a #211d3c #2f2a52 #4d4679 #0d0b1c', midnight='#121c38 #1b2950 #28396a #455c92 #0b1226',
    root='#5f4428 #8c6a3c #b8935a #e0c489 #3a2818', silver='#5a6280 #8f98b4 #c8cfe0 #ffffff #33384e',
    abyss='#1b2c54 #28457a #3f6aa6 #74a5d6 #111c3a', char='#2b2026 #43303a #604553 #8b6a72 #1a131b',
    trait='#ff0000 #ff0001 #ff0002 #ff0003 #ff0004').items()})
F.NAMES[:] = list(F.MAT)


class Raster(F.Raster):
    """El de figure.py, con toda la figura reducida para la vista de 480x270, en color plano: sombra de corte duro y poco brillo."""

    cuts = (-.16, .16, .96)

    def __init__(self):
        super().__init__(CELL)

    grow = None                   # (punto, cuánto): agranda lo que se pinte alrededor de la mano

    def ell(self, c, r, yaw, part, mat, bias=0., **k):
        if self.grow:
            hand, by = self.grow
            c = c if hand is None else [hand[i] + (c[i] - hand[i]) * by for i in range(3)]
            r = [q * by for q in r]
        super().ell([q * SCALE for q in c], [q * SCALE for q in r], yaw, part, mat, bias, **k)

    def cap(self, a, b, ra, rb, yaw, part, mat, bias=0., n=14, **k):
        """Con las bolas justas: más juntas que un tercio del radio ya no se nota la diferencia."""
        long = math.dist(a, b)
        super().cap(a, b, ra, rb, yaw, part, mat, bias, min(n, max(2, math.ceil(long / (.3 * min(ra, rb) + .25)))), **k)

    def draw(self, *a, **k):
        """Solo se colorea el cuadrado ocupado: la casilla va holgada y casi toda está vacía."""
        ys, xs = np.nonzero(self.part > 0)
        small = F.Raster(min(self.n, max(np.ptp(ys), np.ptp(xs)) + 7))
        y, x = (max(0, min(self.n - small.n, v.min() - 3)) for v in (ys, xs))
        g = np.s_[y:y + small.n, x:x + small.n]
        small.cuts, small.z, small.part, small.mat, small.tone = self.cuts, self.z[g], self.part[g], self.mat[g], self.tone[g]
        out = []
        for q in small.draw(*a, **k):
            whole = np.zeros((self.n, self.n, *q.shape[2:]), q.dtype)
            whole[g] = q
            out.append(whole)
        return tuple(out)


mix = F.part_of
add = lambda a, b, k=1.: [a[i] + b[i] * k for i in range(3)]


def tall(y):
    """Una altura del maniquí, en el cuerpo alargado: las poses se escriben con las medidas de siempre."""
    return y + LEG_UP * min(1, max(0, y - 5) / (DOLL['hip_y'] - 5)) + TORSO_UP * min(1, max(0, y - DOLL['hip_y']) / (DOLL['sh_y'] - DOLL['hip_y']))


def joints(hip=(0, DOLL['hip_y'], 0), hands=None, **k):
    lift = lambda p: (p[0], tall(p[1]), p[2])
    return F.joints(hip=lift(hip), hands=hands and tuple(map(lift, hands)), **k)


# ---------------------------------------------------------------- poses
def with_weapon(J, grip, axis, two_hands=False, blade=None):
    """Cierra la mano derecha (y la izquierda) sobre el asta y anota dónde va el arma."""
    grip = (grip[0], tall(grip[1]), grip[2])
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
    tilt = 1.15 if yaw == 90 else 1.0                                       # bien abierta: la cabeza del arma no tapa la cara
    return with_weapon(J, (-13.5, 19.5, (-3.5 if yaw in (45, 90) else 3.5) + dz), (v[0] * tilt, 1, v[2] * tilt), blade=v)


def walk(f, yaw):
    straight = yaw in (0, 180)
    J = F.step(f, straight)
    dip = (-2.6, -2.2, -.6, .4)[f % 4]                                       # cae al apoyar y sube al pasar
    long = 1.12 if straight else 1.32                                        # zancada
    feet = [(l[2][0] * 1.12, F.A['ankle'] + (l[2][1] - F.A['ankle']) * 1.35, l[2][2] * long) for l in J['leg']]
    pitch = []
    for l in J['leg']:
        pitch.append(math.degrees(math.atan2(l[3][1] - l[2][1] + .35, l[3][2] - l[2][2])))
    a = math.sin(f / 8 * 2 * math.pi)
    K = joints(hip=(0, DOLL['hip_y'] + dip, 0), lean=14, nod=.2, feet=feet, pitch=pitch, swing=((-10 - 52 * a, 48 + 22 * a), (0, 10)))
    K['sway'] = math.sin(f / 8 * 2 * math.pi)
    return carry(K, yaw, 1.2 * math.cos(f / 8 * 2 * math.pi))


def idle(dip, yaw):
    return carry(joints(hip=(0, DOLL['hip_y'] - 1.6 + dip, 0), lean=4 - dip, nod=.3, feet=REST, wide=2, swing=((-14, 52 + dip * 5), (0, 10))), yaw)


REST = ((8.6, 3.1, 4.8), (-8.8, 3.1, -4.6))                # en guardia: pies abiertos, peso repartido
STANCE = ((7.4, 3.1, 7.0), (-7.4, 3.1, -7.0))
LUNGE = ((6.4, 3.1, -11.5), (-6.0, 3.1, 12.0))             # estocada larga: la cadera baja y el cuerpo cruza la pantalla


def strike(lean, feet, grip, axis, hip=19.6, **k):
    return with_weapon(joints(hip=(0, hip, 0), lean=lean, feet=feet), grip, axis, True, **k)


def columns(yaw):
    v = outward(yaw)
    up = (v[0] * .35, 1, v[2] * .35)
    kneel = dict(hip=(0, 10.4, -3.5), feet=((4.6, 3.1, 1.6), (-4.6, 3.1, 1.6)), wide=3)
    yield from (walk(f, yaw) for f in range(8))                                          # 0-7   run
    yield from (idle(0, yaw), idle(-1.3, yaw))                                                          # 8-9   idle
    yield strike(-9, STANCE, (-12, 35, -7), (-.8, .5, -.7), hip=18.6)                          # 10-13 attack: brazo atrás, tajo, arrastre, freno
    yield strike(17, LUNGE, (-4, 28, 14), (-.55, .05, .9), hip=16.0)
    yield strike(20, LUNGE, (6, 21, 14), (.85, -.15, .55), hip=15.2)
    yield strike(13, LUNGE, (9, 22, 9), (.98, .05, -.1), hip=16.2)
    yield strike(10, STANCE, (-4, 23, 10), up, hip=15.6, blade=v)        # 14-16 cast
    yield strike(-10, STANCE, (-8, 47, 1), up, hip=19.4, blade=v)
    yield strike(22, LUNGE, (-2, 25, 15), (0, .8, .7), hip=16, blade=v)
    dash = joints(hip=(0, 15.6, 3), lean=46, nod=.3, feet=((5, 6.4, -13), (-5, 4.2, 12)), pitch=(-40, 5), swing=((-85, 12), (-40, 10)))
    dash['sway'] = -2.2
    yield with_weapon(dash, (-9.5, 24, -2), (-.25, .3, -.9), blade=(0, -1, -.2))              # 17    dash
    yield joints(lean=44, nod=.9, hands=((6.5, 6, 13), (-6.5, 6, 13)), **kneel)             # 18    downed
    yield joints(lean=24, hands=((4, 13.5, 11), (-3, 12, 13)), **kneel)                     # 19    revive
    yield joints(hip=(0, 4.6, 6), lean=-84, nod=1., feet=((4.4, 3.4, 22), (-4.4, 3.4, 22)),
                   pitch=(60, 60), swing=((-88, 6), (-88, 6)))                                # 20    dead
    yield strike(-6, STANCE, (10, 30, -3), (.9, .4, -.6), hip=17.6)                             # 21-24 attack_b: el revés
    yield strike(15, LUNGE, (3, 27, 14), (.6, .05, .9), hip=15.8)
    yield strike(18, LUNGE, (-8, 22, 13), (-.9, -.1, .5), hip=15.0)
    yield strike(8, LUNGE, (-12, 25, 5), (-.98, .15, -.2), hip=16.4)
    yield strike(-16, STANCE, (-6, 46, -5), (-.1, .6, -.9), hip=18.4, blade=(0, -.7, -.7))      # 25-29 attack_c: remate por encima
    yield strike(-20, ((7.4, 3.1, 8.5), (-7.4, 3.1, -8.0)), (-3, 50, -4), (0, .75, -.75), hip=19.8, blade=(0, -.6, -.85))
    yield strike(30, LUNGE, (-2, 34, 17), (0, .3, .98), hip=15.4, blade=(0, -.95, .35))
    yield strike(42, LUNGE, (-1, 16, 18), (0, -.42, .95), hip=12.4, blade=(0, -.95, -.35))
    yield strike(34, LUNGE, (-2, 17, 15), (-.15, -.2, .95), hip=13.6, blade=(0, -1, 0))
    for lean, dip in ((-26, -2.5), (-14, -1.6)):                                                 # 30-31 hurt
        yield carry(joints(hip=(0, DOLL['hip_y'] + dip, -2), lean=lean, nod=1.3, feet=((7.4, 3.1, -6), (-7, 3.1, 7)), swing=((-58, 60), (0, 10))), yaw, -2)
    for q in range(4):                                                                         # 32-35 respirar
        yield idle((0, -.7, -1.4, -.7)[q], yaw)
    for g, a in (((-6, 32, 9), (-.5, .8, .4)), ((-2, 42, 3), (.3, .7, -.6)), ((-9, 34, -1), (-.3, .9, -.2))):      # 36-38 cambiar de arma
        yield with_weapon(joints(lean=4, feet=STANCE, swing=((20, 60), (0, 10))), g, a, blade=v)
    for h, lean in (((3, 40, 10), -4), ((2, 45, 8.5), -11)):                                   # 39-40 beber
        J = carry(joints(lean=lean, nod=1.2, feet=STANCE, hands=(h, (-9, 24, 4)), elbow=(1., -.3, .1)), yaw)
        J['flask'] = J['arm'][0][2]
        yield J
    base = DOLL['hip_y']
    for hip, z, lean, sway in ((14.2, -2, 26, 1.2), (15.4, 4, 52, -2.6), (12.8, 1, 24, -.8)):              # 41-43 esquiva: impulso, vuelo, frenada
        feet = ((5.4, 3.1, -11), (-5.4, 3.1, 8)) if sway > 0 else ((5, 8.5, -14), (-5, 6.0, 11)) if sway < -2 else ((6, 3.1, 12), (-6, 3.1, -6))
        J = joints(hip=(0, hip, z), lean=lean, nod=.3, feet=feet, pitch=(-20, 0), swing=((-95, 10), (-40, 10)))
        J['sway'] = sway
        yield with_weapon(J, (-9.5, 24 - (hip < 16) * 3, -2), (-.25, .3, -.9), blade=(0, -1, -.2))
    yield joints(hip=(0, base - 1, -2), lean=-14, nod=1.2, feet=((5.4, 3.1, -3), (-5, 3.1, 4)), swing=((-40, 50), (40, 50)))      # 44-46 caer
    yield joints(hip=(0, 14.5, -2), lean=8, nod=1.0, feet=((4.8, 3.1, -4), (-4.8, 3.1, 4)), wide=2, swing=((-20, 30), (30, 40)))
    yield joints(lean=30, nod=1., hands=((7, 12, 10), (-7, 12, 10)), **kneel)
    yield strike(18, STANCE, (-6, 20, -4), (-.2, .5, -.8), hip=14.6, blade=(0, -.8, -.5))                   # 47-50 salto: agacharse, subir, cumbre, clavar
    yield strike(-6, ((4.6, 5.5, -6), (-4.6, 8.5, 5)), (-4, 45, -2), (-.1, .8, -.6), hip=21.5, blade=(0, -.6, -.8))
    yield strike(6, ((4.6, 9.5, -7), (-4.6, 10.5, 4)), (-2, 49, 3), (0, .95, -.2), hip=21.5, blade=(0, -.2, -.95))
    yield strike(30, LUNGE, (-1, 19, 12), (0, -.32, .95), hip=14.4, blade=(0, -.95, -.32))
    for h, lean, dip in ((36, 6, -1), (51, -12, .4), (49, -8, -.6)):                                       # 51-53 grito: alzar el arma
        J = joints(hip=(0, base + dip, 0), lean=lean, nod=1.1, feet=((7, 3.1, 2), (-7, 3.1, -2)), swing=((38, 75) if h > 40 else (10, 30), (0, 10)))
        yield with_weapon(J, (-8.5, h, 1), up, blade=v)
    for q, hop in enumerate((-1.6, 1.4, 1.8, 0)):                                                          # 54-57 celebrar
        lift = max(0, hop) * 1.6
        J = joints(hip=(0, base + hop, 0), nod=1., feet=((5.4, 3.1 + lift, 1), (-5.4, 3.1 + lift, 1)), hands=((10.5, 35 + 9 * (q > 0), 4), (-9, 24, 4)), elbow=(1.2, -.4, -.2))
        yield with_weapon(J, (-8.5, 30 + 16 * (q in (1, 2)) + 9 * (q == 3), 2), up, blade=v)
    for x in (13.8, 9.5):                                                                                 # 58-59 saludar
        yield carry(joints(lean=0, nod=.9, hands=((x, 50, 3), (-9, 24, 4)), elbow=(1.2, -.4, -.2)), yaw)
    yield strike(14, ((9.5, 3.1, 5), (-9.5, 3.1, -5)), (-11, 23, 10), (-.85, -.1, .6), hip=14.6)                     # 60    torbellino (gira cambiando de fila)
    yield carry(joints(lean=10, hands=((6, 28, 13), (-9, 24, 4))), yaw)                                    # 61-62 usar, recoger
    yield carry(joints(hip=(0, base - 3, 0), lean=22, hands=((6, 17, 14), (-9, 24, 4)), feet=STANCE), yaw)
    yield joints(lean=16, hands=((5, 13.5, 11), (-5, 13, 12)), **kneel)                                   # 63-65 levantarse
    yield carry(joints(hip=(0, 14.5, -1), lean=14, feet=STANCE, wide=2, swing=((10, 40), (0, 10))), yaw)
    yield carry(joints(hip=(0, base + .6, 0), lean=-5, nod=1.1, feet=STANCE, swing=((30, 60), (0, 10))), yaw)
    yield joints(hip=(0, 7.2, -2), lean=6, nod=.3, feet=((6.5, 3.1, 11), (-6.5, 3.1, 11)), wide=3, hands=((5, 14, 11), (-5, 14, 11)))   # 66-67 sentarse junto al fuego
    yield joints(hip=(0, 7.2, -2), lean=8, nod=.1, feet=((6.5, 3.1, 11), (-6.5, 3.1, 11)), wide=3, hands=((5, 13.4, 11), (-5, 13.4, 11)))
    for z, lean, feet, hip in ((-9, -10, STANCE, 17.6), (14, 20, LUNGE, 15.6), (18, 25, LUNGE, 14.8), (6, 10, LUNGE, 16.4)):   # 68-71 estocada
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
# Cada cuerpo son pocas piezas grandes de color plano, separadas por huecos casi negros (cuello, cintura, codos), con una máscara en vez
# de una bola por cara y un solo color encendido: el del rasgo ('cap', 'ember', 'violet', 'cyan'), que es el que tiñe el juego.
# Lo que cuelga u ondea (melena, capa, cola, faldón largo, hilos) no va aquí: lo mueve Flow (fx/flow.gd).
def under(R, J, y, mat):
    """Lo de debajo: torso, brazos y piernas casi negros, para que las piezas de encima se recorten."""
    F.trousers(R, J, y, mat)
    R.ell(J['chest'], (7.7, 6.9, 6.4), y, CHEST + G, mat, .1)
    R.ell(J['waist'], (6.3, 5.2, 5.4), y, CHEST + G, mat, .1)
    R.ell(J['neck'], (3.8, 3.6, 3.6), y, CHEST + G, mat, .2)
    for i, (sh, e, w) in enumerate(J['arm']):
        R.cap(sh, e, 3.3, 2.9, y, ARM + G + i, mat, .25)


def claw(R, J, y, mat, size=1., bias=.5):
    """La mano libre, grande y con dedos abiertos; la otra aprieta el arma."""
    for i, (sh, e, w) in enumerate(J['arm']):
        d = np.array(w, float) - np.array(e, float)
        d /= np.linalg.norm(d) + 1e-9
        R.ell(add(w, d, 1.0), [3.5 * size] * 3, y, ARM + G + 30 + i, mat, bias)
        if i == 0:
            side = np.cross(d, (0, .3, 1.)); side /= np.linalg.norm(side) + 1e-9
            for k in (-1, 0, 1):
                a = add(add(w, d, 2.6 * size), side, k * 2.5 * size)
                b = add(add(a, d, 3.6 * size), side, k * 1.5 * size)
                R.cap(a, b, 1.35 * size, .9 * size, y, ARM + G + 32 + k, mat, bias + .2 * (k + 1), n=5)
        else:
            R.cap(add(w, (-2, 1, 2)), add(w, (2, 1, 3)), 1.9 * size, 1.9 * size, y, ARM + G + 36, mat, bias + .3, n=4)


def hem(R, c, y, part, mat, n, rx, rz, drop, flare, r0=2.6, r1=.7, bias=.3, lean=0., start=0., arc=2 * math.pi):
    """Bajo de la ropa en puntas: hojas, placas o jirones alrededor de la cintura."""
    for i in range(n):
        a = i / n * arc + start
        p = (rx * math.cos(a), 0, rz * math.sin(a))
        R.cap(add(c, p), add(c, (p[0] * flare, -drop * (1 - .2 * (i % 2)), p[2] * flare - lean)), r0, r1, y, part + i % 2, mat, bias, n=8)


def sash(R, J, y, mat, buckle, size=1.):
    """Cinturón ancho, caído hacia un lado, con una hebilla que se ve desde lejos."""
    c = mix(J['hip'], J['waist'], .42)
    for i in range(20):
        a = i / 20 * 2 * math.pi
        R.ell(add(c, (7.3 * math.cos(a), 1.3 * math.cos(a), 6.3 * math.sin(a))), (2.0, 1.9 * size, 2.0), y, WAIST + G + 1, mat, .7)
    q = add(c, (2.2, .2, 7.6))
    R.ell(q, (3.3 * size, 3.1 * size, 1.5), y, WAIST + G + 2, buckle, 1.6)
    R.ell(add(q, (0, 0, 1.2)), (1.4 * size, 1.3 * size, 1.2), y, WAIST + G + 3, 'ink', 2.2)


def boot(R, J, y, mat, tip, high=.55, wide=1.):
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.cap(mix(f, k, high), f, 3.9 * wide, 3.3 * wide, y, LEG + G + i, mat, .3)
        R.cap(f, add(t, (0, 0, 1.2)), 3.4 * wide, 3.1 * wide, y, LEG + G + 10 + i, tip, .5)


def mycelid(R, J, y):
    """Druida: máscara de corteza bajo el sombrero, manto de hojas grandes y setas que le crecen en un hombro."""
    lean = math.sin(math.radians(J['lean'])) * 7
    under(R, J, y, 'soil')
    boot(R, J, y, 'bark', 'bark', .7, 1.05)
    for i, (h, k, f, t) in enumerate(J['leg']):
        for d in (.3, .62):                                                  # raíces enrolladas
            R.ell(mix(f, k, d), (4.5, .9, 4.5), y, LEG + G + 20 + i, 'root', .7)
    hip = mix(J['hip'], J['waist'], .4)
    hem(R, hip, y, WAIST + G + 4, 'moss', 8, 6.9, 6.0, 12.5, 1.5, 4.1, .9, .5, lean, .2)
    sash(R, J, y, 'root', 'cyan')
    R.ell(add(J['chest'], (0, 1.2, .3)), (8.5, 6.2, 7.0), y, CHEST + G + 3, 'loam', .4)
    for i, (sh, e, w) in enumerate(J['arm']):
        R.cap(mix(e, w, .1), mix(e, w, .8), 3.5, 3.9, y, ARM + G + 20 + i, 'bark', .5)
        R.ell(mix(e, w, .15), (4.2, 1.0, 4.2), y, ARM + G + 22 + i, 'root', .6)
    claw(R, J, y, 'skin', 1.1)
    c = add(J['chest'], (0, 4.6, 0))
    hem(R, c, y, CHEST + G + 5, 'moss', 8, 7.6, 5.8, 8.5, 1.72, 4.0, .9, 1.0, lean * .4, .1)
    hem(R, add(c, (0, 2.0, 0)), y, CHEST + G + 7, 'leaf', 6, 5.2, 4.4, 5.0, 1.9, 3.1, .8, 1.7, lean * .3, .5)
    a = J['arm'][0][0]                                                       # racimo de setas: solo en un hombro
    for (x, h, z), w in (((3.5, 3.4, 0), 6.9), ((8.4, 8.6, -2.5), 4.4), ((7.6, 1.0, 4.5), 3.4)):
        R.cap(add(a, (x * .6, h - 5, z)), add(a, (x, h, z)), 1.7, 1.5, y, CHEST + G + 9, 'spot', 1.5, n=6)
        R.ell(add(a, (x, h, z)), (w, w * .74, w), y, CHEST + G + 10 + int(w), ('cap', lambda p, q, r: np.sin(p * 5 + 1) * np.sin(r * 5) > .5, 'spot'), 1.8, keep=lambda p, q, r: q > -.2)
    b = J['arm'][1][0]                                                       # en el otro, una rama
    for p, q in (((-1, 2, 0), (-9, 9, -2)), ((-5.5, 6, -1), (-7, 14, -3)), ((-4, 4, 0), (-12, 4, 2))):
        R.cap(add(b, p), add(b, q), 2.3, .7, y, CHEST + G + 20, 'root', 1.2, n=8)
    h = J['head']
    R.cap(add(h, (0, -3, 4)), add(h, (0, -9.5, 6.0)), 6.0, 2.2, y, HEAD + G + 1, 'skin', .5)     # barbilla en punta


def cinderforged(R, J, y):
    """Bruto de fragua: yelmo de hierro con mandíbula, hombrera descomunal a un lado y puños de yunque."""
    crack = lambda a, b, c: np.abs(np.sin(a * 3.1 + b * 2.6)) < .16
    under(R, J, y, 'soot')
    boot(R, J, y, 'iron', 'plate', .62, 1.15)
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.ell(add(k, (0, .2, 1.8)), (4.2, 3.9, 3.6), y, LEG + G + 20 + i, 'plate', 1.)
        R.ell(add(k, (0, .2, 4.6)), (1.5, 1.5, 1.3), y, LEG + G + 22 + i, 'ember', 1.8)
    R.ell(add(J['chest'], (0, .8, .2)), (9.7, 7.4, 7.6), y, CHEST + G + 3, ('iron', crack, 'ember'), .35)
    R.ell(add(J['chest'], (0, .6, 7.2)), (3.2, 3.4, 2.0), y, CHEST + G + 4, 'ember', 1.1)        # núcleo
    hip = mix(J['hip'], J['waist'], .45)
    for a in (40, 140, 215, 325):                                                               # cuatro placas grandes de faldón
        q = math.radians(a)
        p = add(hip, (6.6 * math.cos(q), -1, 5.8 * math.sin(q)))
        R.cap(p, add(p, (3.6 * math.cos(q), -8.5, 3.0 * math.sin(q))), 4.0, 3.2, y, WAIST + G + 10 + a, 'iron', .5, n=8)
        R.ell(add(p, (4.0 * math.cos(q), -10.4, 3.4 * math.sin(q))), (3.3, 1.2, 3.3), y, WAIST + G + 6, 'ember', .8)
    sash(R, J, y, 'leather', 'gold', 1.15)
    for i, (sh, e, w) in enumerate(J['arm']):
        s, k = (1, 1.) if i == 0 else (-1, .74)
        R.ell(add(sh, (s * 3.6 * k, 3.0, 0)), (9.6 * k, 7.0 * k, 8.4 * k), y, ARM + G + 10 + i, 'plate', 1.1)
        R.ell(add(sh, (s * 4.0 * k, -1.6 * k, 0)), (9.2 * k, 1.8, 8.0 * k), y, ARM + G + 12 + i, 'ember', 1.)
        for dz, up in ((-3.5, 12), (3, 15)) if i == 0 else ((0, 9),):
            R.cap(add(sh, (s * 5 * k, 7 * k, dz)), add(sh, (s * 11 * k, up + 2, dz * 1.5)), 3.0 * k, .7, y, CHEST + G + 5, 'iron', 1.3, n=8)
        R.cap(mix(e, w, .05), mix(e, w, .95), 4.0, 5.9, y, ARM + G + 20 + i, 'plate', .6)
        R.ell(mix(e, w, .42), (5.3, 1.2, 5.3), y, ARM + G + 22 + i, 'ember', .9)
    claw(R, J, y, 'iron', 1.35, .8)
    h = J['head']                                                                               # yelmo: mejillas y mandíbula de hierro
    for s in (-1, 1):
        R.cap(add(h, (s * 7.4, 3.5, 2.0)), add(h, (s * 4.2, -8.5, 6.0)), 3.6, 2.5, y, HEAD + G + 1, 'plate', .9, n=10)
    R.cap(add(h, (0, -5.5, 6.0)), add(h, (0, -11.5, 7.0)), 4.4, 2.2, y, HEAD + G + 2, 'iron', 1.1, n=8)


def noctalid(R, J, y):
    """Acechador: capucha en pico, media máscara de plata, chaqueta corta y cuchillas en los hombros."""
    under(R, J, y, 'void')
    boot(R, J, y, 'dusk', 'silver', .8)
    for i, (h, k, f, t) in enumerate(J['leg']):
        R.ell(mix(h, k, .72), (4.5, 1.2, 4.5), y, LEG + G + 20 + i, 'violet', 1.)                # correa encendida en el muslo
        R.ell(add(k, (0, 0, 1.6)), (3.3, 3.0, 2.9), y, LEG + G + 22 + i, 'silver', .9)
    R.ell(add(J['chest'], (0, 1.4, 0)), (8.5, 5.9, 6.9), y, CHEST + G + 3, 'dusk', .35)          # chaqueta corta: deja ver la cintura
    for s in (-1, 1):
        R.cap(add(J['chest'], (s * 5.6, 5, 4.6)), add(J['chest'], (-s * .6, -4.4, 7.0)), 1.15, 1.0, y, CHEST + G + 6, 'violet', 1.2, n=14)
    hip = mix(J['hip'], J['waist'], .5)
    for s, far in ((1, -13), (-1, -8)):                                                         # faldones desiguales
        p = add(hip, (s * 5.4, -.5, -1))
        R.cap(p, add(p, (s * 3.4, far, -2)), 4.2, 1.0, y, WAIST + G + 5 + s, 'dusk', .45, n=10)
    sash(R, J, y, 'leather', 'gold')
    for i, (sh, e, w) in enumerate(J['arm']):
        s = 1 if i == 0 else -1
        R.ell(add(sh, (s * 1.0, 1.8, 0)), (5.0, 3.9, 4.9), y, ARM + G + 10 + i, 'dusk', .9)
        for up, far, r in ((15, 14, 2.8), (7.5, 14.5, 2.2)):                                    # dos cuchillas por hombro
            R.cap(add(sh, (s * 2.6, 2.6, -1)), add(sh, (s * far, up, -5)), r, .5, y, ARM + G + 14 + i, 'silver', 1., n=11)
        R.cap(mix(e, w, .15), mix(e, w, .9), 3.5, 3.7, y, ARM + G + 20 + i, 'dusk', .6)
        R.cap(mix(e, w, .5), add(mix(e, w, .1), (s * 4.5, 1.5, -5)), 1.9, .5, y, ARM + G + 22 + i, 'silver', .9, n=7)
    claw(R, J, y, 'skin', 1.15)
    h = J['head']
    hood = lambda a, b, c: ~((c > .22) & (b < .50 - .2 * np.abs(a)) & (b > -.86) & (np.abs(a) < .80))
    R.ell(add(h, (0, .8, -.6)), (10.7, 10.2, 10.3), y, HEAD + G, 'dusk', .6, keep=hood)
    R.cap(add(h, (0, 5, -5)), add(h, (0, 4, -15)), 6.5, .9, y, HEAD + G, 'dusk', .4, n=10)        # pico de la capucha
    R.cap(add(h, (0, -4.6, 5.6)), add(h, (0, -10, 7.6)), 5.0, 1.5, y, HEAD + G + 2, 'silver', 1.1, n=8)   # media máscara
    R.ell(add(J['neck'], (0, .2, .2)), (6.6, 2.4, 6.0), y, CHEST + G + 7, 'violet', .8)


def galid(R, J, y):
    """Hidalgo del hielo: cara tallada en hielo, manto de piel enorme, abrigo abierto y botas claras."""
    lean = math.sin(math.radians(J['lean'])) * 9
    under(R, J, y, 'midnight')
    boot(R, J, y, 'abyss', 'frost', .7)
    hip = mix(J['hip'], J['waist'], .4)
    for i in range(13):                                                                         # abrigo con el frente abierto
        a = math.radians(128 + i / 12 * 284)
        p = add(hip, (6.4 * math.cos(a), 0, 5.6 * math.sin(a)))
        q = add(hip, (12.0 * math.cos(a), -15.5, 11.0 * math.sin(a) - lean * .6))
        R.cap(p, q, 3.2, 2.5, y, WAIST + G + 5, 'abyss', .3, n=12)
        R.ell(q, (2.7, 1.5, 2.7), y, WAIST + G + 6, 'cyan', .7)
    R.ell(add(J['chest'], (0, .8, 0)), (8.2, 6.6, 6.9), y, CHEST + G + 3, 'abyss', .3)
    R.cap(add(J['chest'], (0, 3, 6.8)), add(J['chest'], (0, -5, 6.4)), 1.5, 1.2, y, CHEST + G + 4, 'cyan', .9, n=10)
    sash(R, J, y, 'frost', 'gold')
    for i, (sh, e, w) in enumerate(J['arm']):
        R.cap(sh, e, 3.8, 3.6, y, ARM + G + 18 + i, 'abyss', .35)
        R.cap(e, mix(e, w, .7), 3.7, 4.2, y, ARM + G + 20 + i, 'abyss', .4)
        R.ell(mix(e, w, .7), (5.0, 2.1, 5.0), y, ARM + G + 22 + i, 'frost', .7)
    claw(R, J, y, 'skin', 1.15)
    c = add(J['chest'], (0, 5.0, -.4))
    for i in range(11):                                                                         # manto de piel en mechones grandes, en punta
        a = i / 11 * 2 * math.pi + .28
        p = (9.4 * math.cos(a), .6, 6.4 * math.sin(a))
        R.cap(add(c, p), add(c, (p[0] * 1.62, -5.5 - 1.8 * (i % 2), p[2] * 1.5)), 4.6, 1.2, y, CHEST + G + 10 + i % 2, 'frost', 1.0, n=9)
    R.ell(add(c, (0, 1.4, 0)), (10.4, 3.8, 7.4), y, CHEST + G + 10, 'frost', 1.1)
    for dz, up, far in ((0, 13.5, 15.5), (-3.4, 8, 17.5)):                                       # espinas de hielo en un hombro
        R.cap(add(c, (9, 1, dz)), add(c, (far, up, dz * 1.3 - 1)), 3.0, .6, y, CHEST + G + 15, 'cyan', 1.5, n=8)
    R.cap(add(c, (-9, 1, 0)), add(c, (-13.5, 7.5, -1)), 2.4, .6, y, CHEST + G + 15, 'cyan', 1.5, n=8)
    h = J['head']
    R.cap(add(h, (0, -3, 4)), add(h, (0, -10.5, 6.4)), 5.8, 1.5, y, HEAD + G + 1, 'skin', .5)     # mentón tallado
    for s in (-1, 1):
        R.cap(add(h, (s * 7.6, 3, 1)), add(h, (s * 8.2, -9, 1.5)), 3.0, .9, y, HEAD + G + 2, 'ice', .9, n=9)       # patillas de hielo
    R.ell(add(h, (0, 3.2, -1.4)), (10.2, 8.0, 9.6), y, HEAD + G + 3, 'ice', .5, keep=lambda p, q, r: (r < .35) | (q > .45))


# ---------------------------------------------------------------- rasgos: cuatro por raza, sujetos a la cabeza
# Se pintan aparte (assets/characters/appearance.png) y el juego los pone encima del cuerpo: así una raza no necesita otra hoja
# entera por cada sombrero. 'trait' es el tono que elige el jugador; lo demás lleva su color.
T = 300                           # partes de los rasgos
spikes = lambda R, h, y, mat, bias, *rows: [R.cap(add(h, a), add(h, b), ra, rb, y, T, mat, bias) for a, b, ra, rb in rows]


def trait_mycelid(R, J, y, style):
    h = J['head']
    dots = lambda a, b, c: (np.sin(a * 5.2 + 1.1) * np.sin(c * 5.2 + .4) > .52) & (b < .93)
    if style == 0:                                                          # clásico
        R.ell(add(h, (0, 5.0, -.5)), (12.4, 1.9, 12.0), y, T + 1, 'spot', .3)
        R.ell(add(h, (0, 5.6, -.9)), (17.6, 6.0, 16.4), y, T, ('trait', dots, 'spot'), .9, keep=lambda a, b, c: b > -.12)       # ala ancha
        for i in range(8):                                                  # y copa alta, vencida hacia atrás
            u = i / 7
            R.ell(add(h, (1.8 * u * u, 8 + 11 * u, -1 - 4.5 * u * u)), (11.5 * (1 - u) ** .7 + 2.6, 4.2, 11.0 * (1 - u) ** .7 + 2.6), y, T, ('trait', lambda a, b, c: np.sin(a * 5 + 2) * np.sin(c * 5 + 1) > .62, 'spot') if i < 5 else 'trait', .9)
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


def spot(p, yaw):
    """Un punto del cuerpo, en píxeles de su celda."""
    q, w = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
    x, y, z = [c * SCALE for c in p]
    return int(round(CELL / 2 + z * q + x * w)), int(round(F.FOOT - y * F.COS + (z * w - x * q) * F.SIN))


def anchors():
    """head_anchors.gd: dónde están la cabeza, la nuca y la cadera en cada fotograma y qué ojos quedan a la vista (bit 1 izquierdo, bit 2 derecho)."""
    at, back, hip, seen = [], [], [], {race: [] for race in RACES}
    for yaw in YAWS:
        for J in columns(yaw):
            x, y = head_pixel(J, yaw)
            at += [x, y]
            back += spot(add(J['chest'], (0, 4, 0)), yaw)
            hip += spot(J['hip'], yaw)
            for race, (wear, skin, under, _) in RACES.items():
                R = Raster()
                F.body(R, J, yaw)
                wear(R, J, math.radians(yaw))
                part, bits = R.draw(yaw in (0, 180))[1], 0
                for bit, dx in ((1, {0: -4, 45: 0}.get(yaw)), (2, {0: 2, 45: 4, 90: 4}.get(yaw))):
                    if dx is not None and (part[y + 1:y + 4, x + dx:x + dx + 2] == HEAD).sum() >= 4:
                        bits |= bit
                seen[race].append(bits)
    table = lambda name, v: 'static var %s: PackedByteArray = PackedByteArray([%s])' % (name, ', '.join(map(str, v)))
    lines = ['class_name HeadAnchors', 'extends RefCounted', '## Generado por tools/characters/build_characters.py: no se edita a mano.', '## Cabeza, hombros y cadera de cada fotograma (x, y en su celda, fila a fila) y ojos a la vista por raza (1 izquierdo, 2 derecho).', '',
             table('AT', at), table('BACK', back), table('HIP', hip), 'const CELL: int = %d' % CELL, 'const FOOT: int = %d' % FOOT, 'static var EYES: Dictionary[StringName, PackedByteArray] = {']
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


def grade(R):
    """La luz se guarda para la cabeza y los hombros: hacia los pies, cada vez más oscuro. Así la vista va a la cara."""
    y = np.arange(R.n)[:, None]
    R.tone -= .5 * np.clip((y - (FOOT - 26)) / 26., 0, 1)


def race_cell(wear):
    def f(J, yaw):
        R = Raster()
        F.body(R, J, yaw)
        wear(R, J, math.radians(yaw))
        if 'flask' in J:
            R.ell(add(J['flask'], (0, 3, 1)), (2.3, 3.2, 2.3), math.radians(yaw), 190, 'cap', 1.5)
        grade(R)
        return R.draw(yaw in (0, 180))[0]
    return f


def weapon_cell(put):
    """Solo los píxeles del arma que el cuerpo no tapa, con su contorno."""
    def f(J, yaw):
        R = Raster()
        R.grow = (None, 1.15) if put in (twin_fangs, plasma_gauntlets) else (J.get('weapon', [None])[0], 1.24)
        if 'weapon' not in J:
            return np.zeros((CELL, CELL, 4), np.uint8)
        grow, R.grow = R.grow, None
        F.body(R, J, yaw)
        R.grow = grow
        put(R, J, math.radians(yaw))
        o, part, ring = R.draw()
        mine = part > 200
        o[~(mine | (ring & np.logical_or.reduce([F.roll(mine, d) for d in F.NEAR4])))] = 0
        return o
    return f


def cells(o):
    """La cuadrícula, dibujo a dibujo, recortado con un píxel de aire (ahí va el contorno de tu personaje)."""
    out, cut = [], []
    for r in range(len(YAWS)):
        for c in range(COLUMNS):
            q = o[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]
            if not q[..., 3].any():
                out.append((np.zeros((2, 2, 4), np.uint8), 0, 0))
                continue
            (piece, x, y), edge = trim(q, FOOT)
            out.append((np.pad(piece, ((2, 1), (2, 1), (0, 0))), x - 2, y - 2))
            cut += [(r, c)] * int(edge)
    return out, cut


def save(folder, name, o):
    """Guarda la hoja empaquetada y devuelve su tabla: x, y, ancho, alto en la hoja y esquina desde los pies."""
    out, cut = cells(o)
    if cut:
        print('  CORTADO', name, cut)
    sheet_, spots = pack([c[0] for c in out], 1024)
    path = os.path.normpath(os.path.join(ASSETS, folder, name + '.png'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(sheet_).save(path, optimize=True)
    print(os.path.relpath(path), '%d x %d' % sheet_.shape[1::-1], '%.1f MB' % (sheet_.size / 1e6))
    return [v for i, (q, x, y) in enumerate(out) for v in (*spots[i], q.shape[1], q.shape[0], x, y)]


def write(tables):
    """character_frames.gd: dónde está cada dibujo. Conserva las hojas que no se han vuelto a generar."""
    path = os.path.join(ASSETS, '..', 'entities', 'player', 'character_frames.gd')
    old = open(path).read() if os.path.exists(path) else ''
    lines = {n: m.group(1) for n in (*RACES, *WEAPONS) if (m := re.search(r'&"%s": PackedInt32Array\(\[([\d,\- ]+)\]' % n, old))}
    lines.update({n: ', '.join(map(str, flat)) for n, flat in tables.items()})
    body = '\n'.join('\t&"%s": PackedInt32Array([%s]),' % (n, lines[n]) for n in (*RACES, *WEAPONS) if n in lines)
    open(path, 'w').write(f'''class_name CharacterFrames
## Lo escribe tools/characters/build_characters.py; no editar a mano. Dónde está cada dibujo de cada raza y arma en su hoja.
## Por dibujo (72 por lado; S, SE, E, NE, N): x, y, ancho y alto en la hoja; x, y desde los pies hasta su esquina.

static var AT: Dictionary[StringName, PackedInt32Array] = {{
{body}
}}
''')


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
        table = save('characters', name, sheet(race_cell(wear)))
    else:
        table = save('weapons', name, sheet(weapon_cell(WEAPONS[name])))
        if name in ('germinal_crook', 'forge_maul', 'twin_fangs', 'boreal_trident', 'plasma_gauntlets'):
            icon(name)
    return name, table


if __name__ == '__main__':
    from sys import argv
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor() as pool:
        done = list(pool.map(build, argv[1:] or [*RACES, 'appearance', 'anchors', *WEAPONS]))
    write(dict(q for q in done if q))
