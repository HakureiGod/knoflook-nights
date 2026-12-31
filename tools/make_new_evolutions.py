#!/usr/bin/env python3
"""Draws the placeholders for the Blizzard, the Whirlwind and the Queen Bee. Once there are real pictures, leave this script
alone and put them over the old ones: icons/{blizzard,whirlwind,queen_bee}.png (on the cards), and in weapons/ blizzard.png
(the cloud), whirlwind.png, whirlwind_diagonal.png (an eighth turn to the right further), gust_0.png, gust_1.png,
queen_bee_0.png and queen_bee_1.png (looking to the left, wings up and down).

python3 tools/make_new_evolutions.py
"""
from PIL import Image, ImageDraw

import make_new_weapons as weapons
from make_blades import boxed
from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

CLOUD, CLOUD_LIT, CLOUD_DARK = rgb("9cc4ec"), rgb("e4f6ff"), rgb("6890c8")
GOLD, GOLD_LIT, RED = rgb("ffc62e"), rgb("fff0a0"), rgb("e0483e")


def cloud():
    image = Image.new("RGBA", (34, 17))
    draw = ImageDraw.Draw(image)
    lumps = [(0, 6, 12, 15), (7, 1, 20, 14), (16, 3, 27, 14), (22, 7, 32, 15)]
    for x, y, right, bottom in lumps:
        draw.ellipse((x, y + 1, right, bottom + 1), fill=CLOUD_DARK)
    for x, y, right, bottom in lumps:
        draw.ellipse((x, y, right, bottom - 1), fill=CLOUD)
    for x, y, right, bottom in lumps:
        draw.ellipse((x + 2, y, right - 4, bottom - 6), fill=CLOUD_LIT)
    return outlined(image)


def windy(image):
    """The boomerang, but of wind."""
    colors = {weapons.WOOD: rgb("4cc8d8"), weapons.WOOD_LIT: rgb("d4fcff"), weapons.WOOD_DARK: rgb("2a86a8"),
        weapons.RED: rgb("ffffff"), weapons.CREAM: rgb("ffe070")}
    colors = {key[:3]: value for key, value in colors.items()}
    image = image.copy()
    for x in range(image.width):
        for y in range(image.height):
            found = image.getpixel((x, y))
            if found[3] and found[:3] in colors:
                image.putpixel((x, y), colors[found[:3]])
    return image


def gust(size):
    image = Image.new("RGBA", (size * 2, size))
    draw = ImageDraw.Draw(image)
    draw.arc((0, 0, size * 2 - 1, size * 2), 180, 360, fill=rgb("b8f4fc"), width=1)
    return image


def queen(is_up):
    image = Image.new("RGBA", (22, 20))
    draw = ImageDraw.Draw(image)
    draw.ellipse((2, 9, 19, 18), fill=weapons.BEE)
    draw.line((6, 9, 14, 9), fill=weapons.BEE_LIT)
    for x in (9, 13, 17):
        draw.rectangle((x, 9, x + 1, 18), fill=weapons.BLACK)
    draw.point((20, 14), fill=weapons.BLACK)
    draw.rectangle((4, 12, 5, 13), fill=weapons.BLACK)
    draw.point((4, 12), fill=weapons.EYE)
    if is_up:
        draw.ellipse((9, 0, 13, 9), fill=weapons.WING)
        draw.ellipse((14, 1, 18, 9), fill=weapons.WING)
    else:
        draw.ellipse((10, 5, 20, 9), fill=weapons.WING)
    draw.polygon([(2, 9), (1, 4), (3, 6), (5, 3), (7, 6), (8, 4), (8, 9)], fill=GOLD)
    draw.line((2, 8, 8, 8), fill=GOLD_LIT)
    draw.point((5, 7), fill=RED)
    image = outlined(image)
    # Her crown should stand out from her own yellow.
    return image


def blizzard_icon():
    image = Image.new("RGBA", (36, 30))
    image.alpha_composite(cloud(), (0, 0))
    for x, y, size in ((5, 20, 2), (15, 23, 2), (25, 20, 2), (11, 19, 1), (21, 19, 1)):
        image.alpha_composite(weapons.flake(size), (x, y))
    return image.crop(image.getbbox())


if __name__ == "__main__":
    cloud().save(ART / "weapons/blizzard.png")
    blizzard_icon().save(ART / "icons/blizzard.png")
    right, down = weapons.boomerang_right(), weapons.boomerang_down()
    windy(right).save(ART / "weapons/whirlwind.png")
    windy(down).save(ART / "weapons/whirlwind_diagonal.png")
    windy(down).transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(ART / "icons/whirlwind.png")
    gust(6).save(ART / "weapons/gust_0.png")
    gust(4).save(ART / "weapons/gust_1.png")
    queen(True).save(ART / "weapons/queen_bee_0.png")
    queen(False).save(ART / "weapons/queen_bee_1.png")
    queen(True).save(ART / "icons/queen_bee.png")
