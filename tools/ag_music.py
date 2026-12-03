"""Abyssal Genesis soundtrack (procedural, built on the instruments of tools/music_gen.py).

One leitmotif runs through everything: Lia's lullaby. It opens with the "knock-knock" of the prologue
(short-long on the same note, Narrative Bible 12.2: "the lullaby begins with the same rhythm"),
is written in D Dorian (the raised sixth, B natural over a G major chord, gives the enchanted colour)
and answers itself in a second phrase. Charming dark fantasy: music box, harp, pizzicato, flute,
warm strings, a soft choir; drums only when the Order is in the halls.

  menu        66 bpm, 32 bars  music box -> cello answer; then strings sing it, flute over cello
  story       72 bpm, 16 bars  music box lullaby alone, then flute and strings join
  run_calm   96 bpm, 32 bars  The Hollow Below: glass, cello, distant harp and drones (base layer)
  run_combat 96 bpm, 32 bars  The Order in the Dark: asymmetric percussion, strings and horn (overlay)
  boss       128 bpm, 32 bars  the lullaby bent into D Phrygian: brass and choir, taiko, distorted bass
  victory / defeat             short cadences of the lullaby

Run: python3 tools/ag_music.py [track ...]   -> audio/music/ag/*.ogg   (numpy, scipy, ffmpeg)
"""
import os
import sys
import subprocess
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import music_gen as mg  # noqa: E402  (instruments, Track, reverb, mastering)
from music_gen import (Track, strings, staccato, choir, cello, flute, celesta, harp, bell, brass, bass,  # noqa: E402
                       drone, taiko, low_boom, heartbeat, frame_drum, clap, shaker, cymbal_swell, crash,
                       voicing, tones, root, theme_notes, n_of)

mg.OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "music", "ag")
mg.CHORDS.update({"G": (43, "M"), "Gsus": (43, "sus"), "Em": (52, "m"), "Bb": (46, "M"), "Eb": (51, "M"), "C": (48, "M")})

# ---------------------------------------------------------------- the leitmotif
# 16 bars, one chord per bar. A: the lullaby (bars 1-8). B: its answer (bars 9-16).
PROG = ["Dm", "G", "Bb", "A", "Dm", "F", "Gm", "A",
        "Bb", "F", "C", "Dm", "Gm", "Dm", "A", "A"]
LULLABY = [
    [(74, 0.5), (74, 1.5), (77, 1), (81, 1)],      # knock-knock, then up
    [(79, 1.5), (83, 0.5), (81, 1), (79, 1)],      # B natural: the Dorian light
    [(77, 2), (74, 1), (77, 1)],
    [(76, 3), (73, 1)],
    [(74, 0.5), (74, 1.5), (77, 1), (81, 1)],
    [(84, 1.5), (81, 0.5), (79, 1), (77, 1)],
    [(79, 1), (77, 1), (74, 1), (70, 1)],
    [(73, 2), (74, 2)],
    [(74, 2), (77, 1), (74, 1)],                   # answer
    [(72, 2), (69, 2)],
    [(72, 1), (74, 1), (76, 1), (79, 1)],
    [(77, 3), (74, 1)],
    [(79, 2), (77, 1), (74, 1)],
    [(77, 2), (74, 1), (72, 1)],
    [(73, 1), (76, 1), (79, 1), (76, 1)],
    [(73, 4)],
]
KNOCK = [(0, 0.5), (0.5, 1.5)]                     # the rhythm of the prologue

# the boss: the lullaby bent into D Phrygian over two bars per chord
BOSS_PROG = ["Dm", "Eb", "Dm", "C", "Bb", "Eb", "Gm", "A"]
BOSS_THEME = [
    [(74, 1), (74, 3), (75, 2), (77, 2)], [(75, 4), (74, 2), (72, 2)],
    [(74, 1), (74, 3), (77, 2), (81, 2)], [(79, 4), (76, 2), (72, 2)],
    [(74, 3), (70, 1), (74, 2), (77, 2)], [(75, 4), (79, 2), (75, 2)],
    [(74, 2), (70, 2), (67, 2), (70, 2)], [(73, 6), (69, 2)],
]


