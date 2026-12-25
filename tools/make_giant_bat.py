#!/usr/bin/env python3
"""Draws the placeholders for the boss of the Old Mine, a giant bat with crystals on its back, and the stones it shakes
from the ceiling. Once there are real pictures, leave this script alone and put them over the old ones in
game/assets/art/enemies/giant_bat_*.png (all as large as each other) and game/assets/art/boss/stone.png.
Pixels that are a little see-through (alpha 200) shine in the dark.

python3 tools/make_giant_bat.py
"""
from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import CRYSTAL, SHINES, drawn, rgb
from make_mine_enemies import outlined

WIDE, HIGH = 110, 70
FUR, LIGHT, DEEP = rgb("5a3f74"), rgb("7e5c9c"), rgb("3c2950")
WING, BONE, FOLD = rgb("8a3f66"), rgb("b8638a"), rgb("642c50")


def wing(draw, side, tips, shoulder):
    """tips: the ends of its fingers from the top one to the body, counted from the middle."""
    def at(point):
        return (54.5 + side * point[0], point[1])
    wrist = tips[0]
    edge = [at(shoulder), at(wrist)]
    for number in range(1, len(tips)):
        a, b = tips[number - 1], tips[number]
        middle = ((a[0] + b[0]) / 2 * 0.9, (a[1] + b[1]) / 2 - 5)  # hollow between two fingers
        edge += [at(middle)] if number > 1 else []
        edge.append(at(b))
    edge.append(at((8, 50)))
    draw.polygon(edge, fill=WING)
    for number, tip in enumerate(tips[1:]):
        draw.line([at(wrist), at(tip)], fill=FOLD if number % 2 else BONE, width=2)
    draw.line([at(shoulder), at(wrist)], fill=BONE, width=4)
    draw.line([at((wrist[0], wrist[1])), at((wrist[0] + 1, wrist[1] - 5))], fill=rgb("fff0dc"), width=2)


def bat(pose):
    image = Image.new("RGBA", (WIDE - 2, HIGH - 1))
    draw = ImageDraw.Draw(image)
    tips = {
        "a": [(34, 9), (53, 20), (47, 37), (32, 46), (18, 50)],
        "b": [(33, 24), (53, 38), (44, 50), (30, 55), (18, 54)],
        "c": [(27, 36), (44, 56), (35, 65), (24, 65), (15, 60)],
        "dazed": [(31, 46), (52, 60), (43, 67), (29, 67), (17, 64)],
        "ready": [(36, 5), (53, 12), (50, 33), (35, 45), (19, 50)],
    }[pose]
    low = 8 if pose == "dazed" else 0
    for side in (-1, 1):
        wing(draw, side, tips, (9, 32 + low))
    crystal = drawn({"k": "18142a", "w": "d8fbff", "m": "4cc8f0", "d": "2478c8"}, CRYSTAL, "wmd").resize((28, 24), 0)
    image.alpha_composite(crystal, (41, 3 + low))
    draw.ellipse((40, 27 + low, 69, 62 + low // 2), fill=FUR)  # body
    draw.ellipse((44, 40 + low, 65, 60 + low // 2), fill=LIGHT)
    for y in range(43 + low, 58, 4):
        for x in range(48 + y % 3, 63, 5):
            draw.line((x, y, x + 1, y + 2), fill=FUR)
    for side in (-1, 1):  # ears and feet
        middle = 54.5 + side * 11
        draw.polygon([(middle - 6, 25 + low), (middle + side * 5, 7 + low), (middle + 6, 25 + low)], fill=FUR)
        draw.polygon([(middle - 2, 23 + low), (middle + side * 4, 12 + low), (middle + 3, 23 + low)], fill=WING)
        if pose != "dazed":
            draw.line((54.5 + side * 7, 60, 54.5 + side * 7, 66), fill=DEEP, width=3)
            draw.line((54.5 + side * 7 - 3, 66, 54.5 + side * 7 + 3, 66), fill=rgb("fff0dc"))
    draw.ellipse((37, 18 + low, 72, 45 + low), fill=FUR)  # head
    draw.ellipse((41, 19 + low, 62, 31 + low), fill=LIGHT)
    draw.ellipse((42, 22 + low, 67, 40 + low), fill=FUR)
    if pose == "dazed":
        for side in (-1, 1):  # crosses for eyes
            x = int(54 + side * 8)
            draw.line((x - 3, 36, x + 3, 42), fill=rgb("ffe9a0", SHINES), width=2)
            draw.line((x - 3, 42, x + 3, 36), fill=rgb("ffe9a0", SHINES), width=2)
        draw.line((50, 48, 53, 46, 56, 48, 59, 46), fill=DEEP, width=2)
        return outlined(image)
    red = rgb("ff3b30" if pose != "ready" else "ffe9a0", SHINES)
    for side in (-1, 1):
        x = 54.5 + side * 8.5
        draw.polygon([(x - side * 4, 31), (x + side * 5, 26), (x + side * 4, 32), (x, 34)], fill=red)
    draw.ellipse((52, 32, 57, 36), fill=DEEP)
    if pose == "ready":  # its mouth wide open
        draw.ellipse((44, 36, 65, 56), fill=rgb("18142a"))
        draw.ellipse((48, 47, 61, 56), fill=rgb("c8405a"))
        teeth = [(47, 38, 9), (51, 37, 4), (56, 37, 4), (60, 38, 9)]
    else:
        draw.arc((45, 32, 64, 43), 20, 160, fill=DEEP, width=2)
        teeth = [(48, 42, 5), (59, 42, 5)]
    for x, y, long in teeth:
        draw.polygon([(x, y), (x + 3, y), (x + 1, y + long)], fill=rgb("fff6e8"))
    return outlined(image)


if __name__ == "__main__":
    for pose in ("a", "b", "c", "ready", "dazed"):
        bat(pose).save(ART / "enemies" / f"giant_bat_{pose}.png")
    stone = Image.new("RGBA", (16, 25))
    draw = ImageDraw.Draw(stone)
    draw.polygon([(1, 2), (6, 0), (14, 3), (12, 12), (8, 24), (4, 13)], fill=rgb("7d6b88"))
    draw.polygon([(1, 2), (6, 0), (7, 8), (7, 22), (4, 13)], fill=rgb("a08cab"))
    draw.polygon([(11, 4), (14, 3), (12, 12), (8, 23)], fill=rgb("5f4f6c"))
    outlined(stone).save(ART / "boss" / "stone.png")
