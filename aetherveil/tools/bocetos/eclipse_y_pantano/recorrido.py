"""El camino largo hasta Ekkarion, entero y a escala del juego. python3 recorrido.py salida.png"""
import mapa as M
from mapa import *
W_, H_ = 1200, 2330
M.W, M.HM = W_, H_; M.yy, M.xx = np.mgrid[0:H_, 0:W_].astype(np.float32); xx, yy = M.xx, M.yy
M.N1 = ruido(W_, H_, 40) * .5 + ruido(W_, H_, 18) * .3 + ruido(W_, H_, 7) * .2; M.N2 = ruido(W_, H_, 64) * .6 + ruido(W_, H_, 12) * .4
N1, N2 = M.N1, M.N2
CAMINOS = [((600, 2330), (600, 2120), 42), ((600, 2120), (545, 1900), 42), ((545, 1900), (600, 1640), 42),
           ((600, 1590), (250, 1650), 36), ((230, 1650), (150, 1400), 32), ((150, 1400), (250, 1130), 32), ((250, 1130), (500, 1190), 28),
           ((600, 1590), (970, 1660), 36), ((970, 1660), (1020, 1390), 32), ((1020, 1390), (960, 1120), 32), ((960, 1120), (700, 1190), 28),
           ((600, 1590), (600, 1190), 46), ((600, 1190), (600, 330), 48), ((600, 330), (600, 0), 44)]
PLAZAS = [(600, 1590, 185), (250, 1650, 105), (250, 1120, 130), (970, 1660, 110), (960, 1110, 140), (600, 925, 165), (600, 470, 150)]


def terreno():
    hierba = [hx(c) for c in ('#4a2444', '#5c2c4a', '#713a4e', '#8a4c52')]; im = np.zeros((H_, W_, 3), np.float32); g = N1 + .06 * np.sin(xx * .05 + yy * .03)
    im[:] = hierba[1]; im[g < .42] = hierba[0]; im[g > .58] = hierba[2]
    for x, y, k in rng.random((22000, 3)):
        x, y = int(x * (W_ - 6) + 3), int(y * (H_ - 8) + 6); c = hierba[3 if k > .72 else 2 if k > .3 else 0]; im[y - 2:y + 1, x] = c; im[y - 1:y + 1, x - 1] = c; im[y - 1, x + 1] = c
    d = np.minimum.reduce([M.seg(*a, *b) - w for a, b, w in CAMINOS] + [np.hypot(xx - x, (yy - y) / .72) - r for x, y, r in PLAZAS]) + (N2 - .5) * 26
    borde, q = M.voronoi(21); losa = np.array([hx(c) for c in ('#8f7886', '#a38c94', '#b9a3a2', '#cdb9ae')]); k = (q * 7919) % 11
    cam = d < 0; m = (cam & ((q * 13) % 17 > 0)) | ((d < 11) & ((q * 31) % 7 < 3)); col = losa[np.where(k < 3, 0, np.where(k < 8, 1, np.where(k < 10, 2, 3)))]
    col = np.where((borde < 4.6)[..., None] & (np.roll(borde, 2, 0) > borde)[..., None], col * .86, col); p = m & (borde > 2.)
    im[cam] = hx('#5a4056'); im[m] = hx('#4a3048'); im[p] = col[p]
    esc = (np.abs(xx - 600) < 66) & (yy > 1085) & (yy < 1235)                                     # la escalinata
    im[esc] = hx('#b9a3a2'); im[esc & (yy % 15 < 3)] = hx('#fff4e2'); im[esc & (yy % 15 > 10)] = hx('#6b5a72'); im[esc & (np.abs(xx - 600) > 60)] = hx('#d2c2c0')
    grieta = (yy > 668 + 16 * np.sin(xx * .021) + 9 * np.sin(xx * .06)) & (yy < 772 + 14 * np.sin(xx * .017 + 2))
    grieta |= (np.hypot((xx - 1030) / 190, (yy - 1390) / 56) + (N2 - .5) * .5 < 1)
    im[grieta] = hx('#0c0716'); im[grieta & ~np.roll(grieta, 9, 0)] = hx('#4a3048'); im[grieta & ~np.roll(grieta, 3, 0)] = hx('#8f7886'); im[grieta & ((xx * 13 + yy * 7).astype(int) % 311 == 0)] = hx('#b8c4ff')
    return im, grieta


im, GRIETA = terreno(); sm = np.zeros((H_, W_), bool)


def banda(x0, y0, x1, y1, w):
    vx, vy = x1 - x0, y1 - y0; u = ((xx - x0) * vx + (yy - y0) * vy) / (vx * vx + vy * vy); d = np.abs((xx - x0) * vy - (yy - y0) * vx) / math.hypot(vx, vy); m = (u > 0) & (u < 1) & (d < w)
    im[m] = im[m] * .3 + hx('#1c1038') * .55; im[m & (d > w - 2)] = hx('#ffcf6a')


