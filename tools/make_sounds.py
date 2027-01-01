"""Make the game's sounds from scratch, so they cost nothing and belong to the project.

Run: python3 tools/make_sounds.py   (only needs Python; writes sounds/*.wav)
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "sounds"


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix(base, extra, at=0.0, gain=1.0):
    start = int(RATE * at)
    if len(base) < start + len(extra):
        base.extend([0.0] * (start + len(extra) - len(base)))
    for index, value in enumerate(extra):
        base[start + index] += value * gain
    return base


def tone(freq, seconds, decay, end_freq=None, harmonics=((1, 1.0),)):
    """A struck note: it starts loud and dies away. Each part is (multiple, loudness)."""
    out, phase = [], 0.0
    count = int(RATE * seconds)
    for index in range(count):
        along = index / count
        phase += 2 * math.pi * (freq + ((end_freq or freq) - freq) * along) / RATE
        loud = math.exp(-decay * index / RATE)
        out.append(loud * sum(gain * math.sin(phase * times) for times, gain in harmonics))
    return out


def noise(rng, seconds, decay, low_pass):
    """A burst of noise. low_pass is 0 to 1, and lower is duller."""
    out, last = [], 0.0
    for index in range(int(RATE * seconds)):
        last += low_pass * (rng.uniform(-1, 1) - last)
        out.append(last * math.exp(-decay * index / RATE))
    return out


def knock(rng, pitch=1.0):
    """A hammer on wood."""
    out = tone(240 * pitch, 0.16, 38, 190 * pitch, ((1, 0.8), (2.7, 0.35), (4.9, 0.15)))
    return mix(out, noise(rng, 0.05, 90, 0.5), gain=0.9)


def creak(rng, seconds):
    """Wood groaning: quick little slips that speed up as it gives way."""
    out, at = silence(seconds), 0.0
    while at < seconds - 0.08:
        along = at / seconds
        slip = tone(150 + 170 * along + rng.uniform(-20, 20), 0.05, 60, None, ((1, 0.7), (3.1, 0.4)))
        mix(out, slip, at, 0.35 + 0.5 * along)
        at += 0.055 - 0.035 * along + rng.uniform(0, 0.012)
    return out


def glass(rng):
    out = noise(rng, 0.12, 30, 0.95)
    for _ in range(26):
        ping = tone(rng.uniform(2300, 6800), 0.25, rng.uniform(14, 34))
        mix(out, ping, rng.uniform(0, 0.4) ** 1.4, rng.uniform(0.08, 0.28))
    return out


def gust(rng, seconds):
    """Wind: dull noise that swells, wavers and dies away."""
    out, slow, fast = [], 0.0, 0.0
    count = int(RATE * seconds)
    for index in range(count):
        along = index / count
        swell = math.sin(math.pi * along) ** 1.3
        waver = 0.75 + 0.25 * math.sin(along * 31 + 2 * math.sin(along * 9))
        fast += (0.03 + 0.10 * swell * waver) * (rng.uniform(-1, 1) - fast)
        slow += 0.006 * (fast - slow)
        out.append((fast - slow) * swell * waver)
    return out


def shower(rng, seconds):
    """Rain: bright, steady noise with single drops in it."""
    out = [value * math.sin(math.pi * index / (RATE * seconds)) ** 0.5
           for index, value in enumerate(noise(rng, seconds, 0, 0.55))]
    for _ in range(int(seconds * 45)):
        drop = tone(rng.uniform(1400, 3600), 0.03, 150)
        mix(out, drop, rng.uniform(0.1, seconds - 0.2), rng.uniform(0.1, 0.35))
    return out


def stones(rng, seconds, count):
    """Small stones knocking together, thickest in the middle."""
    out = silence(seconds)
    for _ in range(count):
        at = seconds * (rng.random() + rng.random()) / 2 * 0.85
        click = mix(noise(rng, 0.03, 130, 0.85), tone(rng.uniform(900, 2600), 0.02, 200), gain=0.4)
        mix(out, click, at, rng.uniform(0.2, 0.8))
    return out


def motor(seconds):
    """A drill driver slowing down as the screw bites."""
    out, phase = [], 0.0
    count = int(RATE * seconds)
    for index in range(count):
        along = index / count
        phase += 2 * math.pi * (190 - 60 * along) / RATE
        out.append(sum(math.sin(phase * times) / times for times in (1, 2, 3, 5)) * (0.7 + 0.3 * along))
    return out


def chime(notes, gap, decay=6.0):
    out = []
    for index, freq in enumerate(notes):
        mix(out, tone(freq, 0.6, decay, None, ((1, 0.7), (2, 0.2), (3, 0.08))), gap * index, 0.6)
    return out


def save(name, samples):
    # Even out the loudness, and fade the end so nothing clicks.
    peak = max(abs(value) for value in samples)
    fade = int(RATE * 0.01)
    data = bytearray()
    for index, value in enumerate(samples):
        edge = min(1.0, (len(samples) - index) / fade)
        data += struct.pack("<h", int(value / peak * 0.8 * edge * 32767))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(bytes(data))


def main():
    rng = random.Random(7)
    OUT.mkdir(exist_ok=True)
    save("place", mix(knock(rng), knock(rng, 1.12), 0.13, 0.9))
    save("pull", mix(creak(rng, 0.16), knock(rng, 0.8), 0.15, 0.6))
    roof = tone(78, 0.5, 9, 48, ((1, 1.0), (2.1, 0.3)))
    save("roof", mix(mix(roof, noise(rng, 0.3, 16, 0.12), gain=1.6), knock(rng, 0.7), 0.02, 0.4))
    save("creak", creak(rng, 0.75))
    save("glass", glass(rng))
    save("rewind", tone(300, 0.22, 7, 620, ((1, 0.6), (2, 0.15))))
    hammer = silence(0.1)
    for index in range(7):
        mix(hammer, knock(rng, rng.uniform(0.85, 1.2)), index * 0.17 + rng.uniform(0, 0.04), 0.8)
    save("hammer", hammer)
    # A hammer on a nail: a bright ping over a dull knock.
    ping = tone(1850, 0.12, 45, None, ((1, 0.5), (1.52, 0.35), (2.31, 0.2)))
    save("hit", mix(knock(rng, 0.8), ping, gain=0.45))
    save("bend", tone(900, 0.35, 9, 420, ((1, 0.6), (1.5, 0.4), (2.7, 0.2))))
    split = mix(noise(rng, 0.18, 22, 0.8), noise(rng, 0.08, 50, 0.9), 0.07)
    save("split", mix(split, tone(420, 0.1, 40, 180), gain=0.7))
    save("gun", mix(mix(noise(rng, 0.2, 28, 0.6), knock(rng, 0.7), gain=1.2), noise(rng, 0.2, 20, 0.95), 0.05, 0.35))
    save("wind", gust(rng, 2.6))
    save("right", chime([523.25], 0.1, 9))
    save("wrong", tone(170, 0.25, 12, 130, ((1, 0.8), (2, 0.2))))
    save("goal", chime([523.25, 659.25, 783.99], 0.1))
    save("passed", chime([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5], 0.13, 4.5))
    save("rake", stones(rng, 0.38, 60))
    thud = tone(95, 0.22, 20, 52, ((1, 1.0), (2.2, 0.2)))
    save("tamp", mix(thud, stones(rng, 0.2, 22), 0.01, 0.5))
    save("rain", shower(rng, 2.5))
    save("drill", motor(1.5))
    save("glue", noise(rng, 0.16, 14, 0.06))


if __name__ == "__main__":
    main()
