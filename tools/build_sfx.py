# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Sound as code: synthesize every sound effect from math, into sfx/*.wav.

deno task sfx   runs this file (standard library only, no downloads)

Each effect is a function from time to a sample, built from a few oscillators and an
envelope, so a sound can be reviewed in a diff and tuned by changing a number. The names
here are the names app/sound.gd looks up: a game event "eat" plays sfx/eat.wav.
Noise uses a fixed seed, so running this twice writes identical files.

Luffy is made of rubber, so most sounds bend: pitch sweeps up and wobbles.
"""

import math
import random
import struct
import wave
from pathlib import Path

SFX = Path(__file__).resolve().parent.parent / "sfx"
RATE = 22050


def envelope(t, length, attack=0.005, release=0.1):
    """0 to 1 over `attack`, flat, then back to 0 over the last `release` seconds."""
    return min(1.0, t / attack, (length - t) / release) if length > 0 else 0.0


def sweep(f0, f1, length):
    """A sine whose pitch glides from f0 to f1 Hz. Returns a function of time."""
    phase = 0.0
    last = 0.0

    def tone(t):
        nonlocal phase, last
        f = f0 + (f1 - f0) * (t / length)
        phase += 2 * math.pi * f * (t - last)
        last = t
        return math.sin(phase)

    return tone


def render(length, voice):
    """Sample `voice(t)` for `length` seconds, clamped to [-1, 1]."""
    return [max(-1.0, min(1.0, voice(i / RATE))) for i in range(int(length * RATE))]


def write(name, samples):
    SFX.mkdir(exist_ok=True)
    with wave.open(str(SFX / f"{name}.wav"), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(b"".join(struct.pack("<h", int(s * 32767 * 0.8)) for s in samples))


# --- The effects ----------------------------------------------------------------------


def eat():
    """A rubbery boing: pitch rises, then wobbles back down (a fruit, stretched)."""
    length = 0.28
    up = sweep(300, 700, length)

    def voice(t):
        wobble = 1 + 0.15 * math.sin(2 * math.pi * 22 * t)
        return 0.7 * up(t) * wobble * envelope(t, length, release=0.12)

    return render(length, voice)


def powerup():
    """A bright rising arpeggio (C, E, G, high C): Luffy gears up."""
    notes = [523.25, 659.25, 783.99, 1046.5]
    step = 0.07
    length = step * len(notes) + 0.12

    def voice(t):
        i = min(int(t / step), len(notes) - 1)
        local = t - i * step
        f = notes[i]
        tone = math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * 2 * f * t)
        return 0.5 * tone * envelope(local, length - i * step, release=0.1)

    return render(length, voice)


def expire():
    """The same idea in reverse: a slow glide down as the gear winds out."""
    length = 0.4
    down = sweep(700, 180, length)

    def voice(t):
        return 0.6 * down(t) * envelope(t, length, release=0.2)

    return render(length, voice)


def crash():
    """A low thud plus a burst of noise: face first into the crate."""
    length = 0.5
    rng = random.Random(121)
    thud = sweep(140, 40, length)

    def voice(t):
        noise = rng.uniform(-1, 1) * math.exp(-t * 14)
        return (0.8 * thud(t) * math.exp(-t * 6) + 0.5 * noise) * envelope(t, length, release=0.1)

    return render(length, voice)


EFFECTS = {"eat": eat, "powerup": powerup, "expire": expire, "crash": crash}


def main():
    for name, make in EFFECTS.items():
        samples = make()
        write(name, samples)
        print(f"Wrote sfx/{name}.wav ({len(samples) / RATE:.2f}s)")


if __name__ == "__main__":
    main()
