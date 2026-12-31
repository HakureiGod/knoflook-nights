#!/usr/bin/env python3
"""Makes the game's simple sounds as WAV files in game/assets/audio. Needs only Python itself.

Replace any file there with your own sound of the same name; run this again only to get these back."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 32000
FOLDER = Path(__file__).resolve().parent.parent / "game/assets/audio"


def note(steps):
    """The pitch of a note, in half steps above middle C."""
    return 261.63 * 2 ** (steps / 12)


def tone(out, start, seconds, pitch, loud, to_pitch=None, attack=0.004, shape="soft"):
    """Adds one tone that fades away. to_pitch: glides there."""
    phase = 0.0
    for i in range(int(seconds * RATE)):
        at = int(start * RATE) + i
        if at >= len(out):
            break
        part = i / (seconds * RATE)
        phase += (pitch + ((to_pitch or pitch) - pitch) * part) / RATE
        turn = 2 * math.pi * phase
        value = math.sin(turn)
        if shape == "bell":
            value = 0.7 * value + 0.25 * math.sin(2 * turn) * (1 - part) + 0.15 * math.sin(3.01 * turn) * (1 - part) ** 3
        elif shape == "retro":  # a rounded square wave
            value = math.tanh(2.5 * value) * 0.6
        fade = min(1.0, i / (attack * RATE)) * (1 - part) ** 2
        out[at] += value * fade * loud


def hiss(out, start, seconds, loud, smooth_from, smooth_to, swell=False):
    """Adds soft noise. smooth: 0 is sharp, near 1 is dull."""
    luck = random.Random(4)
    kept = 0.0
    for i in range(int(seconds * RATE)):
        at = int(start * RATE) + i
        if at >= len(out):
            break
        part = i / (seconds * RATE)
        smooth = smooth_from + (smooth_to - smooth_from) * part
        kept = kept * smooth + luck.uniform(-1, 1) * (1 - smooth)
        out[at] += kept * loud * (math.sin(math.pi * part) if swell else (1 - part) ** 2)


def save(name, out, peak):
    most = max(abs(value) for value in out)
    data = b"".join(struct.pack("<h", int(value / most * peak * 32767)) for value in out)
    with wave.open(str(FOLDER / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def main():
    FOLDER.mkdir(parents=True, exist_ok=True)

    clove = silence(0.11)
    tone(clove, 0, 0.11, note(12), 1.0, to_pitch=note(15), attack=0.002)
    save("clove", clove, 0.35)

    level = silence(0.7)  # a rising run of notes, with air under it
    for number, steps in enumerate([0, 4, 7, 12, 16]):
        tone(level, number * 0.075, 0.32, note(steps), 0.8, shape="retro")
        tone(level, number * 0.075, 0.35, note(steps + 12), 0.4, shape="bell")
    hiss(level, 0, 0.6, 1.2, 0.97, 0.75, swell=True)
    save("level_up", level, 0.55)

    card = silence(0.08)
    hiss(card, 0, 0.07, 1.0, 0.5, 0.9)
    tone(card, 0, 0.05, note(5), 0.35, to_pitch=note(-2))
    save("card", card, 0.35)

    choose = silence(0.95)  # a warm chord
    for number, steps in enumerate([0, 7, 12, 16, 19]):
        tone(choose, number * 0.022, 0.9, note(steps), 0.6, shape="bell")
    save("choose", choose, 0.6)

    power = silence(0.5)  # the new strength lands in the hero
    tone(power, 0, 0.4, note(-5), 1.0, to_pitch=note(-22), attack=0.003)
    hiss(power, 0, 0.35, 1.5, 0.8, 0.97)
    tone(power, 0.02, 0.45, note(24), 0.18, shape="bell")
    save("power", power, 0.6)

    land = silence(0.1)  # a pickaxe in the ground
    tone(land, 0, 0.09, note(-8), 1.0, to_pitch=note(-20), attack=0.001)
    hiss(land, 0, 0.05, 0.8, 0.4, 0.9)
    save("land", land, 0.3)

    hurt = silence(0.18)
    tone(hurt, 0, 0.17, note(-3), 1.0, to_pitch=note(-15), attack=0.001, shape="retro")
    hiss(hurt, 0, 0.08, 0.8, 0.3, 0.9)
    save("hurt", hurt, 0.5)

    fall = silence(1.1)  # a run of notes going down, slower and slower
    for steps, start in ((12, 0.0), (8, 0.12), (5, 0.26), (0, 0.44)):
        tone(fall, start, 0.6, note(steps), 0.8, shape="retro")
        tone(fall, start, 0.6, note(steps - 12), 0.5)
    save("fall", fall, 0.55)

    swing = silence(0.16)
    hiss(swing, 0, 0.16, 1.0, 0.75, 0.4, swell=True)
    save("swing", swing, 0.22)

    pan = silence(0.4)  # a small gong
    hiss(pan, 0, 0.09, 0.5, 0.6, 0.3, swell=True)
    for pitch, loud, seconds in ((note(4), 1.0, 0.3), (note(4) * 2.76, 0.5, 0.18), (note(4) * 5.4, 0.25, 0.08)):
        tone(pan, 0.03, seconds, pitch, loud, attack=0.001)
    save("pan", pan, 0.35)

    cut = silence(0.14)
    hiss(cut, 0, 0.09, 1.0, 0.9, 0.5, swell=True)
    tone(cut, 0.03, 0.09, note(38), 0.25, to_pitch=note(45), attack=0.002)
    save("cut", cut, 0.2)

    stab = silence(0.16)
    hiss(stab, 0, 0.07, 0.9, 0.5, 0.2, swell=True)
    tone(stab, 0.05, 0.09, note(17), 0.6, to_pitch=note(8), attack=0.001)
    save("stab", stab, 0.26)

    smash = silence(0.3)
    tone(smash, 0, 0.24, note(-12), 1.0, to_pitch=note(-26), attack=0.001)
    hiss(smash, 0, 0.12, 0.8, 0.3, 0.05)
    save("smash", smash, 0.4)

    shield = silence(0.4)
    tone(shield, 0, 0.36, note(26), 0.8, attack=0.001, shape="bell")
    tone(shield, 0, 0.3, note(33), 0.4, attack=0.001, shape="bell")
    hiss(shield, 0, 0.03, 0.8, 0.9, 0.6)
    save("shield", shield, 0.4)

    clank = silence(0.12)  # a knight walks by, softly
    tone(clank, 0, 0.1, note(19), 0.6, attack=0.001, shape="bell")
    tone(clank, 0.012, 0.08, note(19) * 2.76, 0.3, attack=0.001)
    hiss(clank, 0, 0.04, 0.6, 0.5, 0.8)
    save("clank", clank, 0.07)

    ready = silence(0.16)
    tone(ready, 0, 0.14, note(38), 0.5, attack=0.004, shape="bell")
    save("ready", ready, 0.1)

    freeze = silence(0.34)
    for number, step in enumerate((31, 36, 43)):
        tone(freeze, number * 0.03, 0.26, note(step), 0.5, attack=0.001, shape="bell")
    hiss(freeze, 0, 0.09, 0.7, 0.9, 0.4)
    save("freeze", freeze, 0.2)

    blizzard = silence(1.0)
    for number in range(4):
        hiss(blizzard, number * 0.18, 0.4, 0.5, 0.3 + 0.15 * (number % 2), 0.5)
        tone(blizzard, number * 0.16, 0.3, note(24 + 5 * (number % 3)), 0.14, to_pitch=note(29), attack=0.05)
    save("blizzard", blizzard, 0.2)

    whirl = silence(0.3)
    for number in range(3):
        hiss(whirl, number * 0.09, 0.08, 0.8 - number * 0.2, 0.25, 0.5)
        tone(whirl, number * 0.09, 0.08, note(5 + number), 0.3 - number * 0.08, to_pitch=note(1 + number))
    save("whirl", whirl, 0.22)

    sting = silence(0.09)
    tone(sting, 0, 0.08, note(31), 0.6, to_pitch=note(22), attack=0.001)
    save("sting", sting, 0.1)

    boom = silence(0.5)
    hiss(boom, 0, 0.4, 0.9, 0.12, 0.5)
    tone(boom, 0, 0.35, note(-20), 0.9, to_pitch=note(-36), attack=0.001)
    save("boom", boom, 0.26)

    crack = silence(0.2)
    hiss(crack, 0, 0.1, 0.35, 0.3, 0.6)
    hiss(crack, 0.09, 0.05, 1.0, 0.95, 0.5)
    tone(crack, 0.09, 0.05, note(24), 0.4, to_pitch=note(0), attack=0.001)
    save("crack", crack, 0.2)

    whip = silence(0.14)
    hiss(whip, 0, 0.05, 1.0, 0.1, 0.5)
    tone(whip, 0, 0.1, note(26), 0.5, to_pitch=note(14), attack=0.001)
    save("whip", whip, 0.24)

    block = silence(0.2)  # dull: it didn't get through
    tone(block, 0, 0.18, note(-8), 1.0, to_pitch=note(-14), attack=0.001, shape="bell")
    hiss(block, 0, 0.04, 0.5, 0.5, 0.8)
    save("block", block, 0.3)

    squeak = silence(0.5)  # three little cries, the last one highest
    for start, step in ((0.0, 33), (0.12, 35), (0.24, 38)):
        tone(squeak, start, 0.1, note(step), 1.0, to_pitch=note(step - 5), attack=0.006)
        tone(squeak, start, 0.08, note(step + 7), 0.35, to_pitch=note(step + 1), attack=0.006)
    save("squeak", squeak, 0.3)

    thud = silence(0.35)  # something heavy lands
    tone(thud, 0, 0.33, note(-14), 1.0, to_pitch=note(-29), attack=0.001)
    hiss(thud, 0, 0.12, 1.2, 0.7, 0.95)
    save("thud", thud, 0.6)

    rattle = silence(0.3)  # wood and coins
    for number in range(5):
        tone(rattle, number * 0.05, 0.06, note(-6 + number % 2 * 4), 0.8, attack=0.001, shape="bell")
        tone(rattle, number * 0.05 + 0.02, 0.08, note(33 + number * 3 % 7), 0.25, attack=0.001)
    save("rattle", rattle, 0.4)

    chest = silence(1.3)  # the lid bursts open: a bright chord, then falling coins
    hiss(chest, 0, 0.3, 1.3, 0.4, 0.9)
    for number, steps in enumerate([0, 4, 7, 12, 16, 19]):
        tone(chest, 0.02 + number * 0.018, 1.0, note(steps), 0.55, shape="bell")
    luck = random.Random(8)
    for number in range(16):
        tone(chest, 0.2 + number * 0.055, 0.12, note(luck.choice([31, 33, 36, 38, 40])), 0.22, attack=0.001)
    save("chest", chest, 0.6)

    brighter = silence(0.4)  # the light in a chest becomes a better one: a quick run up
    for number, steps in enumerate([7, 12, 16, 19]):
        tone(brighter, number * 0.035, 0.26, note(steps), 0.7, attack=0.002, shape="bell")
    tone(brighter, 0, 0.22, note(-5), 0.8, to_pitch=note(7), attack=0.004, shape="retro")
    save("brighter", brighter, 0.45)

    suck = silence(0.5)  # everything is drawn into the chest, and then a breath
    tone(suck, 0, 0.44, note(-17), 0.7, to_pitch=note(19), attack=0.2, shape="retro")
    hiss(suck, 0, 0.42, 1.4, 0.97, 0.5, swell=True)
    save("suck", suck, 0.4)

    burst = silence(1.5)  # a chest bursts open: a deep hit, a wide chord and a rain of coins
    tone(burst, 0, 0.5, note(-9), 1.6, to_pitch=note(-29), attack=0.001)
    hiss(burst, 0, 0.45, 1.8, 0.3, 0.93)
    for number, steps in enumerate([0, 4, 7, 12, 16, 19, 24]):
        tone(burst, 0.01 + number * 0.012, 1.2, note(steps), 0.5, shape="bell")
        tone(burst, 0.01 + number * 0.012, 0.35, note(steps), 0.16, shape="retro")
    luck = random.Random(12)
    for number in range(22):
        tone(burst, 0.18 + number * 0.05, 0.12, note(luck.choice([31, 33, 36, 38, 40, 43])), 0.2, attack=0.001)
    save("burst", burst, 0.65)

    tick = silence(0.04)  # the wheel of a prize turns
    tone(tick, 0, 0.035, note(24), 1.0, to_pitch=note(19), attack=0.001)
    save("tick", tick, 0.14)

    prize = silence(0.6)  # it stops: a knock and a bell, higher for every next one
    tone(prize, 0, 0.14, note(-12), 1.1, to_pitch=note(-24), attack=0.001)
    hiss(prize, 0, 0.05, 0.8, 0.4, 0.8)
    for steps, loud in ((7, 1.0), (14, 0.5), (19, 0.35)):
        tone(prize, 0.005, 0.5, note(steps), loud, attack=0.002, shape="bell")
    save("prize", prize, 0.5)

    jackpot = silence(1.7)  # three calls up and one long chord
    for number, chord in enumerate([(0, 4, 7), (5, 9, 12), (7, 11, 14)]):
        for steps in chord:
            tone(jackpot, number * 0.13, 0.2, note(steps), 0.5, attack=0.002, shape="retro")
            tone(jackpot, number * 0.13, 0.3, note(steps + 12), 0.3, attack=0.002, shape="bell")
    for steps in (0, 7, 12, 16, 19, 24):
        tone(jackpot, 0.42, 1.2, note(steps), 0.5, attack=0.003, shape="bell")
        tone(jackpot, 0.42, 0.6, note(steps), 0.22, attack=0.003, shape="retro")
    save("jackpot", jackpot, 0.55)

    item = silence(0.5)  # played higher for every next one
    tone(item, 0, 0.48, note(7), 1.0, attack=0.002, shape="bell")
    tone(item, 0.05, 0.4, note(14), 0.5, attack=0.002, shape="bell")
    save("item", item, 0.45)

    gather = silence(1.3)  # rising, with quicker and quicker beats
    tone(gather, 0, 1.6, note(-12), 0.5, to_pitch=note(16), attack=0.3, shape="retro")
    hiss(gather, 0, 1.3, 1.0, 0.97, 0.6, swell=True)
    at = 0.0
    for number in range(16):
        tone(gather, at, 0.09, note(number + 4), 0.5, shape="bell")
        at += 0.15 * 0.93 ** number
    save("gather", gather, 0.45)

    evolve = silence(1.9)  # a big bright chord with a low hit under it
    tone(evolve, 0, 0.6, note(-10), 1.2, to_pitch=note(-27), attack=0.001)
    hiss(evolve, 0, 0.6, 1.5, 0.3, 0.95)
    for number, steps in enumerate([-12, 0, 7, 12, 16, 19, 24]):
        tone(evolve, 0.03 + number * 0.03, 1.7, note(steps), 0.55, shape="bell")
        tone(evolve, 0.03 + number * 0.03, 0.9, note(steps), 0.2, shape="retro")
    save("evolve", evolve, 0.65)

    drill = silence(0.35)  # a short, soft whirr
    for number in range(9):
        tone(drill, number * 0.03, 0.06, note(-9 + number % 2 * 3), 0.6, attack=0.006, shape="retro")
    save("drill", drill, 0.12)

    fire = silence(0.6)  # a soft whoosh that crackles out
    hiss(fire, 0, 0.6, 1.0, 0.7, 0.96)
    luck = random.Random(5)
    for number in range(9):
        hiss(fire, 0.1 + luck.random() * 0.4, 0.015, 0.6, 0.1, 0.4)
    save("fire", fire, 0.26)

    fireball = silence(0.4)  # a small, dull burst
    hiss(fireball, 0, 0.38, 1.3, 0.5, 0.96)
    tone(fireball, 0, 0.18, note(-12), 0.9, to_pitch=note(-28), attack=0.001)
    save("fireball", fireball, 0.24)

    phoenix = silence(0.6)  # a cry that falls, and a whoosh
    tone(phoenix, 0, 0.28, note(26), 0.4, to_pitch=note(17), attack=0.02, shape="bell")
    tone(phoenix, 0.03, 0.25, note(19), 0.15, to_pitch=note(12), attack=0.02, shape="retro")
    hiss(phoenix, 0.05, 0.5, 1.4, 0.6, 0.93, swell=True)
    save("phoenix", phoenix, 0.24)

    leviathan = silence(0.75)  # the ground breaks, a deep growl, and the bite
    hiss(leviathan, 0, 0.3, 1.6, 0.6, 0.96)
    tone(leviathan, 0, 0.6, note(-20), 1.0, to_pitch=note(-13), attack=0.03, shape="retro")
    tone(leviathan, 0.3, 0.12, note(-4), 0.8, to_pitch=note(-20), attack=0.001)
    hiss(leviathan, 0.3, 0.05, 1.0, 0.2, 0.6)
    save("leviathan", leviathan, 0.42)

    rumble = silence(0.9)  # something moves under the ground
    hiss(rumble, 0, 0.9, 1.4, 0.95, 0.985, swell=True)
    for number in range(7):
        tone(rumble, number * 0.11, 0.14, note(-29 + number % 2 * 2), 0.9, attack=0.01, shape="retro")
    save("rumble", rumble, 0.4)

    warning = silence(1.0)  # rails that begin to sing, a mine cart is coming
    for number in range(9):
        tone(warning, number * 0.1, 0.1, note(26 + number % 2 * 3), 0.25 + number * 0.05, attack=0.001, shape="bell")
        hiss(warning, number * 0.1, 0.04, 0.4 + number * 0.08, 0.3, 0.7)
    save("rails", warning, 0.3)

    cart = silence(1.3)  # iron wheels over rails, fast
    hiss(cart, 0, 1.3, 1.5, 0.93, 0.98, swell=True)
    for number in range(16):
        far = abs(number - 6) / 10
        tone(cart, number * 0.075, 0.07, note(-20 + number % 2 * 3), 1.0 - far, attack=0.001, shape="retro")
        tone(cart, number * 0.075, 0.05, note(21 + number % 3), 0.3 * (1.0 - far), attack=0.001, shape="bell")
    save("cart", cart, 0.45)

    flash = silence(0.7)  # a lighthouse lights up all round
    for number, steps in enumerate([19, 26, 31]):
        tone(flash, number * 0.02, 0.5, note(steps), 0.4, attack=0.01)
    hiss(flash, 0, 0.25, 0.8, 0.5, 1.0)
    save("flash", flash, 0.2)

    screech = silence(0.6)  # one ring of a giant bat's scream
    for number, steps in enumerate([31, 34, 38]):
        tone(screech, number * 0.015, 0.5, note(steps), 0.5, to_pitch=note(steps - 9), attack=0.01, shape="retro")
    hiss(screech, 0, 0.35, 1.2, 0.2, 0.8)
    save("screech", screech, 0.24)

    boss = silence(1.8)  # a hit, and a deep horn of three notes that don't like each other
    tone(boss, 0, 0.5, note(-10), 1.4, to_pitch=note(-30), attack=0.001)
    hiss(boss, 0, 0.5, 1.6, 0.4, 0.96)
    for number, steps in enumerate([-24, -17, -11]):
        tone(boss, 0.05 + number * 0.02, 1.6, note(steps), 0.7, to_pitch=note(steps - 1), attack=0.05, shape="retro")
    save("boss", boss, 0.6)

    roots = silence(0.45)  # wood that breaks through the ground
    hiss(roots, 0, 0.2, 1.4, 0.3, 0.92)
    tone(roots, 0, 0.2, note(-22), 1.1, to_pitch=note(-10), attack=0.002, shape="retro")
    for number in range(4):
        hiss(roots, 0.05 + number * 0.06, 0.02, 1.0, 0.1, 0.4)
    save("roots", roots, 0.4)

    falls = silence(1.7)  # a tree comes down, and a bright chord because you did it
    for number in range(9):
        hiss(falls, number * 0.05, 0.03, 1.2, 0.1, 0.5)
    tone(falls, 0.45, 0.6, note(-12), 1.4, to_pitch=note(-32), attack=0.001)
    hiss(falls, 0.45, 0.6, 1.5, 0.4, 0.96)
    for number, steps in enumerate([0, 7, 12, 16]):
        tone(falls, 0.6 + number * 0.07, 1.0, note(steps), 0.5, shape="bell")
    save("boss_falls", falls, 0.6)

    hammer = silence(0.8)  # iron on iron, that rings on
    tone(hammer, 0, 0.12, note(-10), 1.4, to_pitch=note(-26), attack=0.001)
    hiss(hammer, 0, 0.06, 1.4, 0.1, 0.5)
    for steps, strength in ((12, 0.8), (18.5, 0.6), (25.3, 0.4), (31.1, 0.25)):
        tone(hammer, 0, 0.75, note(steps), strength, attack=0.001, shape="bell")
    save("hammer", hammer, 0.6)

    sizzle = silence(0.35)  # a drop of water in hot oil
    hiss(sizzle, 0, 0.33, 1.0, 0.1, 0.5)
    tone(sizzle, 0, 0.06, note(2), 0.5, to_pitch=note(-10), attack=0.001)
    save("sizzle", sizzle, 0.16)

    spit = silence(0.6)  # a big mouth breathes out
    hiss(spit, 0, 0.6, 1.5, 0.5, 0.95)
    tone(spit, 0, 0.45, note(-20), 0.9, to_pitch=note(-29), attack=0.02, shape="retro")
    save("spit", spit, 0.4)

    slam = silence(0.9)  # something huge hits the ground
    tone(slam, 0, 0.5, note(-14), 1.6, to_pitch=note(-34), attack=0.001)
    hiss(slam, 0, 0.35, 1.7, 0.3, 0.95)
    hiss(slam, 0.15, 0.7, 0.8, 0.9, 0.98)
    save("slam", slam, 0.6)

    burn = silence(1.6)  # sunlight sweeps over the field
    hiss(burn, 0, 1.6, 1.0, 0.92, 0.4, swell=True)
    for number, steps in enumerate((-12, -5, 0)):
        tone(burn, 0.1 * number, 1.4, note(steps), 0.35, to_pitch=note(steps + 2), attack=0.4)
    save("burn", burn, 0.4)

    dawn = silence(2.6)  # the sun is up: a calm, bright climb
    for number, steps in enumerate((0, 4, 7, 12, 16, 19, 24)):
        tone(dawn, number * 0.13, 1.7, note(steps), 0.6, attack=0.003, shape="bell")
    for steps in (-12, -5, 0, 4):
        tone(dawn, 0.0, 2.5, note(steps), 0.35, attack=0.3)
    save("dawn", dawn, 0.5)

    croak = silence(0.3)  # a frog that jumps
    for number in range(7):
        tone(croak, number * 0.028, 0.05, note(-15 + number), 1.0, to_pitch=note(-9 + number), attack=0.002, shape="retro")
    save("croak", croak, 0.3)

    bubbles = silence(0.8)  # someone comes up out of the water
    for number, steps in enumerate((-7, 0, -4, 5, 1, 8)):
        tone(bubbles, number * 0.11, 0.12, note(steps), 0.9, to_pitch=note(steps + 9), attack=0.004)
    hiss(bubbles, 0, 0.8, 0.5, 0.9, 0.96, swell=True)
    save("bubbles", bubbles, 0.4)

    spores = silence(0.6)  # a mushroom bursts
    tone(spores, 0, 0.12, note(-10), 1.2, to_pitch=note(-22), attack=0.001)
    hiss(spores, 0, 0.6, 1.8, 0.6, 0.93)
    save("spores", spores, 0.4)

    wisp = silence(1.0)  # a golden light in the fog
    for number, steps in enumerate((12, 19, 16, 24)):
        tone(wisp, number * 0.12, 0.6, note(steps), 0.6, attack=0.01, shape="bell")
    save("wisp", wisp, 0.3)

    lure = silence(1.1)  # and a violet one: almost the same, but it slides down
    for number, steps in enumerate((12, 18, 15, 11)):
        tone(lure, number * 0.13, 0.65, note(steps), 0.6, to_pitch=note(steps - 1.2), attack=0.01, shape="bell")
    save("lure", lure, 0.3)

    buzz = silence(1.1)  # mosquitoes come
    for steps in (14, 14.4, 15.1):
        tone(buzz, 0, 0.6, note(steps), 0.4, to_pitch=note(steps + 1.5), attack=0.3, shape="retro")
        tone(buzz, 0.45, 0.65, note(steps + 1.5), 0.5, to_pitch=note(steps - 1), attack=0.1, shape="retro")
    save("buzz", buzz, 0.2)

    glass = silence(0.5)  # a bottle breaks, and something bubbles out
    hiss(glass, 0, 0.09, 1.6, 0.05, 0.4)
    for number, steps in enumerate((31, 36, 28, 39)):
        tone(glass, number * 0.022, 0.14, note(steps), 0.7, attack=0.001, shape="bell")
    for number, steps in enumerate((-5, 2, -2)):
        tone(glass, 0.12 + number * 0.08, 0.1, note(steps), 0.6, to_pitch=note(steps + 8), attack=0.004)
    save("glass", glass, 0.3)


main()
