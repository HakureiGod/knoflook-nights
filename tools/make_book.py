#!/usr/bin/env python3
"""Draws the placeholders for the recipe book by the campfire, open on its stump. Once there are real pictures, leave
this script alone and put them over the old ones: game/assets/art/recipes/{book,book_gold}.png

python3 tools/make_book.py
"""
from make_goals import ART, drawn

BOOK = """
...kkkkk...kkkkk...
.kkpppppk.kpppppkk.
kckppppppkppppppkck
kckpiiipsksiiippkck
kckppppppkppppppkck
kckpiipps.siiiipkck
kckppppppkppppppkck
kcckkkkkkkkkkkkkcck
kccccccccccccccccck
.kkkkkkkkkkkkkkkkk."""
PAPER = (("p", "f4e6c4"), ("s", "c8b088"), ("i", "8a6a48"))


def main():
    (ART / "recipes").mkdir(exist_ok=True)
    for name, cover in (("book", "a8432c"), ("book_gold", "f2c230")):
        drawn((*PAPER, ("c", cover), BOOK.replace("s.s", "sks"))).save(ART / f"recipes/{name}.png")


if __name__ == "__main__":
    main()
