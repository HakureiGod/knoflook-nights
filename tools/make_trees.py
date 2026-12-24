#!/usr/bin/env python3
"""Gives the tree other leaves: tools/trees/tree.png becomes game/assets/art/greenwood/tree_*.png.

The trunk stays the same, so a Treant that sleeps looks like one of them. After changing the tree or a colour:
python3 tools/make_trees.py
"""
import pathlib

from PIL import Image

TOOLS = pathlib.Path(__file__).resolve().parent
OUT = TOOLS.parent / "game/assets/art/greenwood"
DRAWN = [(38, 92, 66), (25, 60, 62), (18, 47, 48)]  # the leaves, their shade and the darkest shade
LEAVES = {
    "yew": DRAWN,
    "oak": [(50, 132, 100), (33, 92, 82), (24, 68, 66)],
    "maple": [(140, 65, 42), (98, 42, 40), (70, 30, 36)],
    "willow": [(122, 147, 62), (82, 106, 54), (58, 80, 48)],
    "elder": [(103, 53, 139), (72, 38, 106), (50, 28, 78)],
}


def main():
    tree = Image.open(TOOLS / "trees/tree.png").convert("RGBA")
    for name, leaves in LEAVES.items():
        change = dict(zip(DRAWN, leaves))
        picture = tree.copy()
        for y in range(tree.height):
            for x in range(tree.width):
                dot = tree.getpixel((x, y))
                picture.putpixel((x, y), (*change.get(dot[:3], dot[:3]), dot[3]))
        picture.save(OUT / f"tree_{name}.png")


if __name__ == "__main__":
    main()
