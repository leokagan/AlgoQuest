#!/usr/bin/env python3
"""Composes ALGO QUEST's original chiptune music and encodes it into AlgoQuest/Resources/Music.

Run:  python3 tools/music/generate.py   (standard library only)
Needs macOS `afconvert`. The output is deterministic.

The world tracks are calm thinking music: bass, soft chords, a quiet pulse and a sparse
melody. The menu is a little more cheerful.
"""
import cmath, json, math, random, subprocess, sys, tempfile, wave
from array import array
from functools import lru_cache
from pathlib import Path

RATE = 32000
# Each encoded loop carries this much of itself on both sides, so the AAC codec sees
# the real neighbouring samples at the loop point. The app trims it off again.
PAD = 4096
OUT = Path(__file__).resolve().parents[2] / "AlgoQuest/Resources/Music"

def db(value):
    return 10 ** (value / 20)

LOOP_RMS, WIN_RMS, RETRY_RMS = db(-21), db(-19), db(-24)

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "minor": [0, 2, 3, 5, 7, 8, 10],
}

# Melodies are written as "degree:eighths" per bar. Degrees count up the scale from the
# tonic (7 is one octave up), "." is a rest. Chords are the degree of their root.
TRACKS = {
    "menu": dict(
        tonic=60, scale="major", bpm=100, duty=0.25,
        chords_a=[0, 5, 3, 4], chords_b=[3, 0, 1, 4],
        a=["4:2 .:1 2:1 4:2 7:2", "5:3 4:1 2:4", ".:2 3:2 5:2 3:2", "4:3 1:1 .:4"],
        b=["5:4 .:2 7:2", "4:3 2:1 4:4", "3:2 5:2 8:4", "6:2 4:2 .:4"]),
    "basics": dict(
        tonic=55, scale="major", bpm=90, duty=0.5,
        chords_a=[0, 3, 0, 4], chords_b=[5, 3, 1, 4],
        a=["7:4 9:4", "10:6 .:2", ".:4 9:2 7:2", "8:4 .:4"],
        b=["9:4 .:4", "10:4 9:4", ".:4 8:4", "11:6 .:2"]),
    "variables": dict(
        tonic=53, scale="lydian", bpm=86, duty=0.5,
        chords_a=[0, 1, 0, 1], chords_b=[5, 1, 2, 1],
        a=["11:4 9:4", "10:6 .:2", ".:4 7:4", "8:4 .:4"],
        b=["9:4 .:4", "12:4 10:4", ".:4 11:4", "8:6 .:2"]),
    "decisions": dict(
        tonic=50, scale="dorian", bpm=86, duty=0.25,
        chords_a=[0, 3, 0, 6], chords_b=[2, 3, 6, 0],
        a=["7:4 9:4", ".:4 10:4", "9:6 .:2", "8:4 .:4"],
        b=["9:4 11:4", "10:4 .:4", "10:4 8:4", "7:6 .:2"]),
    "loops": dict(
        tonic=57, scale="major", bpm=90, duty=0.5,
        chords_a=[0, 5, 1, 4], chords_b=[3, 4, 2, 5],
        a=["4:4 2:4", "5:4 .:4", "3:4 1:4", "4:6 .:2"],
        b=["7:4 5:4", "8:4 .:4", "6:4 9:4", "7:6 .:2"]),
    "final": dict(
        tonic=52, scale="minor", bpm=88, duty=0.25,
        chords_a=[0, 5, 2, 6], chords_b=[3, 0, 5, 6],
        a=["7:4 11:4", "9:6 .:2", "9:4 11:4", "10:4 .:4"],
        b=["10:4 12:4", "11:6 .:2", ".:4 9:4", "8:4 10:4"]),
}

