"""Composes and plays "The Idol Wakes", the music for the temple guardian, and writes the_idol_wakes.ogg.

Run: python assets/music/build_guardian_music.py   (needs numpy and ffmpeg)
Everything is made here from sine waves and noise, so the music belongs to this project.
The end rings on into the start, so it loops without a seam.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
BEAT = 60 / 138
BAR = 4 * BEAT
rng = np.random.default_rng(11)

# Four bars to a letter. The bass note, then the notes the choir and horns sing.
FORM = ["low", "a", "a2", "b", "b2", "calm", "a", "a2", "b", "rise"]
CHORDS = {
    "Dm": (38, [57, 62, 65]), "Bb": (34, [58, 62, 65]), "Gm": (43, [55, 58, 62]), "A": (33, [57, 61, 64]),
    "F": (41, [57, 60, 65]), "C": (36, [55, 60, 64]), "Eb": (39, [55, 58, 63]),
}
HARMONY = {
    "low": ["Dm", "Dm", "Eb", "Dm"], "a": ["Dm", "Bb", "Gm", "A"], "a2": ["Dm", "Bb", "Eb", "A"],
    "b": ["F", "C", "Gm", "Dm"], "b2": ["Bb", "C", "Dm", "A"], "calm": ["Dm", "Gm", "Eb", "A"], "rise": ["Gm", "Gm", "A", "A"],
}
# Pitch and length in beats. 0 is a rest.
HORN = {
    "a": [(62, 1.5), (65, .5), (69, 2), (70, 1.5), (69, .5), (65, 2), (67, 1.5), (65, .5), (62, 1), (58, 1), (61, 3), (0, 1)],
    "a2": [(62, 1.5), (65, .5), (69, 2), (74, 1.5), (72, .5), (70, 2), (67, 1), (70, 1), (75, 2), (73, 3), (0, 1)],
    "b": [(72, 3), (69, 1), (67, 3), (64, 1), (70, 2), (67, 1), (70, 1), (69, 4)],
    "b2": [(74, 3), (70, 1), (76, 3), (72, 1), (77, 2), (76, 1), (74, 1), (73, 4)],
    "rise": [(67, 2), (70, 2), (74, 2), (79, 2), (76, 2), (73, 2), (76, 2), (81, 2)],
}
# Low strings: chord tones in eighths, 0 the root, 7 the fifth, 12 the octave, None a rest.
RIFF = [0, 0, 12, 0, 7, 0, 10, 7]
RIFF_LAST = [0, 0, 12, 0, 8, 7, 5, 3]

length = int(len(FORM) * 4 * BAR * SR)
dry = np.zeros((length, 2))
wet = np.zeros((length, 2))


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def seconds(s):
    return np.arange(int(s * SR)) / SR


def put(sound, at, gain, pan, send):
    """Adds a sound at a time in seconds. What runs over the end comes round to the start."""
    where = (int(at * SR) + np.arange(len(sound))) % length
    for side, level in enumerate((np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2))):
        np.add.at(dry[:, side], where, sound * gain * level)
        np.add.at(wet[:, side], where, sound * gain * level * send)


def strings(note, held, bite=1.0):
    """A few bowed strings, slightly apart, bright at the start of the stroke."""
    t, f = seconds(held + .12), hz(note)
    tone = np.zeros(len(t))
    for detune in (-.004, .0005, .0045):
        phase = rng.uniform(0, 6.28)
        for h in range(1, 11):
            if f * h < 7000:
                tone += np.sin(2 * np.pi * f * (1 + detune) * h * t + phase * h) / h * np.exp(-t * bite * h * .9)
    return tone / 3 * np.minimum(t / .012, 1) * np.clip((held + .12 - t) / .1, 0, 1)


def horn(note, held):
    t, f = seconds(held + .3), hz(note)
    vibrato = .004 * np.clip((t - .35) / .5, 0, 1) * np.sin(2 * np.pi * 4.8 * t)
    turn = 2 * np.pi * np.cumsum(f * (1 + vibrato - .02 * np.exp(-t * 30))) / SR
    swell = np.clip(t / .09, 0, 1) ** .8 * (.8 + .2 * np.clip(t / .7, 0, 1))
    tone = sum(np.sin(h * turn + .3 * h) * a * swell ** (h * .55) for h, a in ((1, 1), (2, .75), (3, .5), (4, .3), (5, .18), (6, .1), (7, .05)))
    return tone * swell * np.clip((held + .3 - t) / .3, 0, 1)


def choir(note, held):
    """Voices on an open "ah": harmonics near 700 and 1100 Hz stand out."""
    t, f = seconds(held + 1.2), hz(note)
    tone = np.zeros(len(t))
    for detune in (-.005, -.001, .003, .006):
        phase, rate = rng.uniform(0, 6.28), rng.uniform(4.4, 5.6)
        turn = 2 * np.pi * np.cumsum(f * (1 + detune + .004 * np.sin(2 * np.pi * rate * t + phase))) / SR
        for h in range(1, 13):
            at = f * h
            level = np.exp(-((at - 700) / 190) ** 2) + .55 * np.exp(-((at - 1120) / 200) ** 2) + .35 * np.exp(-((at - f) / 120) ** 2) + .1 * np.exp(-((at - 2600) / 400) ** 2)
            tone += level * np.sin(h * turn + phase * h)
    return tone / 4 * np.clip(t / .35, 0, 1) ** 1.4 * np.clip((held + 1.2 - t) / 1.2, 0, 1)


def taiko(f=62, decay=7.0, slap=.35):
    t = seconds(.9)
    skin = np.sin(2 * np.pi * (f * t + f * .9 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * decay)
    hit = np.convolve(rng.standard_normal(len(t)), np.ones(9) / 9, "same") * np.exp(-t * 55)
    return np.tanh((skin + slap * hit) * 1.6)


def stick():
    t = seconds(.12)
    return (np.sin(2 * np.pi * 1150 * t) * .5 + np.sin(2 * np.pi * 1730 * t) * .3 + .4 * rng.standard_normal(len(t))) * np.exp(-t * 70)


def shaker():
    t = seconds(.09)
    return np.diff(rng.standard_normal(len(t) + 1)) * np.minimum(t / .012, 1) * np.exp(-t * 55)


def stone_bell(note):
    """Struck stone: partials that don't belong together."""
    t, f = seconds(3.0), hz(note)
    return sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, a, d in ((1, 1, 1.4), (2.76, .5, 2.6), (5.4, .25, 5), (8.9, .12, 9))) * np.minimum(t / .003, 1)


