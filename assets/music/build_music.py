"""Composes and plays "Under the Canopy", the first music track, and writes under_the_canopy.ogg.

Run: python assets/music/build_music.py   (needs numpy and ffmpeg)
Everything is made here from sine waves and noise, so the music belongs to this project.
The end rings on into the start, so it loops without a seam.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
BEAT = 60 / 92
BAR = 4 * BEAT
rng = np.random.default_rng(7)

# One letter per four bars: which parts play.
FORM = ["intro", "a1", "a2", "a1", "a2", "b1", "b2", "a1", "a2", "outro"]
CHORDS = {  # bass note, then the notes above it
    "Dm": (38, [57, 60, 62, 65]), "Bb": (34, [58, 62, 65, 69]), "F": (41, [57, 60, 65, 67]),
    "C": (36, [55, 60, 62, 64]), "Gm": (43, [55, 58, 62, 65]),
}
HARMONY = {
    "intro": ["Dm", "Bb", "F", "C"], "outro": ["Dm", "Bb", "Gm", "C"],
    "a1": ["Dm", "Bb", "F", "C"], "a2": ["Dm", "Bb", "Gm", "C"],
    "b1": ["Gm", "Dm", "Bb", "F"], "b2": ["Gm", "Dm", "Bb", "C"],
}
# Pitch and length in beats. 0 is a rest.
MELODY = {
    "a1": [(69, 1.5), (72, .5), (74, 2), (77, 1.5), (76, .5), (74, 2), (72, 1.5), (69, .5), (72, 1), (65, 1), (67, 3), (0, 1)],
    "a2": [(69, 1.5), (72, .5), (74, 1), (77, 1), (77, 1.5), (79, .5), (77, 1), (74, 1), (70, 1), (74, 1), (72, .5), (70, .5), (69, 1), (67, 1), (64, 1), (67, 1.5), (0, .5)],
    "b1": [(74, 2), (79, 2), (77, 1.5), (76, .5), (74, 2), (74, 1), (77, 1), (82, 2), (81, 3), (0, 1)],
    "b2": [(82, 1.5), (81, .5), (79, 2), (81, 1.5), (77, .5), (74, 2), (77, 1), (79, 1), (77, 1), (74, 1), (76, 2), (79, 1), (72, 1)],
}
OSTINATO = [0, 2, 3, 2, 1, 2, 3, 1]  # which chord note on each half beat

length = int(len(FORM) * 4 * BAR * SR)
dry = np.zeros((length, 2))
wet = np.zeros((length, 2))


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def put(sound, at, gain, pan, send):
    """Adds a sound at a time in seconds. What runs over the end comes round to the start."""
    where = (int(at * SR) + np.arange(len(sound))) % length
    for side, level in enumerate((np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2))):
        np.add.at(dry[:, side], where, sound * gain * level)
        np.add.at(wet[:, side], where, sound * gain * level * send)


def seconds(s):
    return np.arange(int(s * SR)) / SR


def kalimba(note):
    t, f = seconds(1.8), hz(note)
    tine = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + .3 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 6)
    knock = .22 * np.sin(2 * np.pi * 5.8 * f * t) * np.exp(-t * 38)
    return (tine + knock) * np.minimum(t / .003, 1)


def flute(note, held):
    t, f = seconds(held + .25), hz(note)
    vibrato = .0045 * np.clip((t - .25) / .5, 0, 1) * np.sin(2 * np.pi * 5.1 * t)
    turn = 2 * np.pi * np.cumsum(f * (1 + vibrato - .012 * np.exp(-t * 28))) / SR
    tone = np.sin(turn) + .32 * np.sin(2 * turn) + .12 * np.sin(3 * turn) + .04 * np.sin(4 * turn)
    breath = np.convolve(rng.standard_normal(len(t)), np.hanning(13) / 6.5, "same") * (.05 + .22 * np.exp(-t * 22))
    shape = np.clip(t / .07, 0, 1) ** .7 * np.clip((held + .25 - t) / .28, 0, 1) * (.86 + .14 * np.minimum(t / .6, 1))
    return (tone + breath) * shape


def pad(note, held):
    t, f = seconds(held + 1.6), hz(note)
    tone = np.zeros(len(t))
    for detune in (-.0022, .0004, .0025):
        phase = rng.uniform(0, 6.28)
        for harmonic, level in ((1, 1), (2, .4), (3, .2), (4, .08), (5, .04)):
            tone += level * np.sin(2 * np.pi * f * (1 + detune) * harmonic * t + phase * harmonic)
    return tone / 3 * np.clip(t / 1.1, 0, 1) ** 1.3 * np.clip((held + 1.6 - t) / 1.7, 0, 1)


def bass(note, held):
    t, f = seconds(held + .2), hz(note)
    tone = np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) * np.exp(-t * 3) + .15 * np.sin(6 * np.pi * f * t) * np.exp(-t * 7)
    return tone * np.minimum(t / .008, 1) * np.exp(-t * 1.1) * np.clip((held + .2 - t) / .15, 0, 1)


def drum(f, decay, slap):
    t = seconds(.5)
    skin = np.sin(2 * np.pi * (f * t + f * .5 * (1 - np.exp(-t * 32)) / 32)) * np.exp(-t * decay)
    return skin + slap * np.convolve(rng.standard_normal(len(t)), np.ones(5) / 5, "same") * np.exp(-t * 90)


def shaker():
    t = seconds(.1)
    return np.diff(rng.standard_normal(len(t) + 1)) * np.minimum(t / .018, 1) * np.exp(-t * 48)


for section, name in enumerate(FORM):
    start = section * 4 * BAR
    second_time = section in (3, 4, 7, 8)
    for bar, chord in enumerate(HARMONY[name]):
        low, notes = CHORDS[chord]
        at = start + bar * BAR
        for i, note in enumerate(notes):
            put(pad(note, BAR), at, .05 if name[0] != "b" else .065, .2 + .2 * i, .6)
        for step, pick in enumerate(OSTINATO):
            if name == "outro" and bar > 1 and step % 2:
                continue
            loud = (.17 if step % 4 == 0 else .115) * rng.uniform(.85, 1.1)
            put(kalimba(notes[pick] + 12), at + step * BEAT / 2 + rng.uniform(0, .008), loud, .3 + .1 * (step % 4), .35)
        if name != "intro":
            put(bass(low, 1.4 * BEAT), at, .27, .5, .05)
            put(bass(low + (7 if chord != "Gm" else -5), .9 * BEAT), at + 2.5 * BEAT, .17, .5, .05)
        if second_time or name[0] == "b":
            for beat, f, level in ((0, 82, .3), (1.5, 120, .14), (2, 160, .2), (3, 120, .15), (3.5, 160, .13)):
                put(drum(f, 11, .5 if f > 100 else .15), at + beat * BEAT, level * rng.uniform(.88, 1.08), .42 if f > 130 else .55, .25)
            for step in range(8):
                put(shaker(), at + step * BEAT / 2, .028 if step % 2 else .014, .7, .2)
    if name in MELODY:
        at = start
        for note, beats in MELODY[name]:
            if note:
                put(flute(note, beats * BEAT * .96), at, .12, .47, .55)
                if name[0] == "b" or section in (7, 8):  # Bells an octave above answer the flute.
                    put(kalimba(note + 12), at, .055, .75, .8)
            at += beats * BEAT

# A soft hall: noise that dies away, darker as it goes.
t = seconds(2.6)
spectrum = np.fft.rfft(wet, axis=0)
for side in (0, 1):
    hall = np.convolve(rng.standard_normal(len(t)), np.hanning(9) / 4.5, "same") * np.exp(-t * 2.5) * np.minimum(t / .02, 1)
    hall /= np.sqrt(np.sum(hall ** 2))
    dry[:, side] += .55 * np.fft.irfft(spectrum[:, side] * np.fft.rfft(hall, length), length)

dry = np.tanh(dry / np.abs(dry).max() * 1.25) * .8
out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).with_name("under_the_canopy.ogg")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
    "-c:a", "libvorbis", "-q:a", "4", str(out)], input=dry.astype(np.float32).tobytes(), check=True)
print(f"{length / SR:.1f} s, loudness {20 * np.log10(np.sqrt(np.mean(dry ** 2))):.1f} dB")