P = [('reloj', 600, 1620), ('puerta', 600, 330)]
add = lambda s: P.extend((k, int(x), int(y)) for k, x, y in (q.split(',') for q in s.split()))
add('g4,500,2230 g4,700,2240 g3,480,2120 g4,720,2130 g3,505,2030 g4,690,2020 farol,520,2170 farol,676,2080 a1,380,2200 a2,830,2200 a3,300,2110 a1,900,2090 a2,410,2290 a3,800,2310 a1,160,2230 a2,1040,2250 a3,80,2120 a1,1130,2130 m1,250,2280 m2,960,2310')
add('casa1,400,1990 casa2,720,1950 casa3,410,1850 casa1,730,1810 farol,470,1930 farol,622,1880 m1,270,1960 r1,640,2000 r2,470,1800 c3,300,1860 mesa,850,1900 a2,200,1900 a3,980,1950 a1,1090,1900 a2,90,1960 caida,880,2000 g3,830,1810')
add('estatua,440,1540 estatua,760,1540 c2,410,1680 c2,790,1680 farol,490,1710 farol,716,1716 c1,440,1470 c1,760,1470 cab,380,1560')
add('casa2,120,1610 casa1,330,1580 casa3,60,1740 mesa,180,1720 mesa,310,1730 mesa,250,1660 c2,370,1760 g3,420,1770 a1,120,1840 cofre,90,1660')
add('casa1,60,1480 casa2,270,1470 casa3,40,1340 casa1,280,1350 m2,80,1260 r1,200,1290 c1,210,1390 a3,360,1410')
add('mesa,215,1090 mesa,290,1090 mesa,252,1140 c2,120,1060 c2,385,1060 estatua,250,1030 farol,150,1160 farol,350,1180 m1,90,1180 a2,60,1080 a1,430,1060 cofre,330,1050')
add('estatua,880,1640 estatua,1060,1650 estatua,970,1590 g4,860,1740 g4,1080,1740 a1,840,1590 a2,1120,1600 a3,1150,1730 c1,1100,1540 farol,920,1740 g3,1130,1850 a2,820,1480')
add('c2,930,1330 c2,1110,1330 estatua,930,1480 caida,1110,1500 r2,880,1400 a1,1160,1290')
add('tel,870,1090 tel,1050,1080 tel,960,1040 cab,850,1170 cab,1070,1170 c1,820,1050 c1,1100,1050 farol,900,1200 farol,1030,1210 m2,1120,1130 a3,780,1060 cofre,1130,1180')
add('c2,520,1240 c2,680,1240 c2,520,1100 c2,680,1100 a1,420,1300 a2,790,1290 g4,470,1330 g4,740,1340 m1,410,1420 m2,800,1400 farol,530,1380 farol,672,1390')
add('c3,440,950 c3,760,950 c1,470,860 c1,735,860 a2,330,930 a3,880,930 a1,250,860 a2,960,860 a3,130,930 a1,1080,930 g4,400,1010 g4,800,1010 m1,310,800 m2,890,800 r1,420,800 g3,70,820 g3,1140,830')
add('estatua,500,820 estatua,700,820 c1,520,650 c1,690,650 a1,380,620 a2,820,620 a3,240,640 a1,960,640 a2,100,600 a3,1100,610')
add('c2,450,420 c2,750,420 c2,450,550 c2,750,550 farol,480,480 farol,722,480 casa1,270,480 casa2,930,480 m1,330,560 m2,880,560 a1,140,500 a2,1060,500 g4,380,400 g4,830,400 a3,300,330 a1,900,330 a2,180,290 a3,1020,290')
add('a1,60,260 a2,1140,260 c2,470,140 c2,730,140 farol,530,210 farol,672,210 caida,360,190 caida,850,190 a3,250,130 a1,960,130')
L = []
for k, x, y in P: o, p = OBJ[k]; L.append((y - (34 if k == 'reloj' else 0), o, x, y, p))
FI = [('dusk_hound', 500, 1960, 90, 2), ('dusk_hound', 590, 1930, -80, 3), ('dusk_hound', 545, 1850, 10, 5), ('dawnless_lamplighter', 640, 1790, -20, 0), ('dawnless_lamplighter', 210, 1690, 20, 0), ('dawnless_lamplighter', 320, 1670, -30, 4),
      ('dusk_hound', 140, 1420, 30, 1), ('dusk_hound', 180, 1340, -40, 3), ('gnomon_guard', 190, 1180, 0, 0), ('gnomon_guard', 310, 1190, 0, 4), ('dawnless_lamplighter', 250, 1210, 0, 2), ('dusk_hound', 1000, 1700, -90, 2), ('dusk_hound', 940, 1680, 70, 5),
      ('blind_astronomer', 910, 1150, 20, 1), ('blind_astronomer', 1010, 1150, -20, 4), ('blind_astronomer', 960, 1110, 0, 2), ('gnomon_guard', 560, 1160, 0, 2), ('gnomon_guard', 640, 1160, 0, 5), ('blind_astronomer', 470, 1000, 30, 0), ('dawnless_lamplighter', 740, 1000, -30, 3),
      ('gnomon_guard', 530, 500, 0, 1), ('gnomon_guard', 670, 500, 0, 4), ('blind_astronomer', 600, 440, 0, 3)]
