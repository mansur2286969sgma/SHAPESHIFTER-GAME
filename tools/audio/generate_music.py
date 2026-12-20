#!/usr/bin/env python3
"""
Procedural chiptune music for Shapeshifter (numpy).
Writes looping tracks to assets/audio/music/<name>.ogg (or .wav if ffmpeg is missing):
  menu, village, forest_exploration, coast_exploration, peak_exploration, combat, level_complete
Every track is generated from a seed, a key/scale, a chord progression and a tempo,
so the result is the same every run. Tweak TRACKS below and re-run.
Usage: python tools/audio/generate_music.py
"""
import os
import shutil
import subprocess
import wave

import numpy as np

SR = 32000
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "audio", "music")

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
}
NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


# ------------------------------------------------------------------ instruments
def env(n, a=0.005, d=0.08, s=0.6, r=0.05):
    t = np.arange(n) / SR
    dur = n / SR
    e = np.ones(n) * s
    ai = t < a
    e[ai] = t[ai] / a
    di = (t >= a) & (t < a + d)
    e[di] = 1 - (1 - s) * (t[di] - a) / d
    ri = t > dur - r
    e[ri] *= np.clip((dur - t[ri]) / r, 0, 1)
    return e


def pulse(f, n, duty=0.5, vib=0.0):
    t = np.arange(n) / SR
    ph = f * t + (vib * np.sin(2 * np.pi * 5.5 * t) * np.clip(t - 0.15, 0, None) * f * 0.02 if vib else 0)
    return np.where((ph % 1.0) < duty, 1.0, -1.0)


def tri(f, n):
    t = np.arange(n) / SR
    ph = (f * t) % 1.0
    return 4 * np.abs(ph - 0.5) - 1


def lowpass(x, a=0.25):
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def kick(n):
    t = np.arange(n) / SR
    f = 120 * np.exp(-t * 30) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)


def snare(n, rng):
    t = np.arange(n) / SR
    return (rng.uniform(-1, 1, n) * 0.7 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t * 22)


def hat(n, rng):
    t = np.arange(n) / SR
    x = rng.uniform(-1, 1, n)
    x = x - np.concatenate([[0], x[:-1]])  # crude highpass
    return x * np.exp(-t * 70) * 0.5


