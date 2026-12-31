#!/usr/bin/env python3
"""Draws the placeholders for the hats that are only for sale in the village. Once there are real pictures, leave this
script alone and put them over the old ones in game/assets/art/hats/: looking to the left, the middle of the bottom row
goes on the head.

python3 tools/make_hats.py && python3 tools/make_village.py
"""
from PIL import Image

from make_goals import ART

OUT = ART / "hats"
EDGE = "18142a"
COLOURS = {"r": "e0483e", "R": "a82c38", "w": "ffffff", "W": "cfd4e4", "g": "7ac84a", "G": "4a9438", "k": "2a1a30", "p": "f08aa0",
	"y": "ffd23c", "Y": "d89a28", "b": "4a9cf0", "B": "2c62b8", "n": "9d6a3c", "s": "b4bccc", "S": "7d869c", "c": "f4ecd8", "C": "d0bc94",
	"d": "3a3450", "D": "2a2440", "l": "5a5278", "o": "ff8a2a", "f": "fff3a8"}
HATS = {
    "beanie": ["......www......", ".....wwwwW.....", "......wWW......", "....rrrrrrr....", "..rrrwrrrwrrR..", ".rrrwrwrwrwrRR.", ".rrrrrrrrrrrRR.",
               "wwwwwwwwwwwwwWW", "wWwWwWwWwWwWwWW"],
    "frog": ["..ggg.....ggg..", ".gwwwg...gwwwg.", ".gwkwg...gwkwg.", ".gwkwgggggwkwG.", "ggggggggggggggG", "gggggggggggggGG", "gpgggggggggggpG", "ggkgggggggggkGG",
             "gggkkkkkkkkkGGG", ".ggggggggggGGG."],
    "propeller": ["rrrrr.y.bbbbb..", ".....yyy.......", "......y........", "....rrybbyy....", "..rrrryybbyyyG.", ".rrrrryybbbyyGG", ".rrrrryybbbyyGG", ".BBBBBBBBBBBBBB",
                  "BBBBBBB........"],
    "viking": ["c.............c", "cc...........cc", "ccC.........Ccc", ".ccC..sss..Ccc.", ".cccsssysssccC.", "..ccssyyyssSC..", "...sssYyYsssS..", "..ssssyyysssSS.",
               "..YyYyYyYyYyYY.", "..ssssssssssSS."],
    "tophat": ["...lddddddddD..", "...lddddddddD..", "...lddddddddD..", "...lddddddddD..", "...lddddddddD..", "...lddddddddD..", "...rrrrrrrrrR..", "...rrrrrrrrrR..",
               "lddddddddddddDD", ".dddddddddddDD."],
    "flame": ["......r........", "......rr....r..", "...r..rr...rr..", "...rr.ror..rr..", "...rrrroor.ror.", "..rrorrooorror.", "..roorooooroor.", ".rroooooyoooorr",
              ".rooyooyyyooyor", ".rooyyyyfyyyyor", "..ooyyffffyyoo.", "...oyfffffyyo.."],
}


def main():
    for name, rows in HATS.items():
        picture = Image.new("RGBA", (17, len(rows) + 2))
        filled = {(x + 1, y + 1): one for y, row in enumerate(rows) for x, one in enumerate(row) if one != "."}
        for x, y in filled:
            for side in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                picture.putpixel((x + side[0], y + side[1]), tuple(int(EDGE[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
        for at, one in filled.items():
            picture.putpixel(at, tuple(int(COLOURS[one][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
        picture.save(OUT / f"{name}.png")


if __name__ == "__main__":
    main()
