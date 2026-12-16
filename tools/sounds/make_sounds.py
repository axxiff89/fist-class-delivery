#!/usr/bin/env python3
"""Erzeugt die Platzhalter-Sounds und -Musik (Chiptune-Stil) als WAV.

    python3 tools/sounds/make_sounds.py      # braucht numpy

Schreibt assets/sounds/<name>.wav (Effekte) und assets/sounds/music_<name>.wav
(Schleifen). Alles wird aus Wellenformen berechnet, es gibt keine fremden
Samples. Später können echte Sounds unter denselben Namen die Dateien
ersetzen, der Code bleibt gleich.
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")
rng = np.random.default_rng(1982)


# --- Bausteine -----------------------------------------------------------------

def t_of(dur):
    return np.arange(int(dur * RATE)) / RATE


def sweep_phase(f0, f1, dur, curve=1.0):
    t = t_of(dur)
    x = (t / dur) ** curve
    freq = f0 + (f1 - f0) * x
    return np.cumsum(freq) / RATE


def osc(kind, phase, duty=0.5):
    p = phase % 1.0
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    if kind == "square":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "saw":
        return 2.0 * p - 1.0
    if kind == "tri":
        return 4.0 * np.abs(p - 0.5) - 1.0
    raise ValueError(kind)


def tone(kind, f0, dur, f1=None, duty=0.5, curve=1.0):
    return osc(kind, sweep_phase(f0, f0 if f1 is None else f1, dur, curve), duty)


def noise(dur):
    return rng.uniform(-1.0, 1.0, int(dur * RATE))


def lowpass(x, amount):
    """Einfacher Tiefpass (0 = aus, nahe 1 = stark)."""
    y = np.empty_like(x)
    acc = 0.0
    a = 1.0 - amount
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def env(n, attack=0.002, decay=None, curve=2.0):
    """Hüllkurve: kurzer Anstieg, dann Abfall bis 0."""
    a = max(1, int(attack * RATE))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    rest = n - a
    if rest > 0:
        e[a:] = (1 - np.linspace(0, 1, rest)) ** curve
    return e


def shape(x, **kw):
    return x * env(len(x), **kw)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out.append(p)
        if gap:
            out.append(np.zeros(int(gap * RATE)))
    return np.concatenate(out)


def norm(x, peak=0.8):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def loudness_db(x, window=0.1):
    """Lautheit: Effektivwert des lautesten 100-ms-Fensters in dB."""
    n = max(1, int(window * RATE))
    best = 0.0
    for i in range(0, max(1, len(x) - n + 1), max(1, n // 2)):
        best = max(best, float(np.sqrt(np.mean(x[i:i + n] ** 2))))
    return 20 * np.log10(best + 1e-9)


def save(name, x, loud=None, peak=0.8):
    """Speichert als 16-Bit-WAV. loud: Ziel-Lautheit in dB (Abmischung),
    sonst wird auf peak normiert. Spitzen über 0.95 werden weich begrenzt."""
    if loud is not None:
        x = x * 10 ** ((loud - loudness_db(x)) / 20)
        if np.max(np.abs(x)) > 0.95:
            x = 0.95 * np.tanh(x / 0.95)
    elif peak:
        x = norm(x, peak)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


# Abmischung: Ziel-Lautheit je Effekt in dB. Treffer und K.o. stehen vorne,
# häufige Bewegungsgeräusche (Schwung, Sprung, Landung) leise im Hintergrund,
# Menü-Klicks dezent. Alles, was hier fehlt, bekommt DEFAULT_LOUD.
DEFAULT_LOUD = -13.0
LOUDNESS = {
    "hit_heavy": -8.5, "hit_light": -10.5, "ko": -10.0, "thud": -11.0, "parry": -10.0,
    "super": -9.0, "block": -13.0, "fanfare": -10.0, "boss_horn": -10.0, "game_over": -11.0,
    "whoosh": -18.0, "whoosh_big": -15.5, "jump": -19.0, "land": -18.0, "dash": -17.0,
    "throw": -15.0, "servo": -16.0, "buff": -14.5, "clap": -13.0, "coin": -14.0, "go": -12.5,
    "shipped": -12.5, "life_lost": -12.0, "revive": -12.5, "reflect": -13.0,
    "blip": -19.0, "select": -16.0, "back": -17.0, "pause": -16.0,
}
VOICE_LOUD = -15.0
MUSIC_LOUD = -14.5


def note_hz(n):
    """MIDI-Nummer -> Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


