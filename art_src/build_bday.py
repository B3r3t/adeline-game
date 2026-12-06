"""Pictures for the birthday: the two days in December when the game throws a party.

    python3 build_bday.py bday ../art

  title.jpg     the birthday title picture (into art/bday)
  barn.jpg      the barn the party is held in (into art/mini, as the scene "party")
  sheet_a.webp  a balloon (white, to be tinted any colour), a gold star balloon, a pop,
                a party hat, a crown, a party horn
  sheet_b.webp  the pinata, the stick, five sweets
  sheet_c.webp  the cake, its table, a candle, a flame, three presents and an opened one
Each drawing is cut from its sheet and kept at the width given here.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

SCENE = (1344, 752)
SHEETS = {
    "sheet_a.webp": [("balloon", 240), ("star_balloon", 300), ("pop", 320), ("party_hat", 220), ("crown", 240), ("horn", 280)],
    "sheet_b.webp": [("pinata", 440), ("stick", 400), ("candy_1", 120), ("candy_2", 120), ("candy_3", 120), ("candy_4", 96), ("candy_5", 120)],
    "sheet_c.webp": [("cake", 400), ("table", 560), ("candle", 44), ("flame", 64), ("gift_1", 240), ("gift_2", 240), ("gift_3", 240), ("gift_open", 300)],
}


def pieces(sheet, count):
    """The `count` biggest drawings on a sheet, each cropped out, in reading order."""
    alpha = np.array(sheet.getchannel("A")) > 24
    near = ndimage.binary_dilation(alpha, iterations=12)
    marks, found = ndimage.label(near)
    sizes = ndimage.sum(alpha, marks, range(1, found + 1))
    keep = sorted(np.argsort(sizes)[::-1][:count] + 1)
    boxes = []
    for i in keep:
        ys, xs = np.where((marks == i) & alpha)
        boxes.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1, i))
    boxes.sort(key=lambda b: (round((b[1] + b[3]) / 2 / (sheet.height / 2.0) - 0.5), b[0]))
    for x0, y0, x1, y1, i in boxes:
        data = np.array(sheet.crop((x0, y0, x1, y1)))
        data[marks[y0:y1, x0:x1] != i] = 0
        yield Image.fromarray(data)


def fitted(img):
    tall = round(img.height * SCENE[0] / img.width)
    img = img.resize((SCENE[0], tall), Image.LANCZOS)
    top = (tall - SCENE[1]) // 2
    return img.crop((0, top, SCENE[0], top + SCENE[1]))


src, art = sys.argv[1], sys.argv[2]
out = os.path.join(art, "bday")
os.makedirs(out, exist_ok=True)
made = 0
for file, names in SHEETS.items():
    sheet = Image.open(os.path.join(src, file)).convert("RGBA")
    for piece, (name, wide) in zip(pieces(sheet, len(names)), names):
        tall = round(piece.height * wide / piece.width)
        piece.resize((wide, tall), Image.LANCZOS).save(os.path.join(out, name + ".png"), optimize=True)
        made += 1
fitted(Image.open(os.path.join(src, "title.jpg")).convert("RGB")).save(os.path.join(out, "title.jpg"), quality=90)
fitted(Image.open(os.path.join(src, "barn.jpg")).convert("RGB")).save(os.path.join(art, "mini", "party.jpg"), quality=90)
print(made + 2, "pictures made")
