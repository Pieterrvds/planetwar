"""Rockets, water, ships, drums and the sound each building makes. Needs numpy.
Run from the project folder: python3 tools/make_sounds.py"""
import numpy as np
import synth
from synth import *

synth.rng = np.random.default_rng(21)


def shape(sec, *points):
    """Volume over time, as (share of the length, level) pairs."""
    return np.interp(np.linspace(0, 1, int(RATE * sec)), [p[0] for p in points], [p[1] for p in points])


def tone(f, sec):
    """A sine wave; f may be a number or change over time."""
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t(sec).shape)) / RATE)


def grit(x, drive):
    return np.tanh(x * drive)


def roar(sec, start, end, crackle=0.35):
    """A burning engine: rumble with crackles, getting darker as it flies away."""
    x = t(sec)
    n = noise(sec)
    hz = end + (start - end) * np.exp(-3.2 * x / sec)
    pops = np.where(np.abs(noise(sec)) > 0.9985, noise(sec) * 9, 0)
    return low(n, hz) * 2.4 + crackle * low(pops, 2600) * 3 + 0.5 * low(noise(sec), 130) * 3


# --- Rockets ---
sec = 1.5
save("rocket", mix((0, 0.8 * fade(sweep(150, 45, 0.3), decay=6)),
                   (0.02, roar(sec, 2600, 380) * shape(sec, (0, 0), (0.05, 1), (0.3, 0.75), (1, 0)))), 0.75)
sec = 2.6
heavy = roar(sec, 1300, 140, 0.7) * shape(sec, (0, 0), (0.06, 1), (0.35, 0.9), (1, 0))
save("rocket_heavy", grit(mix((0, 1.6 * fade(sweep(95, 26, 0.9), decay=4)), (0, 1.1 * fade(low(noise(0.25), 2500), decay=7)),
                              (0.05, 1.3 * heavy), (0.05, 0.7 * tone(38 + 6 * np.sin(2 * np.pi * 7 * t(sec)), sec) * shape(sec, (0, 0), (0.1, 1), (1, 0)))), 1.4), 0.95)
sec = 0.85
x = t(sec)
save("rocket_fast", mix((0, 0.7 * fade(low(noise(0.1), 5000), decay=5)),
                        (0, (low(noise(sec), 1200 + 6500 * np.exp(-3 * x)) * 1.8 + 0.16 * tone(2400 * np.exp(-1.7 * x) + 300, sec)) * shape(sec, (0, 0), (0.06, 1), (0.4, 0.5), (1, 0)))), 0.6)
sec = 1.7
x = t(sec)
whoosh = low(noise(sec), 500 + 2600 * np.sin(np.pi * np.clip(x / sec * 1.25, 0, 1)) ** 2) * 1.9
save("rocket_guided", mix((0, 0.3 * fade(tone(1250, 0.06), 0.004, 1)), (0.08, 0.3 * fade(tone(1250, 0.06), 0.004, 1)), (0.16, 0.34 * fade(tone(1870, 0.12), 0.004, 1.5)),
                          (0.24, whoosh * shape(sec, (0, 0), (0.12, 1), (0.45, 0.8), (1, 0))),
                          (0.24, 0.22 * tone(170 + 420 * np.exp(-2 * x) + 9 * np.sin(2 * np.pi * 31 * x), sec) * shape(sec, (0, 0), (0.1, 1), (1, 0)))), 0.7)
# The whistle of something that comes down close to you.
sec = 1.7
x = t(sec)
f = 1650 * np.exp(-0.95 * x) + 90
save("incoming", (tone(f * (1 + 0.006 * np.sin(2 * np.pi * 11 * x)), sec) * 0.7 + 0.22 * tone(f * 2.01, sec) + 0.9 * low(noise(sec), 900 + 1500 * x / sec))
     * shape(sec, (0, 0), (0.25, 0.22), (0.9, 1), (0.97, 0.9), (1, 0)), 0.5)