# ------------------------------------------------------------------ composer
def compose(cfg):
    rng = np.random.default_rng(cfg["seed"])
    bpm = cfg["bpm"]
    step = 60.0 / bpm / 4.0            # 16th note
    bars = cfg.get("bars", 16)
    n_steps = bars * 16
    total = int(n_steps * step * SR)
    mix = np.zeros(total + SR)
    root = 48 + NOTE[cfg["key"]]       # C3-ish
    scale = SCALES[cfg["scale"]]
    prog = cfg["prog"]                 # scale degrees (0-based), one per bar, repeats
    swing = cfg.get("swing", 0.0)

    def deg_to_midi(deg, octave=0):
        o, d = divmod(deg, 7)
        return root + 12 * (o + octave) + scale[d]

    def place(sig, step_idx, gain):
        off = step_idx * step
        if swing and step_idx % 2 == 1:
            off += step * swing
        s = int(off * SR)
        e = min(len(mix), s + len(sig))
        mix[s:e] += sig[: e - s] * gain

    lead_parts = []
    # melody motif: list of (step, degree offset from chord root, length in steps)
    rhythm_bank = [
        [0, 4, 6, 8, 12],
        [0, 3, 6, 8, 10, 12],
        [0, 2, 4, 8, 11, 14],
        [0, 6, 8, 10, 12],
        [0, 4, 8, 12, 14],
    ]
    motif_a = [rhythm_bank[i] for i in rng.choice(len(rhythm_bank), 2)]
    motif_b = [rhythm_bank[i] for i in rng.choice(len(rhythm_bank), 2)]
    contour_a = rng.integers(-2, 5, 8)
    contour_b = rng.integers(-1, 6, 8)

    for bar in range(bars):
        chord = prog[bar % len(prog)]
        base = bar * 16
        section_b = (bar // 8) % 2 == 1
        # --- bass
        bpat = cfg.get("bass", [0, 8]) if not section_b else cfg.get("bass_b", cfg.get("bass", [0, 8]))
        for k, s in enumerate(bpat):
            nxt = bpat[k + 1] if k + 1 < len(bpat) else 16
            n = int((nxt - s) * step * SR * 0.9)
            m = deg_to_midi(chord, -1) + (12 if (cfg.get("octave_bass") and k % 2) else 0)
            place(tri(midi_hz(m), n) * env(n, d=0.1, s=0.7), base + s, 0.32)
        # --- arpeggio (chord tones)
        arp = cfg.get("arp")
        if arp:
            tones = [chord, chord + 2, chord + 4, chord + 7]
            for s in range(0, 16, arp):
                deg = tones[(s // arp) % len(tones)]
                n = int(step * arp * SR * 0.8)
                sig = pulse(midi_hz(deg_to_midi(deg, 1)), n, 0.25) * env(n, d=0.06, s=0.3, r=0.03)
                place(sig, base + s, 0.06)
        # --- pad (soft sustained chord) for calmer tracks
        if cfg.get("pad"):
            n = int(16 * step * SR)
            sig = np.zeros(n)
            for dd in (0, 2, 4):
                sig += tri(midi_hz(deg_to_midi(chord + dd, 0)), n)
            place(lowpass(sig / 3 * env(n, a=0.3, d=0.2, s=0.8, r=0.4), 0.08), base, 0.10)
        # --- melody (skip some bars to breathe)
        if cfg.get("melody", True) and not (bar % 4 == 3 and rng.random() < 0.5):
            motif = (motif_b if section_b else motif_a)[bar % 2]
            contour = contour_b if section_b else contour_a
            for k, s in enumerate(motif):
                nxt = motif[k + 1] if k + 1 < len(motif) else 16
                length = max(1, nxt - s)
                off = int(contour[(k + bar) % len(contour)])
                deg = chord + (off if k else [0, 2, 4][bar % 3])  # strong beat = chord tone
                if cfg.get("pentatonic") and (deg % 7) in (3, 6):
                    deg += 1
                n = int(length * step * SR * 0.92)
                f = midi_hz(deg_to_midi(deg, cfg.get("lead_oct", 1)))
                sig = pulse(f, n, cfg.get("duty", 0.5), vib=1.0) * env(n, d=0.12, s=0.55, r=0.06)
                lead_parts.append((sig, base + s))
        # --- drums
        dr = cfg.get("drums", "light")
        for s in range(16):
            st = base + s
            if dr in ("full", "drive") and s in (0, 8) or (dr == "drive" and s in (6, 10)):
                place(kick(int(0.25 * SR)), st, 0.55)
            if dr in ("full", "drive") and s in (4, 12):
                place(snare(int(0.18 * SR), rng), st, 0.22)
            if dr == "light" and s == 0 and bar % 2 == 0:
                place(kick(int(0.25 * SR)), st, 0.35)
            if dr != "none" and s % (2 if dr != "light" else 4) == 0:
                place(hat(int(0.05 * SR), rng), st, 0.12 if s % 4 else 0.16)

    lead = np.zeros_like(mix)
    for sig, st in lead_parts:
        s = int(st * step * SR)
        e = min(len(lead), s + len(sig))
        lead[s:e] += sig[: e - s]
    lead = lowpass(lead, cfg.get("lead_tone", 0.35))
    # echo on the lead
    if cfg.get("echo"):
        dl = int(step * 3 * SR)
        echo = np.zeros_like(lead)
        echo[dl:] = lead[:-dl] * 0.3
        lead += echo
    mix += lead * cfg.get("lead_gain", 0.11)

    # Wrap the tail (release/echo past the loop point) back to the start, so the loop is seamless
    tail = mix[total:]
    mix = mix[:total]
    mix[: len(tail)] += tail
    peak = np.max(np.abs(mix)) or 1.0
    return (mix / peak * 0.8).astype(np.float32)


TRACKS = {
    "menu": dict(seed=11, bpm=84, key="F", scale="major", prog=[0, 5, 3, 4], arp=2, pad=True, drums="none", pentatonic=True, echo=True, lead_tone=0.25, duty=0.25, bars=16),
    "village": dict(seed=3, bpm=92, key="F", scale="major", prog=[0, 5, 3, 4, 0, 3, 4, 4], arp=2, pad=True, drums="light", pentatonic=True, echo=True, duty=0.25, bars=16),
    "forest_exploration": dict(seed=7, bpm=100, key="D", scale="dorian", prog=[0, 5, 2, 6], arp=2, drums="light", bass=[0, 6, 8, 14], pentatonic=True, echo=True, lead_tone=0.3, bars=16),
    "coast_exploration": dict(seed=21, bpm=108, key="A", scale="mixolydian", prog=[0, 6, 3, 0, 0, 6, 3, 4], arp=4, drums="full", swing=0.33, bass=[0, 3, 8, 11], pentatonic=True, bars=16),
    "peak_exploration": dict(seed=42, bpm=96, key="E", scale="minor", prog=[0, 3, 5, 4], arp=2, pad=True, drums="light", pentatonic=True, echo=True, lead_tone=0.22, duty=0.25, bars=16),
    "caves_exploration": dict(seed=64, bpm=88, key="B", scale="minor", prog=[0, 5, 3, 4, 0, 5, 6, 4], arp=4, pad=True, drums="light", pentatonic=True, echo=True, lead_tone=0.2, duty=0.125, bars=16),
    "sky_exploration": dict(seed=77, bpm=104, key="G", scale="lydian", prog=[0, 1, 4, 0, 5, 1, 3, 4], arp=4, pad=True, drums="light", pentatonic=False, echo=True, lead_tone=0.25, duty=0.25, bars=16),
    "combat": dict(seed=99, bpm=140, key="C", scale="minor", prog=[0, 5, 6, 0, 0, 5, 3, 4], arp=2, drums="drive", bass=[0, 2, 4, 6, 8, 10, 12, 14], octave_bass=True, lead_oct=1, duty=0.5, lead_gain=0.12, bars=16),
    "boss": dict(seed=666, bpm=152, key="D", scale="minor", prog=[0, 0, 5, 6, 0, 0, 3, 4], arp=2, drums="drive", bass=[0, 2, 4, 6, 8, 10, 12, 14], octave_bass=True, lead_oct=1, duty=0.25, lead_gain=0.13, bars=16),
    "level_complete": dict(seed=5, bpm=112, key="C", scale="major", prog=[0, 3, 4, 0], arp=2, pad=True, drums="light", pentatonic=True, echo=True, duty=0.25, bars=8),
}


def write(name, data):
    os.makedirs(OUT_DIR, exist_ok=True)
    wav_path = os.path.join(OUT_DIR, name + ".wav")
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with wave.open(wav_path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    if shutil.which("ffmpeg"):
        ogg = os.path.join(OUT_DIR, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
        os.remove(wav_path)
        return ogg
    return wav_path


if __name__ == "__main__":
    import sys
    only = set(sys.argv[1:])  # e.g. python3 generate_music.py sky_exploration
    for name, cfg in TRACKS.items():
        if only and name not in only:
            continue
        print("->", write(name, compose(cfg)))
