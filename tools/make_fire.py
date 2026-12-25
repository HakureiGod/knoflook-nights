#!/usr/bin/env python3
"""Prepares the pictures for Nora and her fire.

From the sprites of ProjectKnoflook (pass its Assets/Sprites folder): Nora standing and running, cut into single
pictures with her feet in the middle, and the fireball in the directions it can fly.
Drawn here, as placeholders: the explosion (weapons/blast_*), the Phoenix (weapons/phoenix_*) and the two icons. Put
real pictures over those, and leave this script alone afterwards.

python3 tools/make_fire.py path/to/Assets/Sprites
"""
import math
import pathlib
import random
import sys

from PIL import Image, ImageDraw

ART = pathlib.Path(__file__).resolve().parent.parent / "game/assets/art"
RED, DEEP, ORANGE, GOLD, PALE = "d8351c", "ff6a0a", "ffa51f", "ffd23a", "fff3a8"
EDGE = "5a1622"
# name of the sheet, name of the pictures, frames, and which column of a frame is above her feet
NORA = [("Nora_idle_left", "still_left", 4, 11), ("Nora_idle_right", "still_right", 4, 24),
    ("Nora_walking_left", "run_left", 4, 14), ("Nora_walking_right", "run_right", 4, 29)]
FIREBALL = [(0, 13), (13, 13), (29, 7), (40, 11)]  # left side and width
TURNS = 4  # directions in a quarter turn