sec = 1.0
x = t(sec)
save("laser_heavy", grit(fade(tone(620 * np.exp(-3 * x) + 70, sec) + 0.6 * np.sign(tone(311 * np.exp(-3 * x) + 35, sec)) + 0.7 * low(noise(sec), 2200 * np.exp(-3 * x) + 200), 0.01, 3.5), 1.6), 0.6)
sec = 0.9
x = t(sec)
save("laser_rift", fade(tone(380 + 260 * np.sin(2 * np.pi * (6 + 16 * x) * x), sec) * (0.6 + 0.4 * tone(43, sec)) + 0.4 * tone(1500 * np.exp(-4 * x) + 120, sec), 0.02, 3), 0.5)

# --- Hits ---
sec = 1.2
x = t(sec)
save("splash", mix((0, fade(low(noise(sec), 700 + 3800 * np.exp(-3.5 * x)), 0.01, 4.5) * 2), (0, 0.8 * fade(sweep(190, 60, 0.25), decay=5)),
                   *[(0.35 + 0.09 * i, 0.16 * fade(tone(np.linspace(500 + 170 * (i * 7 % 5), 950 + 190 * (i * 3 % 4), int(RATE * 0.05)), 0.05), 0.005, 2)) for i in range(7)]), 0.6)
sec = 3.2
x = t(sec)
save("big_boom", grit(mix((0, 1.8 * fade(low(noise(0.12), 7000), decay=6)), (0, 2.2 * fade(sweep(80, 19, 2.4), decay=3.2)),
                          (0, 3.4 * fade(low(noise(sec), 1500 * np.exp(-2.6 * x) + 55), decay=4)), (0.5, 1.2 * fade(low(noise(2.4), 210), 0.2, 3))), 1.3), 0.97)
