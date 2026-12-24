"""Building blocks for the sounds, used by make_assets.py and make_sounds.py."""
import wave
import numpy as np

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
