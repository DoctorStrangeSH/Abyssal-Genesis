"""Abyssal Genesis soundtrack (procedural, built on the instruments of tools/music_gen.py).

One leitmotif runs through everything: Lia's lullaby. It opens with the "knock-knock" of the prologue
(short-long on the same note, Narrative Bible 12.2: "the lullaby begins with the same rhythm"),
is written in D Dorian (the raised sixth, B natural over a G major chord, gives the enchanted colour)
and answers itself in a second phrase. Charming dark fantasy: music box, harp, pizzicato, flute,
warm strings, a soft choir; drums only when the Order is in the halls.

  menu        66 bpm, 32 bars  music box -> cello answer; then strings sing it, flute over cello
  story       72 bpm, 16 bars  music box lullaby alone, then flute and strings join
  run_calm   100 bpm, 64 bars  pizzicato + harp ostinato, frame drum; flute, music box, cello (base layer)
  run_combat 100 bpm, 64 bars  taiko, string sixteenths, brass knock motif, horns, bass (layer on top)
  boss       128 bpm, 32 bars  the lullaby bent into D Phrygian: brass and choir, taiko, distorted bass
  victory / defeat             short cadences of the lullaby

Run: python3 tools/ag_music.py [track ...]   -> audio/music/ag/*.ogg   (numpy, scipy, ffmpeg)
"""
import os
import sys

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


def pizz(m, gain=1.0):
    return staccato(m, 0.11, gain, cutoff=1800)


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


RUN_BPM = 100
RUN_BARS = 64   # two passes of the 16-chord progression (two bars per chord); the second pass varies


def run_calm():
    tr = Track(RUN_BPM, RUN_BARS)
    for p in range(2):
        P = p * 128
        for i, ch in enumerate(PROG):
            b0 = P + i * 8   # two bars per chord
            tr.add(strings(voicing(ch, 55, 69), tr.beats(8) + 0.5, attack=1.4, cutoff=1300 + 300 * p, gain=0.34), b0, pan=-0.15, verb=0.55)
            tr.add(drone(root(ch) - 12, tr.beats(8) + 1.0, 0.38), b0, verb=0.2)
            t0 = tones(ch, 50)
            bassline = [t0[0] - 12, t0[0], t0[2] - 12, t0[0]] if p == 0 else [t0[0] - 12, t0[2] - 12, t0[1] - 12, t0[2] - 12]
            for k in range(8):   # pizzicato walking under the harp
                tr.add(pizz(bassline[k % 4] + 12, 0.42 if k % 2 == 0 else 0.3), b0 + k, pan=-0.3, verb=0.3)
            h = tones(ch, 62)
            pattern = [h[0], h[1], h[2], h[1] + 12, h[2], h[1], h[0] + 12, h[2]]
            if p == 1:   # second pass: the harp rises in triplet-like groups
                pattern = [h[0], h[2], h[0] + 12, h[1] + 12, h[0] + 12, h[2], h[1], h[2]]
            for k in range(16):
                tr.add(harp(pattern[k % 8], 1.6, 0.28 if k % 4 == 0 else 0.18), b0 + k * 0.5, pan=0.3 if k % 2 else 0.1, verb=0.4)
            for bar in range(2):
                bb = b0 + bar * 4
                knock(tr, bb, 0.45)
                if i >= 4 or p == 1:
                    tr.add(frame_drum(0.32), bb + 2, pan=0.2, verb=0.2)
                    for k in range(8):
                        tr.add(shaker(0.32 if k % 2 == 0 else 0.2), bb + k * 0.5, pan=0.5, verb=0.1)
    # pass 1: the answer phrase on a quiet cello, then the lullaby on flute with a music-box echo
    for b, m, d in theme_notes(LULLABY[8:], 8):
        tr.add(cello(m - 12, tr.beats(d) * 0.92, 0.28, cutoff=1600), b, pan=0.2, verb=0.5)
    for b, m, d in theme_notes(LULLABY[:8], 8):
        tr.add(flute(m, tr.beats(d) * 0.95, 0.36), 64 + b, pan=-0.2, verb=0.5)
        if d >= 2:
            tr.add(music_box(m + 12, 1.6, 0.16), 64 + b + 1, pan=0.35, verb=0.6)
    # pass 2: the music box sings the lullaby alone, then the cello takes the answer with the flute above
    for b, m, d in theme_notes(LULLABY[:8], 8):
        tr.add(music_box(m, 2.2, 0.34), 128 + b, pan=0.2, verb=0.6)
    for b, m, d in theme_notes(LULLABY[8:], 8):
        tr.add(cello(m - 12, tr.beats(d) * 0.92, 0.34, cutoff=2200), 192 + b, pan=-0.1, verb=0.5)
        tr.add(flute(m + 12, tr.beats(d) * 0.9, 0.18), 192 + b, pan=0.3, verb=0.55)
    return tr.render(rt=3.2, bright=4500)