sec = 0.9
x = t(sec)
gate = (np.repeat(synth.rng.random(int(sec * 60) + 1), RATE // 60 + 1)[:len(x)] > 0.42).astype(float)
save("electric", fade((np.sign(tone(110, sec)) * 0.5 + 0.9 * low(noise(sec), 6000)) * low(gate, 900), 0.004, 3.2), 0.5)
sec = 1.1
x = t(sec)
save("dome_down", fade((tone(420 * np.exp(-1.6 * x) + 60, sec) + 0.4 * tone(631 * np.exp(-1.6 * x) + 90, sec)) * (0.7 + 0.3 * np.sin(2 * np.pi * 18 * x)), 0.05, 2.5), 0.45)

# --- Building and upgrading ---
sec = 1.9
horn = sum(a * grit(tone(f + 0.8 * np.sin(2 * np.pi * 4.3 * t(sec)), sec), 2.2) for f, a in ((87, 1), (110, 0.8), (174.6, 0.35)))
save("ship_horn", low(horn, 900) * shape(sec, (0, 0), (0.08, 1), (0.75, 0.9), (1, 0)), 0.6)
sec = 0.7
save("upgrade_big", mix((0, 0.7 * low(noise(sec), 300 + 4500 * (t(sec) / sec) ** 2) * (t(sec) / sec) ** 1.5 * 2), (0, 0.35 * tone(150 + 750 * (t(sec) / sec) ** 2, sec) * t(sec) / sec),
                        (0.68, 1.5 * fade(sweep(130, 38, 0.9), decay=4)),
                        *[(0.68 + 0.05 * i, 0.55 * bell(f, 1.5, 4.5)) for i, f in enumerate((293.7, 440, 587.3, 880, 1174.7))]), 0.75)


def notes(*steps, decay=6):
    return mix(*[(at, level * bell(f, sec, decay)) for at, f, sec, level in steps])


# --- What you hear when you tap a building ---
save("tap_house", notes((0, 659, 0.3, 1), (0.13, 523, 0.5, 1)), 0.35)
save("tap_lab", mix(*[(0.055 * i, 0.5 * fade(tone(np.linspace(f, f * 1.7, int(RATE * 0.07)), 0.07), 0.01, 2)) for i, f in enumerate((420, 700, 540, 900, 760))]), 0.32)
save("tap_base", mix((0, fade(low(noise(0.09), 3800), decay=6) * 2), (0.12, fade(low(noise(0.06), 3800), decay=6) * 1.6), (0.19, fade(low(noise(0.12), 3800), decay=6) * 2.2)), 0.4)
save("tap_mine", mix((0, bell(1420, 0.3, 9)), (0, 0.5 * fade(low(noise(0.05), 5000), decay=6)), (0.2, 0.8 * bell(1330, 0.35, 9))), 0.35)
save("tap_solar", notes((0, 880, 0.5, 0.7), (0.07, 1108.7, 0.5, 0.7), (0.14, 1318.5, 0.7, 0.8)), 0.3)
save("tap_cannon", mix((0, 1.4 * fade(low(noise(0.08), 1800), decay=5) * 2), (0.11, fade(sweep(240, 120, 0.12), decay=4)), (0.2, 1.5 * fade(low(noise(0.12), 1400), decay=6) * 2)), 0.5)
save("tap_laser", fade(tone(np.linspace(200, 1500, int(RATE * 0.35)), 0.35) * (0.6 + 0.4 * tone(37, 0.35)), 0.08, 1.2), 0.28)
save("tap_shield", fade((tone(262, 0.6) + 0.6 * tone(393, 0.6)) * (0.7 + 0.3 * tone(9, 0.6)), 0.06, 3), 0.32)
save("tap_workshop", mix((0, fade(low(noise(0.05), 2600), decay=5) * 2.4), (0.15, fade(low(noise(0.05), 2600), decay=5) * 2.4), (0.3, fade(low(noise(0.06), 2200), decay=5) * 2.8)), 0.45)
save("tap_wind", low(noise(0.7), 350 + 1100 * np.sin(np.pi * t(0.7) / 0.7)) * np.sin(np.pi * t(0.7) / 0.7), 0.35)
save("tap_reactor", fade(tone(55, 0.6) + 0.6 * tone(110.7, 0.6) + 0.3 * tone(221, 0.6) * (0.5 + 0.5 * tone(14, 0.6)), 0.05, 2.5), 0.5)

# --- War drums that swell as the planets come closer. Loops without a seam ---
BAR = 4.5
total = int(BAR * RATE)
drums = np.zeros(total)


def hit(at, x):
    np.add.at(drums, (int(at * RATE) + np.arange(len(x))) % total, x)


for step in range(16):
    at = step * BAR / 16
    if step in (0, 3, 6, 8, 11, 14):
        hit(at, (1.0 if step in (0, 8) else 0.65) * mix((0, fade(sweep(105, 44, 0.75), decay=5)), (0, 0.35 * fade(low(noise(0.2), 600), decay=7))))
    if step in (4, 12):
        hit(at, mix((0, 0.5 * fade(sweep(190, 95, 0.4), decay=6)), (0, 0.4 * fade(low(noise(0.25), 2300), decay=7))))
    if step % 2:
        hit(at, 0.13 * fade(low(noise(0.05), 7000), decay=6) * 2)
save("drums", grit(drums, 1.3), 0.7)

# --- The nuclear missile ---
sec = 3.0
x = t(sec)
wail = 430 + 330 * np.sin(np.pi * ((x / 1.5) % 1.0)) ** 1.2
save("siren", grit(tone(wail, sec) + 0.5 * tone(wail * 1.005, sec) + 0.25 * tone(wail * 2, sec), 1.2) * shape(sec, (0, 0), (0.03, 1), (0.92, 1), (1, 0)), 0.5)
sec = 5.0
x = t(sec)
save("nuke_launch", grit(mix((0, 1.6 * fade(sweep(70, 22, 1.6), decay=3)), (0, 1.6 * roar(sec, 1500, 110, 0.9) * shape(sec, (0, 0), (0.1, 1), (0.5, 0.9), (1, 0))),
                             (0, 0.9 * tone(31 + 5 * np.sin(2 * np.pi * 5 * x), sec) * shape(sec, (0, 0), (0.1, 1), (1, 0)))), 1.5), 0.97)
sec = 7.0
x = t(sec)
save("nuke_hit", grit(mix((0, 2.0 * fade(low(noise(0.2), 9000), decay=5)), (0.02, 3.0 * fade(sweep(62, 15, 5.0), decay=2.6)),
                          (0.02, 4.5 * fade(low(noise(sec), 1900 * np.exp(-1.7 * x) + 45), decay=3.6)), (0.9, 2.2 * fade(low(noise(5.5), 160), 0.7, 2.8)),
                          (1.7, 1.2 * fade(low(noise(4.0), 420), 0.5, 4))), 1.5), 0.98)

# --- Voices of the little people. No words, only funny noises. ---
VOWELS = {"a": (800, 1200, 2700), "o": (460, 850, 2500), "e": (480, 1850, 2600), "i": (300, 2250, 3000), "u": (330, 800, 2400), "m": (240, 950, 2200)}


def voice(sec, pitch, path, size=1.25, breath=0.02):
    """Sings a line. pitch = (share, Hz) pairs, path = (share, vowel) pairs, a bigger size sounds like a smaller person."""
    f0 = shape(sec, *pitch) * (1 + 0.018 * np.sin(2 * np.pi * 6.5 * t(sec)))
    where = [p[0] for p in path]
    along = np.linspace(0, 1, len(f0))
    formants = [np.interp(along, where, [VOWELS[p[1]][k] * size for p in path]) for k in range(3)]
    hum = np.interp(along, where, [0.25 if p[1] == "m" else 1.0 for p in path])
    turn = 2 * np.pi * np.cumsum(f0) / RATE
    out = np.zeros(len(f0))
    for n in range(1, 34):
        f = n * f0
        level = sum(a * np.exp(-((f - c) / w) ** 2) for c, w, a in zip(formants, (110, 150, 230), (1.0, 0.6, 0.28))) + 0.06 / n
        level *= np.where(f > formants[0] * 1.5, hum, 1.0) * (f < RATE * 0.45)
        out += np.sin(n * turn) * level
    return out + breath * noise(sec)


# Someone gets a fright.
save("aah_1", voice(0.75, ((0, 420), (0.18, 760), (0.5, 690), (1, 330)), ((0, "e"), (0.12, "a"), (1, "a"))) * shape(0.75, (0, 0), (0.06, 1), (0.6, 0.85), (1, 0)), 0.6)
save("aah_2", voice(0.95, ((0, 260), (0.12, 520), (0.8, 470), (1, 300)), ((0, "a"), (0.7, "a"), (1, "o")), 1.1) * shape(0.95, (0, 0), (0.05, 1), (0.7, 0.8), (1, 0)) * (1 + 0.35 * np.sin(2 * np.pi * 11 * t(0.95))), 0.6)
save("aah_3", mix((0, voice(0.16, ((0, 600), (1, 820)), ((0, "u"), (1, "u"))) * shape(0.16, (0, 0), (0.2, 1), (0.8, 0.8), (1, 0))),
                  (0.2, voice(0.6, ((0, 640), (0.2, 900), (1, 420)), ((0, "a"), (0.6, "a"), (1, "i")), 1.35) * shape(0.6, (0, 0), (0.06, 1), (0.5, 0.8), (1, 0)))), 0.6)


def syllables(*parts):
    """(length, from Hz, to Hz, vowel, vowel) one after the other."""
    at = 0.0
    out = []
    for sec, a, b, v, w in parts:
        out.append((at, voice(sec, ((0, a), (1, b)), ((0, v), (0.35, w), (1, w)), 1.1, 0.01) * shape(sec, (0, 0), (0.15, 1), (0.7, 0.8), (1, 0))))
        at += sec * 0.95
    return mix(*out)


# The handyman mumbles to himself, hums a tune, and is pleased.
save("mumble_1", syllables((0.16, 170, 190, "m", "u"), (0.13, 200, 180, "m", "o"), (0.2, 175, 150, "u", "m"), (0.12, 160, 210, "m", "a"), (0.3, 205, 140, "o", "m")), 0.5)
save("mumble_2", syllables((0.22, 150, 165, "m", "m"), (0.14, 180, 220, "o", "e"), (0.13, 210, 190, "m", "u"), (0.32, 180, 130, "a", "m")), 0.5)
save("mumble_3", syllables((0.2, 196, 196, "m", "m"), (0.2, 247, 247, "m", "m"), (0.2, 294, 294, "m", "u"), (0.2, 247, 247, "m", "m"), (0.42, 196, 190, "u", "m")), 0.5)
save("mumble_4", syllables((0.14, 180, 200, "m", "a"), (0.4, 210, 330, "a", "a")), 0.5)
# Soldiers: a short shout and a rifle that is made ready.
save("ready", syllables((0.13, 230, 250, "o", "u"), (0.24, 300, 220, "a", "a")), 0.5)


def click(hz, sec=0.05, decay=9):
    return fade(low(noise(sec), hz), 0.0008, decay) * 2 + 0.35 * bell(hz * 0.6, sec, decay)


save("rifle", mix((0, 0.8 * click(3200)), (0.035, 0.25 * fade(low(noise(0.09), 4200), 0.02, 2)), (0.13, 1.1 * click(2300, 0.07)), (0.3, 0.6 * click(3900, 0.04)), (0.335, 1.2 * click(1700, 0.08))), 0.6)
tap = mix((0, 0.8 * fade(sweep(420, 180, 0.07), 0.001, 7)), (0, 0.5 * bell(1650, 0.16, 10)), (0, fade(low(noise(0.03), 3500), 0.0005, 8)))
save("hammer", mix((0, tap), (0.24, 0.8 * tap), (0.48, 0.95 * tap)), 0.5)

# --- The troopship and the soldiers ---
sec = 3.6
x = t(sec)
save("troopship", grit(mix((0, 1.2 * fade(sweep(88, 30, 1.2), decay=3.5)), (0, 1.5 * roar(sec, 2100, 170, 0.6) * shape(sec, (0, 0), (0.12, 1), (0.45, 0.85), (1, 0))),
                           (0, 0.35 * tone(60 + 190 * (x / sec) ** 1.4, sec) * shape(sec, (0, 0), (0.2, 1), (0.6, 0.7), (1, 0)))), 1.3), 0.85)
sec = 2.2
x = t(sec)
save("troopship_land", mix((0, roar(sec, 500, 1500, 0.5) * shape(sec, (0, 0), (0.5, 0.9), (0.72, 1), (0.8, 0.1), (1, 0))), (1.72, 1.6 * fade(sweep(120, 42, 0.45), decay=4)),
                           (1.75, 0.5 * bell(310, 0.5, 8)), (2.0, 1.1 * fade(low(noise(0.5), 1900 * np.exp(-4 * t(0.5)) + 200), 0.03, 4))), 0.75)
save("gunfire", mix((0, 1.6 * fade(low(noise(0.09), 5200), 0.0006, 8)), (0, 0.9 * fade(sweep(420, 90, 0.1), 0.001, 7)), (0.03, 0.5 * fade(low(noise(0.28), 1300), 0.01, 7)),
                    (0.11, 1.2 * fade(low(noise(0.08), 4600), 0.0006, 8)), (0.22, 1.35 * fade(low(noise(0.22), 4200), 0.0006, 9))), 0.55)
save("tap_pad", mix((0, 0.5 * fade(tone(980, 0.09), 0.004, 1.5)), (0.12, 0.5 * fade(tone(980, 0.09), 0.004, 1.5)), (0.26, 0.6 * fade(tone(1470, 0.2), 0.004, 2.5)),
                    (0.1, 0.8 * low(noise(0.55), 900) * shape(0.55, (0, 0), (0.3, 1), (1, 0)))), 0.38)
