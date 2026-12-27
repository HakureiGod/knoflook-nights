#!/usr/bin/env python3
"""Draws the placeholders for the mail: an envelope with a seal, and an open one. Once there are real pictures, leave
this script alone and put them over the old ones: game/assets/art/mail/{letter,letter_open}.png

python3 tools/make_mail.py
"""
from make_goals import ART, drawn

COLOURS = (("w", "fff6dc"), ("p", "ecdcb4"), ("d", "c4a878"), ("r", "e8412f"), ("s", "a8241c"), ("i", "8a7860"))
LETTER = COLOURS + ("""
kkkkkkkkkkkkkkkk
kpwwwwwwwwwwwwpk
kdpwwwwwwwwwwpdk
kwdpwwwwwwwwpdwk
kwwdpwwwwwwpdwwk
kwwwdpwrrwpdwwwk
kwwwwdrrrrdwwwwk
kwwwwprrrspwwwwk
kwwwpdwssswdpwwk
kwwpdwwwwwwdpwpk
kppdwwwwwwwwdppk
kkkkkkkkkkkkkkkk""",)
OPEN = COLOURS + ("""
..kkkkkkkkkkkk..
..kwwwwwwwwwwk..
..kwiiiiiiiiwk..
.kkwwwwwwwwwwkk.
kdkwiiiiiiiwwkdk
kddkwwwwwwwwkddk
kwddkkwwwwkkddwk
kwwwddkkkkddwwwk
kwwwwwddddwwwwwk
kwwwwdwwwwdwwwwk
kwwpdwwwwwwdpwwk
kppdwwwwwwwwdppk
kkkkkkkkkkkkkkkk""",)

if __name__ == "__main__":
    (ART / "mail").mkdir(exist_ok=True)
    drawn(LETTER).save(ART / "mail/letter.png")
    drawn(OPEN).save(ART / "mail/letter_open.png")
