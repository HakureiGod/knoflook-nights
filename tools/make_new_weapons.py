#!/usr/bin/env python3
"""Draws the placeholders for the Snowball, the Boomerang and the Bees. Once there are real pictures, leave this script
alone and put them over the old ones: icons/{snowball,boomerang,bees}.png (on the cards), and in weapons/ snowball.png,
flake_*.png, boomerang.png, boomerang_diagonal.png (an eighth turn to the right further), bees_0.png and bees_1.png (looking
to the left, wings up and down).

python3 tools/make_new_weapons.py
"""
from PIL import Image, ImageDraw

from make_blades import boxed
from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

SNOW, SNOW_SHADE, SNOW_DARK, ICE = rgb("ffffff"), rgb("c4e0f8"), rgb("8ab4e4"), rgb("d8f4ff")
WOOD, WOOD_LIT, WOOD_DARK, RED, CREAM = rgb("e0953c"), rgb("ffc870"), rgb("a85c28"), rgb("e0483e"), rgb("fdf6e3")
BEE, BEE_LIT, BLACK, WING, EYE = rgb("ffc62e"), rgb("ffe88a"), rgb("3a2430"), rgb("d8ecff"), rgb("ffffff")


def snowball(side):
    image = Image.new("RGBA", (side, side))
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 0, side - 1, side - 1), fill=SNOW_DARK)
    draw.ellipse((0, 0, side - 2, side - 2), fill=SNOW_SHADE)
    draw.ellipse((1, 0, side - 4, side - 4), fill=SNOW)
    for x, y in ((0.55, 0.6), (0.3, 0.55), (0.62, 0.3)):
        draw.point((int(x * side), int(y * side)), fill=SNOW_SHADE)
    return image


def boomerang_right():
    """Its elbow points right."""
    image = Image.new("RGBA", (18, 22))
    draw = ImageDraw.Draw(image)
    draw.polygon([(1, 1), (5, 1), (16, 9), (16, 12), (5, 20), (1, 20), (1, 18), (9, 11), (9, 10), (1, 3)], fill=WOOD)
    draw.line([(2, 1), (5, 1), (16, 9)], fill=WOOD_LIT)
    draw.line([(16, 12), (5, 20), (2, 20)], fill=WOOD_DARK)
    for x, y in ((4, 2), (4, 17)):
        draw.rectangle((x, y, x + 1, y + 2), fill=RED)
    draw.rectangle((12, 9, 13, 12), fill=CREAM)
    return boxed(image)


def boomerang_down():
    """Its elbow points right and down."""
    image = Image.new("RGBA", (18, 18))
    draw = ImageDraw.Draw(image)
    draw.polygon([(12, 0), (16, 0), (17, 2), (17, 15), (15, 17), (2, 17), (0, 16), (0, 13), (11, 13), (13, 11)], fill=WOOD)
    draw.line([(12, 0), (12, 11), (11, 12), (1, 12)], fill=WOOD_LIT)
    draw.line([(17, 3), (17, 15), (15, 17), (3, 17)], fill=WOOD_DARK)
    draw.rectangle((13, 3, 16, 4), fill=RED)
    draw.rectangle((3, 13, 4, 16), fill=RED)
    draw.rectangle((14, 13, 15, 15), fill=CREAM)
    return boxed(image)


def bee(is_up, size=1):
    image = Image.new("RGBA", (12, 10))
    draw = ImageDraw.Draw(image)
    draw.ellipse((1, 4, 10, 9), fill=BEE)
    draw.line((3, 4, 7, 4), fill=BEE_LIT)
    for x in (5, 8):
        draw.line((x, 4, x, 9), fill=BLACK)
    draw.point((2, 6), fill=BLACK)
    draw.point((11, 7), fill=BLACK)
    if is_up:
        draw.ellipse((4, 0, 6, 4), fill=WING)
        draw.ellipse((7, 0, 9, 4), fill=WING)
    else:
        draw.ellipse((6, 2, 11, 4), fill=WING)
    return outlined(image)


def swarm():
    image = Image.new("RGBA", (28, 26))
    for x, y, is_up in ((12, 0, True), (0, 7, False), (13, 14, True)):
        image.alpha_composite(bee(is_up), (x, y))
    return image.crop(image.getbbox())


def flake(size):
    image = Image.new("RGBA", (5, 5))
    draw = ImageDraw.Draw(image)
    draw.line((2, 2 - size, 2, 2 + size), fill=ICE)
    draw.line((2 - size, 2, 2 + size, 2), fill=ICE)
    draw.point((2, 2), fill=SNOW)
    return image.crop(image.getbbox())


if __name__ == "__main__":
    boxed(snowball(11)).save(ART / "weapons/snowball.png")
    big = Image.new("RGBA", (24, 22))
    big.alpha_composite(outlined(snowball(18)), (2, 2))
    big.save(ART / "icons/snowball.png")
    boomerang_right().save(ART / "weapons/boomerang.png")
    boomerang_down().save(ART / "weapons/boomerang_diagonal.png")
    boomerang_down().transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(ART / "icons/boomerang.png")
    bee(True).save(ART / "weapons/bees_0.png")
    bee(False).save(ART / "weapons/bees_1.png")
    swarm().save(ART / "icons/bees.png")
    flake(2).save(ART / "weapons/flake_0.png")
    flake(1).save(ART / "weapons/flake_1.png")
