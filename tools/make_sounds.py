"""Synthesizes the motorcycle's sounds into audio/sfx/ as 16-bit mono WAVs.

    python tools/make_sounds.py

There are no recordings: everything is made from sine waves and filtered
noise, kept soft and low (a purr, not a buzz). The loops (engine, skid) are
built so the last sample runs straight into the first: every tone has a
whole number of cycles in the loop, and the noise is made in the frequency
domain, which is periodic by construction.

  engine.wav  loop   the engine at idle pitch; the game speeds it up
  skid.wav    loop   tyres on gravel and grass
  rev.wav     shot   the turbo: a rising whoosh
  thud.wav    shot   a bump or a landing
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "sfx")
rng = np.random.default_rng(1119)


def save(name, samples, peak):
    samples = samples / np.max(np.abs(samples)) * peak
    data = (samples * 32767.0).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    print("%-11s %5.2f s  peak %.2f  rms %.3f" % (name + ".wav", len(data) / RATE, peak, float(np.sqrt(np.mean((data / 32767.0) ** 2)))))


def loop_noise(n, shape):
    """Noise that loops seamlessly. `shape(freqs)` gives each frequency's gain."""
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    spectrum = rng.normal(size=freqs.size) + 1j * rng.normal(size=freqs.size)
    spectrum *= shape(freqs)
    spectrum[0] = 0.0
    out = np.fft.irfft(spectrum, n)
    return out / np.max(np.abs(out))


def band(lo, hi, soft=0.5):
    """A band-pass gain curve with gentle skirts."""
    def shape(f):
        f = np.maximum(f, 1.0)
        return 1.0 / (1.0 + (lo / f) ** (2.0 / soft)) / (1.0 + (f / hi) ** (2.0 / soft))
    return shape


def engine():
    seconds = 2.0
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    fire = 44.0  # firing rate at idle: 88 whole cycles in the loop
    out = np.zeros(n)
    # A stack of harmonics that falls away quickly: round and low.
    for k, gain in [(1, 1.0), (2, 0.55), (3, 0.3), (4, 0.16), (5, 0.08), (6, 0.04)]:
        out += gain * np.sin(2 * np.pi * fire * k * t + k * 0.7)
    # A half-rate lump (the putt-putt of a little twin) and a slow breathing.
    putt = 0.78 + 0.22 * np.sin(2 * np.pi * fire * 0.5 * t)
    breathe = 1.0 + 0.05 * np.sin(2 * np.pi * 1.5 * t)
    out *= putt * breathe
    # Soft exhaust breath, pulsing with the firing.
    hiss = loop_noise(n, band(150.0, 900.0, 0.8))
    out += 0.16 * hiss * (0.5 + 0.5 * np.sin(2 * np.pi * fire * t)) ** 2
    out += 0.1 * loop_noise(n, band(40.0, 160.0))
    save("engine", out, 0.6)


def skid():
    seconds = 2.0
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    grit = loop_noise(n, band(500.0, 2600.0, 0.7))
    rumble = loop_noise(n, band(70.0, 300.0))
    # Crunchy: the loudness itself is a slow noise, with whole-cycle wobbles.
    crunch = 0.6 + 0.4 * np.abs(loop_noise(n, band(4.0, 22.0)))
    wobble = 1.0 + 0.15 * np.sin(2 * np.pi * 3.0 * t)
    save("skid", (grit * 0.8 + rumble * 0.6) * crunch * wobble, 0.5)


def rev():
    seconds = 0.9
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    # The engine note sweeping up...
    freq = 70.0 + 150.0 * (t / seconds) ** 0.7
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    tone = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)
    # ...under a whoosh of air whose brightness rises with it.
    noise = rng.normal(size=n)
    spectrum = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    low = np.fft.irfft(spectrum * band(200.0, 900.0)(freqs), n)
    high = np.fft.irfft(spectrum * band(900.0, 3200.0)(freqs), n)
    mix = t / seconds
    whoosh = low / np.max(np.abs(low)) * (1.0 - mix) + high / np.max(np.abs(high)) * mix
    env = np.minimum(t / 0.08, 1.0) * np.exp(-2.2 * np.maximum(t - 0.3, 0.0))
    env *= np.minimum((seconds - t) / 0.1, 1.0)
    save("rev", (tone * 0.7 + whoosh * 0.55) * env, 0.6)


def thud():
    seconds = 0.32
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    freq = 95.0 * np.exp(-9.0 * t) + 48.0
    body = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-13.0 * t)
    noise = rng.normal(size=n)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    knock = np.fft.irfft(np.fft.rfft(noise) * band(150.0, 1100.0)(freqs), n)
    knock = knock / np.max(np.abs(knock)) * np.exp(-45.0 * t)
    out = body + 0.35 * knock
    out *= np.minimum(t / 0.003, 1.0) * np.minimum((seconds - t) / 0.03, 1.0)
    save("thud", out, 0.7)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    engine()
    skid()
    rev()
    thud()