# --- Effekte -------------------------------------------------------------------

def sfx():
    s = {}
    s["hit_light"] = mix(shape(lowpass(noise(0.06), 0.3), curve=3),
                         0.9 * shape(tone("sine", 180, 0.07, 70), curve=2))
    s["hit_heavy"] = mix(shape(lowpass(noise(0.16), 0.55), curve=2.5),
                         1.2 * shape(tone("sine", 160, 0.2, 42), curve=1.5),
                         0.3 * shape(tone("square", 90, 0.08, 50), curve=2))
    s["whoosh"] = shape(lowpass(noise(0.14), 0.85) * np.sin(np.linspace(0, np.pi, int(0.14 * RATE))),
                        attack=0.03, curve=1.5)
    s["whoosh_big"] = shape(lowpass(noise(0.26), 0.88) * np.sin(np.linspace(0, np.pi, int(0.26 * RATE))),
                            attack=0.06, curve=1.2)
    s["jump"] = shape(tone("square", 260, 0.13, 620, duty=0.25), curve=1.5) * 0.6
    s["land"] = mix(shape(tone("sine", 120, 0.08, 55), curve=2), 0.3 * shape(lowpass(noise(0.05), 0.6), curve=3))
    s["dash"] = shape(lowpass(noise(0.12), 0.75) * np.linspace(0.3, 1, int(0.12 * RATE)), attack=0.01, curve=1.2)
    t = t_of(0.5)
    ding = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((1320, 1.0), (1980, 0.5), (2770, 0.35), (3960, 0.2)))
    s["parry"] = mix(shape(ding, curve=3), 0.4 * shape(noise(0.02), curve=2))
    s["block"] = mix(shape(tone("square", 420, 0.09, 380, duty=0.3), curve=2), 0.5 * shape(noise(0.04), curve=3))
    arp = seq(*[shape(tone("square", note_hz(n), 0.06, duty=0.25), curve=0.7) for n in (60, 64, 67, 72, 76, 79, 84)])
    s["super"] = mix(arp * 0.6, 0.4 * shape(tone("tri", 220, 0.6, 880, curve=0.7), attack=0.05, curve=1.0))
    s["ko"] = shape(tone("square", 520, 0.45, 90, duty=0.35, curve=0.8), curve=1.2) * 0.6
    s["thud"] = mix(1.2 * shape(tone("sine", 110, 0.22, 38), curve=1.6), 0.5 * shape(lowpass(noise(0.12), 0.7), curve=2.5))
    s["coin"] = seq(shape(tone("square", 988, 0.06, duty=0.25), curve=0.3),
                    shape(tone("square", 1319, 0.22, duty=0.25), curve=1.5)) * 0.5
    s["buff"] = seq(*[shape(tone("tri", note_hz(n), 0.07), curve=0.8) for n in (79, 83, 86)], gap=0.01) * 0.8
    s["reflect"] = mix(shape(tone("sine", 1800, 0.18, 2600), curve=2), 0.5 * shape(tone("square", 900, 0.05), curve=2))
    s["throw"] = mix(s["whoosh"], 0.4 * shape(tone("tri", 300, 0.14, 160), curve=1.5))
    tb = t_of(0.35)
    boing = np.sin(2 * np.pi * np.cumsum(180 + 120 * np.sin(2 * np.pi * 14 * tb) * (1 - tb / 0.35)) / RATE)
    s["shipped"] = seq(shape(tone("square", 660, 0.05, duty=0.25), curve=0.5) * 0.5,
                       shape(boing, curve=1.2))
    tb = t_of(0.6)
    horn = (osc("saw", np.cumsum(np.full(len(tb), 220.0)) / RATE) + osc("saw", np.cumsum(np.full(len(tb), 233.0)) / RATE))
    s["boss_horn"] = seq(shape(lowpass(horn, 0.5), attack=0.02, curve=0.4)[:int(0.25 * RATE)],
                         np.zeros(int(0.06 * RATE)), shape(lowpass(horn, 0.5), attack=0.02, curve=0.6))
    fan = [(72, 0.1), (76, 0.1), (79, 0.1), (84, 0.35)]
    s["fanfare"] = seq(*[mix(shape(tone("square", note_hz(n), d, duty=0.25), curve=0.6),
                             0.5 * shape(tone("tri", note_hz(n - 12), d), curve=0.6)) for n, d in fan])
    s["go"] = seq(*[shape(tone("square", note_hz(n), d, duty=0.25), curve=0.6) for n, d in ((79, 0.08), (84, 0.2))])
    s["clap"] = seq(shape(lowpass(noise(0.03), 0.2), curve=3), np.zeros(int(0.01 * RATE)),
                    shape(lowpass(noise(0.08), 0.2), curve=3))
    s["revive"] = mix(shape(tone("sine", 300, 0.5, 1200, curve=0.6), attack=0.05, curve=0.8),
                      0.4 * shape(tone("tri", 600, 0.5, 2400, curve=0.6), attack=0.05, curve=1.0))
    tb = t_of(0.35)
    s["servo"] = shape(lowpass(osc("saw", np.cumsum(120 + 25 * np.sin(2 * np.pi * 9 * tb)) / RATE), 0.6),
                       attack=0.03, curve=0.5) * 0.7
    s["blip"] = shape(tone("square", 880, 0.035, duty=0.25), curve=1.0) * 0.4
    s["select"] = seq(shape(tone("square", 988, 0.04, duty=0.25), curve=0.5),
                      shape(tone("square", 1480, 0.09, duty=0.25), curve=1.5)) * 0.45
    s["back"] = seq(shape(tone("square", 740, 0.04, duty=0.25), curve=0.5),
                    shape(tone("square", 494, 0.08, duty=0.25), curve=1.5)) * 0.45
    s["life_lost"] = seq(*[shape(tone("square", note_hz(n), 0.09, duty=0.5), curve=0.8) for n in (72, 67)]) * 0.5
    sad = [(67, 0.22), (66, 0.22), (65, 0.22), (64, 0.7)]
    s["game_over"] = seq(*[mix(shape(tone("saw", note_hz(n), d, f1=note_hz(n) * (0.94 if i == 3 else 1.0)),
                                     attack=0.01, curve=0.7) * 0.4,
                               0.5 * shape(tone("tri", note_hz(n - 12), d), curve=0.7))
                           for i, (n, d) in enumerate(sad)])
    s["pause"] = seq(shape(tone("tri", 660, 0.05), curve=0.5), shape(tone("tri", 990, 0.08), curve=1.5)) * 0.7
    return s