def knock(tr, beat, gain=0.5, verb=0.15):
    """The knock-knock of the prologue: two soft heartbeats, short-long."""
    tr.add(heartbeat(gain), beat, verb=verb, humanize=0)
    tr.add(heartbeat(gain * 0.7), beat + 0.5, verb=verb, humanize=0)


def music_box(m, dur=2.0, gain=1.0):
    """Celesta with a glassy octave on top: a music box."""
    a = celesta(m, dur, gain)
    b = celesta(m + 12, dur * 0.6, gain * 0.18)
    a[: len(b)] += b[: len(a)]
    return a


# ---------------------------------------------------------------- tracks

def menu():
    tr = Track(66, 32)
    bar = 4
    for p in range(2):
        P = p * 64
        for i, ch in enumerate(PROG):
            b0 = P + i * bar
            pad_gain = (0.32 if i < 4 else 0.48) if p == 0 else 0.55
            tr.add(strings(voicing(ch, 53, 69), tr.beats(bar) + 0.7, attack=1.3, release=1.8, cutoff=1700 + 500 * p, gain=pad_gain), b0, pan=-0.2, verb=0.65)
            tr.add(strings([root(ch) - 12], tr.beats(bar) + 0.5, attack=1.0, cutoff=600, gain=0.3, voices=2), b0, pan=0.1, verb=0.4)
            if i >= 8 or p == 1:
                tr.add(choir(voicing(ch, 60, 76), tr.beats(bar) + 0.6, "o", attack=1.2, gain=0.42 if p == 0 else 0.34), b0, pan=0.25, verb=0.85)
                notes = tones(ch, 62)
                for k, m in enumerate(notes + [notes[0] + 12, notes[1] + 12]):
                    tr.add(harp(m, 2.6, 0.26), b0 + 2 + k * 0.4, pan=0.4, verb=0.55)
            if i % 2 == 0:
                knock(tr, b0, 0.42 if (i < 8 and p == 0) else 0.5)
        tr.add(bell(62, 7.0, 0.42), P, pan=0.45, verb=0.8)
        tr.add(bell(69, 7.0, 0.32), P + 32, pan=-0.45, verb=0.8)
    tr.add(drone(38, tr.sec(128) + 1, 0.38), 0, verb=0.35)
    # pass 1, A: the music box sings the lullaby, the harp answers each bar softly
    for b, m, d in theme_notes(LULLABY[:8], bar):
        tr.add(music_box(m, 2.4, 0.55), b, pan=0.15, verb=0.65)
    for i in range(8):
        for k, m in enumerate(tones(PROG[i], 50)):
            tr.add(harp(m, 2.2, 0.2), i * bar + 2 + k * 0.33, pan=-0.35, verb=0.5)
    # pass 1, B: the cello answers, the music box keeps a high counter-line
    for b, m, d in theme_notes(LULLABY[8:], bar):
        tr.add(cello(m - 12, tr.beats(d) + 0.08, 0.5, cutoff=3200, attack=0.18), 32 + b, pan=-0.1, verb=0.5)
    for i in range(8, 16):
        top = voicing(PROG[i], 74, 86)
        tr.add(music_box(top[-1], 2.0, 0.22), i * bar + 1, pan=0.35, verb=0.7)
        tr.add(music_box(top[0], 2.0, 0.18), i * bar + 3, pan=0.35, verb=0.7)
    # pass 2, A: the strings sing it, the music box doubles an octave up
    for b, m, d in theme_notes(LULLABY[:8], bar):
        tr.add(strings([m], tr.beats(d) * 0.98, attack=0.12, release=0.6, cutoff=3800, gain=0.42, voices=3, depth=0.007), 64 + b, pan=-0.15, verb=0.55)
        tr.add(music_box(m + 12, 2.0, 0.16), 64 + b, pan=0.3, verb=0.7)
    # pass 2, B: flute over the cello, then everything thins out back to the music box
    for b, m, d in theme_notes(LULLABY[8:], bar):
        tr.add(flute(m, tr.beats(d) * 0.95, 0.32), 96 + b, pan=0.2, verb=0.55)
        tr.add(cello(m - 24, tr.beats(d) + 0.05, 0.36, cutoff=2000, attack=0.2), 96 + b, pan=-0.2, verb=0.5)
    return tr.render(rt=4.4, bright=4300)


