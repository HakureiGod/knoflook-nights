#!/usr/bin/env python3
"""Makes the placeholders for the enemies of the Old Mine, their webs, and the mine carts. Some are other enemies in
another colour. Once there are real pictures, leave this script alone and put them over the old ones in
game/assets/art/enemies/ and game/assets/art/mine/. Pixels that are a little see-through (alpha 200) shine in the dark.

python3 tools/make_mine_enemies.py
"""
import math

from PIL import Image, ImageDraw

from make_goals import ART
from make_mine import CRYSTAL, MINE, SHINES, drawn, rgb

ENEMIES = ART / "enemies"
DARK = rgb("18142a")


def recoloured(name, colours, shining=""):
    """colours: old to new. shining: the new ones that shine."""
    image = Image.open(ENEMIES / f"{name}.png").convert("RGBA")
    for x in range(image.width):
        for y in range(image.height):
            old = image.getpixel((x, y))
            code = "%02x%02x%02x" % old[:3]
            if old[3] and code in colours:
                new = colours[code]
                image.putpixel((x, y), rgb(new, SHINES if new in shining else 255))
    return image


def outlined(image):
    """A dark line round it; the picture gets one pixel larger on every side but the bottom."""
    big = Image.new("RGBA", (image.width + 2, image.height + 1))
    big.paste(image, (1, 1))
    out = big.copy()
    for x in range(big.width):
        for y in range(big.height):
            if big.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < big.width and 0 <= y + dy < big.height and big.getpixel((x + dx, y + dy))[3]
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), DARK)
    return out


def rock_slimes():
    stone = {"285cc4": "7a6a86", "249fde": "a896b0", "143464": "2b2338", "a7cadc": "e2d8ea"}
    for pose in ("ground", "jump", "fall"):
        recoloured(f"slime_blue_{pose}", stone).save(ENEMIES / f"rock_small_{pose}.png")
    big = {"00aaa5": "7a6a86", "78fae6": "a896b0", "0a2a33": "1f192b", "0f4a4c": "3a3049", "3b768f": "ffd35c", "ffffff": "d8cce2"}
    crystal = drawn({"k": "18142a", "w": "d8fbff", "m": "4cc8f0", "d": "2478c8"}, CRYSTAL, "wmd")
    for pose in "ab":
        slime = recoloured(f"slime_green_{pose}", big, "ffd35c")
        draw = ImageDraw.Draw(slime)
        draw.line([(20, 4), (22, 7), (21, 10), (24, 13)], fill=rgb("3a3049"))  # cracks
        draw.line([(6, 14), (8, 12), (8, 9)], fill=rgb("3a3049"))
        whole = Image.new("RGBA", (slime.width, slime.height + 7))
        top = 1 if pose == "a" else 0
        whole.alpha_composite(crystal, (9, top))
        whole.alpha_composite(slime, (0, 7))
        whole.save(ENEMIES / f"rock_slime_{pose}.png")


def crystal_bats():
    blue = {"8a4a94": "3aa6d8", "68386c": "2470b0", "48214b": "1c4a86"}
    for pose in "abc":
        recoloured(f"bat_diver_{pose}", blue).save(ENEMIES / f"crystal_bat_{pose}.png")
    bright = {"b55088": "c8fbff", "8a4a94": "7ce8ff", "68386c": "ffffff", "ff3b30": "ff3b30", "000000": "2478c8"}
    recoloured("bat_diver_ready", bright, "c8fbff 7ce8ff ffffff ff3b30 2478c8").save(ENEMIES / "crystal_bat_ready.png")


def ghost():
    pale = {"b55088": "8fc4d8", "68386c": "5a8fb0", "48214b": "3f6a90", "000000": "24405e", "ffffff": "f0ffff",
        "c0cbdc": "b8dce8", "8b9bb4": "8fc4d8"}
    body = recoloured("ghoul", pale, "8fc4d8 5a8fb0 f0ffff b8dce8")
    whole = Image.new("RGBA", (body.width + 2, body.height + 4))
    whole.paste(body, (1, 4))
    draw = ImageDraw.Draw(whole)
    draw.ellipse((3, 0, 19, 15), fill=DARK)  # the helmet
    draw.ellipse((4, 1, 18, 14), fill=rgb("e0a030"))
    draw.ellipse((5, 2, 12, 8), fill=rgb("ffcf5a"))
    for y in range(8, 16):  # his face
        for x in range(whole.width):
            whole.putpixel((x, y), body.getpixel((x - 1, y - 4)) if 0 < x <= body.width else (0, 0, 0, 0))
    draw.rectangle((1, 7, 21, 9), fill=DARK)
    draw.rectangle((2, 8, 20, 8), fill=rgb("ffcf5a"))
    draw.ellipse((8, 1, 14, 7), fill=DARK)  # and its lamp
    draw.ellipse((9, 2, 13, 6), fill=rgb("fff6c8", SHINES))
    whole.save(ENEMIES / "ghost_miner.png")