# --- Stimmen -------------------------------------------------------------------
# Kein echtes Sprechen, sondern Brabbel-Silben wie in alten Konsolenspielen:
# Obertöne einer Grundfrequenz, gewichtet mit zwei Formanten (Vokal). Jede
# Figur bekommt drei Silben, die das Spiel in wechselnder Tonhöhe aneinander-
# reiht, solange eine Sprechblase erscheint.

VOWELS = {"a": (800, 1200), "e": (500, 1900), "i": (320, 2300), "o": (500, 900), "u": (330, 800)}

# Figur: Grundton (Hz), Vokale, Vibrato (Hz, Tiefe), Knurren, Dauer (s)
SPEAKERS = {
    "hilde": dict(f0=330, vowels="eao", vib=(6.5, 0.05), growl=0.0, dur=0.085),
    "bruno": dict(f0=105, vowels="uoa", vib=(3.0, 0.02), growl=0.55, dur=0.12),
    "dex": dict(f0=185, vowels="aei", vib=(0.0, 0.0), growl=0.1, dur=0.065),
    "fritz": dict(f0=135, vowels="aoe", vib=(0.0, 0.0), growl=0.35, dur=0.09),
    "gerda": dict(f0=262, vowels="eia", vib=(4.0, 0.015), growl=0.0, dur=0.08),
}


