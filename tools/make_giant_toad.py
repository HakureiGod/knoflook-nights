#!/usr/bin/env python3
"""Draws the placeholders for the boss of the Misty Marsh, a giant toad with glowing mushrooms on its back. Once there
are real pictures, leave this script alone and put them over the old ones in game/assets/art/enemies/giant_toad_*.png
(all as large as each other). Its mouth is in the middle, MOUTH pixels above the ground: see GiantToadView.
Pixels that are a little see-through (alpha 200) shine in the dark.

python3 tools/make_giant_toad.py
"""
from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import SHINES, rgb
from make_mine_enemies import outlined

WIDE, HIGH = 104, 76
MIDDLE = 50.5
SKIN, LIT, SHADE = rgb("3f6b45"), rgb("5c8f55"), rgb("2b4a3c")
BELLY, FOLD = rgb("8a6aa8"), rgb("6a4c8a")
WART, WART_LIT = rgb("7a4f9c"), rgb("a878c8")
DARK, TONGUE, TONGUE_DEEP = rgb("1c1428"), rgb("e8607a"), rgb("b03a5c")
GLOW, GLOW_LIT, STEM = rgb("48e0c0", SHINES), rgb("c8fff0", SHINES), rgb("d8e8c8")


def oval(draw, x, y, half_wide, half_high, colour):
    draw.ellipse((round(x - half_wide), round(y - half_high), round(x + half_wide), round(y + half_high)), fill=colour)


def both(what):
    for side in (-1, 1):
        what(side, lambda x: MIDDLE + side * x)