def story():
    tr = Track(72, 16)
    bar = 4
    for rep in range(2):
        off = rep * 32
        for i in range(8):
            ch = PROG[i]
            if rep == 1:
                tr.add(strings(voicing(ch, 55, 70), tr.beats(bar) + 0.6, attack=1.3, cutoff=1500, gain=0.36), off + i * bar, verb=0.75)
                tr.add(choir(voicing(ch, 62, 76), tr.beats(bar) + 0.4, "u", gain=0.28), off + i * bar, pan=-0.3, verb=0.85)
            for k, m in enumerate(tones(ch, 50 if rep == 0 else 55)):
                tr.add(harp(m, 2.6, 0.24), off + i * bar + k * 0.5, pan=0.4, verb=0.55)
        for b, m, d in theme_notes(LULLABY[:8], bar):
            tr.add(music_box(m, 2.4, 0.55), off + b, pan=0.15, verb=0.65)
            if rep == 1:
                tr.add(flute(m - 12, tr.beats(d) * 0.95, 0.26), off + b, pan=-0.2, verb=0.6)
    tr.add(bell(62, 6.0, 0.3), 0, pan=-0.3, verb=0.85)
    tr.add(bell(69, 6.0, 0.25), 32, pan=0.3, verb=0.85)
    return tr.render(rt=4.6, bright=3800)


RUN_BPM = 96
RUN_BARS = 32
# Each 8-bar section has its own color and rhythm. Both stems must use the same grid.
RUN_PROG = [
    "Dm", "G", "Bb", "A", "Dm", "F", "Gm", "A",
    "Bb", "F", "C", "Dm", "Dm", "F", "Gm", "A",
    "Dm", "F", "Gm", "A", "Bb", "C", "Gm", "A",
    "Dm", "F", "G", "Bb", "Gm", "Dm", "Asus", "A",
]


def run_calm():
    """The Hollow Below: four quiet movements with room for construction sounds."""
    mg.rng = np.random.default_rng(731)
    tr = Track(RUN_BPM, RUN_BARS)
    for i, ch in enumerate(RUN_PROG):
        b = i * 4
        movement = i // 8
        notes = tones(ch, 57)
        tr.add(strings(voicing(ch, 52, 68), tr.beats(4) + 0.7, attack=0.75, release=1.3,
                       cutoff=1300 + movement * 100, gain=0.26), b, pan=-0.16, verb=0.62)
        if i % 2 == 0:
            tr.add(drone(38 if movement != 2 else 34, tr.beats(8) + 0.3, 0.23),
                   b, pan=0.02, verb=0.32)
        if i % 4 in (0, 3):
            knock(tr, b, 0.24 if movement < 2 else 0.18)
        if i % 8 in (1, 3, 6) and movement != 3:
            for j, (offset, degree) in enumerate([(1, 0), (2.5, 2), (3.25, 1)]):
                tr.add(harp(notes[degree], 1.65, 0.21 - 0.032 * j), b + offset,
                       pan=-0.26 + 0.22 * j, verb=0.59)
        if i % 8 in (0, 4):
            tr.add(bell(notes[0] + 12, 4.2, 0.14), b + 1.5, pan=0.36, verb=0.71)
        if movement == 2 and i % 2 == 0:
            tr.add(choir(voicing(ch, 56, 70), tr.beats(4) + 0.7, "u", attack=0.93,
                         gain=0.18), b, pan=0.19, verb=0.74)
    # Lia's repeated knocks in glass, answered by the cello instead of a constant ostinato.
    for beat, midi, length in theme_notes(LULLABY[:4], 4):
        tr.add(music_box(midi - 12, 2.05, 0.32), beat + 0.25, pan=0.2, verb=0.66)
    for beat, midi, length in theme_notes(LULLABY[8:12], 4):
        tr.add(cello(midi - 24, tr.beats(length + 0.15), 0.33, cutoff=1450), 32 + beat,
               pan=-0.2, verb=0.58)
    for beat, midi, length in theme_notes(LULLABY[12:], 4):
        tr.add(music_box(midi, 2.3, 0.21), 112 + beat, pan=0.22, verb=0.74)
        if length >= 2:
            tr.add(harp(midi - 12, 2.4, 0.17), 112 + beat + 0.75, pan=-0.30, verb=0.53)
    return tr.render(rt=3.3, bright=3300) * (0.51 / 0.89)


