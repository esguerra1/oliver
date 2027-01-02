#!/usr/bin/env python3
"""Retratos del álbum (assets/ui/album.png): busto de cada enemigo y jefe, sacado de su hoja ya recortada.
   python3 tools/characters/build_album.py      Después de build_enemies.py o build_bosses.py."""
import base64, re, struct
import numpy as np
import ink
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CELL, COLUMNS = 48, 8
INKS = {name: tones for file in ("boss_frames", "enemy_frames")
        for name, tones in re.findall(r'&"(\w+)": "([0-9a-f]+)"', (ROOT / f"entities/enemies/{file}.gd").read_text())}


def small_boxes() -> dict:
    """Dibujo de reposo de frente de cada enemigo: x, y, ancho, alto."""
    text = (ROOT / "entities/enemies/enemy_frames.gd").read_text()
    first = int(re.search(r'&"idle": \[(\d+)', text)[1])
    return {name: struct.unpack_from("<4h", base64.b64decode(data), first * 12)
            for name, data in re.findall(r'&"(\w+)": "([A-Za-z0-9+/=]+)"', text[text.index("PACKED"):]) if name not in INKS or data != INKS[name]}


def boss_boxes() -> dict:
    text = (ROOT / "entities/enemies/boss_frames.gd").read_text().split("static var MARKS")[0]
    return {name: tuple(map(int, data.split(",")))[:4]
            for name, data in re.findall(r'&"(\w+)": PackedInt32Array\(\[([^\]]+)\]', text)}


def bust(name: str, box: tuple, shrink: int) -> Image.Image:
    x, y, w, h = box
    sheet = Image.open(ROOT / f"assets/enemies/{name}.png")
    if sheet.mode == "L":
        sheet = Image.fromarray(ink.join(np.array(sheet), INKS[name]))
    art = sheet.convert("RGBA").crop((x, y, x + w, y + h))
    art = art.crop(art.getbbox())
    if name == "morvath":                            # la jaula le tapa la cara
        art = art.crop((0, 52, art.width, art.height))
    if shrink > 1:
        art = art.resize((art.width // shrink, art.height // shrink), Image.BOX)
        art.putalpha(art.getchannel("A").point(lambda a: 255 if a > 110 else 0))
    cell = Image.new("RGBA", (CELL, CELL))
    # Los bajos se apoyan en el suelo; los altos se cortan por el pecho.
    top = 2 if art.height > CELL - 4 else CELL - 4 - art.height
    cell.paste(art, ((CELL - art.width) // 2, top), art)
    return cell


def main() -> None:
    order = re.findall(r'^\s*_make\(&"(\w+)"', (ROOT / "entities/enemies/enemy_data.gd").read_text(), re.M)
    small, big = small_boxes(), boss_boxes()
    sheet = Image.new("RGBA", (CELL * COLUMNS, CELL * -(-len(order) // COLUMNS)))
    for i, name in enumerate(order):
        cell = bust(name, big[name], 3 if big[name][3] > 150 else 2) if name in big else bust(name, small[name], 2 if small[name][3] > 84 else 1)
        sheet.paste(cell, (i % COLUMNS * CELL, i // COLUMNS * CELL))
    sheet.save(ROOT / "assets/ui/album.png", optimize=True)
    print(len(order), "retratos", sheet.size)


if __name__ == "__main__":
    main()