# (start in seconds, midi note, length in seconds)
JINGLES = {
    "win": [(0.00, 72, .14), (0.12, 76, .14), (0.24, 79, .14), (0.36, 84, .40),
            (0.74, 81, .14), (0.90, 84, .60), (0.36, 64, .50), (0.90, 67, .60), (0.90, 48, .60)],
    "retry": [(0.00, 69, .30), (0.30, 65, .34), (0.66, 67, .70), (0.00, 50, .62), (0.66, 48, .70)],
}

def pitch(spec, degree):
    octave, step = divmod(degree, 7)
    return spec["tonic"] + 12 * octave + SCALES[spec["scale"]][step]

SIZE = 2048
SINE = [math.sin(2 * math.pi * i / SIZE) for i in range(SIZE)]

@lru_cache(maxsize=None)
def table(kind, midi, duty):
    """One cycle of a band-limited pulse or triangle wave."""
    f = 440.0 * 2 ** ((midi - 69) / 12)
    limit = 3200 if kind == "pulse" else 2400
    cycle = [0.0] * SIZE
    for k in range(1, max(2, int(limit / f) + 1)):
        if kind == "pulse":
            amp, shift = math.sin(math.pi * k * duty) * 2 / (math.pi * k), int(SIZE * (0.25 - k * duty / 2))
        elif k % 2:
            amp, shift = (-1) ** (k // 2) * 8 / (math.pi * k) ** 2, 0
        else:
            continue
        for i in range(SIZE):
            cycle[i] += amp * SINE[(k * i + shift) % SIZE]
    return cycle

@lru_cache(maxsize=None)
def tone(kind, midi, seconds, duty=0.5, attack=0.012, release=0.08, decay=0.0):
    """A note with a soft attack and release."""
    n = int((seconds + release) * RATE)
    cycle = table(kind, midi, duty)
    step = 440.0 * 2 ** ((midi - 69) / 12) * SIZE / RATE
    rise, fall = attack * RATE, release * RATE
    fade = math.exp(-1 / (decay * RATE)) if decay else 1.0
    out, gain = [0.0] * n, 1.0
    for i in range(n):
        env = i / rise if i < rise else 1.0
        if n - i < fall:
            env *= (n - i) / fall
        out[i] = cycle[int(i * step) % SIZE] * env * gain
        gain *= fade
    return out

def noise(rng, seconds, low, high):
    """A short filtered hiss or thump."""
    n = int(seconds * RATE)
    a, b = 1 - math.exp(-2 * math.pi * high / RATE), 1 - math.exp(-2 * math.pi * low / RATE)
    top = bottom = 0.0
    hit = []
    for i in range(n):
        top += a * (rng.uniform(-1, 1) - top)
        bottom += b * (top - bottom)
        hit.append((top - bottom) * min(1, i / (0.004 * RATE)) * math.exp(-i / (n / 5)))
    peak = max(map(abs, hit))
    return [x / peak for x in hit]

def add(buf, at, sound, gain):
    """Mixes a sound in, wrapping its tail to the start so that the loop has no seam."""
    size, at = len(buf), int(at)
    for i, x in enumerate(sound):
        buf[(at + i) % size] += x * gain

def soften(buf, cutoff=3800):
    """A gentle low-pass, warmed up on the loop's end so that the result stays periodic."""
    a = 1 - math.exp(-2 * math.pi * cutoff / RATE)
    one = two = 0.0
    for x in buf[-4096:]:
        one += a * (x - one)
        two += a * (one - two)
    out = []
    for x in buf:
        one += a * (x - one)
        two += a * (one - two)
        out.append(two)
    return out

def rms_of(samples):
    return math.sqrt(sum(x * x for x in samples) / len(samples))

def scaled(samples, rms):
    factor = rms / rms_of(samples)
    return [x * factor for x in samples]

def compose(name, spec):
    rng = random.Random(name)
    menu = name == "menu"
    eighth = round(RATE * 30 / spec["bpm"])
    seconds = eighth / RATE
    bar = eighth * 8
    buf = [0.0] * (bar * 16)
    hats = [noise(rng, 0.05, 2500, 5000) for _ in range(4)]
    thump = noise(rng, 0.09, 80, 400)
    # Four sections: A, A with a soft second voice, B, and a resting A.
    for section, (part, chords) in enumerate([("a", "chords_a"), ("a", "chords_a"),
                                              ("b", "chords_b"), ("a", "chords_a")]):
        for i in range(4):
            start = (section * 4 + i) * bar
            root = spec[chords][i]

            bass, fifth = pitch(spec, root) - 12, pitch(spec, root + 4) - 12
            if bass > 55:
                bass, fifth = bass - 12, fifth - 12
            add(buf, start, tone("triangle", bass, seconds * 3.6, attack=0.03, release=0.2), 0.30)
            add(buf, start + 4 * eighth, tone("triangle", fifth, seconds * 3.4, attack=0.03, release=0.2), 0.24)
            for degree in (root, root + 2, root + 4):
                add(buf, start, tone("triangle", pitch(spec, degree), seconds * 7.4, attack=0.25, release=0.6), 0.065)

            # A steady, very quiet pulse: a soft chord note on beats two and four.
            for step, degree in ((2, root + 2), (6, root + 4)):
                pluck = tone("pulse", pitch(spec, degree), seconds * 1.2, attack=0.02, decay=0.25)
                add(buf, start + step * eighth, pluck, 0.04 if section != 3 else 0.03)
                if section != 3:
                    add(buf, start + step * eighth, hats[i], 0.014)
            if menu:
                for step, degree in enumerate((root, root + 2, root + 4, root + 2) * 2):
                    add(buf, start + step * eighth, tone("pulse", pitch(spec, degree), seconds * 0.8, decay=0.18), 0.035)
                add(buf, start, thump, 0.05)

            at = 0
            for index, item in enumerate(spec[part][i].split()):
                degree, length = item.split(":")
                length = int(length)
                # The last section only answers in every other bar.
                if degree != "." and not (section == 3 and i % 2 == 1 and index):
                    kind = "pulse" if menu and section != 3 else "triangle"
                    note = tone(kind, pitch(spec, int(degree)), seconds * length * 0.9, spec["duty"],
                                attack=0.015 if menu else 0.04, release=0.2, decay=1.4)
                    gain = 0.16 if menu else 0.15
                    add(buf, start + at * eighth, note, gain)
                    add(buf, start + (at + 3) * eighth, note, gain * 0.2)
                    if section == 1:
                        low = tone("triangle", pitch(spec, int(degree) - 5), seconds * length * 0.9,
                                   attack=0.06, release=0.2)
                        add(buf, start + at * eighth, low, 0.04)
                at += length
            assert at == 8, f"{name} {part} bar {i} has {at} eighths"
    return scaled(soften(buf), LOOP_RMS)

def jingle(notes, rms):
    end = max(at + length for at, _, length in notes) + 0.3
    buf = [0.0] * int(end * RATE)
    for at, midi, length in notes:
        kind = "pulse" if midi >= 72 else "triangle"
        add(buf, at * RATE, tone(kind, midi, length, 0.25, release=0.2, decay=0.7), 0.32 if midi < 60 else 0.22)
    buf = soften(buf, 5000)
    fade = int(0.02 * RATE)
    for i in range(fade):
        buf[i] *= i / fade
        buf[-1 - i] *= i / fade
    return scaled(buf, rms)

def write_wav(path, samples):
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(RATE)
        pcm = array("h", (round(max(-1, min(1, x)) * 32767) for x in samples))
        if sys.byteorder == "big":
            pcm.byteswap()
        w.writeframes(pcm.tobytes())

def read_wav(path):
    with wave.open(str(path), "rb") as w:
        pcm = array("h", w.readframes(w.getnframes()))
    if sys.byteorder == "big":
        pcm.byteswap()
    return [x / 32767 for x in pcm]

def fft(x):
    n = len(x)
    if n == 1:
        return x
    even, odd = fft(x[0::2]), fft(x[1::2])
    turned = [cmath.exp(-2j * math.pi * k / n) * odd[k] for k in range(n // 2)]
    return [e + t for e, t in zip(even, turned)] + [e - t for e, t in zip(even, turned)]

def in_key_share(samples, spec):
    """How much of the tonal energy (60-2000 Hz) falls on notes of the key."""
    size = 16384
    window = [0.5 - 0.5 * math.cos(2 * math.pi * i / size) for i in range(size)]
    power = [0.0] * (size // 2)
    for start in range(0, len(samples) - size, size * 4):
        spectrum = fft([samples[start + i] * window[i] for i in range(size)])
        for k in range(size // 2):
            power[k] += abs(spectrum[k]) ** 2
    inside = total = 0.0
    # Only spectral peaks, so that window leakage between low semitones is not counted.
    for k in range(int(60 * size / RATE), int(2000 * size / RATE)):
        if power[k] > power[k - 1] and power[k] > power[k + 1]:
            a, b, c = (math.log(power[k + d] + 1e-12) for d in (-1, 0, 1))
            exact = (k + 0.5 * (a - c) / (a - 2 * b + c)) * RATE / size
            total += power[k]
            if round(69 + 12 * math.log2(exact / 440) - spec["tonic"]) % 12 in SCALES[spec["scale"]]:
                inside += power[k]
    return inside / total

def decibels(value):
    return 20 * math.log10(value)

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    manifest, total = {}, 0
    # The first three are the samples to listen to.
    for name in ["menu", "basics", "win", "variables", "decisions", "loops", "final", "retry"]:
        spec = TRACKS.get(name)
        pad = PAD if spec else 0
        samples = compose(name, spec) if spec else jingle(JINGLES[name], WIN_RMS if name == "win" else RETRY_RMS)
        with tempfile.TemporaryDirectory() as tmp:
            source, decoded = Path(tmp) / "source.wav", Path(tmp) / "decoded.wav"
            target = OUT / f"music_{name}.m4a"
            write_wav(source, samples[len(samples) - pad:] + samples + samples[:pad])
            subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "64000", source, target], check=True)
            subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16", target, decoded], check=True)
            out = read_wav(decoded)[pad:pad + len(samples)]
        assert len(out) == len(samples), f"{name}: decoded too short"
        manifest[name] = {"start": pad, "frames": len(samples)}
        manifest[f"music_{name}"] = manifest.pop(name)
        total += target.stat().st_size

        rms, peak = rms_of(out), max(map(abs, out))
        error = rms_of([a - b for a, b in zip(out, samples)]) / rms
        line = (f"{name:9} {len(out) / RATE:5.1f}s {target.stat().st_size // 1024:4}KB "
                f"rms {decibels(rms):6.1f}dB peak {decibels(peak):6.1f}dB codec-error {error:.3f}")
        assert 0.03 < rms and peak < 0.8 and error < 0.2, line
        if spec:
            jump = abs(out[0] - out[-1])
            steps = sorted(abs(b - a) for a, b in zip(out, out[1:]))
            usual = steps[int(len(steps) * 0.999)]
            share = in_key_share(out, spec)
            # Loudness of each two-second stretch, to rule out sudden accents and drops.
            windows = [rms_of(out[i:i + 2 * RATE]) for i in range(0, len(out) - 2 * RATE, RATE)]
            swing = decibels(max(windows) / min(windows))
            line += f" seam {jump:.4f}/{usual:.4f} in-key {share:.3f} swing {swing:.1f}dB"
            assert jump <= usual and share > 0.95 and swing < 8, line
        print(line, flush=True)
    (OUT / "music_manifest.json").write_text(json.dumps(manifest, indent=1) + "\n")
    print(f"total {total / 1e6:.2f} MB")

if __name__ == "__main__":
    main()
