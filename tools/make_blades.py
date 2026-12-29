#!/usr/bin/env python3
"""Draws the placeholders for the Sword and the Pike. Once there are real pictures, leave this script alone and put them
over the old ones: icons/{sword,pike}.png (on the cards), weapons/sword.png (pointing right) and
weapons/sword_diagonal.png (pointing right and down). The stab of the pike is drawn by the game itself.

python3 tools/make_blades.py
"""
from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

STEEL, SHINE, SHADE = rgb("c8d8e8"), rgb("ffffff"), rgb("8094b0")
GOLD, GOLD_DARK, GRIP = rgb("ffd541"), rgb("c88a28"), rgb("8a4a34")
WOOD, WOOD_DARK = rgb("c88850"), rgb("8a5834")


def boxed(image):
    """Square, so it can turn round."""
    image = outlined(image.crop(image.getbbox()))
    side = max(image.size)
    side += side % 2
    box = Image.new("RGBA", (side, side))
    box.alpha_composite(image, ((side - image.width) // 2, (side - image.height) // 2))
    return box


def sword_right():
    image = Image.new("RGBA", (28, 14))
    draw = ImageDraw.Draw(image)
    draw.rectangle((3, 6, 6, 7), fill=GRIP)
    draw.rectangle((1, 5, 2, 8), fill=GOLD_DARK)
    draw.rectangle((7, 3, 8, 10), fill=GOLD)
    draw.line((8, 3, 8, 10), fill=GOLD_DARK)
    draw.rectangle((9, 5, 23, 8), fill=STEEL)
    draw.line((9, 5, 23, 5), fill=SHINE)
    draw.line((9, 8, 23, 8), fill=SHADE)
    draw.line((24, 6, 25, 6), fill=SHINE)
    draw.line((24, 7, 25, 7), fill=STEEL)
    return boxed(image)


def sword_down():
    """Pointing right and down."""
    image = Image.new("RGBA", (24, 24))
    draw = ImageDraw.Draw(image)
    for i in range(6, 19):
        draw.point([(i, i)], fill=STEEL)
        draw.point([(i + 1, i), (i + 2, i)], fill=SHINE if i < 18 else STEEL)
        draw.point([(i, i + 1)], fill=STEEL)
        draw.point([(i, i + 2)], fill=SHADE)
        draw.point([(i + 1, i + 1)], fill=STEEL)
    draw.rectangle((19, 19, 20, 20), fill=STEEL)
    for i in range(5):
        draw.rectangle((9 - i, 3 + i, 10 - i, 4 + i), fill=GOLD if i < 3 else GOLD_DARK)
    for i in range(2, 5):
        draw.rectangle((i, i, i + 1, i + 1), fill=GRIP)
    draw.rectangle((0, 0, 1, 1), fill=GOLD_DARK)
    return boxed(image)


def pike():
    image = Image.new("RGBA", (26, 26))
    draw = ImageDraw.Draw(image)
    for i in range(2, 17):
        draw.point([(i, 24 - i)], fill=WOOD)
        draw.point([(i + 1, 24 - i)], fill=WOOD_DARK)
    draw.polygon([(15, 7), (23, 1), (18, 10)], fill=STEEL)
    draw.line((17, 8, 23, 1), fill=SHINE)
    draw.line((14, 7, 18, 11), fill=GOLD)
    return outlined(image.crop(image.getbbox()))


if __name__ == "__main__":
    sword_right().save(ART / "weapons/sword.png")
    sword_down().save(ART / "weapons/sword_diagonal.png")
    sword_down().transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(ART / "icons/sword.png")
    pike().save(ART / "icons/pike.png")