for n, x, y, yaw, f in FI: o, p = bicho(n, 'walk' if n == 'dusk_hound' else 'idle', f / 6, yaw); L.append((y, o, x, y, p))
for i, (r, dx, dy) in enumerate(HER): L.append((2290 + dy, her(r, 4, 32 + i % 4), 590 + dx, 2270 + dy, 80))
for y, o, x, yb, p in L: M.sombra(sm, o, x, yb, p)
im[sm & ~GRIETA] = im[sm & ~GRIETA] * .52 + hx('#241046') * .14
for x in (588, 616): banda(x, 800, x + 12, 655, 11)                          # puente de sombras (dos, y el del jardín)
for x in (1002, 1030): banda(x, 1470, x + 10, 1318, 11)
banda(600, 1608, 455, 1660, 13)
M.POZO = (600, 925); N2s = M.N2; M.N2 = N2s; estanque(im, 1.)
for z, o, x, y, p in sorted(L, key=lambda q: q[0]): pega(im, o, x, y, p)
for k, x, y in P:
    if k == 'farol': d = np.clip(1 - np.hypot(xx - x, (yy - y + 40) / 1.1) / 62, 0, 1); im += (np.floor(d * 5) / 5 * .34)[..., None] * hx('#ffb04a')
osc = np.clip(1.25 - np.hypot((xx - 160) / 210, (yy - 1390) / 150), 0, 1)[..., None]; im = im * (1 - .62 * np.floor(osc * 5) / 5)   # el callejón sin luz
im = np.kron(im, np.ones((2, 2, 1), np.float32))
SEL = '#ffcf6a'
for n, t, s, x, y, c in ((1, 'Camino de Girasoles', 'Un respiro', 600, 2150, 0), (2, 'Calle de la Última Hora', 'Emboscada', 560, 1900, 0), (3, 'Plaza del Gnomon', 'La sombra abre los barrios', 600, 1668, 2),
        (4, 'Mercado sin Voces', 'Faroleros en grupo', 240, 1765, 0), (5, 'Callejón Apagado', 'A oscuras, con la jauría', 185, 1380, 0), (6, 'La Última Cena', 'Primera hora: oleadas', 250, 1222, 1),
        (7, 'Jardín de Sombras', 'Las estatuas se empujan', 965, 1765, 0), (8, 'El Vacío', 'Acertijo: puente de sombras', 1010, 1385, 2), (9, 'Observatorio', 'Segunda hora: jefe menor', 960, 1232, 1),
        (10, 'Escalinata del Ocaso', 'La luz quema: corre', 600, 1262, 0), (11, 'Estanque del Eclipse', 'Tercera hora: acertijo final', 600, 992, 1), (12, 'Puente Partido', 'Cruza mientras te atacan', 600, 690, 0), (13, 'Antesala', 'Los dos guardianes', 600, 548, 0), (0, 'Ekkarion', 'La puerta pide las 3 horas', 600, 80, 1)):
    a = f'{n}. {t}' if n else t
    an = [FB.getbbox(a)[2] * 6, FB.getbbox(s)[2] * 4]; an_ = max(an) + 40; X0 = min(max(8, x * 2 - an_ // 2), W_ * 2 - an_ - 8); Y0 = int(y * 2) - 14
    im[Y0:Y0 + 148, X0:X0 + an_] = im[Y0:Y0 + 148, X0:X0 + an_] * .22 + hx('#1a0c1e') * .78                                       # placa para leerlo en el celular
    for txt, k, dy, col, w in ((a, 6, 0, SEL if c else '#fff4e2', an[0]), (s, 4, 76, '#ff9f8a' if c == 1 else '#b8d8ff' if c == 2 else '#e6c8d0', an[1])):
        texto(im, txt, FB, int(y * 2 + dy), hx(col), 1, k, X0 + (an_ - w) // 2)
Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(sys.argv[1], optimize=True)
