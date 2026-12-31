#!/usr/bin/env python3
"""Draws the placeholders for the village: houses, stalls, lanterns and the big fire. Once there are real pictures, leave
this script alone and put them over the old ones in game/assets/art/village/. The middle of the bottom row is where a
thing stands. Pixels that are a little see-through (alpha 200) shine in the dark, like the windows.

python3 tools/make_village.py
"""
import math
import random

from PIL import Image, ImageDraw

from make_goals import ART

OUT = ART / "village"
SHINES = 200
EDGE = "18142a"
FIRES = 4
# The more wood on the fire, the higher (in pixels) and the more colourful, from the outside to the inside.
STAGES = [
    (46, ("d8351c", "ff6a0a", "ffa51f", "ffd23a", "fff3a8")),
    (60, ("d8351c", "ff6a0a", "ffa51f", "ffd23a", "fff3a8")),
    (72, ("8a34b8", "e04a9c", "ff8a3a", "ffd23a", "fff3a8")),
    (84, ("2c4ad0", "3a9cf0", "58d8c8", "c8f07a", "fffbd0")),
    (98, ("e0364a", "ff9a2a", "ffe04a", "5ad86a", "58b8ff")),
]


def rgb(code, alpha=255):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def outlined(picture):
    """A dark line round it."""
    whole = Image.new("RGBA", (picture.width + 2, picture.height + 1))
    whole.paste(picture, (1, 1))
    found = whole.copy()
    for y in range(whole.height):
        for x in range(whole.width):
            if whole.getpixel((x, y))[3] > 0:
                continue
            for side_x, side_y in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                at = (x + side_x, y + side_y)
                if 0 <= at[0] < whole.width and 0 <= at[1] < whole.height and whole.getpixel(at)[3] > 0:
                    found.putpixel((x, y), rgb(EDGE))
                    break
    return found


