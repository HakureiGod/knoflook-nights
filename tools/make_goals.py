#!/usr/bin/env python3
"""Draws the placeholders for the goals: the characters (the garlic in other colours, with a simple hat), the notice
board and the golden statue. Once there are real pictures, leave this script alone and put them over the old ones:
game/assets/art/heroes/{miner,cook,angler,herbalist}.png and game/assets/art/goals/{board,statue}.png

python3 tools/make_goals.py
"""
import pathlib

from PIL import Image

ART = pathlib.Path(__file__).resolve().parent.parent / "game/assets/art"
GARLIC = {"143464": 0, "285cc4": 1, "0c3862": 2, "1b1e30": 3}  # edge, skin, cheeks, eyes
COLOURS = {
    "miner": ("6b3410", "e08a3c", "a85a20", "2a1a12"),
    "cook": ("7d6f60", "f4ecd8", "c4b49c", "2e2622"),
    "angler": ("0f4f4a", "2fae96", "1a7468", "10292a"),
    "herbalist": ("5a3a8a", "c8a8ee", "9470c4", "2a1840"),
}
EDGE = "18142a"
HATS = {
    "miner": (("y", "f2c230"), ("d", "b8841c"), ("w", "fff6c8"), """
.....kkkkkk....
...kkyyyyyykk..
..kwwyyyyyyyyk.
..kwwyyyyyyydk.
.kyyyyyyyyyyddk
kddddddddddddddk
.kkkkkkkkkkkkkk."""),
    "cook": (("w", "ffffff"), ("s", "c8d0dc"), """
...kkkk.kkkk...
..kwwwwkwwwwk..
.kwwwwwwwwwwsk.
.kwwwwwwwwwssk.
..kwwwwwwwssk..
...kwwswwssk...
...kwwswwssk...
...kssssssk....
...kkkkkkkk...."""),
    "angler": (("g", "8a9a4a"), ("d", "5e6c32"), ("r", "d84a3a"), """
.....kkkkkk.....
....kggggggk....
...kggggggddk...
...krrrrrrrrk...
.kkkggggggddkkk.
kggggggggggdddddk
.kkkkkkkkkkkkkkk."""),
    "herbalist": (("g", "58b04a"), ("l", "9ad860"), ("d", "2f7038"), ("p", "f0a0d8"), ("y", "f2c230"), """
.........kk.....
........kldk....
......kklgdk....
....kkllggdkk...
...kllgglggddk..
..klggglgggddpk.
.kllgglggggdpypk
.klgglggggggdpdk
klggkgggkggggdkk
kgkk.kgk.kggdk..
.k....k...kkk..."""),
}
BOARD = (("w", "8a5a34"), ("l", "a8743f"), ("d", "5c3a24"), ("p", "f4ecd8"), ("s", "c4b49c"), ("i", "7a6a5a"),
    ("r", "d84a3a"), ("g", "f2c230"), """
..............kk..............
...........kkkddkkk...........
........kkkddllllddkkk........
.....kkkddllllllllllddkkk.....
..kkkddllllllllllllllllddkkk..
.kddddddddddddddddddddddddddk.
.kkkkkkkkkkkkkkkkkkkkkkkkkkkk.
...kdwwwwwwwwwwwwwwwwwwwwdk...
...kdwwwwrwwwwwwwwwwwwwwwdk...
...kdwpppppppwwwwwgwwwwwwdk...
...kdwpppppppwwppppppppwwdk...
...kdwpiiiiipwwppppppppwwdk...
...kdwpppppppwwpiiiiiipwwdk...
...kdwpiiiippwwppppppppwwdk...
...kdwpppppppwwpiiiiippwwdk...
...kdwpiiiiipwwppppppppwwdk...
...kdwpppppsswwpiiiiiipwwdk...
...kdwwwwwwwwwwppppppsswwdk...
...kdwwwwwwwwwwwwwwwwwwwwdk...
...kddddddddddddddddddddddk...
...kkkkkkkkkkkkkkkkkkkkkkkk...
....kwdk..............kwdk....
....kwdk..............kwdk....
....kwdk..............kwdk....
....kwdk..............kwdk....
....kwdk..............kwdk....
....kkkk..............kkkk....""")
FOOT = (("s", "8a92a8"), ("l", "aab2c4"), ("d", "5a6078"), ("g", "f2c230"), """
..kkkkkkkkkkkkkkkkk..
.klllllllllllllllllk.
.kssssssssssssssssdk.
..kkssssssssssssdkk..
...kssssggggsssddk...
...kssssggggsssddk...
.kkkssssssssssdddkkk.
klllllllllllllllllllk
kssssssssssssssssdddk
kkkkkkkkkkkkkkkkkkkkk""")
GOLD = ("8a5a14", "ffd541", "d89a28", "5c3a10")


def rgba(colour):
    return tuple(int(colour[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def drawn(sort):
    colours = dict(sort[:-1], k=EDGE)
    rows = sort[-1].strip("\n").split("\n")
    picture = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter != ".":
                picture.putpixel((x, y), rgba(colours[letter]))
    return picture


def garlic(colours):
    picture = Image.open(ART / "heroes/garlic_blue_left.png").convert("RGBA")
    for y in range(picture.height):
        for x in range(picture.width):
            pixel = picture.getpixel((x, y))
            if pixel[3]:
                picture.putpixel((x, y), rgba(colours[GARLIC["%02x%02x%02x" % pixel[:3]]]))
    return picture


def main():
    (ART / "goals").mkdir(exist_ok=True)
    for name, colours in COLOURS.items():
        hat = drawn(HATS[name])
        body = garlic(colours)
        above = min(0, hat.height - 8)  # low on the head: 24 pixels with its white line would count as tall
        whole = Image.new("RGBA", (19, body.height + above))
        whole.alpha_composite(body, (0, above))
        # the sprout would stick through the hat
        for y in range(above + 6):
            for x in range(12, 19):
                whole.putpixel((x, y), (0, 0, 0, 0))
        whole.alpha_composite(hat, (2, 0))
        whole.crop(whole.getbbox()).save(ART / f"heroes/{name}.png")
    drawn(BOARD).save(ART / "goals/board.png")
    foot = drawn(FOOT)
    body = garlic(GOLD)
    for x, y in ((9, 7), (8, 8), (9, 8), (8, 9)):  # it shines
        body.putpixel((x + 4, y), rgba("fff6c8"))
    statue = Image.new("RGBA", (foot.width, foot.height + body.height - 1))
    statue.alpha_composite(foot, (0, body.height - 1))
    statue.alpha_composite(body, (1, 0))
    statue.save(ART / "goals/statue.png")


if __name__ == "__main__":
    main()
