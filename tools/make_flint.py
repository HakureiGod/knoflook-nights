#!/usr/bin/env python3
"""Draws the placeholder for Flint, the friendly ghost who got lost in the mine: a pale garlic with a ragged hem
and an old helmet with a lamp. Once there is a real picture, leave this script alone and put it over
game/assets/art/heroes/flint.png (it looks to the left; the hovering is done by the game).

python3 tools/make_flint.py
"""
from PIL import Image

from make_goals import ART, drawn, garlic, rgba

COLOURS = ("4a7f94", "c9f2ee", "8fd0d4", "1d3a4c")  # edge, skin, cheeks, eyes
HELMET = (("y", "a8743f"), ("d", "6b4526"), ("w", "fff6c8"), ("g", "ffc84a"), """
.....kkkkkk....
.gg.kyyyyyykk..
gwwgyyyyyyyyyk.
gwwgyyyyyyyydk.
.ggyyyyyyyyyddk
kddddddddddddddk
.kkkkkkkkkkkkkk.""")
HEM = """
.essssssssssssce.
.essssssssssscce.
.esssssssssscce..
.essesssseessce..
.eee.esse..ece...
......ee....e...."""


def main():
    body = garlic(COLOURS)
    for y in range(6):  # the sprout would stick through the helmet
        for x in range(12, 19):
            body.putpixel((x, y), (0, 0, 0, 0))
    hem = drawn((("e", COLOURS[0]), ("s", COLOURS[1]), ("c", COLOURS[2]), HEM))
    whole = Image.new("RGBA", (19, body.height + 1))
    whole.alpha_composite(body.crop((0, 0, 19, body.height - 5)))
    whole.alpha_composite(hem, (2, body.height - 5))
    whole.alpha_composite(drawn(HELMET), (2, 0))
    whole.crop(whole.getbbox()).save(ART / "heroes/flint.png")


if __name__ == "__main__":
    main()
