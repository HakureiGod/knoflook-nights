#!/usr/bin/env python3
"""Draws the placeholders for the Lantern and what it evolves into, the Lighthouse. Once there are real pictures, leave
this script alone and put them over the old ones: finds/lantern.png (as it lies in the mine), icons/lantern.png and
icons/lighthouse.png (on the cards), weapons/lantern.png and weapons/lighthouse.png (beside the hero).

python3 tools/make_lantern.py
"""
from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

IRON, PALE, GOLD = rgb("6b5a4a"), rgb("a48a68"), rgb("e8a93a")
GLOW, HOT, WHITE = rgb("ffc84a"), rgb("ff8f2e"), rgb("fff6c8")
RED, CREAM, SHADE = rgb("d8483a"), rgb("fff0dc"), rgb("d8bfa4")


def lantern(wide, high, metal, light):
    """A handle, a cap, glass with a flame, and a foot."""
    image = Image.new("RGBA", (wide, high))
    draw = ImageDraw.Draw(image)
    middle, cap = wide // 2, high // 4
    draw.arc((middle - wide // 4, 0, middle + wide // 4 - 1, cap * 2), 180, 360, fill=light)
    draw.rectangle((2, cap + 1, wide - 3, cap + 2), fill=metal)
    draw.rectangle((4, cap, wide - 5, cap), fill=light)
    draw.rectangle((2, cap + 3, wide - 3, high - 4), fill=GLOW)
    draw.ellipse((middle - 3, cap + 4, middle + 2, high - 5), fill=WHITE)
    draw.line((2, cap + 3, 2, high - 4), fill=metal)
    draw.line((wide - 3, cap + 3, wide - 3, high - 4), fill=metal)
    draw.rectangle((4, high - 6, wide - 5, high - 4), fill=HOT)
    draw.rectangle((1, high - 3, wide - 2, high - 2), fill=metal)
    draw.rectangle((2, high - 3, wide - 3, high - 3), fill=light)
    return outlined(image.crop(image.getbbox()))


def lighthouse(size):
    image = Image.new("RGBA", (30, 30))
    draw = ImageDraw.Draw(image)
    for side in (-1, 1):  # its beams
        draw.polygon([(15 + side * 3, 7), (15 + side * 15, 1), (15 + side * 15, 13), (15 + side * 3, 9)], fill=GLOW)
        draw.polygon([(15 + side * 3, 7), (15 + side * 15, 4), (15 + side * 15, 10), (15 + side * 3, 9)], fill=WHITE)
    draw.polygon([(11, 12), (18, 12), (21, 28), (8, 28)], fill=CREAM)
    for top in (15, 22):
        wide = (top - 12) * 3 / 16
        draw.polygon([(11 - wide, top), (18 + wide, top), (18.6 + wide, top + 3), (10.4 - wide, top + 3)], fill=RED)
    draw.polygon([(17, 12), (18, 12), (21, 28), (18, 28)], fill=SHADE)
    draw.rectangle((9, 11, 20, 12), fill=IRON)
    draw.rectangle((11, 5, 18, 10), fill=GLOW)
    draw.rectangle((13, 6, 16, 10), fill=WHITE)
    draw.polygon([(10, 4), (14, 0), (15, 0), (19, 4)], fill=RED)
    draw.rectangle((13, 24, 16, 28), fill=IRON)
    whole = outlined(image)
    return whole if size == whole.width else whole.resize((size, size), Image.NEAREST)


def fitted(picture, size):
    """In the middle of a square, for a card."""
    square = Image.new("RGBA", (size, size))
    square.paste(picture, ((size - picture.width) // 2, (size - picture.height) // 2))
    return square


if __name__ == "__main__":
    lantern(16, 22, IRON, PALE).save(ART / "finds/lantern.png")
    fitted(lantern(12, 15, IRON, PALE), 16).save(ART / "icons/lantern.png")
    lantern(10, 13, IRON, PALE).save(ART / "weapons/lantern.png")
    lantern(12, 15, GOLD, CREAM).save(ART / "weapons/lighthouse.png")
    fitted(lighthouse(32), 32).save(ART / "icons/lighthouse.png")
