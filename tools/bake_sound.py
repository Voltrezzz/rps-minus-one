"""Render original chamber ambience and Foley with NumPy. Run from any directory."""
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "game" / "sound"
ROOT.mkdir(exist_ok=True)
RATE = 24000
rng = np.random.default_rng(413)


def seconds(duration):
    return np.arange(round(RATE * duration)) / RATE


def write(name, mix, peak):
    samples = np.asarray(mix).T
    data = (samples * (32767 * peak / np.max(np.abs(samples)))).astype("<i2")
    with wave.open(str(ROOT / (name + ".wav")), "wb") as out:
        out.setparams((data.ndim, 2, RATE, 0, "NONE", "NONE"))
        out.writeframes(data.tobytes())


def sin(cycles):
    return np.sin(2 * np.pi * cycles)


def noise(t, hz):
    x = np.arange(0, t.size, RATE / hz)
    return np.interp(np.arange(t.size), x, rng.standard_normal(len(x)))


# Each channel completes an integer number of cycles. Stagger the resonances
# and wrap the echoes of the last chime back into the start of the loop.
t = seconds(40)
channels = []
for side in [-1, 1]:
    mix = np.zeros_like(t)
    for i, pitch in enumerate([48.975, 49.2, 73.5, 98, 103.85, 147, 185.025]):
        swell = (0.52 + 0.46 * sin(t * (i % 3 + 1) / 40 + i * 0.137 + side * 0.05))
        mix += swell * sin(pitch * t + 0.32 * sin(t * 0.15 + i) + side * i * 0.04) / (1 + i * 0.55)
    for onset, freq in [(1, 293.66), (7, 311.13), (16, 196), (27, 277.18), (28.7, 207.65), (37, 146.83)]:
        age = (t - onset - side * 0.003) % 40
        for i, ratio in enumerate([1, 1.002, 2.013, 3.178, 5.01]):
            envelope = (1 - np.exp(-age * 10)) * np.exp(-age * (0.27 + i * 0.21))
            mix += 0.17 * sin(age * freq * ratio) * envelope / (1 + i)
    channels.append(mix + 0.19 * np.roll(mix, 7862 + side * 612))
write("undertone", channels, 0.49)

for name, strikes in [("spin", [0, .052, .114, .19, .29, .42, .62, .88]),
                      ("click", [0, .07, .105]), ("lift", [0, .08, .18])]:
    t = seconds(strikes[-1] + .45)
    mix = np.zeros_like(t)
    for onset in strikes:
        a = np.maximum(0, t - onset)
        mix += (1 - np.exp(-a * 1000)) * (
            0.6 * noise(t, 9500) * np.exp(-a * 143)
            + sin(236 * a) * np.exp(-a * 48)
            + 0.29 * sin(1543 * a) * np.exp(-a * 26))
    write(name, mix + 0.13 * np.roll(mix, 2300), 0.6)
t = seconds(2.4)
impact = (noise(t, 9000) * np.exp(-t * 25) + 1.5 * noise(t, 480) * np.exp(-t * 5)
          + sin(42 * t + 2.5 * (1 - np.exp(-t * 35))) * np.exp(-t * 4))
write("report", np.tanh(impact * 2.3) + .23 * np.roll(impact, 2700)
      + .058 * sin(1960 * t) * np.exp(-t * 1.8), .86)
