#!/usr/bin/env python3
"""Generates the app's prayer time sound: a soft wooden "tn tn te", played twice."""

import math
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

OUTPUT = Path(__file__).parent.parent / "Sources/CalendarPrayerWidgets/Resources/chime.m4a"
RATE = 44_100
SECONDS = 3.25
PEAK = 0.4
REPEATS = 2
REPEAT_EVERY = 1.5
NOTE_GAP = 0.22
ATTACK = 0.003
# (frequency in Hz, loudness, is it the long note): C5, C5, G5.
NOTES = [(523.25, 0.8, False), (523.25, 0.8, False), (783.99, 1.0, True)]
# (multiple of the note's frequency, loudness, fade of a short note, fade of the long note),
# with fades in seconds. The uneven multiples are what make it sound like wood.
PARTIALS = [(1.0, 1.0, 0.09, 0.32), (3.93, 0.22, 0.03, 0.06), (9.2, 0.05, 0.012, 0.02)]


def note(age: float, frequency: float, is_long: bool) -> float:
    if age < 0:
        return 0.0
    # A rounded start, so there's no click.
    rise = 0.5 - 0.5 * math.cos(math.pi * min(age / ATTACK, 1.0))
    return rise * sum(
        loudness
        * math.exp(-age / (long_fade if is_long else short_fade))
        * math.sin(2 * math.pi * frequency * multiple * age)
        for multiple, loudness, short_fade, long_fade in PARTIALS
    )


def sample(time: float) -> float:
    total = sum(
        loudness * note(time - repeat * REPEAT_EVERY - index * NOTE_GAP, frequency, is_long)
        for repeat in range(REPEATS)
        for index, (frequency, loudness, is_long) in enumerate(NOTES)
    )
    # Fades fully to silence by the end.
    return total * min(1.0, (SECONDS - time) / 0.3)


def main() -> None:
    samples = [sample(i / RATE) for i in range(int(RATE * SECONDS))]
    scale = PEAK * 32_767 / max(map(abs, samples))
    with tempfile.TemporaryDirectory() as folder:
        wav = Path(folder) / "chime.wav"
        with wave.open(str(wav), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(b"".join(struct.pack("<h", int(s * scale)) for s in samples))
        subprocess.run(
            ["afconvert", "-f", "m4af", "-d", "aac", "-b", "96000", str(wav), str(OUTPUT)],
            check=True,
        )
    print(f"{OUTPUT.name}, {OUTPUT.stat().st_size / 1000:.0f} kB")


if __name__ == "__main__":
    main()
