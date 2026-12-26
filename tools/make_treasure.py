#!/usr/bin/env python3
"""Draws the placeholders of the treasure map in game/assets/art/treasure/: the X (24 x 24) and the hole (28 x 24), both seen
from above, and a clod of soil (4 x 4). And the gold card's icon. Real pictures can go over them.

python3 tools/make_treasure.py
"""
from PIL import Image

from make_goals import ART

OUT = ART / "treasure"


def rgb(code, alpha=255):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def mark():
    picture = Image.new("RGBA", (24, 24))
    inside = set()
    for step in range(18):
        for wide in range(-2, 3):
            for x, y in ((3 + step + wide, 3 + step), (20 - step + wide, 3 + step)):
                if 1 <= x < 23 and 1 <= y < 23:
                    inside.add((x, y))
    for x, y in inside:
        for by_x, by_y in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + by_x, y + by_y) not in inside:
                picture.putpixel((x + by_x, y + by_y), rgb("4a2412"))
    for x, y in inside:
        picture.putpixel((x, y), rgb("ffd541" if (x, y - 1) in inside else "fff0a0"))
        if (x, y + 1) not in inside:
            picture.putpixel((x, y), rgb("d98a2b"))
    return picture


def hole():
    picture = Image.new("RGBA", (28, 24))
    for y in range(24):
        for x in range(28):
            far = ((x - 13.5) / 13.5) ** 2 + ((y - 11.5) / 11.5) ** 2
            rough = 0.08 * ((x * 7 + y * 13) % 5 - 2) / 2
            if far + rough < 0.62:
                picture.putpixel((x, y), rgb("22130f" if far < 0.45 else "3a2118"))
            elif far + rough < 0.98:
                picture.putpixel((x, y), rgb(("6b4128", "7d5033", "5a3522")[(x * 5 + y * 3) % 3]))
    return picture


def clod():
    picture = Image.new("RGBA", (4, 4))
    for y, row in enumerate((".ab.", "abbc", "bbcc", ".cc.")):
        for x, dot in enumerate(row):
            if dot != ".":
                picture.putpixel((x, y), rgb({"a": "a06a44", "b": "7d5033", "c": "4d2d1d"}[dot]))
    return picture


def gold():
    """A few coins, one on top of the other."""
    coin = Image.open(ART / "chests" / "coin.png").convert("RGBA")
    coin = coin.crop(coin.getbbox())
    picture = Image.new("RGBA", (16, 16))
    wide, high = coin.size
    for x, y in ((8 - wide // 2, 1), (1, 15 - high), (15 - wide, 15 - high)):
        picture.alpha_composite(coin, (max(0, x), max(0, y)))
    return picture


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    mark().save(OUT / "mark.png")
    hole().save(OUT / "hole.png")
    clod().save(OUT / "clod.png")
    gold().save(ART / "icons" / "gold.png")
