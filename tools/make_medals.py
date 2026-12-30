#!/usr/bin/env python3
"""Draws the three medals of the lists: gold, silver and bronze."""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).parent.parent / "game/assets/art/medals"
SHAPE = """
.XX......XX.
.XrX....XsX.
.XrrX..XssX.
..XrrXXssX..
..XrrrsssX..
...XXXXXX...
..XllmmmdX..
.XlhhmmmmdX.
.XlhmmmmmdX.
.XlmmmmmmdX.
.XmmmmmmmdX.
.XmmmmmmddX.
..XmmdddeX..
...XXXXXX...
"""
RED = {"X": "#2a1c28", "r": "#d8434f", "s": "#a32c42"}
METALS = [
	{"h": "#fff6c0", "l": "#ffe272", "m": "#f8bc34", "d": "#cc7f1e", "e": "#a85f18"},
	{"h": "#ffffff", "l": "#eef2f8", "m": "#bcc7d8", "d": "#8390a8", "e": "#68748c"},
	{"h": "#ffd9b0", "l": "#f0ad78", "m": "#cd7a48", "d": "#985030", "e": "#7a3c26"},
]

OUT.mkdir(exist_ok=True)
rows = SHAPE.strip().split("\n")
for number, metal in enumerate(METALS, 1):
	picture = Image.new("RGBA", (12, 14))
	for y, row in enumerate(rows):
		for x, sign in enumerate(row):
			if sign != ".":
				colour = {**RED, **metal}[sign]
				picture.putpixel((x, y), tuple(int(colour[i:i + 2], 16) for i in (1, 3, 5)) + (255,))
	picture.save(OUT / f"medal_{number}.png")
