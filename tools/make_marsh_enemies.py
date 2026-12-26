#!/usr/bin/env python3
"""Makes the placeholders for the enemies of the Misty Marsh, and what belongs to them: the bubbles in the water, and
the poison of a mushroom. Once there are real pictures, leave this script alone and put them over the old ones in
game/assets/art/enemies/ and game/assets/art/marsh/. Pixels that are a little see-through (alpha 200) shine in the dark.

python3 tools/make_marsh_enemies.py
"""
import math
import random

from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import SHINES, rgb
from make_mine_enemies import DARK, ENEMIES, outlined, recoloured

MARSH = ART / "marsh"
WHITE = rgb("fff6e0")


def canvas(wide, high):
    image = Image.new("RGBA", (wide, high))
    return image, ImageDraw.Draw(image)


def eye(draw, x, y, look=0):
    """The big round eye of a frog, 6 pixels wide."""
    draw.ellipse((x, y, x + 5, y + 5), fill=rgb("ffe066", SHINES))
    draw.rectangle((x + 2, y + 1 + look, x + 3, y + 4), fill=DARK)


def frogs():
    skin, light, dark, belly = rgb("e8703a"), rgb("ffa050"), rgb("a83c30"), rgb("ffe0a0")
    for name, high, low in (("frog_a", 0, 0), ("frog_b", 0, 2), ("frog_ready", 4, 0)):
        image, draw = canvas(28, 20)
        for side in (0, 1):  # the back legs, folded
            x = 19 * side
            draw.ellipse((x, 9 + high // 2, x + 8, 18), fill=dark)
            draw.ellipse((x + 1, 10 + high // 2, x + 6, 16), fill=skin)
            draw.rectangle((x if not side else x + 2, 18, x + 6 if not side else x + 8, 19), fill=skin)
        draw.ellipse((4, 4 + high, 23, 19), fill=skin)
        draw.ellipse((6, 5 + high, 17, 11 + high), fill=light)
        draw.ellipse((8 - low, 12 + high // 2, 19 + low, 19), fill=belly)  # its throat goes up and down
        draw.line((7, 11 + high // 2, 20, 11 + high // 2), fill=dark)
        for x in (5, 17):
            eye(draw, x, 1 + high, 1 if high else 0)
        for x in (8, 17):
            draw.rectangle((x, 17, x + 2, 19), fill=skin)
        outlined(image).save(ENEMIES / f"{name}.png")
    image, draw = canvas(32, 28)  # in the air, legs wide
    for side in (-1, 1):
        middle = 15.5
        draw.line([(middle + side * 6, 16), (middle + side * 13, 19), (middle + side * 9, 26)], fill=skin, width=3)
        draw.line([(middle + side * 6, 12), (middle + side * 14, 7)], fill=skin, width=2)
        draw.rectangle((min(middle + side * 13, middle + side * 15), 4, max(middle + side * 13, middle + side * 15), 7), fill=light)
        draw.rectangle((min(middle + side * 8, middle + side * 12), 25, max(middle + side * 8, middle + side * 12), 27), fill=light)
    draw.ellipse((6, 3, 25, 21), fill=skin)
    draw.ellipse((8, 4, 19, 10), fill=light)
    draw.ellipse((9, 12, 22, 21), fill=belly)
    draw.ellipse((11, 10, 20, 15), fill=rgb("6a1c2a"))  # mouth open
    draw.rectangle((14, 13, 17, 15), fill=rgb("ff8a9a"))
    for x in (7, 19):
        eye(draw, x, 0)
    outlined(image).save(ENEMIES / "frog_leap.png")


def leech_mouth(draw, x, y):
    draw.ellipse((x, y, x + 10, y + 9), fill=rgb("ff8a9a"))
    draw.ellipse((x + 1, y + 1, x + 9, y + 8), fill=rgb("4a1024"))
    for dx, dy in ((3, 1), (5, 1), (7, 1), (1, 4), (9, 4), (3, 7), (5, 8), (7, 7)):
        draw.point((x + dx, y + dy), fill=WHITE)
        draw.point((x + dx + (dx == 1) - (dx == 9), y + dy + (dy < 3) - (dy > 5)), fill=WHITE)


def leeches():
    body, light, dark = rgb("b03a68"), rgb("dc6a8c"), rgb("742450")
    for pose, up in (("a", 0), ("b", 3)):  # on land: it pulls its back up behind it
        image, draw = canvas(20, 19)
        draw.ellipse((4, 4 - up, 15, 17), fill=dark)
        draw.arc((4, 4 - up, 15, 17), 180, 360, fill=light)
        draw.ellipse((3, 8 - up // 3, 16, 19), fill=body)
        draw.ellipse((4, 8 - up // 3, 11, 12), fill=light)
        leech_mouth(draw, 4, 9)
        outlined(image).save(ENEMIES / f"leech_{pose}.png")
    for pose, side in (("a", 0), ("b", 1)):  # in the water: head up, its body behind it, and foam in front
        image, draw = canvas(26, 24)
        for number, x in enumerate((13, 9, 14, 10) if side else (11, 15, 10, 14)):
            y = number * 3
            draw.ellipse((x - 3, y, x + 4, y + 5), fill=dark if number % 2 else body)
            draw.line((x - 1, y + 1, x + 2, y + 1), fill=light)
        draw.ellipse((5, 9, 20, 23), fill=body)
        draw.ellipse((7, 9, 14, 13), fill=light)
        leech_mouth(draw, 7, 11)
        image = outlined(image)
        draw = ImageDraw.Draw(image)
        foam = rgb("c8f0dc", SHINES)
        for x in range(1, 27):
            away = abs(x - 13.5)
            if (x + side * 2) % 4 != 0:
                draw.line((x, 23 - away * 0.35, x, 24 - away * 0.35), fill=foam)
        image.save(ENEMIES / f"leech_swim_{pose}.png")


def mushrooms():
    cap, light, dark = rgb("c8303c"), rgb("f0605a"), rgb("841c38")
    for pose, lean in (("a", -1), ("b", 1)):
        image, draw = canvas(26, 26)
        for x, up in ((8, lean > 0), (15, lean < 0)):  # feet
            draw.rectangle((x, 22 - up, x + 3, 25 - up), fill=rgb("b89878"))
        draw.rounded_rectangle((7, 11, 19, 23), 3, fill=rgb("f4e4c4"))
        draw.rectangle((16, 13, 18, 22), fill=rgb("d0b494"))
        x = lean
        draw.pieslice((1 + x, 0, 24 + x, 24), 180, 360, fill=cap)
        draw.pieslice((3 + x, 1, 18 + x, 20), 180, 290, fill=light)
        draw.rectangle((1 + x, 12, 24 + x, 13), fill=dark)
        for spot in ((5, 7, 8, 10), (11, 2, 15, 5), (18, 6, 21, 9), (12, 9, 14, 10)):
            draw.ellipse((spot[0] + x, spot[1], spot[2] + x, spot[3]), fill=WHITE)
        for left, tip in ((9, 11), (15, 13)):  # angry eyes
            draw.rectangle((left, 15, left + 2, 17), fill=DARK)
            draw.point((left + 1, 16), fill=rgb("9cff5a", SHINES))
        draw.line((8, 14, 11, 15), fill=DARK)
        draw.line((18, 14, 15, 15), fill=DARK)
        draw.line((11, 20, 15, 20), fill=DARK)
        outlined(image).save(ENEMIES / f"mushroom_{pose}.png")


def bog_ghoul():
    green = {"b55088": "5a8a48", "68386c": "38643c", "48214b": "234a34", "ffffff": "e4f0b8", "c0cbdc": "b4cc88",
        "8b9bb4": "7ca060"}
    body = recoloured("ghoul", green)
    whole = Image.new("RGBA", (body.width + 6, body.height + 1))
    whole.paste(body, (3, 1))
    draw = ImageDraw.Draw(whole)
    for x, y, long in ((4, 6, 9), (7, 1, 5), (19, 2, 6), (22, 7, 11), (3, 24, 7), (23, 26, 6)):  # weeds hang from it
        draw.line((x, y, x, y + long), fill=rgb("8cc04a"))
        draw.line((x + 1, y + 2, x + 1, y + long + 2), fill=rgb("3c6a2c"))
    draw.ellipse((9, 0, 17, 3), fill=rgb("6aa04a"))  # a lily leaf on its head
    draw.rectangle((12, 0, 14, 1), fill=rgb("ff9ad0"))
    for x in (9, 15):  # light in its eyes
        draw.rectangle((x, 12, x + 1, 13), fill=rgb("f0ff60", SHINES))
    whole.save(ENEMIES / "bog_ghoul.png")


def mosquitoes():
    places = ((3, 5), (13, 1), (23, 6), (7, 14), (18, 13), (13, 8))
    for name, step in (("mosquito_a", 0), ("mosquito_b", 1), ("mosquito_ready", 0)):
        image, draw = canvas(32, 22)
        is_ready = name == "mosquito_ready"
        for number, (x, y) in enumerate(places):
            x += (number * 7 + step * 3) % 3
            y += (number * 5 + step * 2) % 3
            up = (number + step) % 2
            wing = rgb("ffe0e0" if is_ready else "cfe8f0", SHINES)
            for side in (0, 1):
                draw.line((x + side * 3, y + 1, x + side * 5 - 1, y - 1 if up else y + 1), fill=wing)
            draw.rectangle((x + 1, y, x + 2, y + 1), fill=rgb("3a2438"))
            draw.rectangle((x + 1, y + 2, x + 2, y + 4), fill=rgb("ff3b30" if is_ready else "c83848", SHINES))
            draw.point((x + 1, y + 5), fill=rgb("3a2438"))
        image.save(ENEMIES / f"{name}.png")


def bubbles():
    ring, light = rgb("a8e8d0", SHINES), rgb("f0fff4", SHINES)
    for number, circles in enumerate((((6, 6, 1), (10, 7, 1)), ((3, 6, 1), (8, 5, 2), (13, 7, 1)),
            ((3, 5, 2), (9, 3, 3), (14, 7, 1), (6, 8, 1)), ((5, 3, 3), (11, 6, 2), (2, 8, 1), (14, 3, 1)))):
        image, draw = canvas(18, 11)
        for x, y, size in circles:
            draw.ellipse((x - size, y - size, x + size, y + size), fill=rgb("3c8a84"), outline=ring)
            draw.point((x - size // 2, y - size // 2), fill=light)
        image.save(MARSH / f"bubbles_{number}.png")


def spores():
    luck = random.Random(3)
    size = 54
    floor = Image.new("RGBA", (size, size))  # just as wide as it hurts
    for x in range(size):
        for y in range(size):
            away = math.hypot(x - 26.5, y - 26.5) / 27
            if away > 1:
                continue
            if away > 0.92:
                floor.putpixel((x, y), rgb("d8ff70"))
            elif (x + y) % 2 == 0 or away < 0.35:
                floor.putpixel((x, y), rgb("7cc838"))
    floor.save(MARSH / "spores_floor.png")
    landing = Image.new("RGBA", (28, 28))  # where a frog comes down
    draw = ImageDraw.Draw(landing)
    draw.ellipse((0, 0, 27, 27), fill=rgb("ff6a5a"))
    draw.ellipse((2, 2, 25, 25), fill=rgb("c02a28"))
    landing.save(MARSH / "landing.png")
    for number, wide in enumerate((12, 17, 22)):  # clouds of it
        image, draw = canvas(wide, wide - 3)
        for turn in range(6):
            angle = math.tau * turn / 6 + number
            x = wide / 2 + math.cos(angle) * wide * 0.23
            y = (wide - 3) / 2 + math.sin(angle) * wide * 0.17
            half = wide * 0.22
            draw.ellipse((x - half, y - half, x + half, y + half), fill=rgb("6cb040", SHINES))
        draw.ellipse((wide * 0.25, wide * 0.15, wide * 0.65, wide * 0.5), fill=rgb("a8e060", SHINES))
        for turn in range(wide // 3):
            draw.point((luck.randrange(3, wide - 3), luck.randrange(3, wide - 6)), fill=rgb("e4ff9c", SHINES))
        image.save(MARSH / f"spores_{number}.png")
    for number, half in enumerate((5, 7, 9)):  # what is left of the mushroom swells up
        image, draw = canvas(20, 18)
        draw.rectangle((8, 13, 11, 17), fill=rgb("d0b494"))
        top = 15 - half * 1.6
        draw.ellipse((9.5 - half, top, 9.5 + half, 15), fill=rgb(("c8303c", "a8a03c", "b8e048")[number], 255 if number < 2 else SHINES))
        draw.ellipse((9.5 - half * 0.6, top + 1, 9.5, top + half * 0.7), fill=rgb(("f0605a", "d8d060", "f0ffa0")[number], 255 if number < 2 else SHINES))
        for dx in (-0.45, 0.1, 0.5):
            draw.rectangle((9.5 + dx * half, top + half * 0.8, 10.5 + dx * half, top + half * 0.8 + 1), fill=WHITE)
        outlined(image).save(MARSH / f"swell_{number}.png")


FLAMES = ("""
......k.....
.....kok....
.....koook..
....koook...
..k.kooook..
.kokoollook.
.kooollllok.
kooollwwlook
koollwwwwlok
koollwwwwlok
.kollwwwllk.
.kkolllllk..
...kkkkkk...""", """
.....k......
....kok.....
...kook.....
...koook.k..
..koooookok.
..koolloook.
.kooolllook.
kooollwwlook
koollwwwwlok
koollwwwwlok
.kollwwwllk.
..kolllllkk.
...kkkkkk...""", """
.......k....
......kok...
..k..kook...
.kok.koook..
..kokooook..
..koolloook.
.koollllook.
.koollwwlook
koollwwwwlok
koollwwwwlok
.kollwwwllk.
.kkolllllk..
...kkkkkk...""")
WISPS = {"gold": ("b8641c", "ffb02e", "ffe066", "fffbe0"), "violet": ("5a1e8c", "a03cf0", "d088ff", "f8dcff")}


def wisps():
    for colour, (edge, outer, inner, heart) in WISPS.items():
        colours = {"k": edge, "o": outer, "l": inner, "w": heart}
        for number, rows in enumerate(FLAMES):
            image, draw = canvas(12, 13)
            for y, row in enumerate(rows.strip().split("\n")):
                for x, letter in enumerate(row):
                    if letter != ".":
                        image.putpixel((x, y), rgb(colours[letter]))
            if colour == "violet":  # it looks at you
                for x in (4, 7):
                    draw.rectangle((x, 7, x, 8), fill=DARK)
                draw.point((3, 6), fill=DARK)
                draw.point((8, 6), fill=DARK)
            image.save(MARSH / f"wisp_{colour}_{number}.png")
        for number, size in enumerate((2, 1)):
            Image.new("RGBA", (size, size), rgb(inner if number == 0 else outer)).save(MARSH / f"wisp_spark_{colour}_{number}.png")
        light, _ = canvas(60, 60)
        for x in range(60):
            for y in range(60):
                away = math.hypot(x - 29.5, y - 29.5) / 30
                if away < 0.42 or (away < 0.72 and (x + y) % 2 == 0) or (away < 1 and x % 2 == 0 and y % 2 == 0):
                    light.putpixel((x, y), rgb(outer))
        light.save(MARSH / f"wisp_light_{colour}.png")


if __name__ == "__main__":
    wisps()
    frogs()
    leeches()
    mushrooms()
    bog_ghoul()
    mosquitoes()
    bubbles()
    spores()
