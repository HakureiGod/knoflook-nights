#!/usr/bin/env python3
"""Draws the placeholders for the Shield and the Club. Once there are real pictures, leave this script alone and put them
over the old ones: icons/{shield,club}.png (on the cards), weapons/shield.png and weapons/shield_dull.png (when it can't stop
a hit), weapons/club.png (pointing right), weapons/club_diagonal.png (pointing right and down) and weapons/star_*.png.

python3 tools/make_club.py
"""
from PIL import Image, ImageDraw

from make_blades import boxed
from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

WOOD, WOOD_LIT, WOOD_DARK = rgb("a86a3c"), rgb("d09458"), rgb("74452c")
NAIL, NAIL_LIT = rgb("9aa8bc"), rgb("f0f6ff")
YELLOW, WHITE = rgb("ffd541"), rgb("ffffff")
BRIGHT = {"rim": rgb("ffd541"), "rim_dark": rgb("c88a28"), "left": rgb("4a8ae0"), "right": rgb("2f62b4"), "lit": rgb("9accff")}
DULL = {"rim": rgb("8a8ea0"), "rim_dark": rgb("5c6074"), "left": rgb("4c5874"), "right": rgb("3a445c"), "lit": rgb("6a7694")}


def shield(colours):
    """Flat at the top, a point at the bottom, with a clove of garlic on it."""
    image = Image.new("RGBA", (18, 20))
    draw = ImageDraw.Draw(image)
    outside = [(1, 1), (16, 1), (16, 10), (13, 15), (9, 18), (8, 18), (4, 15), (1, 10)]
    draw.polygon(outside, fill=colours["rim"], outline=colours["rim"])
    draw.line([(16, 2), (16, 10), (13, 15), (9, 18)], fill=colours["rim_dark"])
    draw.polygon([(3, 3), (14, 3), (14, 10), (12, 13), (9, 16), (8, 16), (5, 13), (3, 10)], fill=colours["left"])
    draw.polygon([(9, 3), (14, 3), (14, 10), (12, 13), (9, 16)], fill=colours["right"])
    draw.line((4, 4, 4, 9), fill=colours["lit"])
    clove = rgb("fdf6e3") if colours is BRIGHT else rgb("9aa0b0")
    draw.ellipse((6, 7, 11, 12), fill=clove)
    draw.line((8, 4, 8, 8), fill=clove)
    draw.line((9, 5, 9, 8), fill=clove)
    return outlined(image.crop(image.getbbox()))


def club_right():
    image = Image.new("RGBA", (30, 16))
    draw = ImageDraw.Draw(image)
    draw.rectangle((1, 6, 3, 9), fill=WOOD_DARK)
    draw.rectangle((3, 7, 12, 8), fill=WOOD)
    draw.polygon([(11, 6), (18, 3), (25, 2), (27, 4), (27, 11), (25, 13), (18, 12), (11, 9)], fill=WOOD)
    draw.line([(12, 6), (18, 4), (25, 3)], fill=WOOD_LIT, width=2)
    draw.line([(12, 9), (18, 11), (25, 12)], fill=WOOD_DARK)
    for x, y in ((17, 7), (22, 5), (22, 10), (26, 7)):
        draw.rectangle((x, y, x + 1, y + 1), fill=NAIL)
        draw.point([(x, y)], fill=NAIL_LIT)
    return boxed(image)


def club_down():
    image = Image.new("RGBA", (24, 24))
    draw = ImageDraw.Draw(image)
    draw.line((1, 1, 9, 9), fill=WOOD, width=2)
    draw.rectangle((0, 0, 2, 2), fill=WOOD_DARK)
    draw.polygon([(7, 9), (9, 7), (17, 9), (21, 13), (21, 18), (18, 21), (13, 21), (9, 17)], fill=WOOD)
    draw.line([(10, 8), (17, 10), (20, 13)], fill=WOOD_LIT, width=2)
    draw.line([(8, 10), (10, 17), (14, 20)], fill=WOOD_DARK)
    for x, y in ((12, 12), (17, 14), (13, 17), (18, 18)):
        draw.rectangle((x, y, x + 1, y + 1), fill=NAIL)
        draw.point([(x, y)], fill=NAIL_LIT)
    return boxed(image)


def star(size):
    image = Image.new("RGBA", (9, 9))
    draw = ImageDraw.Draw(image)
    draw.line((4, 4 - size, 4, 4 + size), fill=YELLOW)
    draw.line((4 - size, 4, 4 + size, 4), fill=YELLOW)
    draw.rectangle((3, 3, 5, 5), fill=YELLOW)
    draw.point([(4, 4)], fill=WHITE)
    return outlined(image.crop(image.getbbox()))


if __name__ == "__main__":
    shield(BRIGHT).save(ART / "weapons/shield.png")
    shield(DULL).save(ART / "weapons/shield_dull.png")
    shield(BRIGHT).save(ART / "icons/shield.png")
    club_right().save(ART / "weapons/club.png")
    club_down().save(ART / "weapons/club_diagonal.png")
    club_down().transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(ART / "icons/club.png")
    star(3).save(ART / "weapons/star_0.png")
    star(2).save(ART / "weapons/star_1.png")
