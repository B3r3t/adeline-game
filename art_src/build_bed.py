"""Pictures for bedtime: the two beds, made and slept in, and the girls' sleeping heads.

    python3 build_bed.py bed ../art

beds.webp   Adeline's bed and her sister's little bed, each drawn twice: neatly made, and
            slept in (the quilt puffed up over a sleeper, the pillow dented, nobody shown)
heads.webp  each girl's head, asleep, drawn lying over as it rests on a pillow

A sleeper is the slept-in bed with her head laid on its pillow. They are kept apart so that
the bed can still be turned any colour without turning her face that colour too. Each pair
of beds is cut at the same scale, so that swapping one for the other does not move the frame.
All of it goes in art/room.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

BED_WIDE = 350  # how wide Adeline's bed is kept; her sister's is kept in proportion
HEAD_WIDE = {"sleep_adeline": 300, "sleep_sister": 290}


def solid(img):
    return img.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()


def alone(cell):
    """A cell with only its own drawing in it: small strays at the edge are rubbed out."""
    data = np.array(cell)
    marks, count = ndimage.label(data[:, :, 3] > 24)
    if count > 1:
        sizes = ndimage.sum(np.ones_like(marks), marks, range(1, count + 1))
        for i in range(1, count + 1):
            if sizes[i - 1] < sizes.max() * 0.02:
                data[marks == i] = 0
    cell = Image.fromarray(data)
    return cell.crop(solid(cell))


def quilt(bed, hues):
    """Only the quilt of a slept-in bed, on a picture the same size. It is drawn again over
    the sleeper's head, so that she is tucked under it up to the chin."""
    import colorsys
    data = np.array(bed)
    hh, ww = data.shape[:2]
    cloth = np.zeros((hh, ww), bool)
    for y in range(hh):
        for x in range(ww):
            r, g, b, a = data[y, x]
            if a < 200:
                continue
            hue, sat, val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if sat > 0.5 and val > 0.4 and any(lo <= hue <= hi for lo, hi in hues):
                cloth[y, x] = True
    marks, count = ndimage.label(cloth)
    sizes = ndimage.sum(cloth, marks, range(1, count + 1))
    cloth = ndimage.binary_fill_holes(marks == (int(np.argmax(sizes)) + 1))  # the stars are part of it
    cloth = ndimage.binary_dilation(cloth, iterations=4) & (data[:, :, 3] > 24)  # and its outline
    data[~cloth] = 0
    return Image.fromarray(data)


QUILTS = {"bed_slept": [(0.0, 0.03), (0.95, 1.0)], "little_bed_slept": [(0.105, 0.17)]}

src, art = sys.argv[1], sys.argv[2]
out = os.path.join(art, "room")
sheet = Image.open(os.path.join(src, "beds.webp")).convert("RGBA")
w, h = sheet.size
cells = [alone(sheet.crop((x, y, x + w // 2, y + h // 2))) for y in (0, h // 2) for x in (0, w // 2)]
scale = BED_WIDE / cells[0].width
for piece, name in zip(cells, ["bed", "bed_slept", "little_bed", "little_bed_slept"]):
    piece = piece.resize((round(piece.width * scale), round(piece.height * scale)), Image.LANCZOS)
    piece.save(os.path.join(out, name + ".png"), optimize=True)
    if name in QUILTS:
        quilt(piece, QUILTS[name]).save(os.path.join(out, name.replace("_slept", "_quilt") + ".png"), optimize=True)
    print(name, piece.size)
sheet = Image.open(os.path.join(src, "heads.webp")).convert("RGBA")
w, h = sheet.size
for piece, name in zip([alone(sheet.crop((0, 0, w // 2, h))), alone(sheet.crop((w // 2, 0, w, h)))], ["sleep_adeline", "sleep_sister"]):
    wide = HEAD_WIDE[name]
    piece.resize((wide, round(piece.height * wide / piece.width)), Image.LANCZOS).save(os.path.join(out, name + ".png"), optimize=True)
    print(name, wide, round(piece.height * wide / piece.width))