def formant_gain(freq, vowel):
    f1, f2 = VOWELS[vowel]
    return (np.exp(-((freq - f1) / 130.0) ** 2) + 0.7 * np.exp(-((freq - f2) / 180.0) ** 2)
            + 0.04 / (1 + freq / 300.0))


def syllable(f0, vowel, dur, vib=(0.0, 0.0), growl=0.0, fall=0.12):
    t = t_of(dur)
    freq = f0 * (1 + fall * (0.5 - t / dur) * 0.5)
    if vib[0] > 0:
        freq = freq * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * t))
    phase = np.cumsum(freq) / RATE
    out = np.zeros(len(t))
    for k in range(1, 40):
        if k * f0 > 4200:
            break
        out += formant_gain(k * f0, vowel) * np.sin(2 * np.pi * k * phase)
    if growl > 0:
        out *= 1 + growl * np.sin(2 * np.pi * 31 * t)
        out += growl * 0.15 * lowpass(noise(dur), 0.7)
    return shape(out, attack=0.012, curve=1.4)


def voices():
    v = {}
    for who, p in SPEAKERS.items():
        for i, vowel in enumerate(p["vowels"]):
            v["voice_%s_%d" % (who, i)] = syllable(p["f0"] * (1.0 + 0.06 * (i - 1)), vowel, p["dur"],
                                                   p["vib"], p["growl"])
    return v


# --- Musik ---------------------------------------------------------------------
# Jede Schleife ist 8 Takte lang und endet exakt auf dem Taktende, damit sie
# nahtlos wiederholt. Noten als MIDI-Nummern, None = Pause, Länge in Achteln.

def render_track(bpm, bars, bass, lead, drums, lead_kind="square", bass_kind="tri"):
    eighth = 60.0 / bpm / 2
    total = int(round(bars * 8 * eighth * RATE))
    out = np.zeros(total)

    def place(start_8, wave_):
        s = int(round(start_8 * eighth * RATE))
        e = min(total, s + len(wave_))
        out[s:e] += wave_[:e - s]

    reps = 0
    while reps * sum(l for _, l in bass) < bars * 8:
        voice_start = reps * sum(l for _, l in bass)
        pos = voice_start
        for n, length in bass:
            if n is not None and pos < bars * 8:
                w = tone(bass_kind, note_hz(n), length * eighth * 0.9)
                place(pos, 0.55 * shape(w, attack=0.004, curve=0.5))
            pos += length
        reps += 1
    pos = 0.0
    for n, length in lead:
        if n is not None:
            dur = length * eighth * 0.9
            w = tone(lead_kind, note_hz(n), dur, duty=0.25)
            place(pos, 0.28 * shape(w, attack=0.005, curve=0.7))
        pos += length
    kick = shape(tone("sine", 140, 0.12, 45), curve=1.5)
    snare = mix(shape(lowpass(noise(0.12), 0.25), curve=2.5), 0.4 * shape(tone("tri", 220, 0.06, 160), curve=2))
    hat = 0.35 * shape(noise(0.03), curve=3)
    for bar in range(bars):
        for step, ch in enumerate(drums.split()):
            p = bar * 8 + step
            if ch == "k":
                place(p, 0.9 * kick)
            elif ch == "s":
                place(p, 0.55 * snare)
            elif ch == "h":
                place(p, hat)
            elif ch == "x":
                place(p, 0.9 * kick)
                place(p, hat)
    return out


def check_lengths(name, bass, lead, bars=8):
    assert (bars * 8) % sum(l for _, l in bass) == 0, name + ": Bass passt nicht in die Takte"
    assert sum(l for _, l in lead) == bars * 8, name + ": Melodie ist %d Achtel lang" % sum(l for _, l in lead)