def rush(held):
    """Noise that swells up into the next part."""
    t = seconds(held)
    noise = rng.standard_normal(len(t))
    return (np.diff(noise, prepend=0) * .6 + np.convolve(noise, np.ones(7) / 7, "same")) * (t / held) ** 3


for section, name in enumerate(FORM):
    start = section * 4 * BAR
    full = name in ("a", "a2", "b", "b2", "rise")
    for bar, chord in enumerate(HARMONY[name]):
        low, notes = CHORDS[chord]
        at = start + bar * BAR
        for step, up in enumerate(RIFF_LAST if bar == 3 else RIFF):
            if name == "calm" and step % 4:
                continue
            loud = (.21 if step % 4 == 0 else .14) * rng.uniform(.9, 1.08)
            for octave, pan in ((0, .42), (12, .62)):
                put(strings(low + up + octave, BEAT * (.42 if name != "calm" else 1.6), 2.2), at + step * BEAT / 2 + rng.uniform(0, .006), loud * (.8 if octave == 0 else 1.1), pan, .22)
        if name != "low":
            for i, note in enumerate(notes):
                put(choir(note + (12 if name in ("b", "b2") and i == 0 else 0), BAR), at, .085 if full else .10, .2 + .3 * i, .8)
        put(stone_bell(low + 36), at, .05, .7 if bar % 2 else .3, .9)
        if name == "calm":
            beats = ((0, 58, .42), (2.5, 58, .22))
        elif name == "low":
            beats = ((0, 58, .5), (1.5, 58, .3), (2, 72, .3), (3.5, 72, .25))
        elif name == "rise":
            beats = [(k / 2, 58 + 3 * bar + k, .26 + .05 * bar) for k in range(8)]
        else:
            beats = [(0, 58, .55), (.75, 72, .24), (1.5, 58, .36), (2, 84, .36), (2.75, 72, .24), (3, 58, .36), (3.5, 84, .30)]
            if bar == 3:
                beats += [(3.25, 96, .24), (3.75, 96, .28)]
        for beat, f, level in beats:
            put(taiko(f, 6.5 if f < 60 else 10), at + beat * BEAT, .55 * level * rng.uniform(.9, 1.06), .5 if f < 60 else (.35 if f < 80 else .66), .28)
        if full:
            for step in range(16):
                if step % 4 == 2 or step in (7, 13):
                    put(stick(), at + step * BEAT / 4, .10, .25, .3)
                put(shaker(), at + step * BEAT / 4, .085 if step % 4 == 0 else .04, .74, .15)
    if name in ("low", "calm", "b2", "rise"):
        put(rush(2 * BEAT), start + 4 * BAR - 2 * BEAT, .07, .5, .5)
    if name in HORN:
        at = start
        for note, beats in HORN[name]:
            if note:
                put(horn(note, beats * BEAT * .94), at, .17, .42, .5)
                put(horn(note - 12, beats * BEAT * .94), at + .008, .10, .58, .5)
                if section >= 6:  # The second time round, strings climb above the horns.
                    put(strings(note + 12, beats * BEAT * .9, .35), at, .12, .3, .6)
            at += beats * BEAT

# A stone hall: noise that dies away, darker as it goes.
t = seconds(3.0)
spectrum = np.fft.rfft(wet, axis=0)
for side in (0, 1):
    hall = np.convolve(rng.standard_normal(len(t)), np.hanning(11) / 5.5, "same") * np.exp(-t * 2.2) * np.minimum(t / .015, 1)
    hall /= np.sqrt(np.sum(hall ** 2))
    dry[:, side] += .5 * np.fft.irfft(spectrum[:, side] * np.fft.rfft(hall, length), length)

dry = np.tanh(dry / np.abs(dry).max() * 1.7) * .8
out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).with_name("the_idol_wakes.ogg")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
    "-c:a", "libvorbis", "-q:a", "4", str(out)], input=dry.astype(np.float32).tobytes(), check=True)
print(f"{length / SR:.1f} s, loudness {20 * np.log10(np.sqrt(np.mean(dry ** 2))):.1f} dB")
bars = dry.mean(axis=1)[:length // 40 * 40].reshape(40, -1)
print("each bar:", " ".join(f"{20 * np.log10(np.sqrt(np.mean(b ** 2))):.0f}" for b in bars))
band = np.abs(np.fft.rfft(dry.mean(axis=1))) ** 2
f = np.fft.rfftfreq(length, 1 / SR)
print("share of energy:", {f"{a}-{b}": round(float(band[(f >= a) & (f < b)].sum() / band.sum()), 3) for a, b in ((0, 120), (120, 400), (400, 1500), (1500, 5000), (5000, 20000))}, "seam", abs(dry[0] - dry[-1]).max().round(4))
