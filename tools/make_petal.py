#!/usr/bin/env python3
"""Draws the placeholder for the golden petals, which daily goals give: a small flower. Once there is a real picture, leave this script
alone and put it over the old one: game/assets/art/goals/petal.png

python3 tools/make_petal.py
"""
from make_goals import ART, drawn

PETAL = (("y", "ffd541"), ("w", "fff6c8"), ("o", "f09a3c"), ("p", "ff9ab0"), ("r", "d85a80"), """
.....kkk.....
....kwwyk....
....kwyyk....
.kkkkyyykkkk.
kwwykyoykyyyk
kwyyyorryyyok
kyyyorpproyok
.kkyorppryok.
...kyorroyk..
..kwyyoyyyk..
..kyyykyyok..
..kyookyook..
...kkk.kkk...""")

if __name__ == "__main__":
    drawn(PETAL).save(ART / "goals/petal.png")
