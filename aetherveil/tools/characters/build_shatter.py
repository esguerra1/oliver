#!/usr/bin/env python3
"""Hojas de enemigos a la mitad de tamaño, para romperlos en sus propios píxeles al morir (DebrisField.shatter)."""
import pathlib
import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parents[2] / "assets" / "enemies"
STEP, COLUMNS, ROWS = 2, 28, 5
BOSSES = {"moss_colossus", "vulcanor", "dune_devourer", "salt_leviathan", "crystal_oracle"}
(HERE / "shatter").mkdir(exist_ok=True)
for path in sorted(HERE.glob("*.png")):
    if path.name.startswith("pet_"):
        continue
    sheet = np.array(Image.open(path).convert("RGBA"))
    if path.stem in BOSSES:
        continue
    cell = sheet.shape[1] // COLUMNS
    assert cell % STEP == 0 and sheet.shape[0] == cell * ROWS, path
    out = HERE / "shatter" / path.name
    Image.fromarray(sheet[::STEP, ::STEP]).save(out, optimize=True)
    note = out.with_suffix(".png.import")
    if not note.exists():
        note.write_text(f'[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://assets/enemies/shatter/{path.name}"\n\n[params]\n')
