#!/usr/bin/env python3
"""Draws the placeholders for Misty Marsh: its ground, and what stands in it. Once there are real pictures, leave this
script alone and put them over the old ones in game/assets/art/marsh/:
grass.png                       64 x 64, 4 by 4 squares that go on without a seam
dirt.png, dirt_corners.png,     like those in assets/art/ground
bank.png
the others                      one thing each. Pixels that are a little see-through (alpha 200) shine in the dark

python3 tools/make_marsh.py
"""
import math
import random

from PIL import Image

from make_goals import ART
from make_mine import drawn, rgb

MARSH = ART / "marsh"
GRASS = "4a6b4e"
GRASS_DARK = "3e5d49"
GRASS_PURPLE = "5f5674"
EDGE = "21182e"
GROUND = {  # the ground of Greenwood in the colours of the marsh
    (50, 132, 100): GRASS, (35, 103, 78): "355240", (36, 82, 59): "2c4338",
    (176, 138, 92): "77606a", (160, 122, 80): "6b5561", (188, 152, 104): "846c74", (146, 112, 74): "5f4a57",
    (187, 117, 71): "4c3a4c",
}


def recoloured(name):
    picture = Image.open(ART / "ground" / f"{name}.png").convert("RGBA")
    for y in range(picture.height):
        for x in range(picture.width):
            dot = picture.getpixel((x, y))
            if dot[3] and dot[:3] in GROUND:
                picture.putpixel((x, y), rgb(GROUND[dot[:3]]))
    return picture


def grass():
    """Patches of darker grass and of purple moss."""
    side = 64
    picture = Image.new("RGBA", (side, side), rgb(GRASS))
    luck = random.Random(3)
    for colour, many, size in ((GRASS_DARK, 7, 7), (GRASS_PURPLE, 7, 6)):
        for _ in range(many):
            middle_x, middle_y = luck.randrange(side), luck.randrange(side)
            wide, turn = luck.uniform(0.6, 1.0) * size, luck.uniform(0, 6)
            for y in range(-size, size + 1):
                for x in range(-size, size + 1):
                    angle = math.atan2(y, x)
                    edge = wide * (0.8 + 0.2 * math.sin(angle * 3 + turn))
                    if math.hypot(x, y * 1.6) < edge:
                        picture.putpixel(((middle_x + x) % side, (middle_y + y) % side), rgb(colour))
    return picture


def outlined(picture):
    done = picture.copy()
    for y in range(picture.height):
        for x in range(picture.width):
            if picture.getpixel((x, y))[3]:
                continue
            for side_x, side_y in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                at = (x + side_x, y + side_y)
                if 0 <= at[0] < picture.width and 0 <= at[1] < picture.height and picture.getpixel(at)[3]:
                    done.putpixel((x, y), rgb(EDGE))
    return done


def dead_tree(seed, leans):
    """A trunk that splits into bare branches, with moss hanging from them."""
    wide, high = 44, 56
    picture = Image.new("RGBA", (wide, high))
    luck = random.Random(seed)
    dark, middle, light = rgb("4a3b52"), rgb("675369"), rgb("846d80")
    moss = []

    def dab(x, y, thick):
        left = round(x - thick / 2)
        for part in range(max(1, round(thick))):
            if 1 <= left + part < wide - 1 and 1 <= round(y) < high:
                share = part / max(1, round(thick))
                picture.putpixel((left + part, round(y)), light if share < 0.25 and thick > 2 else middle if share < 0.65 else dark)

    def branch(x, y, way, length, thick, depth):
        for step in range(int(length * 2)):
            part = step / (length * 2)
            bend = way + math.sin(part * 3 + depth) * 0.25
            x += math.cos(bend) * 0.5
            y -= math.sin(bend) * 0.5
            dab(x, y, max(1, thick * (1 - part * 0.45)))
        if depth >= 2 and luck.random() < 0.7:
            moss.append((round(x), round(y)))
        if depth < 3:
            for side in (-1, 1):
                branch(x, y, way + side * luck.uniform(0.35, 0.75), length * luck.uniform(0.5, 0.72), thick * 0.55, depth + 1)

    for y in range(high - 7, high):  # roots
        spread = (y - (high - 8)) * 0.9
        dab(wide / 2, y, 8 + spread * 2 if y < high - 1 else 6 + spread)
    branch(wide / 2, high - 7, math.pi / 2 + leans, 17, 8, 0)
    for x, y in moss:
        for down in range(luck.randint(3, 6)):
            if 1 <= x < wide - 1 and 0 < y + down < high:
                picture.putpixel((x, y + down), rgb("7f9a55" if down < 3 else "5d7a48"))
    return outlined(picture)


