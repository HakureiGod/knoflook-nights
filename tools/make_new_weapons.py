#!/usr/bin/env python3
"""Draws the placeholders for the Snowball, the Boomerang, the Bees, the Bomb, the Woodaxe and the Whip. Once there are real pictures, leave this script
alone and put them over the old ones: icons/{snowball,boomerang,bees}.png (on the cards), and in weapons/ snowball.png,
flake_*.png, boomerang.png, boomerang_diagonal.png (an eighth turn to the right further), bees_0.png and bees_1.png (looking
to the left, wings up and down). Also icons/{bomb,woodaxe,whip}.png, and in weapons/ bomb.png, bomb_hot.png (just before it
goes off), spark_0.png, spark_1.png, woodaxe.png (points right), woodaxe_diagonal.png, whip_0.png (thick) to whip_2.png (thin).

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


STEEL, STEEL_LIT, STEEL_DARK = rgb("a9b8c9"), rgb("eef4fa"), rgb("66788f")
IRON, IRON_LIT, IRON_DARK, HOT, HOT_LIT = rgb("3c4664"), rgb("8c9cc4"), rgb("262c46"), rgb("e8483a"), rgb("ffc8a0")
LEATHER, LEATHER_LIT, LEATHER_DARK = rgb("a05a30"), rgb("d98e4c"), rgb("6c3820")


def bomb(is_hot, side=11):
    body, lit, dark = (HOT, HOT_LIT, rgb("a82c34")) if is_hot else (IRON, IRON_LIT, IRON_DARK)
    image = Image.new("RGBA", (side + 3, side + 5))
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 5, side - 1, side + 4), fill=dark)
    draw.ellipse((0, 5, side - 2, side + 3), fill=body)
    draw.rectangle((side // 4, 7, side // 4 + side // 8, 8), fill=lit)
    draw.rectangle((side // 2 - 1, 3, side // 2 + 1, 5), fill=STEEL_DARK)
    draw.line([(side // 2, 2), (side // 2 + 1, 1), (side // 2 + 3, 1)], fill=CREAM)
    return outlined(image)


def spark(number):
    image = Image.new("RGBA", (5, 5))
    draw = ImageDraw.Draw(image)
    if number == 0:
        draw.line((2, 0, 2, 4), fill=BEE)
        draw.line((0, 2, 4, 2), fill=BEE)
    else:
        draw.line((0, 0, 4, 4), fill=RED)
        draw.line((0, 4, 4, 0), fill=RED)
    draw.rectangle((1, 1, 3, 3), fill=BEE_LIT)
    return image


def axe_right():
    """Its head is at the right, with the edge down."""
    image = Image.new("RGBA", (22, 13))
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 3, 20, 5), fill=WOOD_DARK)
    draw.line((0, 3, 20, 3), fill=WOOD_LIT)
    draw.polygon([(14, 1), (19, 1), (21, 11), (16, 12), (11, 11)], fill=STEEL)
    draw.line([(14, 1), (11, 11)], fill=STEEL_DARK)
    draw.line([(11, 11), (16, 12), (21, 11)], fill=STEEL_LIT, width=1)
    draw.line([(12, 10), (16, 11), (20, 10)], fill=STEEL_LIT)
    draw.rectangle((15, 3, 18, 4), fill=STEEL_DARK)
    return boxed(image)


def axe_down():
    """Its head is at the right and below."""
    image = Image.new("RGBA", (20, 20))
    draw = ImageDraw.Draw(image)
    draw.line((1, 1, 16, 16), fill=WOOD_DARK, width=3)
    draw.line((1, 0, 17, 16), fill=WOOD_LIT)
    draw.polygon([(12, 9), (17, 14), (14, 19), (8, 18), (5, 13)], fill=STEEL)
    draw.line([(12, 9), (5, 13)], fill=STEEL_DARK)
    draw.line([(5, 13), (8, 18), (14, 19)], fill=STEEL_LIT, width=2)
    return boxed(image)


def whip_bit(size, color, lit):
    image = Image.new("RGBA", (size, size), color)
    ImageDraw.Draw(image).line((0, 0, size - 1, 0), fill=lit)
    return outlined(image)


def whip_icon():
    image = Image.new("RGBA", (24, 24))
    draw = ImageDraw.Draw(image)
    draw.ellipse((3, 3, 19, 17), outline=LEATHER, width=2)
    draw.ellipse((6, 6, 16, 14), outline=LEATHER_LIT, width=2)
    draw.line([(18, 13), (21, 17), (19, 20), (21, 22)], fill=LEATHER)
    draw.line((8, 14, 2, 21), fill=LEATHER_DARK, width=4)
    draw.line((7, 15, 3, 20), fill=RED)
    return outlined(image.crop(image.getbbox()))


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
    bomb(False).save(ART / "weapons/bomb.png")
    bomb(True).save(ART / "weapons/bomb_hot.png")
    spark(0).save(ART / "weapons/spark_0.png")
    spark(1).save(ART / "weapons/spark_1.png")
    bomb(False, 17).save(ART / "icons/bomb.png")
    axe_right().save(ART / "weapons/woodaxe.png")
    axe_down().save(ART / "weapons/woodaxe_diagonal.png")
    axe_down().transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(ART / "icons/woodaxe.png")
    whip_bit(6, LEATHER_DARK, RED).save(ART / "weapons/whip_0.png")
    whip_bit(4, LEATHER, LEATHER_LIT).save(ART / "weapons/whip_1.png")
    whip_bit(3, LEATHER_LIT, CREAM).save(ART / "weapons/whip_2.png")
    whip_icon().save(ART / "icons/whip.png")