def window(draw, x, y, wide, high):
    draw.rectangle((x - 1, y - 1, x + wide, y + high), fill=rgb("4a2c1c"))
    draw.rectangle((x, y, x + wide - 1, y + high - 1), fill=rgb("ffc85a", SHINES))
    draw.rectangle((x, y, x + wide - 1, y + 1), fill=rgb("ffe9a0", SHINES))
    draw.line((x + wide // 2, y, x + wide // 2, y + high - 1), fill=rgb("6b4226"))
    draw.line((x, y + high // 2, x + wide - 1, y + high // 2), fill=rgb("6b4226"))
    draw.rectangle((x - 2, y + high + 1, x + wide + 1, y + high + 2), fill=rgb("8a5a34"))


def house(wide, roof_high, wall_high, roof, wall, door, chimney):
    """roof: dark, middle, light. wall: dark, light. chimney: where, from the left."""
    luck = random.Random(wide + chimney)
    top = 7
    picture = Image.new("RGBA", (wide, top + roof_high + wall_high))
    draw = ImageDraw.Draw(picture)
    draw.rectangle((chimney, 0, chimney + 7, top + 10), fill=rgb("7d7688"))
    draw.rectangle((chimney - 1, 0, chimney + 8, 2), fill=rgb("9d96a8"))
    draw.line((chimney + 7, 3, chimney + 7, top + 10), fill=rgb("5a5468"))
    for y in range(5, top + 9, 4):
        draw.line((chimney, y, chimney + 6, y), fill=rgb("5a5468"))
    base = top + roof_high
    # the wall, with beams
    draw.rectangle((4, base - 2, wide - 5, base + wall_high - 1), fill=rgb(wall[1]))
    draw.rectangle((4, base - 2, wide - 5, base + 2), fill=rgb(wall[0]))  # shade of the roof
    beam = rgb("6b4226")
    for x in (4, wide - 7):
        draw.rectangle((x, base, x + 2, base + wall_high - 1), fill=beam)
    draw.rectangle((4, base + wall_high - 4, wide - 5, base + wall_high - 1), fill=rgb("7d7688"))
    for x in range(6, wide - 8, 7):
        draw.line((x + luck.randint(0, 2), base + wall_high - 4, x + 1, base + wall_high - 1), fill=rgb("5a5468"))
    # the roof, wider at the bottom
    for y in range(roof_high):
        inset = round((1.0 - y / (roof_high - 1)) * 9)
        row = y // 5
        for x in range(inset, wide - inset):
            along = (x + (row % 2) * 4) % 8
            colour = roof[1]
            if y % 5 == 4 or (along == 0 and y % 5 > 1):
                colour = roof[0]
            elif y % 5 == 0:
                colour = roof[2]
            if y >= roof_high - 2:
                colour = roof[0]
            picture.putpixel((x, top + y), rgb(colour))
    draw.rectangle((9, top - 1, wide - 10, top + 1), fill=rgb(roof[2]))
    # the door
    middle = wide // 2
    draw.rectangle((middle - 7, base + wall_high - 19, middle + 6, base + wall_high - 1), fill=beam)
    draw.rectangle((middle - 5, base + wall_high - 17, middle + 4, base + wall_high - 1), fill=rgb(door))
    for x in (middle - 2, middle + 1):
        draw.line((x, base + wall_high - 17, x, base + wall_high - 1), fill=rgb("3a2416"))
    draw.point((middle + 3, base + wall_high - 9), fill=rgb("ffd23a"))
    size = 10
    for x in (middle - 9 - size - (wide // 2 - 26) // 2, middle + 8 + (wide // 2 - 26) // 2):
        window(draw, x, base + wall_high - 18, size, 9)
    return outlined(picture)


def stall(cloth, goods):
    """cloth: two colours. goods: colours of what lies on it."""
    wide, high = 44, 38
    picture = Image.new("RGBA", (wide, high))
    draw = ImageDraw.Draw(picture)
    for x in (3, wide - 6):
        draw.rectangle((x, 8, x + 2, high - 1), fill=rgb("6b4226"))
    draw.rectangle((6, 12, wide - 7, 24), fill=rgb("2a2030"))  # it's dark in there
    for y in range(13):
        inset = max(0, 3 - y)
        for x in range(inset, wide - inset):
            stripe = x // 6 % 2
            if y >= 10 and (x % 6 in (0, 5)) and y > 10:
                continue  # its lower side is wavy
            colour = cloth[stripe]
            shade = 0.78 if y >= 9 else 1.0
            picture.putpixel((x, y), tuple(int(part * shade) for part in rgb(colour)[:3]) + (255,))
    draw.rectangle((1, 23, wide - 2, 26), fill=rgb("b07a44"))
    draw.line((1, 23, wide - 2, 23), fill=rgb("cf9a5c"))
    draw.rectangle((3, 27, wide - 4, high - 1), fill=rgb("8a5a34"))
    for x in range(8, wide - 6, 7):
        draw.line((x, 27, x, high - 1), fill=rgb("6b4226"))
    for number, colour in enumerate(goods):
        x = 5 + number * 7
        draw.ellipse((x, 18, x + 5, 23), fill=rgb(colour))
        draw.point((x + 1, 19), fill=rgb("ffffff"))
    draw.rectangle((21, 13, 23, 16), fill=rgb("ffd98a", SHINES))  # a lamp under the cloth
    return outlined(picture)


def lamp():
    picture = Image.new("RGBA", (10, 34))
    draw = ImageDraw.Draw(picture)
    draw.rectangle((4, 11, 5, 33), fill=rgb("4a4458"))
    draw.line((5, 11, 5, 33), fill=rgb("6d6680"))
    draw.rectangle((2, 32, 7, 33), fill=rgb("4a4458"))
    draw.rectangle((1, 1, 8, 2), fill=rgb("6d6680"))
    draw.rectangle((3, 0, 6, 0), fill=rgb("6d6680"))
    draw.rectangle((2, 3, 7, 9), fill=rgb("ffc85a", SHINES))
    draw.rectangle((3, 4, 6, 8), fill=rgb("fff3b8", SHINES))
    draw.rectangle((1, 10, 8, 11), fill=rgb("4a4458"))
    return outlined(picture)


def bench():
    picture = Image.new("RGBA", (30, 10))
    draw = ImageDraw.Draw(picture)
    draw.rectangle((2, 5, 5, 9), fill=rgb("5a3420"))
    draw.rectangle((24, 5, 27, 9), fill=rgb("5a3420"))
    draw.rectangle((0, 1, 29, 6), fill=rgb("8a5a34"))
    draw.line((0, 1, 29, 1), fill=rgb("b07a44"))
    draw.line((3, 4, 14, 4), fill=rgb("6b4226"))
    draw.line((18, 3, 26, 3), fill=rgb("6b4226"))
    return outlined(picture)


def well():
    picture = Image.new("RGBA", (28, 34))
    draw = ImageDraw.Draw(picture)
    for x in (4, 21):
        draw.rectangle((x, 8, x + 2, 24), fill=rgb("6b4226"))
    draw.line((7, 13, 20, 13), fill=rgb("8a5a34"))
    draw.line((13, 14, 13, 18), fill=rgb("d8c8a0"))
    draw.rectangle((11, 18, 15, 21), fill=rgb("a87848"))
    for y in range(9):
        inset = 9 - y
        draw.line((inset, y, 27 - inset, y), fill=rgb("a04a34" if y % 4 != 3 else "7a3428"))
    draw.rectangle((2, 22, 25, 33), fill=rgb("7d7688"))
    draw.rectangle((2, 22, 25, 23), fill=rgb("a8a2b4"))
    for row, y in enumerate(range(24, 34, 4)):
        draw.line((2, y + 3, 25, y + 3), fill=rgb("5a5468"))
        for x in range(5 + row % 2 * 4, 25, 8):
            draw.line((x, y, x, y + 3), fill=rgb("5a5468"))
    return outlined(picture)


def barrel():
    picture = Image.new("RGBA", (13, 15))
    draw = ImageDraw.Draw(picture)
    draw.rounded_rectangle((0, 0, 12, 14), 3, fill=rgb("8a5a34"))
    draw.ellipse((1, 0, 11, 4), fill=rgb("5a3420"))
    for x in (4, 8):
        draw.line((x, 5, x, 14), fill=rgb("6b4226"))
    for y in (6, 11):
        draw.line((0, y, 12, y), fill=rgb("6d6680"))
    return outlined(picture)


def fire(number, tallest, colours):
    """The big fire: a ring of stones, thick logs, and flames that go round in FIRES pictures."""
    wide, high = 44, tallest + 8
    picture = Image.new("RGBA", (wide, high))
    draw = ImageDraw.Draw(picture)
    turn = number / FIRES * math.tau
    middle = (wide - 1) / 2
    draw.ellipse((5, high - 13, wide - 6, high - 2), fill=rgb("3a1c1c"))
    for left, right in (((7, high - 6), (30, high - 15)), ((36, high - 6), (13, high - 15)), ((21, high - 4), (22, high - 16))):
        draw.line((left, right), fill=rgb("5a3420"), width=5)
        draw.line((left[0], left[1] - 1, right[0], right[1] - 1), fill=rgb("8a5a34"), width=1)
    bottom = high - 7
    sizes = ((1.0, 1.0), (0.8, 0.84), (0.6, 0.66), (0.42, 0.47), (0.24, 0.29))
    for colour, (breadth, tall) in zip(colours, sizes):
        for x in range(wide):
            away = (x - middle) / (17.0 * breadth)
            if abs(away) >= 1.0:
                continue
            tongues = 0.13 * math.sin(x * 0.75 + turn) + 0.1 * math.sin(x * 1.35 - turn * 2 + 1.0) + 0.06 * math.sin(x * 0.4 + turn)
            reach = (1.0 - abs(away) ** 1.7) * (0.84 + tongues) * tallest * tall
            for up in range(int(reach)):
                sway = round(math.sin(up * 0.16 - turn) * up * 0.045 * 46 / tallest)
                at = (x + sway, bottom - up)
                if 0 <= at[0] < wide and at[1] >= 0:
                    picture.putpixel(at, rgb(colour))
    for part in range(9):  # the stones in front
        angle = math.pi * part / 8
        x, y = middle - math.cos(angle) * 19, high - 9 + math.sin(angle) * 5
        draw.ellipse((x - 3, y - 2, x + 3, y + 3), fill=rgb("7d7688"), outline=rgb("4a4458"))
        draw.point((x - 1, y - 1), fill=rgb("a8a2b4"))
    return picture


def spark(size):
    picture = Image.new("RGBA", (size, size), rgb("ffd23a" if size > 1 else "ff8a2a"))
    return picture


def log(is_up):
    """It turns over while it flies."""
    picture = Image.new("RGBA", (12, 5))
    draw = ImageDraw.Draw(picture)
    draw.rectangle((0, 0, 11, 4), fill=rgb("6b4226"))
    draw.line((0, 1, 9, 1), fill=rgb("8a5a34"))
    draw.rectangle((9, 0, 11, 4), fill=rgb("d8b080"))
    draw.point((10, 2), fill=rgb("8a5a34"))
    return outlined(picture.rotate(90, expand=True) if is_up else picture)


def board():
    """All the lists hang here."""
    picture = Image.new("RGBA", (46, 38))
    draw = ImageDraw.Draw(picture)
    for x in (4, 38):
        draw.rectangle((x, 6, x + 3, 37), fill=rgb("6b4226"))
        draw.line((x, 6, x, 37), fill=rgb("8a5a34"))
    draw.rectangle((2, 8, 43, 29), fill=rgb("8a5a34"))
    draw.rectangle((4, 10, 41, 27), fill=rgb("5a3420"))
    for y in range(7):
        inset = 18 - y * 3
        draw.line((max(0, inset), y, 45 - max(0, inset), y), fill=rgb("a8443a" if y % 3 else "cf6a52"))
    for x, y, colour in ((6, 12, "f4ecd8"), (18, 11, "ffe9a0"), (30, 13, "f4ecd8")):
        draw.rectangle((x, y, x + 9, y + 12), fill=rgb(colour))
        draw.point((x + 4, y), fill=rgb("d8483c"))
        for line in range(3):
            draw.line((x + 2, y + 3 + line * 3, x + 2, y + 3 + line * 3), fill=rgb(("ffb02e", "8a90a8", "b0703c")[line]))
            draw.line((x + 4, y + 3 + line * 3, x + 7 - line, y + 3 + line * 3), fill=rgb("7a6450"))
    return outlined(picture)


def goal():
    """Two posts with a net."""
    picture = Image.new("RGBA", (52, 26))
    draw = ImageDraw.Draw(picture)
    for x in (0, 49):
        draw.rectangle((x, 0, x + 2, 25), fill=rgb("f4ecd8"))
        draw.line((x + 2, 3, x + 2, 25), fill=rgb("c8bca0"))
    draw.rectangle((0, 0, 51, 2), fill=rgb("f4ecd8"))
    draw.line((0, 2, 51, 2), fill=rgb("c8bca0"))
    whole = outlined(picture)
    for x in range(5, 49):  # the net has no line round it
        for y in range(5, 27):
            whole.putpixel((x, y), rgb("b8c0d4") if (x + y) % 6 == 0 or (x - y) % 6 == 0 else (0, 0, 0, 0))
    return whole


def ball(number):
    """It rolls: the dark patches go round."""
    picture = Image.new("RGBA", (10, 10))
    draw = ImageDraw.Draw(picture)
    draw.ellipse((0, 0, 9, 9), fill=rgb("f4ecd8"))
    patches = [((4, 4), (0, 3), (8, 1), (7, 8)), ((6, 3), (2, 1), (1, 7), (7, 8)), ((4, 1), (1, 4), (8, 5), (4, 8)), ((2, 3), (6, 1), (8, 6), (3, 8))][number]
    for x, y in patches:
        for at in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)):
            if at[0] < 10 and at[1] < 10 and picture.getpixel(at)[3] > 0:
                picture.putpixel(at, rgb("d8483c"))
    whole = Image.new("RGBA", (12, 12))
    whole.paste(outlined(picture))
    for x in range(12):  # also below it
        for y in range(1, 12):
            if whole.getpixel((x, y))[3] == 0 and whole.getpixel((x, y - 1))[3] > 0 and y > 6 and whole.getpixel((x, y - 1)) != rgb(EDGE):
                whole.putpixel((x, y), rgb(EDGE))
    return whole


def shadow():
    picture = Image.new("RGBA", (10, 3))
    ImageDraw.Draw(picture).ellipse((0, 0, 9, 2), fill=rgb("10202a", 255))
    return picture


def hat_stall():
    """Two of its hats lie on the counter: see make_hats.py."""
    picture = stall(("6a4a9c", "ffd23a"), ())
    for x, name in ((4, "beanie"), (25, "tophat")):
        hat = Image.open(ART / f"hats/{name}.png").convert("RGBA")
        picture.alpha_composite(hat, (x, 25 - hat.height))
    return picture


def pedestal():
    """Whoever stands on it is made by the game, out of stone."""
    picture = Image.new("RGBA", (30, 17))
    draw = ImageDraw.Draw(picture)
    draw.rectangle((3, 0, 26, 3), fill=rgb("c8c2d4"))
    draw.rectangle((3, 3, 26, 3), fill=rgb("8d869a"))
    draw.rectangle((5, 4, 24, 12), fill=rgb("9d96a8"))
    draw.rectangle((21, 4, 24, 12), fill=rgb("7d7688"))
    draw.rectangle((1, 13, 28, 16), fill=rgb("a8a2b4"))
    draw.rectangle((1, 16, 28, 16), fill=rgb("6d6680"))
    draw.rectangle((9, 6, 20, 10), fill=rgb("b8862a"))
    draw.rectangle((9, 6, 20, 6), fill=rgb("ffd23a"))
    draw.line((11, 8, 18, 8), fill=rgb("6b4a1a"))
    return outlined(picture)


def main():
    OUT.mkdir(exist_ok=True)
    plaster = ("a89070", "d8c49c")
    wood = ("6b4a30", "96693f")
    stone = ("6a7088", "959db4")
    house(66, 27, 27, ("7a2c28", "a8443a", "cf6a52"), plaster, "7a4a28", 44).save(OUT / "house_red.png")
    house(58, 25, 26, ("26466a", "37658f", "5a90b8"), stone, "8a3a34", 12).save(OUT / "house_blue.png")
    house(74, 30, 28, ("8a6424", "b88a38", "dcb45c"), wood, "3a6a4a", 14).save(OUT / "house_straw.png")
    stall(("d8483c", "f4ecd8"), ("d8483c", "7ab84a", "ffb02e", "d8483c", "f4ecd8")).save(OUT / "stall_red.png")
    hat_stall().save(OUT / "stall_purple.png")
    for name, picture in (("lamp", lamp()), ("bench", bench()), ("well", well()), ("barrel", barrel()), ("board", board()), ("statue", pedestal()), ("log_0", log(False)), ("log_1", log(True)),
            ("goal", goal()), ("ball_shadow", shadow()), *((f"ball_{number}", ball(number)) for number in range(4)),
            ("spark_0", spark(1)), ("spark_1", spark(2))):
        picture.save(OUT / f"{name}.png")
    for stage, (tallest, colours) in enumerate(STAGES):
        for number in range(FIRES):
            fire(number, tallest, colours).save(OUT / (f"fire_{number}.png" if stage == 0 else f"fire_{stage}_{number}.png"))


main()