def run_combat():
    tr = Track(RUN_BPM, RUN_BARS)
    for p in range(2):
        P = p * 128
        for i, ch in enumerate(PROG):
            b0 = P + i * 8
            r = root(ch)
            tr.add(low_boom(0.65), b0, verb=0.3)
            for off, d in KNOCK:   # the knock motif in the brass at the head of every chord
                tr.add(brass(voicing(ch, 50, 64), tr.beats(d * 0.9), 0.62 if off == 0 else 0.72, swell=0.04), b0 + off, pan=-0.1, verb=0.35)
            tr.add(brass(voicing(ch, 50, 64), tr.beats(0.75), 0.5, swell=0.05), b0 + 6.5, pan=-0.1, verb=0.35)
            for bar in range(2):
                bb = b0 + bar * 4
                for beat, g in [(0, 1.0), (0.5, 0.7), (2, 0.85), (3, 0.55), (3.5, 0.5)]:
                    tr.add(taiko(g, 1.0 if beat in (0, 2) else 1.3), bb + beat, pan=-0.2 if beat % 1 else 0.2, verb=0.25)
                if (i * 2 + bar) % 4 == 3:
                    for k in range(4):
                        tr.add(frame_drum(0.45 + k * 0.12), bb + 3 + k * 0.25, pan=0.3, verb=0.2)
                if i >= 8 or p == 1:
                    tr.add(clap(0.5), bb + 1, verb=0.25)
                    tr.add(clap(0.5), bb + 3, verb=0.25)
                fig = [r, r + 7, r + 12, r + 7] if p == 0 else [r + 12, r + 7, r + 3 if ch.endswith("m") else r + 4, r + 7]
                for k in range(16):
                    tr.add(staccato(fig[k % 4] + 12, 0.13, 0.5 if k % 4 == 0 else 0.36), bb + k * 0.25, pan=0.35, verb=0.25)
                for k in range(8):
                    tr.add(bass(r - 12, tr.beats(0.45), 0.5), bb + k * 0.5, verb=0.05)
            if i % 4 == 0:
                tr.add(crash(0.55), b0, pan=0.4, verb=0.3)
            if i % 4 == 3:
                tr.add(cymbal_swell(tr.beats(4), 0.55), b0 + 4, pan=-0.3, verb=0.2)
    # pass 1: the lullaby on high strings over the flute of the calm layer
    for b, m, d in theme_notes(LULLABY[:8], 8):
        tr.add(strings([m + 12], tr.beats(d) * 0.98, attack=0.08, release=0.4, cutoff=4200, gain=0.48, voices=3, depth=0.008), 64 + b, pan=-0.25, verb=0.4)
    # pass 2: horns take the lullaby; the strings answer
    for b, m, d in theme_notes(LULLABY[:8], 8):
        tr.add(brass([m - 12], tr.beats(d) * 0.95, 0.55, swell=0.1), 128 + b, pan=-0.2, verb=0.35)
    for b, m, d in theme_notes(LULLABY[8:], 8):
        tr.add(strings([m + 12], tr.beats(d) * 0.98, attack=0.08, release=0.4, cutoff=4200, gain=0.44, voices=3, depth=0.008), 192 + b, pan=0.25, verb=0.4)
    return tr.render(rt=2.4, bright=5200)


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

if __name__ == "__main__":
    for name in (sys.argv[1:] or TRACKS.keys()):
        mg.write(name, TRACKS[name]())