def moles():
    fur, light, dark, pink = rgb("86604e"), rgb("b08468"), rgb("4a3234"), rgb("f0a0a0")
    for pose, shift in (("a", 0), ("b", 1)):
        image = Image.new("RGBA", (24, 21))
        draw = ImageDraw.Draw(image)
        draw.ellipse((3, 1 + shift, 20, 22), fill=fur)
        draw.ellipse((5, 2 + shift, 13, 11 + shift), fill=light)
        draw.ellipse((6, 4 + shift, 15, 15 + shift), fill=fur)
        draw.ellipse((6, 13 + shift, 17, 23), fill=light)  # belly
        draw.ellipse((8, 7 + shift, 15, 12 + shift), fill=pink)  # nose
        draw.rectangle((9, 8 + shift, 10, 9 + shift), fill=rgb("ffe0e0"))
        for x in (6, 16):
            draw.rectangle((x, 5 + shift, x + 1, 6 + shift), fill=DARK)
        draw.rectangle((10, 13 + shift, 11, 14 + shift), fill=rgb("ffffff"))  # teeth
        draw.rectangle((12, 13 + shift, 13, 14 + shift), fill=rgb("e8dce0"))
        for side, up in ((0, shift), (18, 1 - shift)):  # claws
            top = 9 + up * 2
            draw.ellipse((side, top, side + 5, top + 5), fill=pink)
            for claw in (0, 2, 4):
                draw.line((side + claw, top - 2, side + claw, top), fill=rgb("fff6e0"))
        outlined(image).save(ENEMIES / f"mole_{pose}.png")


def spiders():
    leg, body, light = rgb("a878c8"), rgb("7a4a9c"), rgb("b98ad4")
    for pose, move in (("a", 0), ("b", 2)):
        image = Image.new("RGBA", (30, 17))
        draw = ImageDraw.Draw(image)
        for side in (-1, 1):
            for number, (knee, foot, low) in enumerate(((6, 9, 16), (9, 13, 14), (9, 14, 10), (6, 11, 6))):
                step = move if (number + (side > 0)) % 2 else 0
                knee_at = (14.5 + side * knee, max(1, low - 9 - step))
                draw.line([(14.5 + side * 3, 9), knee_at, (14.5 + side * foot, low - step)], fill=leg, width=1)
                draw.point(knee_at, fill=light)
        draw.ellipse((8, 1, 21, 12), fill=body)
        draw.ellipse((10, 2, 16, 6), fill=light)
        draw.polygon([(14, 3), (17, 3), (15, 7), (17, 10), (14, 10), (16, 7)], fill=rgb("ff5a4a", SHINES))
        draw.ellipse((10, 8, 19, 15), fill=body)
        for x, y in ((11, 11), (13, 10), (16, 10), (18, 11)):
            draw.rectangle((x, y, x, y + 1), fill=rgb("ffe066", SHINES))
        outlined(image).save(ENEMIES / f"spider_{pose}.png")


def web():
    size = 40
    image = Image.new("RGBA", (size, size))
    draw = ImageDraw.Draw(image)
    middle = 19.5
    ends = []
    for number in range(8):
        turn = math.tau * number / 8 + 0.2
        long = 19 if number % 2 else 16
        ends.append((turn, long))
        draw.line((middle, middle, middle + math.cos(turn) * long, middle + math.sin(turn) * long), fill=rgb("cfc8dc"))
    for part in (0.32, 0.6, 0.88):
        for number in range(8):
            a, b = ends[number], ends[(number + 1) % 8]
            half = a[0] + math.tau / 16
            points = [(middle + math.cos(t) * r * part, middle + math.sin(t) * r * part)
                for t, r in (a, (half, (a[1] + b[1]) * 0.42), b)]
            draw.line(points, fill=rgb("f2eefa" if part < 0.8 else "b4acc6"))
    image.save(MINE / "web.png")


