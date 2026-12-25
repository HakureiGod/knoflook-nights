#!/usr/bin/env python3
"""Draws the placeholders for the Old Mine: its floor, its rock, and what stands in it. Once there are real pictures,
leave this script alone and put them over the old ones in game/assets/art/mine/:
floor.png   128 x 128, 8 by 8 squares that go on without a seam
rock.png    128 x 128: the face of the rock 48 x 32 at the top left, seen from above 48 x 48 at 64, 0, and between
            them the colour of its edge
the others  one thing each. Pixels that are a little see-through (alpha 200) shine in the dark

python3 tools/make_mine.py
"""
import random

from PIL import Image

from make_goals import ART

MINE = ART / "mine"
SHINES = 200


def rgb(code, alpha=255):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def stones(wide, high, size, seed, colours, wraps_down=True, flat=1.0):
    """Stones of about this size that fit into each other. colours: gap, dark, middle, light."""
    luck = random.Random(seed)
    columns, rows = round(wide / size), max(1, round(high / (size * flat)))
    dots = [((x + luck.uniform(0.15, 0.85)) * wide / columns, (y + luck.uniform(0.15, 0.85)) * high / rows)
        for y in range(rows) for x in range(columns)]
    shades = [luck.random() for _ in dots]

    def nearest(x, y):
        found = []
        for number, (dot_x, dot_y) in enumerate(dots):
            away_x = min(abs(x - dot_x), wide - abs(x - dot_x))
            away_y = abs(y - dot_y)
            if wraps_down:
                away_y = min(away_y, high - away_y)
            found.append((away_x ** 2 + (away_y / flat) ** 2, number))
        return min(found)[1]

    owner = [[nearest(x + 0.5, y + 0.5) for x in range(wide)] for y in range(high)]
    picture = Image.new("RGBA", (wide, high))
    gap, dark, middle, light = colours
    for y in range(high):
        for x in range(wide):
            mine = owner[y][x]
            below = owner[(y + 1) % high][x] if wraps_down or y + 1 < high else mine
            right = owner[y][(x + 1) % wide]
            above = owner[y - 1][x] if wraps_down or y > 0 else mine
            colour = middle if shades[mine] > 0.35 else dark
            if below != mine or right != mine:
                colour = gap
            elif above != mine:
                colour = light if shades[mine] > 0.35 else middle
            picture.putpixel((x, y), rgb(colour))
    return picture


def floor():
    picture = stones(128, 128, 13, 5, ("4a3c42", "57464a", "5d4b4e", "675456"))
    luck = random.Random(8)
    for _ in range(90):  # grit
        x, y = luck.randrange(127), luck.randrange(127)
        picture.putpixel((x, y), rgb("7d6864"))
        picture.putpixel((x + 1, y), rgb("6e5a58"))
    return picture


def rock():
    sheet = Image.new("RGBA", (128, 128))
    face = stones(48, 32, 9, 3, ("241c30", "4a3d58", "5f4f6c", "7d6b88"), wraps_down=False, flat=0.8)
    for x in range(48):
        face.putpixel((x, 0), rgb("a08cab"))  # the edge you see from above
        face.putpixel((x, 1), rgb("85728f"))
        face.putpixel((x, 31), rgb("1b1526"))
        face.putpixel((x, 30), rgb("2d2339"))
    sheet.paste(face, (0, 0))
    sheet.paste(stones(48, 48, 12, 4, ("17121f", "1e1828", "221b2d", "2a2237")), (64, 0))
    sheet.paste(rgb("85728f"), (48, 0, 64, 16))  # the light edge on top
    for y in range(16):  # wood, for the posts of the gate
        for x in range(16):
            sheet.putpixel((48 + x, 16 + y), rgb("4a3020" if x in (0, 15) or (y * 5 + x) % 23 == 0 else "8a5a34" if x < 5 else "744a2a"))
    return sheet


def drawn(letters, picture, shining=""):
    lines = picture.strip("\n").split("\n")
    image = Image.new("RGBA", (max(map(len, lines)), len(lines)))
    for y, line in enumerate(lines):
        for x, letter in enumerate(line):
            if letter != ".":
                image.putpixel((x, y), rgb(letters[letter], SHINES if letter in shining else 255))
    return image


LAMP = {"k": "18142a", "b": "6b4a30", "g": "8a8296", "y": "ffd35c", "w": "fff6c8", "o": "f08a2c"}
CRYSTAL = """
......kk......
.....kwmk.....
.....kwmk..k..
..k..kwmdkkmk.
.kwk.kwmdkwmk.
.kwmkkwmdkwmdk
.kwmdkwmdkwmdk
kkwmdkwmdkmmdk
kwkmdkmmdkmddk
kwmkdkmddkdkkk
kmmdkkkkkkkkk.
.kkkkkk......."""


def main():
    MINE.mkdir(exist_ok=True)
    floor().save(MINE / "floor.png")
    rock().save(MINE / "rock.png")
    drawn(LAMP, """
...kkkkkk.
...kbbbbbk
...kkkkkbk
...kg..kbk
..kkkk.kbk
.kggggkkbk
.kyoyyk.kk
kyywwyyk..
kywwwwyk..
kyywwyyk..
.koyyok...
.kggggk...
..kkkk....
..........
..........
..........
..........
..........
..........
..........""", "ywo").save(MINE / "lamp.png")
    for name, (light, middle, dark) in {
            "crystal_blue": ("d8fbff", "4cc8f0", "2478c8"), "crystal_pink": ("ffe2fb", "e47ae0", "9440b4")}.items():
        drawn({"k": "18142a", "w": light, "m": middle, "d": dark}, CRYSTAL, "wmd").save(MINE / f"{name}.png")
    drawn({"k": "18142a", "w": "9a8aa4", "m": "6e5e7c", "d": "4a3d58"}, """
...kkkkk....
..kwwwmmkk..
.kwwmmmmmdk.
.kwmmmmmddk.
kmmmmmmdddk.
kmmmdddddddk
.kkkkkkkkkk.""").save(MINE / "boulder.png")
    drawn({"k": "2b2230", "m": "7a6878", "d": "5a4a5c"}, """
......kk.
.kk..kmmk
kmmk.kddk
kddk..kk.
.kk......""").save(MINE / "pebbles.png")
    drawn({"k": "18142a", "w": "e4f4c0", "m": "8ad07a", "s": "cfc4b4"}, """
..kkk......
.kwmmk.kk..
kwmmmmkwmk.
kkkkkkkmmmk
..ksk.kkkk.
..ksk..ks..
..kkk..kk..""", "wm").save(MINE / "mushroom.png")
    drawn({"k": "18142a", "w": "a8743f", "m": "8a5a34", "d": "5c3a24"}, """
.kk.........kk
kwwkkk...kkkmk
kwwwwwkkkmmmdk
.kkkwwwwwmddk.
...kkkkkwwwkkk
.kkmmmmkkkwwwk
kmmmddkk..kkk.
kddkkk........
.kk...........""").save(MINE / "planks.png")


if __name__ == "__main__":
    main()
