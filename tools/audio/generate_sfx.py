#!/usr/bin/env python3
"""
Procedural 8-bit chiptune WAV sound effect generator for Shapeshifter.
Generates all gameplay SFX as real 16-bit PCM WAV files in assets/audio/sfx/.
No external dependencies required (uses Python's built-in wave, math, struct, random).
"""
import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(BASE_DIR, "assets", "audio", "sfx")


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(SFX_DIR, exist_ok=True)
    path = os.path.join(SFX_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def synth_tone(
    duration: float,
    freq_start: float,
    freq_end: float,
    wave_type: str = "square",
    volume: float = 0.4,
    noise_mix: float = 0.0,
    attack: float = 0.01,
    vib_hz: float = 0.0,
    vib_depth: float = 0.0,
) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    out = []
    phase = 0.0
    rng = random.Random(42)
    for i in range(n):
        t = i / SAMPLE_RATE
        prog = i / max(1, n - 1)
        freq = freq_start + (freq_end - freq_start) * prog
        if vib_hz > 0.0:
            freq += math.sin(2.0 * math.pi * vib_hz * t) * vib_depth
        phase += freq / SAMPLE_RATE
        p = phase % 1.0
        if wave_type == "square":
            val = 1.0 if p < 0.5 else -1.0
        elif wave_type == "triangle":
            val = 4.0 * abs(p - 0.5) - 1.0
        elif wave_type == "saw":
            val = 2.0 * p - 1.0
        else:
            val = math.sin(2.0 * math.pi * p)

        if noise_mix > 0.0:
            val = val * (1.0 - noise_mix) + (rng.uniform(-1.0, 1.0) * noise_mix)

        env = 1.0 - prog
        if t < attack and attack > 0.0:
            env *= t / attack
        out.append(val * env * volume)
    return out


def synth_notes(notes: list[tuple[float, float, str, float]]) -> list[float]:
    out = []
    for freq, dur, wtype, vol in notes:
        out.extend(synth_tone(dur, freq, freq, wtype, vol, 0.0, 0.005))
    return out


def generate_all_sfx() -> int:
    sfx_defs = {
        "jump.wav": synth_tone(0.14, 240.0, 560.0, "square", 0.35),
        "land.wav": synth_tone(0.09, 140.0, 65.0, "triangle", 0.38, noise_mix=0.35),
        "attack_hit.wav": synth_tone(0.11, 210.0, 85.0, "square", 0.42, noise_mix=0.4),
        "human_punch.wav": synth_tone(0.1, 320.0, 140.0, "square", 0.36, noise_mix=0.25),
        "human_pickup.wav": synth_notes([(440.0, 0.05, "square", 0.32), (660.0, 0.07, "square", 0.35)]),
        "human_throw.wav": synth_tone(0.14, 480.0, 180.0, "triangle", 0.36, noise_mix=0.2),
        "bear_smash.wav": synth_tone(0.22, 130.0, 45.0, "saw", 0.48, noise_mix=0.5),
        "bear_push.wav": synth_tone(0.14, 95.0, 75.0, "saw", 0.32, noise_mix=0.45),
        "fox_dash.wav": synth_tone(0.16, 620.0, 260.0, "triangle", 0.36, noise_mix=0.3),
        "bird_fly.wav": synth_tone(0.12, 340.0, 480.0, "sine", 0.28, noise_mix=0.25),
        "bird_dive.wav": synth_tone(0.24, 780.0, 220.0, "saw", 0.4, noise_mix=0.2),
        "fish_swim.wav": synth_tone(0.14, 280.0, 390.0, "sine", 0.26, vib_hz=18.0, vib_depth=35.0),
        "fish_swim_burst.wav": synth_tone(0.18, 320.0, 640.0, "triangle", 0.36, noise_mix=0.25),
        "tiger_cut.wav": synth_tone(0.12, 880.0, 260.0, "saw", 0.4, noise_mix=0.35),
        "tiger_climb.wav": synth_tone(0.08, 220.0, 310.0, "square", 0.25, noise_mix=0.3),
        "transform_first.wav": synth_notes([
            (330.0, 0.08, "square", 0.36),
            (440.0, 0.08, "square", 0.38),
            (554.37, 0.08, "square", 0.4),
            (659.25, 0.14, "square", 0.42),
            (880.0, 0.22, "square", 0.44),
        ]),
        "transform_short.wav": synth_tone(0.12, 360.0, 720.0, "triangle", 0.34),
        "refund.wav": synth_notes([
            (587.33, 0.06, "square", 0.35),
            (880.0, 0.11, "square", 0.38),
        ]),
        "collect.wav": synth_notes([
            (523.25, 0.07, "square", 0.36),
            (659.25, 0.07, "square", 0.38),
            (783.99, 0.08, "square", 0.4),
            (1046.5, 0.16, "square", 0.42),
        ]),
        "hurt.wav": synth_tone(0.18, 240.0, 90.0, "saw", 0.44, noise_mix=0.4),
        "water_splash.wav": synth_tone(0.2, 320.0, 110.0, "sine", 0.35, noise_mix=0.65),
        "gate_open.wav": synth_notes([
            (261.63, 0.08, "triangle", 0.36),
            (329.63, 0.08, "triangle", 0.38),
            (392.0, 0.14, "triangle", 0.4),
        ]),
        "level_complete.wav": synth_notes([
            (523.25, 0.1, "square", 0.38),
            (659.25, 0.1, "square", 0.38),
            (783.99, 0.1, "square", 0.4),
            (1046.5, 0.26, "square", 0.44),
        ]),
        "checkpoint.wav": synth_notes([
            (440.0, 0.07, "triangle", 0.34),
            (659.25, 0.13, "triangle", 0.38),
        ]),
        # --- v3 additions
        "spark.wav": synth_notes([(1318.5, 0.03, "square", 0.22), (1760.0, 0.05, "square", 0.24)]),
        "bounce.wav": synth_tone(0.22, 160.0, 620.0, "triangle", 0.42, vib_hz=24.0, vib_depth=40.0),
        "stomp.wav": synth_notes([(196.0, 0.04, "square", 0.4), (392.0, 0.08, "square", 0.36)]),
        "enemy_die.wav": synth_tone(0.24, 520.0, 90.0, "square", 0.36, noise_mix=0.45),
        "frog_hop.wav": synth_tone(0.08, 300.0, 520.0, "sine", 0.2),
        "death.wav": synth_notes([(392.0, 0.1, "square", 0.36), (311.1, 0.1, "square", 0.36), (233.1, 0.24, "square", 0.38)]),
        "achievement.wav": synth_notes([(659.25, 0.07, "square", 0.34), (783.99, 0.07, "square", 0.36), (987.77, 0.07, "square", 0.38), (1318.5, 0.22, "triangle", 0.42)]),
        "star.wav": synth_notes([(1046.5, 0.05, "triangle", 0.4), (1568.0, 0.14, "triangle", 0.42)]),
        "mole_dig.wav": synth_tone(0.16, 110.0, 70.0, "triangle", 0.4, noise_mix=0.7),
        "yeti_roar.wav": synth_tone(0.7, 120.0, 70.0, "saw", 0.5, noise_mix=0.45, vib_hz=9.0, vib_depth=12.0),
        "boss_hit.wav": synth_tone(0.18, 260.0, 120.0, "square", 0.46, noise_mix=0.35),
        "ice_break.wav": synth_tone(0.3, 1800.0, 400.0, "saw", 0.34, noise_mix=0.6),
        "ui_click.wav": synth_tone(0.04, 880.0, 880.0, "square", 0.22),
        # --- v8 additions
        "berry.wav": synth_notes([(784.0, 0.05, "triangle", 0.34), (987.77, 0.05, "triangle", 0.36), (1174.66, 0.12, "sine", 0.38)]),
        "seed_spit.wav": synth_tone(0.1, 900.0, 300.0, "square", 0.28, noise_mix=0.35),
        "shadow_shift.wav": synth_tone(0.45, 520.0, 130.0, "triangle", 0.42, noise_mix=0.15, vib_hz=14.0, vib_depth=60.0),
        # --- v16: footsteps (quiet)
        "step.wav": synth_tone(0.045, 180.0, 120.0, "triangle", 0.16, noise_mix=0.75),
        "step_heavy.wav": synth_tone(0.1, 90.0, 55.0, "triangle", 0.3, noise_mix=0.55),
        # --- v11: Great Burrower
        "worm_rumble.wav": synth_tone(0.6, 55.0, 45.0, "triangle", 0.5, noise_mix=0.8, vib_hz=18.0, vib_depth=8.0),
        "worm_burst.wav": synth_tone(0.35, 200.0, 50.0, "saw", 0.5, noise_mix=0.65),
        "worm_clang.wav": synth_notes([(523.25, 0.05, "square", 0.42), (392.0, 0.05, "square", 0.4), (261.63, 0.25, "triangle", 0.42)]),
    }

    import sys
    only = set(sys.argv[1:])  # e.g. python3 generate_sfx.py berry.wav
    n = 0
    for fname, samples in sfx_defs.items():
        if only and fname not in only:
            continue
        write_wav(fname, samples)
        n += 1
    return n


if __name__ == "__main__":
    count = generate_all_sfx()
    print(f"Generated {count} chiptune WAV sound effects in {SFX_DIR}")