def music():
    m = {}
    # Level: funkiger Lagerhallen-Groove in a-Moll, 132 BPM.
    bass_lvl = [(45, 1), (45, 1), (57, 1), (45, 1), (43, 1), (55, 1), (43, 1), (48, 1),
                (41, 1), (41, 1), (53, 1), (41, 1), (43, 1), (43, 1), (55, 1), (47, 1)]
    lead_lvl = [(69, 2), (72, 1), (74, 1), (76, 2), (74, 1), (72, 1),
                (71, 2), (67, 2), (None, 2), (67, 1), (69, 1),
                (72, 2), (69, 1), (72, 1), (77, 2), (76, 1), (74, 1),
                (76, 3), (None, 1), (74, 1), (72, 1), (71, 1), (67, 1),
                (69, 2), (72, 1), (74, 1), (76, 2), (79, 1), (81, 1),
                (79, 2), (76, 2), (None, 2), (74, 1), (76, 1),
                (77, 2), (76, 1), (74, 1), (72, 2), (71, 1), (72, 1),
                (69, 6), (None, 2)]
    check_lengths("level", bass_lvl, lead_lvl)
    m["level"] = render_track(132, 8, bass_lvl, lead_lvl, "x h s h k k s h")
    # Menü: gemütlicher Seniorenheim-Walzer-Swing in F-Dur, 104 BPM.
    bass_menu = [(41, 2), (48, 2), (45, 2), (48, 2), (46, 2), (53, 2), (48, 2), (52, 2)]
    lead_menu = [(72, 2), (69, 1), (72, 1), (77, 4),
                 (74, 2), (72, 2), (70, 4),
                 (69, 2), (70, 1), (72, 1), (74, 2), (72, 2),
                 (69, 6), (None, 2),
                 (72, 2), (69, 1), (72, 1), (77, 3), (79, 1),
                 (81, 2), (79, 2), (77, 2), (74, 2),
                 (72, 2), (74, 1), (72, 1), (70, 2), (67, 2),
                 (65, 6), (None, 2)]
    check_lengths("menu", bass_menu, lead_menu)
    m["menu"] = render_track(104, 8, bass_menu, lead_menu, "k h h h s h h h", lead_kind="tri", bass_kind="tri")
    # Boss: Gabelstapler-Alarm in d-Moll, 150 BPM, treibender Bass.
    bass_boss = [(38, 1), (38, 1), (50, 1), (38, 1), (38, 1), (50, 1), (41, 1), (43, 1),
                 (46, 1), (46, 1), (58, 1), (46, 1), (45, 1), (45, 1), (57, 1), (44, 1)]
    lead_boss = [(74, 1), (None, 1), (74, 1), (77, 1), (None, 1), (74, 1), (72, 1), (69, 1),
                 (70, 2), (69, 2), (65, 2), (69, 2),
                 (74, 1), (None, 1), (74, 1), (77, 1), (None, 1), (79, 1), (81, 1), (82, 1),
                 (81, 4), (None, 2), (76, 1), (73, 1),
                 (74, 1), (None, 1), (74, 1), (77, 1), (None, 1), (74, 1), (72, 1), (69, 1),
                 (70, 2), (72, 2), (74, 2), (77, 2),
                 (76, 2), (74, 1), (73, 1), (76, 2), (73, 2),
                 (74, 6), (None, 2)]
    check_lengths("boss", bass_boss, lead_boss)
    m["boss"] = render_track(150, 8, bass_boss, lead_boss, "x h s x k h s s", bass_kind="square")
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    s = sfx()
    for name, x in s.items():
        save(name, x, loud=LOUDNESS.get(name, DEFAULT_LOUD))
    v = voices()
    for name, x in v.items():
        save(name, x, loud=VOICE_LOUD)
    for name, x in music().items():
        save("music_" + name, x, loud=MUSIC_LOUD)
    print("Effekte:", len(s), "Stimmen:", len(v), "Musik: 3")
    print(", ".join(sorted(s)))


if __name__ == "__main__":
    main()