def run_combat():
    """The Order in the Dark: low drums, asymmetric strings and a descending horn answer."""
    mg.rng = np.random.default_rng(1041)
    tr = Track(RUN_BPM, RUN_BARS)
    motifs = [(0, 1.5, 3), (0, 1, 2.5, 3.5), (0, 1.5, 2.75), (0, 1.5, 3.25)]
    for i, ch in enumerate(RUN_PROG):
        b = i * 4
        movement = i // 8
        r = root(ch)
        arp = tones(ch, 50)
        for j, beat in enumerate(motifs[movement]):
            tr.add(taiko(0.78 if j == 0 else 0.49, 1.0 + (j % 2) * 0.16), b + beat,
                   pan=0.17 if j % 2 else -0.13, verb=0.20, humanize=0.0)
        for j, beat in enumerate((0.0, 0.75, 1.5, 2.25, 3.0, 3.5) if i % 2 == 0 else
                                 (0.0, 0.5, 1.5, 2.0, 2.75, 3.5)):
            note = arp[(j + movement) % 3] + (12 if j in (2, 4) else 0)
            tr.add(staccato(note, 0.19, 0.38 if j in (0, 3) else 0.25, cutoff=1550 + 170 * movement),
                   b + beat, pan=0.37 if i % 2 else -0.28, verb=0.25)
        for j, beat in enumerate((0.0, 1.5, 3.0)):
            tr.add(bass(r - 12 if r >= 43 else r, tr.beats(0.84), 0.25 if j else 0.4, cutoff=540),
                   b + beat, verb=0.11)
        if i % 4 == 0:
            tr.add(low_boom(0.32), b, verb=0.28)
        if i % 4 == 3:
            for j in range(3):
                tr.add(frame_drum(0.29 + 0.1 * j), b + 2.95 + j * 0.25, pan=0.28, verb=0.25)
        if i % 8 in (0, 2, 5):
            chord = voicing(ch, 50, 65)
            for offset, length in KNOCK:
                tr.add(brass(chord, tr.beats(length * 0.87), 0.38, swell=0.095, dark=500, bright=1900),
                       b + offset, pan=-0.09, verb=0.45)
        if movement >= 1 and i % 2 == 1:
            for off in [0.75, 1.5, 2.75, 3.5]:
                tr.add(shaker(0.21), b + off, pan=0.48, verb=0.17)
        if i in (7, 15, 23, 31):
            tr.add(cymbal_swell(tr.beats(2.25), 0.26), b + 1.75, pan=-0.30, verb=0.32)
    for beat, midi, length in theme_notes(LULLABY[4:8], 4):
        tr.add(brass([midi - 12], tr.beats(length * 0.86), 0.36, swell=0.075, dark=570,
                     bright=2360), 64 + beat, pan=0.19, verb=0.44)
    return tr.render(rt=2.15, bright=3100) * (0.55 / 0.89)


def boss():
    tr = Track(128, 32)
    for rep in range(2):
        off = rep * 64
        for i, ch in enumerate(BOSS_PROG):
            b0 = off + i * 8
            r = root(ch)
            tr.add(choir(voicing(ch, 55, 72), tr.beats(8) + 0.3, "a", attack=0.4, gain=0.6 + 0.2 * rep), b0, verb=0.5)
            if rep == 1:
                tr.add(choir([n + 12 for n in voicing(ch, 60, 72)], tr.beats(8) + 0.3, "o", attack=0.4, gain=0.32), b0, pan=0.3, verb=0.6)
            tr.add(low_boom(0.85), b0, verb=0.3)
            for bar in range(2):
                bb = b0 + bar * 4
                for k in range(8):
                    strong = k in (0, 1, 3, 6)   # knock-knock on the first two eighths
                    tr.add(taiko(1.0 if strong else 0.5, 1.0 if strong else 1.4), bb + k * 0.5, pan=0.2 if k % 2 else -0.2, verb=0.2)
                    tr.add(bass(r - 12, tr.beats(0.45), 0.62, drive=4.0, cutoff=1200), bb + k * 0.5, verb=0.05)
                tr.add(clap(0.6), bb + 1, verb=0.3)
                tr.add(clap(0.6), bb + 3, verb=0.3)
                if rep == 1 or i >= 4:
                    for k in range(16):
                        m = [r, r + 1, r + 7, r + 12][k % 4] + 24
                        tr.add(staccato(m, 0.12, 0.4), bb + k * 0.25, pan=-0.35, verb=0.25)
            if i % 4 == 0:
                tr.add(crash(0.65), b0, pan=0.4, verb=0.3)
            # a music box, out of place and very quiet: the lullaby inside the fight
            tr.add(music_box(r + 36, 2.0, 0.14), b0 + 4, pan=0.5, verb=0.7)
        for b, m, d in theme_notes(BOSS_THEME, 8):
            if rep == 0:
                tr.add(brass([m - 12], tr.beats(d) * 0.95, 0.8, swell=0.08), off + b, pan=-0.1, verb=0.35)
            else:
                tr.add(brass([m - 12, m - 15 if m - 15 > 50 else m - 12], tr.beats(d) * 0.95, 0.8, swell=0.08), off + b, pan=-0.1, verb=0.35)
                tr.add(strings([m + 12], tr.beats(d) * 0.98, attack=0.05, release=0.3, cutoff=5000, gain=0.45, depth=0.01), off + b, pan=0.25, verb=0.4)
        tr.add(cymbal_swell(tr.beats(4), 0.65), off + 60, verb=0.2)
    return tr.render(rt=2.6, bright=5000)