def rails():
    image = Image.new("RGBA", (16, 20))  # one metre of it, from left to right
    draw = ImageDraw.Draw(image)
    for x in (1, 9):
        draw.rectangle((x, 0, x + 4, 19), fill=rgb("2b2028"))
        draw.rectangle((x + 1, 1, x + 3, 18), fill=rgb("7a5236"))
        draw.line((x + 1, 1, x + 1, 18), fill=rgb("9a6a44"))
    for y in (3, 14):
        draw.rectangle((0, y - 1, 15, y + 2), fill=rgb("2b2830"))
        draw.line((0, y, 15, y), fill=rgb("cfd2dc"))
        draw.line((0, y + 1, 15, y + 1), fill=rgb("8c90a0"))
    image.save(MINE / "rail.png")
    glow = Image.new("RGBA", (16, 20))  # what lies over it when a cart is near
    draw = ImageDraw.Draw(glow)
    for y in (3, 14):
        draw.line((0, y - 1, 15, y - 1), fill=rgb("ff7a30"))
        draw.line((0, y, 15, y), fill=rgb("fff0b0"))
        draw.line((0, y + 1, 15, y + 1), fill=rgb("ffb040"))
    glow.save(MINE / "rail_hot.png")
    light = Image.new("RGBA", (56, 56))  # on the floor, below a crystal bat that is about to dive
    for x in range(56):
        for y in range(56):
            away = math.hypot(x - 27.5, y - 27.5) / 28
            if away < 0.45 or (away < 1 and (x + y) % 2 == 0 and (away < 0.75 or x % 2 == 0)):
                light.putpixel((x, y), rgb("4cc8f0"))
    light.save(MINE / "glow.png")
    spot = Image.new("RGBA", (30, 30))  # where a mole comes up
    draw = ImageDraw.Draw(spot)
    draw.ellipse((0, 0, 29, 29), fill=rgb("ff6a5a"))
    draw.ellipse((2, 2, 27, 27), fill=rgb("c02a28"))
    spot.save(MINE / "danger.png")


def ore(draw, left, right, y):
    for number, x in enumerate(range(left, right - 3, 5)):
        up = (2, 4, 3, 5, 3)[number % 5]
        draw.ellipse((x, y - up, x + 7, y + 5), fill=rgb(("5f4f6c", "7d6b88", "4a3d58")[number % 3]))
        if number % 2:
            draw.rectangle((x + 2, y - up + 1, x + 4, y - up + 3), fill=rgb("ffd35c", SHINES))


def carts():
    wood, light, dark, iron = rgb("744a2a"), rgb("9a6a40"), rgb("553420"), rgb("9aa0b0")
    side = Image.new("RGBA", (36, 26))
    draw = ImageDraw.Draw(side)
    ore(draw, 3, 32, 6)
    draw.polygon([(0, 7), (35, 7), (31, 21), (4, 21)], fill=wood)
    for y in (11, 16):
        draw.line((2, y, 33, y), fill=dark)
    draw.rectangle((0, 7, 35, 8), fill=iron)
    draw.line((0, 9, 35, 9), fill=rgb("5a5f70"))
    draw.line((2, 10, 32, 10), fill=light)
    for x in (9, 25):
        draw.line((x, 8, x, 21), fill=iron)
    for x in (6, 22):
        draw.ellipse((x, 18, x + 7, 25), fill=rgb("5a5f70"))
        draw.ellipse((x + 2, 20, x + 5, 23), fill=iron)
    draw.rectangle((31, 9, 35, 14), fill=DARK)  # the lamp in front
    draw.rectangle((32, 10, 35, 13), fill=rgb("fff6c8", SHINES))
    right = outlined(side)
    right.save(MINE / "cart_right.png")
    right.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(MINE / "cart_left.png")
    for name in ("down", "up"):
        front = Image.new("RGBA", (26, 28))
        draw = ImageDraw.Draw(front)
        ore(draw, 2, 24, 6)
        draw.polygon([(0, 7), (25, 7), (22, 23), (3, 23)], fill=wood)
        for y in (12, 18):
            draw.line((2, y, 23, y), fill=dark)
        draw.rectangle((0, 7, 25, 8), fill=iron)
        draw.line((0, 9, 25, 9), fill=rgb("5a5f70"))
        for x in (4, 18):
            draw.rectangle((x, 22, x + 3, 27), fill=rgb("5a5f70"))
        if name == "down":
            draw.ellipse((8, 11, 17, 20), fill=DARK)
            draw.ellipse((9, 12, 16, 19), fill=rgb("ffd35c", SHINES))
            draw.ellipse((11, 14, 14, 17), fill=rgb("fff6c8", SHINES))
        outlined(front).save(MINE / f"cart_{name}.png")
    post = Image.new("RGBA", (6, 30))  # beside the hole in the rock
    draw = ImageDraw.Draw(post)
    draw.rectangle((0, 0, 5, 29), fill=DARK)
    draw.rectangle((1, 1, 4, 29), fill=wood)
    draw.line((1, 1, 1, 29), fill=light)
    draw.rectangle((1, 4, 4, 7), fill=rgb("e05030"))
    draw.rectangle((1, 5, 4, 6), fill=rgb("fff0e0"))
    post.save(MINE / "rail_post.png")


if __name__ == "__main__":
    rock_slimes()
    crystal_bats()
    ghost()
    moles()
    spiders()
    web()
    rails()
    carts()
