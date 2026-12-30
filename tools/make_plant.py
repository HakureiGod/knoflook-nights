#!/usr/bin/env python3
"""Draws the garlic plant by the campfire: one picture for every number of upgrades, from a sprout to a big plant.

Placeholder art. To use your own, replace plant_00.png up to plant_25.png in game/assets/art/plant; any size works, the
middle of the bottom row is where it stands. Usage: python3 tools/make_plant.py
"""
import math
import pathlib

from PIL import Image

OUT = pathlib.Path(__file__).resolve().parent.parent / "game/assets/art/plant"
MOST = 25
OUTLINE = (24, 20, 42, 255)
LEAF = [(38, 92, 66, 255), (62, 137, 72, 255), (99, 171, 63, 255), (154, 205, 90, 255)]
BULB = [(150, 128, 160, 255), (205, 190, 200, 255), (240, 232, 220, 255), (255, 252, 244, 255)]
FLOWER = [(120, 74, 160, 255), (168, 112, 200, 255), (222, 176, 235, 255)]
WIDE, HIGH = 64, 64
MIDDLE = 32


def put(image, x, y, colour):
    x, y = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
    if 0 <= x < WIDE and 0 <= y < HIGH:
        image.putpixel((x, y), colour)


def leaf(image, foot, lean, length, thick, dark):
    """A long blade that goes up and bends over to its side."""
    for step in range(int(length * 3) + 1):
        part = step / (length * 3)
        x = MIDDLE + lean * length * (0.25 * part + 0.75 * part**2.2)
        y = foot - length * (part - 0.42 * abs(lean) * part**3)
        wide = max(0.0, thick * math.sin(math.pi * min(1.0, 0.25 + part * 0.75)) ** 0.8)
        for side in range(-int(wide), int(wide) + 1):
            shade = 1 if side * (1 if lean >= 0 else -1) > 0 else 2
            if side == 0 and wide >= 1:
                shade = 3
            put(image, x + side, y, LEAF[max(0, shade - dark)])


def flower(image, foot, lean, length, size):
    for step in range(int(length * 3) + 1):
        part = step / (length * 3)
        x, y = MIDDLE + lean * length * part**1.6, foot - length * part
        put(image, x, y, LEAF[2])
    for dy in range(-size, size + 1):
        for dx in range(-size, size + 1):
            if dx * dx + dy * dy <= size * size + 1:
                light = 2 if (dx + dy * 2) % 3 == 0 and dy < 1 else (1 if dx - dy > -size else 1)
                if dy > size // 2:
                    light = 0
                put(image, x + dx, y - size + dy, FLOWER[light])


