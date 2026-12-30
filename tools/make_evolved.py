#!/usr/bin/env python3
"""Draws the placeholders for what the Sword, Shield, Club and Pike become. Once there are real pictures, leave this script
alone and put them over the old ones: icons/{moonblade,castle_wall,earthshaker,dragon_lance}.png (on the cards),
weapons/{moonblade,earthshaker,crescent}.png (pointing right) with their _diagonal.png (pointing right and down), and
weapons/castle_wall.png with castle_wall_dull.png. The Dragon Lance itself is drawn by the game.

python3 tools/make_evolved.py
"""
from PIL import Image, ImageDraw

import make_club
from make_blades import boxed, pike, sword_down, sword_right
from make_goals import ART
from make_mine import rgb
from make_mine_enemies import outlined

FLIP = Image.Transpose.FLIP_TOP_BOTTOM
MOON, MOON_LIT, MOON_DARK = rgb("8c9cff"), rgb("f0f2ff"), rgb("5058c8")
BLADE = {"c8d8e8": "a8b4ff", "8094b0": "5058c8", "ffd541": "e8ecff", "c88a28": "9aa4d8", "8a4a34": "3c3478"}
ROCK = {"a86a3c": "6c7088", "d09458": "a4aac4", "74452c": "444860", "9aa8bc": "ff9a30", "f0f6ff": "ffe890"}
DRAGON = {"c88850": "a02838", "8a5834": "701828", "c8d8e8": "ffc848", "8094b0": "e08020", "ffd541": "f0604c"}


def recoloured(image, colours):
    swap = {rgb(old)[:3]: rgb(new)[:3] for old, new in colours.items()}
    image = image.copy()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = image.getpixel((x, y))
            if a and (r, g, b) in swap:
                image.putpixel((x, y), swap[(r, g, b)] + (a,))
    return image


def crescent(is_diagonal):
    """The part of a disc that a second disc, further back, leaves over. It bulges the way it flies."""
    size, image = 24, Image.new("RGBA", (24, 24))
    back = 4.6 if not is_diagonal else 3.3
    for y in range(size):
        for x in range(size):
            at_x, at_y = x - 11.5, y - 11.5
            behind_x, behind_y = at_x + back, at_y + (back if is_diagonal else 0.0)
            away = (at_x ** 2 + at_y ** 2) ** 0.5
            inside = (behind_x ** 2 + behind_y ** 2) ** 0.5
            if away < 10.8 and inside > 10.4:
                image.putpixel((x, y), MOON_LIT if away > 9.0 else MOON if inside > 11.6 else MOON_DARK)
    return boxed(image)


def big_shield(is_dull):
    """Twice as wide as a shield, with battlements on top."""
    colours = make_club.DULL if is_dull else {"rim": rgb("ffd541"), "rim_dark": rgb("c88a28"), "left": rgb("b03848"),
                                              "right": rgb("802438"), "lit": rgb("f07880")}
    stone, stone_lit = (rgb("5c6074"), rgb("7c8094")) if is_dull else (rgb("a8aec4"), rgb("dce2f4"))
    image = Image.new("RGBA", (26, 28))
    draw = ImageDraw.Draw(image)
    draw.rectangle((1, 5, 24, 9), fill=stone)
    for x in (1, 7, 13, 19):
        draw.rectangle((x, 1, x + 3 + (x == 19) * 2, 5), fill=stone)
        draw.line((x, 1, x + 3 + (x == 19) * 2, 1), fill=stone_lit)
    draw.polygon([(1, 9), (24, 9), (24, 16), (20, 22), (13, 26), (12, 26), (5, 22), (1, 16)], fill=colours["rim"])
    draw.line([(24, 9), (24, 16), (20, 22), (13, 26)], fill=colours["rim_dark"])
    draw.polygon([(3, 11), (22, 11), (22, 16), (19, 20), (13, 24), (12, 24), (6, 20), (3, 16)], fill=colours["left"])
    draw.polygon([(13, 11), (22, 11), (22, 16), (19, 20), (13, 24)], fill=colours["right"])
    draw.line((4, 12, 4, 16), fill=colours["lit"])
    clove = rgb("9aa0b0") if is_dull else rgb("fdf6e3")
    draw.ellipse((9, 14, 16, 21), fill=clove)
    draw.rectangle((12, 11, 13, 15), fill=clove)
    return outlined(image.crop(image.getbbox()))


def flaming_pike():
    image = Image.new("RGBA", (28, 28))
    image.alpha_composite(recoloured(pike(), DRAGON), (0, 2))
    flame = Image.open(ART / "weapons/flame_0.png").convert("RGBA")
    image.alpha_composite(flame, (28 - flame.width, 0))
    return image.crop(image.getbbox())


if __name__ == "__main__":
    recoloured(sword_right(), BLADE).save(ART / "weapons/moonblade.png")
    recoloured(sword_down(), BLADE).save(ART / "weapons/moonblade_diagonal.png")
    crescent(False).save(ART / "weapons/crescent.png")
    crescent(True).save(ART / "weapons/crescent_diagonal.png")
    icon = Image.new("RGBA", (28, 28))
    icon.alpha_composite(crescent(True).transpose(FLIP), (28 - crescent(True).width, 0))
    icon.alpha_composite(recoloured(sword_down(), BLADE).transpose(FLIP), (0, 4))
    icon.crop(icon.getbbox()).save(ART / "icons/moonblade.png")
    big_shield(False).save(ART / "weapons/castle_wall.png")
    big_shield(True).save(ART / "weapons/castle_wall_dull.png")
    big_shield(False).save(ART / "icons/castle_wall.png")
    recoloured(make_club.club_right(), ROCK).save(ART / "weapons/earthshaker.png")
    recoloured(make_club.club_down(), ROCK).save(ART / "weapons/earthshaker_diagonal.png")
    recoloured(make_club.club_down(), ROCK).transpose(FLIP).save(ART / "icons/earthshaker.png")
    flaming_pike().save(ART / "icons/dragon_lance.png")