def mushroom(draw, x, y, size):
    draw.rectangle((x - 1, y - size, x + 1, y + 3), fill=STEM)
    draw.pieslice((x - size, y - size * 2, x + size, y), 180, 360, fill=GLOW)
    draw.line((x - size + 2, y - size - 1, x - 1, y - size * 2 + 2), fill=GLOW_LIT)
    draw.point([(x + size // 2, y - size - 2)], fill=GLOW_LIT)


def eye(draw, x, y, side, pose):
    oval(draw, x, y, 9, 8, SKIN)
    oval(draw, x - 1, y - 3, 6, 4, LIT)
    if pose == "stuck":  # crosses
        oval(draw, x, y, 6, 6, SHADE)
        for way in (-1, 1):
            draw.line((x - 3, y - 3 * way, x + 3, y + 3 * way), fill=rgb("ffe9a0", SHINES), width=2)
        return
    gold = rgb("ffb030" if pose != "ready" else "ff5a30", SHINES)
    oval(draw, x, y + 1, 6, 5, gold)
    draw.rectangle((x - 4, y, x + 4, y + 2), fill=DARK)  # a toad's pupil lies flat
    draw.point([(x - 3, y)], fill=rgb("fff6e8"))
    if pose == "ready":  # an angry lid
        draw.polygon([(x - side * 8, y + 1), (x - side * 8, y - 7), (x + side * 8, y - 8), (x + side * 7, y - 4)], fill=SKIN)


def toad(pose):
    image = Image.new("RGBA", (WIDE - 2, HIGH - 1))
    draw = ImageDraw.Draw(image)
    foot = HIGH - 3
    low = {"a": 0, "b": 1, "ready": 7, "leap": -6, "lick": 3, "stuck": 6}[pose]  # how far it has ducked
    wide = {"a": 0, "b": 1, "ready": 4, "leap": -4, "lick": 0, "stuck": 3}[pose]
    top = 20 + low

    for x, y, size in ((-23, 14, 6), (-11, 9, 5), (3, 8, 8), (17, 11, 5), (27, 17, 6)):  # on its back
        mushroom(draw, round(MIDDLE + x), top + y - 2, size)

    if pose == "leap":  # its long legs hang down
        def legs(side, at):
            draw.line((at(27), 48, at(40), 56, at(34), 68), fill=SHADE, width=8)
            draw.line((at(34), 68, at(46), 72), fill=SKIN, width=4)
            draw.line((at(34), 68, at(38), 73), fill=SKIN, width=4)
            draw.line((at(24), 42, at(44), 34), fill=SKIN, width=7)
            for finger in (-5, 0, 5):
                draw.line((at(43), 34, at(49), 31 + finger), fill=LIT, width=2)
        both(legs)
    else:
        def thighs(side, at):
            oval(draw, at(36), foot - 14 + low // 3, 13, 14 - low // 3, SHADE)
            oval(draw, at(35), foot - 17 + low // 3, 10, 10 - low // 3, SKIN)
            draw.rounded_rectangle((min(at(28), at(49)), foot - 4, max(at(28), at(49)), foot), 2, fill=SKIN)
            for toe in (36, 42, 48):
                draw.line((at(toe), foot - 1, at(toe), foot), fill=SHADE)
            oval(draw, at(40), foot - 20 + low // 3, 2, 2, WART)
        both(thighs)

    floor = foot - 1 if pose != "leap" else 60
    draw.ellipse((MIDDLE - 33 - wide, top + 6, MIDDLE + 33 + wide, floor + 6), fill=SKIN)  # body
    draw.ellipse((MIDDLE - 27 - wide, top + 6, MIDDLE + 14, top + 26), fill=LIT)
    draw.ellipse((MIDDLE - 30 - wide, top + 11, MIDDLE + 31 + wide, floor + 4), fill=SKIN)
    throat = {"a": 0, "b": 4, "ready": 5}.get(pose, 0)
    draw.ellipse((MIDDLE - 23 - throat, top + 31 - throat // 2, MIDDLE + 23 + throat, floor + 4), fill=BELLY)
    for y in range(top + 38, floor - 2, 5):
        draw.line((MIDDLE - 14, y, MIDDLE - 5, y + 1), fill=FOLD)
        draw.line((MIDDLE + 5, y + 1, MIDDLE + 14, y), fill=FOLD)

    for x, y, size in ((-26, 24, 3), (-31, 31, 2), (-15, 15, 2), (12, 14, 3), (28, 23, 3), (32, 32, 2), (-4, 13, 2), (22, 17, 1)):
        oval(draw, MIDDLE + x, top + y, size, size, WART)
        draw.point([(round(MIDDLE + x) - 1, top + y - 1)], fill=WART_LIT)

    mouth = top + 26
    if pose in ("lick", "stuck"):  # wide open; the tongue itself is drawn by the game
        draw.ellipse((MIDDLE - 20, mouth - 5, MIDDLE + 20, mouth + 15), fill=DARK)
        draw.ellipse((MIDDLE - 9, mouth + 3, MIDDLE + 9, mouth + 14), fill=TONGUE_DEEP)
        draw.ellipse((MIDDLE - 6, mouth + 5, MIDDLE + 6, mouth + 14), fill=TONGUE)
    else:
        bend = 4 if pose != "ready" else -3
        draw.line((MIDDLE - 25, mouth, MIDDLE - 12, mouth + bend, MIDDLE + 12, mouth + bend, MIDDLE + 25, mouth), fill=DARK, width=2)
        draw.line((MIDDLE - 12, mouth + bend + 2, MIDDLE + 12, mouth + bend + 2), fill=SHADE)
        if pose == "ready":
            for side in (-1, 1):
                x = MIDDLE + side * 15
                draw.polygon([(x - 2, mouth), (x + 2, mouth), (x, mouth + 6)], fill=rgb("fff6e8"))
    draw.point([(MIDDLE - 4, top + 19), (MIDDLE - 3, top + 19), (MIDDLE + 3, top + 19), (MIDDLE + 4, top + 19)], fill=DARK)

    if pose != "leap":
        def arms(side, at):
            draw.line((at(27), foot - 20 + low // 2, at(23), foot - 3), fill=SHADE, width=9)
            draw.line((at(26), foot - 20 + low // 2, at(22), foot - 4), fill=SKIN, width=6)
            for finger in (15, 20, 25):
                draw.line((at(21), foot - 4, at(finger), foot), fill=LIT, width=3)
        both(arms)
    both(lambda side, at: eye(draw, round(at(18)), top + 8, side, pose))
    return outlined(image)


def golden(image):
    """The same picture in gold: the evolved Garlic Trail."""
    shades = {(102, 120, 149): "b87a1c", (139, 155, 180): "e0a02c", (192, 203, 220): "ffd548", (62, 137, 72): "fff2a8",
              (0, 0, 0): "000000", (255, 255, 255): "ffffff"}
    gold = image.convert("RGBA")
    for x in range(gold.width):
        for y in range(gold.height):
            r, g, b, a = gold.getpixel((x, y))
            if a:
                gold.putpixel((x, y), rgb(shades[(r, g, b)]))
    return gold


if __name__ == "__main__":
    for pose in ("a", "b", "ready", "leap", "lick", "stuck"):
        toad(pose).save(ART / "enemies" / f"giant_toad_{pose}.png")
    golden(Image.open(ART / "icons" / "garlic_cloud.png")).save(ART / "icons" / "golden_aioli.png")
