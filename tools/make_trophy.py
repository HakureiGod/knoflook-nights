"""The trophy on the button to the lists. Run it from the root of the repository."""
from PIL import Image

COLOURS = {
    "o": (24, 20, 42, 255),
    "g": (255, 213, 65, 255),
    "l": (255, 244, 176, 255),
    "d": (214, 142, 38, 255),
    "b": (122, 82, 56, 255),
    "h": (158, 112, 74, 255),
}
ROWS = [
    "................",
    "...oooooooooo...",
    ".ooolgggggggooo.",
    "oggolggggggdoggo",
    "ogoolggggggdoogo",
    "ogo.olggggdo.ogo",
    "oggoolggggdooggo",
    ".oggolggggdoggo.",
    "..oooolggdoooo..",
    "......oggo......",
    "......ogdo......",
    ".....oogdoo.....",
    "....oggggddo....",
    "...oooooooooo...",
    "...ohhhbbbbbo...",
    "...oooooooooo...",
]

picture = Image.new("RGBA", (16, 16))
for y, row in enumerate(ROWS):
    for x, letter in enumerate(row):
        if letter in COLOURS:
            picture.putpixel((x, y), COLOURS[letter])
picture.save("game/assets/art/ui/trophy.png")
