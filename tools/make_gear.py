"""The gear on the settings button. Run it from the root of the repository."""
import math

from PIL import Image

SIZE = 16
EDGE = (24, 20, 42, 255)
LIGHT = (216, 221, 234, 255)
SHADE = (149, 160, 189, 255)


def is_gear(x, y):
    dx, dy = x - (SIZE - 1) / 2, y - (SIZE - 1) / 2
    far = math.hypot(dx, dy)
    turn = (math.degrees(math.atan2(dy, dx)) + 22.5) % 45
    return 2.2 < far < 4.9 or 4.8 < far < 7.0 and 11 < turn < 34


gear = Image.new("RGBA", (SIZE, SIZE))
for y in range(SIZE):
    for x in range(SIZE):
        if is_gear(x, y):
            gear.putpixel((x, y), SHADE if y > SIZE / 2 and not is_gear(x, y + 1) else LIGHT)
        elif any(is_gear(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            gear.putpixel((x, y), EDGE)
gear.save("game/assets/art/ui/gear.png")
