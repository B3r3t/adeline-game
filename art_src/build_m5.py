"""Pictures for Mission 5, the rescue of Spirit's foal.

    python3 build_m5.py m5 ../art

Four drawn sheets are cut into single pictures in art/m5, each brought to the size it is
used at, and the painted goblin camp is fitted to the size every farm-game scene has:
  carts.webp  the goblins' cart with the foal caged on it, and the same cart empty
  bits.webp   the boar that pulls it (two strides), a wheel, a turnip, a pine cone, a cabbage
  gate.webp   the gate of the goblin camp
  noisy.webp  three things that clang (pans, a gong, a bell) and the pen, shut and open
  camp.jpg    the camp at night (into art/mini, where the scenes are)
  camp_x.jpg  the same camp under snow (into art/xmas/mini, for Christmas)
Things in the riding levels are drawn at 2.2 pixels to one of the world's, as all the
world's pictures are; things in the camp are drawn at the width scripts/mini_camp.gd gives.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

SCENE = (1344, 752)
# sheet -> the pictures on it, read like a page, and how wide each is kept
SHEETS = {
    "carts.webp": [("cart_full", 760), ("cart_empty", 760)],
    "bits.webp": [("boar_1", 470), ("boar_2", 400), ("wheel", 200), ("turnip", 120), ("pinecone", 96), ("cabbage", 120)],
    "gate.webp": [("camp_gate", 640)],
    "noisy.webp": [("rack", 300), ("gong", 300), ("bell", 190), ("pen_closed", 620), ("pen_open", 700)],
}


def pieces(sheet, count):
    """The `count` biggest drawings on a sheet, each cropped out, in reading order. Marks
    that nearly touch (reins, a thrown-up arm) are counted with the drawing they belong to."""
    alpha = np.array(sheet.getchannel("A")) > 24
    near = ndimage.binary_dilation(alpha, iterations=14)
    marks, found = ndimage.label(near)
    sizes = ndimage.sum(alpha, marks, range(1, found + 1))
    keep = sorted(np.argsort(sizes)[::-1][:count] + 1)
    boxes = []
    for i in keep:
        ys, xs = np.where((marks == i) & alpha)
        boxes.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1, i))
    # rows first: two drawings are in the same row when their middles are within a third of a sheet
    boxes.sort(key=lambda b: (round((b[1] + b[3]) / 2 / (sheet.height / 2.6)), b[0]))
    for x0, y0, x1, y1, i in boxes:
        data = np.array(sheet.crop((x0, y0, x1, y1)))
        data[marks[y0:y1, x0:x1] != i] = 0
        yield Image.fromarray(data)


src, art = sys.argv[1], sys.argv[2]
out = os.path.join(art, "m5")
os.makedirs(out, exist_ok=True)
made = 0
for file, names in SHEETS.items():
    sheet = Image.open(os.path.join(src, file)).convert("RGBA")
    for piece, (name, wide) in zip(pieces(sheet, len(names)), names):
        tall = round(piece.height * wide / piece.width)
        piece.resize((wide, tall), Image.LANCZOS).save(os.path.join(out, name + ".png"), optimize=True)
        made += 1
# The camp, and the same camp under snow, which stands in for it at Christmas.
for file, where in [("camp.jpg", os.path.join(art, "mini")), ("camp_x.jpg", os.path.join(art, "xmas", "mini"))]:
    img = Image.open(os.path.join(src, file)).convert("RGB")
    tall = round(img.height * SCENE[0] / img.width)
    img = img.resize((SCENE[0], tall), Image.LANCZOS)
    top = (tall - SCENE[1]) // 2
    img.crop((0, top, SCENE[0], top + SCENE[1])).save(os.path.join(where, "camp.jpg"), quality=90)
    made += 1
print(made, "pictures made")
