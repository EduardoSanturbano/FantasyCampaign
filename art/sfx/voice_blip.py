"""The speech blip (client/CutscenePlayer): a short soft tone, played every few letters while a
line types out, pitched per speaker (PlaybackSpeed), like the old RPGs' talking sounds.
A rounded square wave (a few odd harmonics) at 520 Hz, 55 ms, quick attack and decay.

    python voice_blip.py   -> voice_blip.wav (44.1 kHz, 16-bit mono)
"""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
FREQ = 520.0
LENGTH = 0.055
out = Path(__file__).with_name("voice_blip.wav")
n = int(RATE * LENGTH)
frames = bytearray()
for i in range(n):
    t = i / RATE
    # odd harmonics, fading fast: a soft "square"
    s = sum(math.sin(2 * math.pi * FREQ * k * t) / k for k in (1, 3, 5, 7)) * 0.8
    attack = min(1.0, t / 0.004)
    decay = math.exp(-t / 0.022)
    v = max(-1.0, min(1.0, s * attack * decay * 0.6))
    frames += struct.pack("<h", int(v * 32767))
with wave.open(str(out), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(bytes(frames))
print("wrote", out, n, "samples")