def reeds(seed, many):
    picture = Image.new("RGBA", (18, 24))
    luck = random.Random(seed)
    for number in range(many):
        x = 2 + number * 14 / max(1, many - 1)
        top = luck.randint(3, 10)
        lean = luck.uniform(-0.12, 0.12)
        for y in range(top, 24):
            at = min(17, max(0, round(x + lean * (24 - y))))
            picture.putpixel((at, y), rgb("7f9a55" if y < 15 else "4f7048"))
        if number % 2 == 0:
            for y in range(top, top + 5):
                at = min(16, max(0, round(x + lean * (24 - y))))
                picture.putpixel((at, y), rgb("8a5a44"))
                picture.putpixel((at + 1, y), rgb("5f3d3a"))
    return picture


MUSHROOM = """
.......kkkkk......
.....kkwwmmmkk....
....kwwmmmwmmmk...
...kwwmmmmmmmmdk..
...kwmmwmmmmmddk..
..kwmmmmmmmwmmddk.
..kkddddddddddddk.
...kkkksstskkkkk..
.......kstsk.kkk..
..kkk..kstskkwmmk.
.kwmmk.kstskwmmmdk
kwmmmdkkstskkddddk
kkddddkkstsk.kskk.
.kksk..kstskkksk..
..ksk..ksttk.ksk..
..kkk..kkkkk.kkk.."""


def main():
    MARSH.mkdir(exist_ok=True)
    for name in ("dirt", "dirt_corners", "bank"):
        recoloured(name).save(MARSH / f"{name}.png")
    grass().save(MARSH / "grass.png")
    for name, seed, leans in (("tree_a", 11, 0.12), ("tree_b", 26, -0.2), ("tree_c", 40, 0.0)):
        dead_tree(seed, leans).save(MARSH / f"{name}.png")
    for name, (light, middle, dark) in {
            "mushroom_green": ("eaffb8", "8fe36a", "3fae62"), "mushroom_purple": ("ffd9ff", "c87af0", "8446c4")}.items():
        drawn({"k": EDGE, "w": light, "m": middle, "d": dark, "s": "d8cbb8", "t": "a8958f"}, MUSHROOM,
            "wmd").save(MARSH / f"{name}.png")
    reeds(4, 7).save(MARSH / "reeds_a.png")
    reeds(9, 4).save(MARSH / "reeds_b.png")
    leaf = {"m": "6f9a58", "d": "4d7a50", "k": "2b4a44", "p": "e6a8e8", "w": "ffe6ff"}
    drawn(leaf, """
...kkkkkk...
.kkmmmmmdkk.
kmmmmmk.kddk
kmmmmmmkmddk
.kkddddddkk.
...kkkkkk...""").save(MARSH / "lily_a.png")
    drawn(leaf, """
.....pp.......
...pwwwp......
...kpwpkkk....
.kkmmpmmmdkk..
kmmmmmmmmmddk.
kmmkkmmmmmddkk
.kkdddddddkkmk
...kkkkkkkkkk.""").save(MARSH / "lily_b.png")
    tuft = {"g": "5f8258", "d": "355240", "p": "8a6a9c"}
    drawn(tuft, """
...g......
g..g...g..
.g.gd.gd.d
.gdgd.gdd.
..dgdgdd..
...ddd....""").save(MARSH / "tuft_a.png")
    drawn(tuft, """
..p....p...
..p.p..p..p
.pg.pg.g.p.
..g..gg.gd.
..dgddgdd..""").save(MARSH / "tuft_b.png")
    drawn(tuft, """
d....d....
.d..d...d.
.d..d..d..""").save(MARSH / "blades_a.png")
    drawn(tuft, """
..d..
d.d.d
.dd..""").save(MARSH / "blades_b.png")
    drawn({"k": EDGE, "l": "846d80", "m": "675369", "d": "4a3b52", "g": "7f9a55"}, """
.kkkk............
kllmmkkkkkkkk....
klkkmlllgglllkkk.
kkddkmmggggmmmmlk
kkddkmmmmggmmmmmk
kmkkmdddddddddddk
.kkkkkkkkkkkkkkk.""").save(MARSH / "log.png")


if __name__ == "__main__":
    main()
