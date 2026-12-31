#!/usr/bin/env python3
"""Puts every icon in the speech bubble: tools/speech/*.png become game/assets/art/visitors/balloon_*.png.

The bubble and the icons are the game's own art, but coin.png is still a placeholder. After changing one of them:
python3 tools/make_balloons.py
"""
import pathlib

from PIL import Image

TOOLS = pathlib.Path(__file__).resolve().parent
OUT = TOOLS.parent / "game/assets/art/visitors"
ICONS = {"new": "mark", "met": "heart", "shop": "coin", "deal": "question", "fire": "fire",
	"wave": "wave", "laugh": "laugh", "cry": "cry", "angry": "angry", "sleep": "sleep", "dance": "dance"}
MIDDLE = (10, 9)  # of the white part of the bubble, in pixels


def main():
    for name, icon in ICONS.items():
        balloon = Image.open(TOOLS / "speech/bubble.png").convert("RGBA")
        picture = Image.open(TOOLS / f"speech/{icon}.png").convert("RGBA")
        balloon.alpha_composite(picture, (MIDDLE[0] - picture.width // 2, MIDDLE[1] - picture.height // 2))
        balloon.save(OUT / f"balloon_{name}.png")


if __name__ == "__main__":
    main()
