"""Hojas de jefe en un solo canal: cada píxel guarda el número de su tono y la lista de tonos va aparte (BossFrames.INK).
Se ve igual y ocupa cuatro veces menos en la memoria del teléfono. Lo lee fx/flash.gdshader."""
import numpy as np


def split(sheet):
    """Imagen RGBA sin medias transparencias -> (índices, lista de tonos en hexadecimal). El 0 es «nada»."""
    solid = sheet[..., 3] > 127
    flat = (sheet[..., 0].astype(np.uint32) << 16) | (sheet[..., 1].astype(np.uint32) << 8) | sheet[..., 2]
    tones, where = np.unique(flat[solid], return_inverse=True)
    assert len(tones) < 256, 'demasiados tonos: %d' % len(tones)
    out = np.zeros(solid.shape, np.uint8)
    out[solid] = where.reshape(-1) + 1
    return out, ''.join('%06x' % t for t in tones)


def join(index, tones):
    table = np.zeros((256, 4), np.uint8)
    for i in range(len(tones) // 6):
        table[i + 1] = [int(tones[i * 6 + k:i * 6 + k + 2], 16) for k in (0, 2, 4)] + [255]
    return table[index]
