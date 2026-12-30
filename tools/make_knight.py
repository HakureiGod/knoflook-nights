#!/usr/bin/env python3
"""Draws the Knight: the garlic in armour with a helmet, a red plume and a cape. knight_bare.png is without the helmet,
for when he wears a hat. Once there is a real picture, leave this script alone and put it over the old one.

python3 tools/make_knight.py
"""
import pathlib

from PIL import Image

HEROES = pathlib.Path(__file__).resolve().parent.parent / "game/assets/art/heroes"
GARLIC = {"143464": "e", "285cc4": "w", "0c3862": "c", "1b1e30": "o"}  # edge, skin, cheeks, eyes
COLOURS = {
    "e": "5a5060", "w": "f6eedc", "c": "d2bfa4", "o": "2a2430",
    "k": "18142a", "s": "a8b4ca", "l": "e4ebf6", "d": "6c7894",  # the armour: also in data/looks.json
    "r": "dc3c4a", "R": "982440", "g": "f2c230",
}
HELMET = """
......kkkkkkkk....
.....krrrrrrrrkk..
....kkkkkkRRrrrrk.
...kllsssdkkRrrrk.
..kllssssssdkRrrk.
..klsssssssddkRrk.
.kllsssssssdddkRk.
.kgggggggggggggkk.
.kkkkkkkkkkkdddk..
...........kdddk..
...........kdddk..
............kkk..."""
CAPE = """
..kkkk...
..krrrk..
...krrk..
...krrrk.
...krrrk.
...krRrrk
..krrRrrk
..krRrrRk
..krRrkk.
..kkkk..."""
BESIDE = 3  # room for the cape, and as much in front, so the feet stay in the middle
CHEST = 16  # the armour begins at this row


def rgba(letter):
    return tuple(int(COLOURS[letter][i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def put(picture, rows, left, top):
    for y, row in enumerate(rows.strip("\n").split("\n")):
        for x, letter in enumerate(row):
            if letter != ".":
                picture.putpixel((left + x, top + y), rgba(letter))


def main():
    garlic = Image.open(HEROES / "garlic_blue_left.png").convert("RGBA")
    bare = Image.new("RGBA", (garlic.width + 2 * BESIDE, garlic.height))
    put(bare, CAPE, BESIDE + 13, 11)
    for y in range(garlic.height):
        for x in range(garlic.width):
            pixel = garlic.getpixel((x, y))
            if not pixel[3]:
                continue
            letter = GARLIC["%02x%02x%02x" % pixel[:3]]
            if y >= CHEST:
                letter = "k" if letter == "e" else "g" if y == CHEST else "l" if x < 8 else "d" if x > 13 else "s"
            bare.putpixel((BESIDE + x, y), rgba(letter))
    bare.save(HEROES / "knight_bare.png")
    whole = bare.copy()
    for y in range(7):  # the sprout would stick through the helmet
        for x in range(BESIDE + 12, whole.width):
            whole.putpixel((x, y), (0, 0, 0, 0))
    put(whole, HELMET, BESIDE + 2, 0)
    whole.save(HEROES / "knight.png")


if __name__ == "__main__":
    main()