def victory():
    tr = Track(72, 3, loop=False, tail=5.0)
    tr.add(low_boom(0.8), 0)
    knock(tr, 0, 0.6)
    tr.add(brass([62, 66, 69], tr.beats(10), 0.7, swell=0.3), 1, verb=0.5)
    tr.add(choir([62, 66, 69, 74], tr.beats(11), "o", attack=0.6, gain=0.75), 1, verb=0.75)
    tr.add(strings([50, 57], tr.beats(11), attack=0.5, gain=0.55), 1, verb=0.5)
    for k, m in enumerate([74, 74, 78, 81, 86]):   # the lullaby's knock, then up into D major
        tr.add(music_box(m, 3.0, 0.5), [0, 0.5, 2, 2.5, 3][k], pan=-0.3 + k * 0.15, verb=0.7)
    out = tr.render(rt=3.6)
    n = out.shape[1]
    fade = np.ones(n)
    fade[-n_of(2.0):] = np.linspace(1, 0, n_of(2.0))
    return out * fade


def defeat():
    tr = Track(56, 3, loop=False, tail=5.0)
    for k, m in enumerate([50, 48, 46, 45]):
        tr.add(strings([m - 12, m], tr.beats(2.2), attack=0.3, release=1.5, cutoff=1100, gain=0.7), k * 2, verb=0.6)
    tr.add(choir([62, 65, 69], tr.beats(8), "u", attack=1.0, gain=0.45), 0, verb=0.8)
    for k, (m, b) in enumerate([(74, 0), (74, 0.5), (77, 2), (76, 4), (74, 6)]):   # the lullaby, slowing and falling
        tr.add(music_box(m, 3.2, 0.42 - k * 0.04), b, pan=0.2, verb=0.75)
    knock(tr, 0, 0.5)
    tr.add(heartbeat(0.2), 5.0, verb=0.1)
    out = tr.render(rt=4.2, bright=3000)
    n = out.shape[1]
    fade = np.ones(n)
    fade[-n_of(2.5):] = np.linspace(1, 0, n_of(2.5))
    return out * fade


TRACKS = {"menu": menu, "story": story, "run_calm": run_calm, "run_combat": run_combat,
          "boss": boss, "victory": victory, "defeat": defeat}

def write_run(name, stereo):
    from scipy.io import wavfile

    os.makedirs(mg.OUT, exist_ok=True)
    ogg = os.path.join(mg.OUT, name + ".ogg")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        wavfile.write(wav, mg.SR, (stereo.T * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis",
                        "-ar", "32000", "-b:a", "56k", ogg], check=True)
    print(f"{name}: {stereo.shape[1] / mg.SR:.1f}s -> {os.path.getsize(ogg) // 1024} KB")


if __name__ == "__main__":
    for name in (sys.argv[1:] or TRACKS.keys()):
        writer = write_run if name in ("run_calm", "run_combat") else mg.write
        writer(name, TRACKS[name]())
