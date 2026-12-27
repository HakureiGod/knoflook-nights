#!/usr/bin/env python3
"""Draws the placeholders for the Potion, what it becomes (the Witch's Cauldron, and the Toxic Trail with the garlic), the
Mushroom Cap and the poison itself. Once there are real pictures, leave this script alone and put them over the old
ones: finds/potion.png (as it lies in the marsh), icons/{potion,witchs_cauldron,toxic_trail,mushroom_cap}.png (on the
cards), weapons/{potion,witchs_cauldron}.png (thrown; square, they turn round) and effects/poison_*.png.

python3 tools/make_potion.py
"""
from PIL import Image, ImageDraw

from make_goals import ART
from make_lantern import fitted
from make_mine import rgb
from make_mine_enemies import outlined

POISON, LIT, DEEP, WHITE = rgb("a848e8"), rgb("d890ff"), rgb("6a249c"), rgb("f8e8ff")
GLASS, CORK, CORK_DARK = rgb("b8d8e8"), rgb("c89058"), rgb("8a5c34")
IRON, IRON_LIT, IRON_DARK = rgb("4a4c60"), rgb("7c8098"), rgb("2e2e40")


def bottle(size):
    """A round flask with a cork; size is how wide its belly is."""
    image = Image.new("RGBA", (size + 2, size + 10))
    draw = ImageDraw.Draw(image)
    middle, top = size // 2, 7
    draw.ellipse((0, top, size - 1, top + size - 1), fill=GLASS)
    draw.ellipse((1, top + 1, size - 2, top + size - 2), fill=DEEP)
    draw.ellipse((1, top + size // 3, size - 2, top + size - 2), fill=POISON)
    draw.rectangle((2, top + size // 3, size - 3, top + size // 3), fill=LIT)
    draw.rectangle((middle - 2, 3, middle + 1, top + 1), fill=GLASS)
    draw.rectangle((middle - 1, 4, middle, top + 1), fill=DEEP)
    draw.rectangle((middle - 2, 0, middle + 1, 2), fill=CORK)
    draw.line((middle + 1, 0, middle + 1, 2), fill=CORK_DARK)
    draw.line((3, top + 3, 3, top + 5), fill=WHITE)
    draw.point([(4, top + 2), (middle + 2, top + size - 5), (middle - 1, top + size - 4)], fill=LIT)
    return outlined(image.crop(image.getbbox()))


def cauldron(wide):
    high = wide * 3 // 4
    image = Image.new("RGBA", (wide + 2, high + 12))
    draw = ImageDraw.Draw(image)
    top = 7
    draw.ellipse((1, top, wide - 2, top + high), fill=IRON)
    draw.ellipse((2, top + 1, wide // 2, top + high - 5), fill=IRON_LIT)
    draw.ellipse((4, top + 2, wide - 3, top + high - 1), fill=IRON)
    for x in (4, wide - 6):  # feet
        draw.rectangle((x, top + high - 2, x + 1, top + high + 1), fill=IRON_DARK)
    draw.rounded_rectangle((0, top, wide - 1, top + 4), 2, fill=IRON_LIT)
    draw.rectangle((2, top + 1, wide - 3, top + 2), fill=POISON)
    draw.rectangle((wide // 4, top + 1, wide // 2, top + 1), fill=LIT)
    for x, y, r in ((wide // 3, 4, 2), (wide * 2 // 3, 5, 1), (wide // 2 + 2, 1, 1)):
        draw.ellipse((x - r, y - r, x + r, y + r), fill=POISON)
        draw.point([(x - r + 1, y - r + 1)], fill=WHITE)
    draw.line((wide - 5, top + 4, wide - 5, top + 7), fill=POISON)  # it runs over
    return outlined(image.crop(image.getbbox()))


def mushroom():
    image = Image.new("RGBA", (18, 18))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((6, 8, 10, 15), 1, fill=rgb("f0e4cc"))
    draw.line((10, 9, 10, 14), fill=rgb("c8b494"))
    draw.pieslice((0, 0, 16, 18), 180, 360, fill=POISON)
    draw.pieslice((0, 0, 12, 14), 180, 270, fill=LIT)
    draw.pieslice((2, 2, 16, 18), 180, 360, fill=POISON)
    draw.line((1, 9, 15, 9), fill=DEEP)
    for x, y in ((5, 5), (11, 4), (8, 7)):
        draw.rectangle((x, y, x + 1, y + 1), fill=WHITE)
    return outlined(image.crop(image.getbbox()))


def toxic():
    """The garlic of the trail in the colours of the poison, with drops round it."""
    shades = {(102, 120, 149): "6a249c", (139, 155, 180): "8a38c0", (192, 203, 220): "c078f0", (62, 137, 72): "58c060",
              (0, 0, 0): "000000", (255, 255, 255): "ffffff"}
    image = Image.open(ART / "icons/garlic_cloud.png").convert("RGBA")
    for x in range(image.width):
        for y in range(image.height):
            r, g, b, a = image.getpixel((x, y))
            if a:
                image.putpixel((x, y), rgb(shades[(r, g, b)]))
    big = Image.new("RGBA", (30, 30))
    drops = Image.new("RGBA", (28, 28))
    draw = ImageDraw.Draw(drops)
    for x, y, r in ((3, 5, 2), (23, 4, 1), (25, 20, 2), (3, 24, 1)):
        draw.ellipse((x - r, y - r, x + r, y + r), fill=POISON)
        draw.point([(x - r + 1, y - r + 1)], fill=WHITE)
    drops = outlined(drops)
    big.alpha_composite(drops.crop((0, 0, 30, 30)))
    big.alpha_composite(image, (3, 3))
    return big


def dots(size, circles, holes=()):
    image = Image.new("RGBA", (size, size))
    draw = ImageDraw.Draw(image)
    for x, y, r, colour in circles:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=colour)
    for x, y, r in holes:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(0, 0, 0, 0))
    return image


if __name__ == "__main__":
    bottle(15).save(ART / "finds/potion.png")
    flask = bottle(13)
    fitted(flask, 24).save(ART / "icons/potion.png")
    small = bottle(9)
    fitted(small, max(small.size)).save(ART / "weapons/potion.png")
    fitted(cauldron(22), 28).save(ART / "icons/witchs_cauldron.png")
    pot = cauldron(15)
    fitted(pot, max(pot.size)).save(ART / "weapons/witchs_cauldron.png")
    fitted(mushroom(), 20).save(ART / "icons/mushroom_cap.png")
    toxic().save(ART / "icons/toxic_trail.png")
    effects = ART / "effects"
    dots(7, [(3, 3, 3, DEEP), (3, 3, 2, POISON), (2, 2, 0, WHITE)]).save(effects / "poison_bubble_0.png")
    dots(7, [(3, 3, 2, DEEP), (3, 3, 1, LIT)]).save(effects / "poison_bubble_1.png")
    dots(7, [(1, 2, 0, LIT), (5, 2, 0, LIT), (3, 0, 0, LIT), (3, 5, 0, LIT)]).save(effects / "poison_bubble_2.png")
    dots(9, [(4, 4, 4, DEEP), (4, 4, 3, POISON), (3, 3, 1, LIT)]).save(effects / "poison_drop.png")
    dots(17, [(8, 9, 7, DEEP), (8, 8, 7, POISON), (6, 6, 3, LIT)]).save(effects / "poison_puff_0.png")
    dots(17, [(5, 9, 4, POISON), (11, 8, 5, POISON), (8, 5, 3, POISON), (10, 6, 2, LIT)]).save(effects / "poison_puff_1.png")
    dots(17, [(4, 10, 2, POISON), (12, 7, 3, POISON), (7, 3, 1, LIT)], [(13, 6, 1)]).save(effects / "poison_puff_2.png")
