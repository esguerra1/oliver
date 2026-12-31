"""Hojas recortadas: cada dibujo sin sus márgenes vacíos, para que quepan muchos más en la misma memoria."""
import numpy as np


def trim(o, foot):
    """Recorte en esquina par y su sitio desde los pies; y si el dibujo toca el borde de su celda."""
    cell = o.shape[0]
    ys, xs = np.where(o[..., 3] > 0)
    cut = xs.min() == 0 or ys.min() == 0 or xs.max() == cell - 1 or ys.max() == cell - 1
    x0, y0 = xs.min() & ~1, ys.min() & ~1
    return (o[y0:ys.max() + 1, x0:xs.max() + 1], int(x0 - cell // 2), int(y0 - foot)), cut


def halves(cells, cell, foot):
    """Lo que se rompe en pedazos al morir: un dibujo por lado, a la mitad y uno bajo otro."""
    h = cell // 2
    small = np.zeros((h * len(cells), h, 4), np.uint8)
    for r, (o, ox, oy) in enumerate(cells):
        full = np.zeros((cell, cell, 4), np.uint8)
        full[oy + foot:oy + foot + o.shape[0], ox + h:ox + h + o.shape[1]] = o
        small[r * h:(r + 1) * h] = full[::2, ::2]
    return small


def pack(images, wide_sheet):
    """Cada dibujo, en el hueco más bajo donde quepa. Los iguales se guardan una vez."""
    spots, seen = {}, {}
    line = [[0, 0, wide_sheet]]                                                              # perfil: x, alto, ancho
    for i in sorted(range(len(images)), key=lambda i: (-images[i].shape[0], -images[i].shape[1])):
        h, w = images[i].shape[:2]
        mark = (h, w, images[i].tobytes())
        if mark in seen:
            spots[i] = spots[seen[mark]]
            continue
        seen[mark] = i
        wide, high = w + (w & 1) + 2, h + (h & 1) + 2
        best = None
        for k, (x, _, _) in enumerate(line):
            if x + wide > wide_sheet:
                break
            top, left, n = 0, wide, k
            while left > 0:
                top, left, n = max(top, line[n][1]), left - line[n][2], n + 1
            if best is None or (top, x) < best[:2]:
                best = (top, x)
        top, x = best
        spots[i] = (x, top)
        fresh = []
        for lx, ly, lw in line:                                                        # el dibujo tapa ese trozo del perfil
            if lx < x:
                fresh.append([lx, ly, min(lw, x - lx)])
            if lx + lw > x + wide:
                start = max(lx, x + wide)
                fresh.append([start, ly, lx + lw - start])
        fresh.append([x, top + high, wide])
        line = sorted(fresh)
    tall = max(ly for _, ly, _ in line)
    sheet = np.zeros((tall, wide_sheet, 4), np.uint8)
    for i, (x, y) in spots.items():
        h, w = images[i].shape[:2]
        sheet[y:y + h, x:x + w] = images[i]
    return sheet, spots
