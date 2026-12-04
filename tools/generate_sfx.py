#!/usr/bin/env python3
"""Génère les six effets sonores de la mission 0016 (assets/sfx/*.wav).

Sons synthétisés localement, aucune source tierce : CC0 / domaine public.
Mono 22 050 Hz, 16 bits. Les durées restent dans les bornes vérifiées par
tests/animation_polish_test.gd.

    python3 tools/generate_sfx.py
"""

from __future__ import annotations

import math
import os
import struct
import wave

RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sfx")


def _sweep(f0: float, f1: float, decay: float, amp: float):
    def render(t: float, total: float) -> float:
        k = t / total
        freq = f0 + (f1 - f0) * k
        attack = min(1.0, k * 80.0)
        return amp * math.sin(2.0 * math.pi * freq * t) * math.exp(-decay * k) * attack

    return render


def _arpeggio(freqs, step: float, decay: float, amp: float):
    def render(t: float, total: float) -> float:
        value = 0.0
        for index, freq in enumerate(freqs):
            start = index * step
            if t < start:
                continue
            local = t - start
            envelope = math.exp(-decay * local) * min(1.0, local * 120.0)
            value += amp * envelope * math.sin(2.0 * math.pi * freq * local)
        return value

    return render


def _buzz(freq: float, amp: float):
    def render(t: float, total: float) -> float:
        k = t / total
        wave_value = math.sin(2.0 * math.pi * freq * t)
        wave_value += 0.35 * math.sin(2.0 * math.pi * freq * 3.0 * t)
        wave_value += 0.2 * math.sin(2.0 * math.pi * freq * 5.0 * t)
        return amp * wave_value * math.exp(-4.0 * k) * min(1.0, k * 60.0)

    return render


SOUNDS = {
    "draw": (0.28, _sweep(720.0, 320.0, 5.0, 0.45)),
    "play_card": (0.14, _sweep(520.0, 880.0, 12.0, 0.40)),
    "win_trick": (0.55, _arpeggio([523.25, 659.25, 783.99], 0.12, 4.0, 0.30)),
    "illegal_move": (0.16, _buzz(150.0, 0.40)),
    "game_end_win": (2.60, _arpeggio([523.25, 659.25, 783.99, 1046.50], 0.28, 1.1, 0.26)),
    "game_end_lose": (1.60, _arpeggio([392.00, 329.63, 261.63], 0.30, 2.2, 0.28)),
}


def write_sound(name: str, duration: float, render) -> str:
    frames = int(RATE * duration)
    data = bytearray()
    for index in range(frames):
        t = index / RATE
        value = max(-1.0, min(1.0, render(t, duration)))
        data += struct.pack("<h", int(value * 32767))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(bytes(data))
    return path


def main() -> None:
    for name, (duration, render) in SOUNDS.items():
        path = write_sound(name, duration, render)
        print(f"{path} : {duration:.2f} s")


if __name__ == "__main__":
    main()
