"""Makes every sound effect, the music and the noise texture. Needs numpy and Pillow.
Run from the project folder: python3 tools/make_assets.py"""
import wave
import numpy as np
from PIL import Image

RATE = 32000
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(RATE * sec)) / RATE


def noise(sec):
    return rng.uniform(-1, 1, int(RATE * sec))


def low(x, hz):
    """Low-pass; hz may change over time."""
    a = 1 - np.exp(-2 * np.pi * np.broadcast_to(hz, x.shape) / RATE)
    y = np.empty_like(x)
    s = s2 = 0.0
    for i in range(len(x)):
        s += a[i] * (x[i] - s)
        s2 += a[i] * (s - s2)
        y[i] = s2
    return y


def sweep(a, b, sec, curve=4.0):
    x = t(sec)
    f = b + (a - b) * np.exp(-curve * x / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def fade(x, attack=0.004, decay=5.0):
    n = len(x)
    e = np.exp(-decay * np.arange(n) / n)
    k = max(1, int(attack * RATE))
    e[:k] *= np.linspace(0, 1, k)
    k = min(n, int(0.03 * RATE))
    e[-k:] *= np.linspace(1, 0, k)
    return x * e


def save(name, x, level=0.8):
    x = np.asarray(x) / (np.max(np.abs(x)) + 1e-9) * level
    with wave.open(f"audio/{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def mix(*parts):
    out = np.zeros(max(int(o * RATE) + len(p) for o, p in parts))
    for o, p in parts:
        i = int(o * RATE)
        out[i:i + len(p)] += p
    return out


def bell(f, sec=0.5, decay=6):
    x = t(sec)
    return fade(np.sin(2 * np.pi * f * x) + 0.35 * np.sin(4.01 * np.pi * f * x) + 0.12 * np.sin(6.02 * np.pi * f * x), decay=decay)


save("cannon", mix((0, fade(sweep(190, 38, 0.55), decay=5)), (0, 0.7 * fade(low(noise(0.4), 1500), decay=8))))
save("laser", fade(sweep(1500, 160, 0.38, 3) + 0.4 * np.sign(sweep(750, 80, 0.38, 3)), decay=4), 0.45)
n = noise(1.3)
save("explosion", mix((0, fade(low(n, 1800 * np.exp(-4 * t(1.3)) + 90), decay=5) * 3), (0, fade(sweep(85, 28, 0.9), decay=4))))
n = noise(4.0)
save("shatter", mix((0, fade(low(n, 2600 * np.exp(-1.8 * t(4.0)) + 60), decay=4) * 3), (0, 1.2 * fade(sweep(70, 20, 3.5), decay=3)),
                    (0.5, 1.5 * fade(low(noise(2.5), 500), decay=4)), (1.1, 1.2 * fade(low(noise(2.5), 300), decay=4))), 0.95)
save("click", fade(np.sin(2 * np.pi * 620 * t(0.06)), 0.002, 6), 0.35)
save("error", mix((0, fade(np.sin(2 * np.pi * 190 * t(0.12)), decay=3)), (0.11, fade(np.sin(2 * np.pi * 150 * t(0.16)), decay=3))), 0.45)
save("place", mix((0, fade(low(noise(0.2), 700), decay=6) * 2), (0.05, 0.5 * fade(np.sin(2 * np.pi * 240 * t(0.2)), decay=6))), 0.55)
save("built", mix((0, bell(392, 0.4)), (0.1, bell(523, 0.5)), (0.2, bell(659, 0.7))), 0.5)
save("upgrade", mix((0, 0.3 * fade(sweep(200, 1400, 0.5, -1.5), 0.05, 2)), (0.12, bell(587, 0.5)), (0.2, bell(784, 0.6)), (0.28, bell(1175, 0.8))), 0.5)
x = t(0.9)
save("shield_up", fade(np.sin(2 * np.pi * (160 + 260 * x) * x) * (0.7 + 0.3 * np.sin(2 * np.pi * 26 * x)), 0.12, 2.5), 0.5)
save("shield_hit", fade(np.sin(2 * np.pi * 330 * t(0.4)) * np.sin(2 * np.pi * 47 * t(0.4)) + 0.4 * low(noise(0.4), 3000), decay=6), 0.45)
save("ore", mix((0, bell(1319, 0.25, 7)), (0.07, bell(1760, 0.35, 7))), 0.35)
save("fling", fade(low(noise(0.6), 300 + 3500 * np.sin(np.pi * t(0.6) / 0.6)), 0.15, 2), 0.6)
save("alarm", mix(*[(i * 0.32, fade(sweep(520, 390, 0.26, 1), 0.02, 1.5)) for i in range(3)]), 0.4)
save("quake", fade(low(noise(3.0), 90 + 50 * np.sin(2 * np.pi * 1.3 * t(3.0))), 0.6, 2), 0.9)
save("win", mix(*[(i * 0.17, bell(f, 1.4, 5)) for i, f in enumerate([392, 494, 587, 784, 988])]), 0.6)
save("lose", mix(*[(i * 0.32, bell(f, 1.6, 4)) for i, f in enumerate([330, 294, 247, 165])]), 0.6)

# The breach: a rising roar, cracks, and the burst at 6 seconds. Timed with scripts/breach.gd.
x = t(6.0)
rise = low(noise(6.0), 60 + 1500 * (x / 6) ** 3) * (x / 6) ** 1.6 * 2.6
drone = np.sin(2 * np.pi * np.cumsum(34 + 26 * (x / 6) ** 2) / RATE) * (0.25 + 0.75 * x / 6)
howl = 0.28 * np.sin(2 * np.pi * np.cumsum(180 + 420 * (x / 6) ** 3 + 14 * np.sin(2 * np.pi * 5.5 * x)) / RATE) * (x / 6) ** 2
tail = noise(5.0)
save("breach", mix((0, (rise + drone + howl) * np.minimum(1, (6.0 - x) / 0.05)),
                   (1.2, 0.9 * fade(low(noise(0.5), 4000), decay=9)), (2.1, 1.0 * fade(low(noise(0.4), 5000), decay=9)),
                   (3.5, 1.5 * fade(low(noise(0.8), 3500), decay=7)),
                   (6.0, 4.2 * fade(low(tail, 2400 * np.exp(-1.6 * t(5.0)) + 50), decay=4.5)),
                   (6.0, 2.6 * fade(sweep(95, 19, 4.0), decay=3)), (6.0, 0.8 * fade(sweep(900, 60, 1.2), decay=5))), 0.97)

# Music: four slow chords that melt into each other and loop without a seam.
BAR = 9.0
total = int(BAR * 4 * RATE)
music = np.zeros(total)
for i, chord in enumerate([[55, 110, 164.8, 220, 261.6], [43.7, 87.3, 174.6, 220, 329.6],
                           [65.4, 98, 164.8, 196, 293.7], [49, 98, 146.8, 246.9, 293.7]]):
    length = int((BAR + 4) * RATE)
    x = np.arange(length) / RATE
    env = np.minimum(1, x / 4) * np.minimum(1, (BAR + 4 - x) / 4)
    pad = np.zeros(length)
    for k, f in enumerate(chord):
        for d in (-0.22, 0.0, 0.27):
            p = rng.uniform(0, 6.28)
            pad += (np.sin(2 * np.pi * (f + d) * x + p) + 0.22 * np.sin(4 * np.pi * (f + d) * x + p)) / (1 + k * 0.45)
    pad *= env * (0.85 + 0.15 * np.sin(2 * np.pi * 0.17 * x + i))
    idx = (int(i * BAR * RATE) + np.arange(length)) % total
    np.add.at(music, idx, pad)
    for j, (when, step) in enumerate([(1.5, 4), (3.75, 3), (6.0, 4), (7.5, 2)]):
        b = bell(chord[step] * 2, 3.0, 5) * 0.55
        np.add.at(music, (int((i * BAR + when) * RATE) + np.arange(len(b))) % total, b)
save("music", music, 0.6)


def tile_noise(size, cells, octaves, gain=0.5):
    """Noise that repeats without a seam."""
    out = np.zeros((size, size))
    amp = 1.0
    for _ in range(octaves):
        g = rng.uniform(0, 2 * np.pi, (cells, cells))
        gx, gy = np.cos(g), np.sin(g)
        c = np.arange(size) * cells / size
        i = c.astype(int)
        f = c - i
        w = f * f * f * (f * (f * 6 - 15) + 10)
        X, Y = np.meshgrid(i, i)
        fx, fy = np.meshgrid(f, f)
        wx, wy = np.meshgrid(w, w)
        def dot(ax, ay):
            a, b = (X + ax) % cells, (Y + ay) % cells
            return gx[b, a] * (fx - ax) + gy[b, a] * (fy - ay)
        out += amp * ((dot(0, 0) * (1 - wx) + dot(1, 0) * wx) * (1 - wy) + (dot(0, 1) * (1 - wx) + dot(1, 1) * wx) * wy)
        amp *= gain
        cells *= 2
    lo, hi = np.percentile(out, [0.5, 99.5])
    return np.clip((out - lo) / (hi - lo), 0, 1)


# Red: clouds, green: fine ground grain, blue: cracks.
cracks = 1 - np.abs(tile_noise(512, 6, 4) * 2 - 1)
rgb = np.stack([tile_noise(512, 4, 6, 0.55), tile_noise(512, 16, 5, 0.65), cracks], -1)
Image.fromarray((rgb * 255).astype("uint8")).save("textures/noise.png", optimize=True)
save("talk", mix(*[(i * 0.075, 0.8 * fade(np.sin(2 * np.pi * f * t(0.07)) + 0.3 * np.sin(4 * np.pi * f * t(0.07)), 0.01, 2)) for i, f in enumerate([520, 640, 560, 710, 600])]), 0.35)