def bulb(image, ground, size):
    high = size * 1.15
    for y in range(int(high) + 1):
        part = y / high  # 0 at the ground
        half = size * (0.72 + 0.28 * math.sin(math.pi * min(1.0, part * 1.25))) if part < 0.62 else size * max(0.0, 1.0 - ((part - 0.62) / 0.42)) ** 0.75
        half = int(half + 0.5)
        for dx in range(-half, half + 1):
            across = (dx + half) / max(1, 2 * half)
            shade = 3 if 0.2 < across < 0.45 else 2 if across < 0.72 else 1
            if part < 0.15:
                shade -= 1
            if size >= 4 and dx in (-half // 3, half // 2) and part < 0.75:
                shade = max(0, shade - 1)
            put(image, MIDDLE + dx, ground - y, BULB[shade])


def outlined(image):
    done = image.copy()
    for y in range(HIGH):
        for x in range(WIDE):
            if image.getpixel((x, y))[3]:
                continue
            if any(0 <= x + a < WIDE and 0 <= y + b < HIGH and image.getpixel((x + a, y + b))[3] for a, b in ((0, 1), (1, 0), (0, -1), (-1, 0))):
                done.putpixel((x, y), OUTLINE)
    return done


def plant(number):
    part = (number / MOST) ** 0.75
    image = Image.new("RGBA", (WIDE, HIGH))
    ground = HIGH - 2
    size = 2.5 + 5.5 * part
    foot = ground - size * 0.9
    length = 7 + 27 * part
    blades = 2 + round(7 * part)
    flowers = 0 if number < 7 else 1 + (number - 7) // 6
    thick = 0.6 + 1.9 * part
    order = sorted(range(blades), key=lambda k: -abs(k - (blades - 1) / 2))
    for place, k in enumerate(order):
        lean = 0.95 * (2 * k / (blades - 1) - 1)
        if place == len(order) // 2:
            for one in range(flowers):
                side = [0.12, -0.42, 0.55, -0.1][one]
                flower(image, foot, side, length * [1.05, 0.88, 0.8, 0.7][one], 2 + int(part * 2.4))
        leaf(image, foot, lean, length * (0.78 + 0.22 * ((k * 5) % 3) / 2), thick, 1 if place < blades // 2 else 0)
    bulb(image, ground, size)
    image = outlined(image)
    box = image.getbbox()
    half = max(MIDDLE - box[0], box[2] - 1 - MIDDLE)
    return image.crop((MIDDLE - half, box[1], MIDDLE + half + 1, box[3]))


ICONS = {
    "reroll": """
......yyyy......
....yyyyyyy..y..
...yyy...yyyyy..
..yyy.....yyyy..
..yy.....yyyyy..
.yyy............
.yy..........oo.
.yy..........oo.
.yy..........oo.
.............oo.
............ooo.
..ooooo.....oo..
..oooo.....ooo..
..ooooo...ooo...
..o..ooooooo....
......oooo......""",
    "card": """
..wwwwwwwwwwww..
.wwwwwwwwwwwwww.
.ww..gg..gg..ww.
.w..ggggGggg..w.
.w..gGggGgGg..w.
.w...gGgGGg...w.
.w..GGGGGGGG..w.
.w...gGGgGg...w.
.w..gGggGgGg..w.
.w..ggggGggg..w.
.w...gg.Ggg...w.
.w......GG....w.
.ww......GG..ww.
.wwwwwwwwwwwwww.
..wwwwwwwwwwww..
................""",
    "banish": """
..wwwwwwwwwwww..
.wwwwwwwwwwwwww.
.wrrwwwwwwwwrrw.
.wrrrwwwwwwrrrw.
.wwrrrwwwwrrrww.
.wwwrrrwwrrrwww.
.wwwwrrrrrrwwww.
.wwwwwrrrrwwwww.
.wwwwwrrrrwwwww.
.wwwwrrrrrrwwww.
.wwwrrrwwrrrwww.
.wwrrrwwwwrrrww.
.wrrrwwwwwwrrrw.
.wrrwwwwwwwwrrw.
.wwwwwwwwwwwwww.
..wwwwwwwwwwww..""",
    "skip": """
................
................
.yy.....yy......
.yyyy...yyyy....
.yyyyy..yyyyy...
.yyyyyy.yyyyyy..
.yyyyyyyyyyyyyy.
.yyyyyyyyyyyyyyy
.ooooooooooooooo
.oooooooooooooo.
.oooooo.oooooo..
.ooooo..ooooo...
.oooo...oooo....
.oo.....oo......
................
................""",
    "revive": """
.......gg..gg...
......gggggg....
.......gGG......
.rrrr...G.rrrr..
rrrrrr.GGrrrrrr.
rpprrrrGrrrrrrrr
rpprrrrrrrrrrrrd
rprrrrrrrrrrrrrd
rrrrrrrrrrrrrrdd
.rrrrrrrrrrrrdd.
..rrrrrrrrrrdd..
...rrrrrrrrdd...
....rrrrrrdd....
.....rrrrdd.....
......rrdd......
.......dd.......""",
}
COLOURS = {"y": (255, 220, 90, 255), "o": (240, 150, 50, 255), "w": (244, 236, 216, 255), "g": (110, 190, 80, 255),
           "G": (56, 128, 66, 255), "r": (226, 60, 70, 255), "p": (255, 170, 170, 255), "d": (150, 32, 60, 255)}


def icon(rows):
    image = Image.new("RGBA", (18, 18))
    for y, row in enumerate(rows.strip("\n").split("\n")):
        for x, letter in enumerate(row):
            if letter in COLOURS:
                image.putpixel((x + 1, y + 1), COLOURS[letter])
    done = image.copy()
    for y in range(18):
        for x in range(18):
            if not image.getpixel((x, y))[3] and any(0 <= x + a < 18 and 0 <= y + b < 18 and image.getpixel((x + a, y + b))[3] for a, b in ((0, 1), (1, 0), (0, -1), (-1, 0))):
                done.putpixel((x, y), OUTLINE)
    return done


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for number in range(MOST + 1):
        plant(number).save(OUT / f"plant_{number:02d}.png")
    for name, rows in ICONS.items():
        icon(rows).save(OUT / f"{name}.png")
    big = Image.new("RGBA", (WIDE, HIGH))
    bulb(big, HIGH - 2, 12)
    big = outlined(big)
    big.crop(big.getbbox()).save(OUT / "bulb.png")  # for the screen with the upgrades
