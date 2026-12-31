#!/usr/bin/env python3
"""Draws the placeholders for what you can say in the village: tools/speech/*.png, which make_balloons.py puts in the
speech bubble. Heart and question are there already. Once there are real pictures, leave this script alone.

python3 tools/make_emotes.py && python3 tools/make_balloons.py
"""
import pathlib

from PIL import Image

OUT = pathlib.Path(__file__).resolve().parent / "speech"
COLOURS = {"k": "2a1a30", "y": "ffd23c", "o": "e09a28", "w": "ffffff", "b": "4fa8f0", "r": "f0503c", "d": "b02828",
	"m": "d04878", "s": "f6c890", "t": "c88858", "z": "5868d8", "p": "9048c0"}
FACE = ["...yyyyyy...", ".yyyyyyyyyy.", ".yyyyyyyyyy.", "yyyyyyyyyyyy", "yyyyyyyyyyyy", "yyyyyyyyyyyy", "yyyyyyyyyyyy", "yyyyyyyyyyyo",
	"yyyyyyyyyyyo", ".yyyyyyyyoo.", ".oyyyyyyooo.", "...oooooo..."]


def face(lines, paint=None):
    """The round face, with these rows over it."""
    whole = [list(row) for row in FACE]
    for y, row in lines.items():
        for x, one in enumerate(row):
            if one != ".":
                whole[y][x] = one
    rows = ["".join(row) for row in whole]
    return [row.replace("y", "r").replace("o", "d") for row in rows] if paint == "red" else rows


PICTURES = {
    "wave": ["....tt.tt...", "...tstsst...", "...tstsstt..", "...tstsstst.", "...tstsstst.", ".tttssssstst",
             "tsstssssssst", ".tsssssssst.", "..tssssssst.", "...tssssst..", "....tssst...", ".....ttt...."],
    "laugh": face({3: "..kk....kk..", 4: ".k..k..k..k.", 6: "..kkkkkkkk..", 7: "..kwwwwwwk..", 8: "...kmmmmk...", 9: "....kkkk...."}),
    "cry": face({3: "..kk....kk..", 4: "..kk....kk..", 5: "..bb....bb..", 6: "..bb....bb..", 7: "..bb.kk.bb..", 8: "..bbk..kbb..", 9: "..bb....bb..", 10: "..bb....bb.."}),
    "angry": face({2: ".kk......kk.", 3: "...kk..kk...", 4: "..kk....kk..", 5: "..kk....kk..", 8: "....kkkk....", 9: "...k....k..."}, "red"),
    "sleep": [".....zzzzzz.", ".........zz.", "........zz..", ".......zz...", "......zz....", ".....zzzzzz.", "zzzz........", "..zz........", ".zz.........", "zzzz........"],
    "dance": ["....pppppp..", "....pppppp..", "....p....p..", "....p....p..", "....p....p..", "....p....p..", ".pppp.pppp..", "pppppppppp..", "pppp.pppp...", ".pp...pp...."],
}


def main():
    for name, rows in PICTURES.items():
        picture = Image.new("RGBA", (max(map(len, rows)), len(rows)))
        for y, row in enumerate(rows):
            for x, one in enumerate(row):
                if one != ".":
                    picture.putpixel((x, y), tuple(int(COLOURS[one][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
        picture.save(OUT / f"{name}.png")


if __name__ == "__main__":
    main()