def rgba(colour, alpha=255):
    return tuple(int(colour[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def nora(sprites):
    (ART / "heroes/nora").mkdir(exist_ok=True)
    for sheet, name, frames, middle in NORA:
        whole = Image.open(sprites / f"Characters/Nora/{sheet}.png").convert("RGBA")
        whole = whole.crop((0, 0, whole.width, whole.getbbox()[3]))
        wide = whole.width // frames
        half = max(middle, wide - middle)
        for number in range(frames):
            picture = Image.new("RGBA", (half * 2, whole.height))
            picture.paste(whole.crop((number * wide, 0, (number + 1) * wide, whole.height)), (half - middle, 0))
            picture.save(ART / f"heroes/nora/{name}_{number}.png")


def turned(picture, degrees):
    """Turned clockwise, with hard pixels."""
    big = picture.resize((picture.width * 8, picture.height * 8), Image.NEAREST).rotate(-degrees, Image.NEAREST)
    return big.resize(picture.size, Image.NEAREST)


def fireball(sprites):
    whole = Image.open(sprites / "Projectile/faaierboll.png").convert("RGBA")
    parts = []
    for left, wide in FIREBALL:
        part = whole.crop((left, 0, left + wide, whole.height))
        parts.append(part.crop(part.getbbox()))
    side = max(part.height for part in parts) + 3
    for number, part in enumerate(parts):
        square = Image.new("RGBA", (side, side))
        square.paste(part, ((side - part.width) // 2, (side - part.height) // 2))
        for turn in range(TURNS):  # it points up in the sheet; 0 is to the right
            turned(square, 90 + 90 * turn / TURNS).save(ART / f"weapons/fireball_{number}_{turn}.png")
    small = parts[3].crop((0, 0, parts[3].width, 19))
    icon = Image.new("RGBA", (24, 24))
    icon.paste(small, ((24 - small.width) // 2, 2))
    icon = turned(icon, 45)
    icon.crop(icon.getbbox()).save(ART / "icons/fireball.png")


def blast(side, name):
    """A ball of fire that grows, breaks up and is gone."""
    luck = random.Random(3)
    puffs = [(luck.uniform(0, math.tau), luck.uniform(0.35, 0.8), luck.uniform(0.28, 0.42)) for _ in range(13)]
    reach = side / 2 - 1
    for number, (out, size, colours) in enumerate([
            (0.35, 1.0, (ORANGE, GOLD, PALE)), (0.75, 1.15, (DEEP, GOLD, PALE)), (1.0, 1.0, (DEEP, ORANGE, GOLD)),
            (1.1, 0.72, (RED, DEEP, ORANGE)), (1.18, 0.4, (RED, RED, DEEP))]):
        picture = Image.new("RGBA", (side, side))
        draw = ImageDraw.Draw(picture)
        for layer, colour in enumerate(colours):
            for angle, away, radius in puffs:
                x = side / 2 + math.cos(angle) * away * out * reach * 0.75
                y = side / 2 + math.sin(angle) * away * out * reach * 0.75
                r = radius * size * reach * (1.0 - 0.3 * layer)
                draw.ellipse((x - r, y - r, x + r, y + r), fill=rgba(colour))
        if number >= 3:  # holes from the middle
            r = reach * (0.42 if number == 3 else 0.72)
            draw.ellipse((side / 2 - r, side / 2 - r, side / 2 + r, side / 2 + r), fill=(0, 0, 0, 0))
        picture.save(ART / f"weapons/{name}_{number}.png")


def outlined(picture):
    whole = Image.new("RGBA", (picture.width + 2, picture.height + 2))
    for y in range(picture.height):
        for x in range(picture.width):
            if picture.getpixel((x, y))[3]:
                for dx, dy in ((0, 1), (2, 1), (1, 0), (1, 2)):
                    whole.putpixel((x + dx, y + dy), rgba(EDGE))
    whole.alpha_composite(picture, (1, 1))
    return whole


def wing(draw, root, tip, spread, colours):
    """Three long feathers from the shoulder, light near the body."""
    (x, y), (tx, ty) = root, tip
    dx, dy = spread
    for colour, part in zip(colours, (1.0, 0.72, 0.45)):
        points = [(x - 3, y)]
        for number in range(4):
            along = 1.0 - number * 0.17
            points.append((x + (tx - x) * part * along + dx * number * part, y + (ty - y) * part * along + dy * number * part))
            points.append((x + (tx - x) * part * (along - 0.2) + dx * (number + 0.4) * part,
                y + (ty - y) * part * (along - 0.2) + dy * (number + 0.4) * part))
        points.append((x + 5, y + 1))
        draw.polygon(points, fill=rgba(colour))


def phoenix():
    # wing tip and how the feathers spread, for every picture; the last one is the dive
    for name, tip, spread, bob in [("0", (22, 0), (3.2, 0.6), 1), ("1", (29, 8), (0.8, 2.2), 0),
            ("2", (22, 32), (2.4, -1.4), -1), ("dive", (34, 6), (-0.6, 1.6), 0)]:
        picture = Image.new("RGBA", (42, 34))
        draw = ImageDraw.Draw(picture)
        y = 15 + bob
        wing(draw, (12, y), (tip[0] - 4, tip[1]), spread, (EDGE, RED, RED))
        for number, (end, colour) in enumerate([((41, y + 9), RED), ((40, y + 4), DEEP), ((37, y + 1), GOLD), ((36, y + 7), ORANGE)]):
            draw.line([(20, y + 1), (28, y + 1 + number % 2 * 2), end], fill=rgba(colour), width=2)
        draw.ellipse((7, y - 3, 23, y + 4), fill=rgba(DEEP))
        draw.ellipse((7, y - 1, 18, y + 4), fill=rgba(ORANGE))
        draw.ellipse((8, y + 1, 15, y + 4), fill=rgba(GOLD))
        draw.polygon([(8, y - 9), (12, y - 12), (11, y - 8), (15, y - 10), (12, y - 5)], fill=rgba(RED))
        draw.ellipse((4, y - 8, 11, y), fill=rgba(ORANGE))
        draw.rectangle((5, y - 7, 8, y - 4), fill=rgba(GOLD))
        draw.polygon([(4, y - 5), (0, y - 3), (4, y - 2)], fill=rgba(PALE))
        draw.rectangle((6, y - 5, 6, y - 4), fill=rgba("2a0f18"))
        wing(draw, (14, y), tip, spread, (DEEP, ORANGE, GOLD))
        outlined(picture).save(ART / f"weapons/phoenix_{name}.png")
    icon = Image.new("RGBA", (32, 32))
    icon.paste(Image.open(ART / "weapons/phoenix_0.png").crop((0, 0, 32, 28)), (0, 4))
    icon.save(ART / "icons/phoenix.png")


if __name__ == "__main__":
    nora(pathlib.Path(sys.argv[1]))
    fireball(pathlib.Path(sys.argv[1]))
    blast(40, "blast_small")
    blast(56, "blast_big")
    phoenix()
