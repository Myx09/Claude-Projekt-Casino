"""Erzeugt alle Soundeffekte und die Hintergrundmusik prozedural (nur Python-Standardbibliothek).

Aufruf:  python -I scripts/build/gen_audio.py <ausgabeordner>
Danach werden die WAVs mit ffmpeg nach OGG/Vorbis konvertiert (siehe scripts/build/build_audio.ps1).
Alle Klaenge sind selbst synthetisiert -> keine Lizenzfragen.
"""
import math
import random
import struct
import sys
import wave
import os

OUT = sys.argv[1] if len(sys.argv) > 1 else "audio_out"
os.makedirs(OUT, exist_ok=True)
SR = 32000
TAU = math.tau


def write(name, samples, sr=SR):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = 0.89 / peak if peak > 0.89 else 1.0
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain)) * 32767)) for s in samples))


def buf(seconds):
    return [0.0] * int(seconds * SR)


def add(dst, src, start=0.0, vol=1.0, wrap=False):
    o = int(start * SR)
    n = len(dst)
    for i, s in enumerate(src):
        j = o + i
        if j >= n:
            if not wrap:
                break
            j %= n
        dst[j] += s * vol


def env_ad(n, attack, decay_rate):
    a = max(1, int(attack * SR))
    return [(i / a) if i < a else math.exp(-(i - a) / SR * decay_rate) for i in range(n)]


def tone(freq, dur, decay=6.0, attack=0.004, harm=(1.0,), vib=0.0, trem=0.0):
    n = int(dur * SR)
    env = env_ad(n, attack, decay)
    out = []
    for i in range(n):
        t = i / SR
        f = freq * (1 + vib * math.sin(TAU * 5.5 * t))
        s = sum(h * math.sin(TAU * f * (k + 1) * t) for k, h in enumerate(harm))
        if trem:
            s *= 1 - trem * (0.5 + 0.5 * math.sin(TAU * 4.5 * t))
        out.append(s * env[i])
    return out


def noise(dur, decay=30.0, attack=0.001, lp=0.5, hp=0.0, seed=1):
    rnd = random.Random(seed)
    n = int(dur * SR)
    env = env_ad(n, attack, decay)
    out, y, prev, hy = [], 0.0, 0.0, 0.0
    for i in range(n):
        x = rnd.uniform(-1, 1)
        y += lp * (x - y)                       # Tiefpass
        hy = hp * (hy + y - prev) if hp else y  # Hochpass
        prev = y
        out.append(hy * env[i])
    return out


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- Soundeffekte
def sfx():
    write("ui_click", [a + b for a, b in zip(tone(1800, 0.05, 70), noise(0.05, 90, lp=0.6))])
    write("ui_move", tone(1200, 0.04, 90, harm=(1, 0.2)))
    chip = noise(0.09, 55, lp=0.8, hp=0.7, seed=3)
    add(chip, tone(3100, 0.06, 80), 0, 0.5)
    add(chip, tone(2300, 0.07, 70), 0.012, 0.4)
    write("chip_place", chip)
    stack = buf(0.3)
    for k in range(4):
        add(stack, noise(0.07, 60, lp=0.8, hp=0.7, seed=10 + k), k * 0.055, 1 - k * 0.15)
        add(stack, tone(2600 + k * 150, 0.05, 80), k * 0.055, 0.35)
    write("chip_stack", stack)
    write("card_deal", noise(0.16, 22, attack=0.02, lp=0.35, hp=0.9, seed=5))
    flip = noise(0.08, 45, lp=0.5, hp=0.8, seed=6)
    add(flip, tone(900, 0.05, 60), 0.01, 0.3)
    write("card_flip", flip)
    # Roulette: Kugel rollt, wird langsamer (Klick-Abstaende wachsen), 5.5 s
    spin = buf(5.8)
    t = 0.0
    rnd = random.Random(7)
    while t < 5.4:
        p = t / 5.4
        add(spin, noise(0.03, 120, lp=0.9, hp=0.6, seed=rnd.randint(0, 999)), t, 0.35 + 0.4 * p)
        add(spin, tone(2000 + rnd.uniform(-200, 200), 0.025, 150), t, 0.25)
        t += 0.035 + 0.22 * p ** 2.2
    hum = noise(5.8, 0.4, attack=0.3, lp=0.04, seed=8)
    add(spin, hum, 0, 0.8)
    write("wheel_spin", spin)
    drop = buf(0.5)
    for k, d in enumerate((0.0, 0.12, 0.2, 0.26)):
        add(drop, noise(0.04, 90, lp=0.9, hp=0.6, seed=20 + k), d, 1 - k * 0.2)
        add(drop, tone(1700, 0.04, 100), d, 0.4)
    write("ball_drop", drop)
    win = buf(0.9)
    for k, m in enumerate((72, 76, 79, 84)):
        add(win, tone(midi(m), 0.5, 5, harm=(1, 0.3, 0.15)), k * 0.09, 0.6)
    write("win", win)
    big = buf(1.8)
    for k, m in enumerate((67, 72, 76, 79, 84, 88)):
        add(big, tone(midi(m), 0.9, 3, harm=(1, 0.4, 0.2), vib=0.004), k * 0.08, 0.5)
    for m in (72, 76, 79, 84):
        add(big, tone(midi(m), 1.2, 2.2, harm=(1, 0.5, 0.25), vib=0.006), 0.55, 0.35)
    add(big, noise(1.5, 2.5, lp=0.9, hp=0.95, seed=30), 0.5, 0.15)
    write("big_win", big)
    lose = buf(0.8)
    for k, m in enumerate((64, 60, 55)):
        add(lose, tone(midi(m), 0.35, 6, harm=(1, 0.5)), k * 0.16, 0.5)
    write("lose", lose)
    write("push", tone(midi(69), 0.35, 8, harm=(1, 0.4)))
    write("footstep", noise(0.07, 60, lp=0.15, seed=40))
    ding = tone(midi(88), 0.8, 4, harm=(1, 0.5, 0.0, 0.2))
    add(ding, tone(midi(95), 0.6, 5), 0, 0.3)
    write("interact", ding)
    write("error", tone(140, 0.25, 8, harm=(1, 0.7, 0.5, 0.3)))
    coin = buf(0.35)
    add(coin, tone(midi(93), 0.3, 10, harm=(1, 0.3)), 0, 0.6)
    add(coin, tone(midi(100), 0.25, 10, harm=(1, 0.3)), 0.06, 0.6)
    write("coin", coin)
    thunk = noise(0.12, 35, lp=0.2, seed=50)
    add(thunk, tone(180, 0.1, 30), 0, 0.6)
    write("reel_stop", thunk)
    reel = buf(1.0)
    for k in range(20):
        add(reel, noise(0.02, 160, lp=0.9, hp=0.5, seed=60 + k), k * 0.05, 0.5)
    write("reel_spin", reel)
    reg = buf(1.0)
    add(reg, noise(0.15, 20, lp=0.6, hp=0.5, seed=70), 0, 0.6)
    add(reg, tone(midi(96), 0.8, 4, harm=(1, 0.6, 0.3)), 0.12, 0.6)
    add(reg, tone(midi(91), 0.8, 4, harm=(1, 0.6, 0.3)), 0.12, 0.4)
    write("cash_out", reg)
    shuffle = buf(0.7)
    for k in range(12):
        add(shuffle, noise(0.05, 70, lp=0.5, hp=0.85, seed=80 + k), k * 0.045, 0.7)
    write("shuffle", shuffle)
    whoosh = noise(0.35, 6, attack=0.12, lp=0.25, seed=90)
    write("whoosh", whoosh)


# ---------------------------------------------------------------- Musik
def epiano(freq, dur, vol=1.0):
    return [s * vol for s in tone(freq, dur, decay=2.2, attack=0.006, harm=(1, 0.45, 0.12, 0.05), trem=0.18)]


def bass(freq, dur):
    n = int(dur * SR)
    env = env_ad(n, 0.008, 4.0)
    return [env[i] * (math.sin(TAU * freq * i / SR) + 0.25 * math.sin(TAU * 2 * freq * i / SR)) for i in range(n)]


def vibes(freq, dur):
    return tone(freq, dur, decay=2.8, attack=0.003, harm=(1, 0.0, 0.0, 0.18), trem=0.35)


def song(name, prog, bpm, bars, seed, swing=0.62, melody=True, pad=False):
    beat = 60.0 / bpm
    total = bars * 4 * beat
    mix = buf(total)
    rnd = random.Random(seed)
    for bar in range(bars):
        root, quality = prog[bar % len(prog)]
        chord = [root + i for i in quality]
        t0 = bar * 4 * beat
        # Klavier-Comping (Charleston-Rhythmus)
        for off, ln in ((0.0, 1.2), (1.5, 0.6), (2.5, 1.0)):
            for m in chord[1:]:
                add(mix, epiano(midi(m + 12), ln * beat + 0.6, 0.11), t0 + off * beat, wrap=True)
        if pad:
            for m in chord[1:]:
                add(mix, tone(midi(m + 12), 4 * beat, decay=0.4, attack=0.6, harm=(1, 0.2), vib=0.003), t0, 0.05, wrap=True)
        # Walking Bass
        steps = [chord[0], chord[0] + quality[1],chord[0] + 7, chord[0] + rnd.choice((5, 9, 10, 11))]
        for k, m in enumerate(steps):
            add(mix, bass(midi(m - 24), beat * 0.95), t0 + k * beat, 0.32, wrap=True)
        # Schlagzeug: Ride mit Swing, Besen, leise Kick
        for k in range(4):
            add(mix, noise(0.25, 14, lp=0.9, hp=0.97, seed=rnd.randint(0, 9999)), t0 + k * beat, 0.05, wrap=True)
            if k % 2 == 1:
                add(mix, noise(0.12, 25, lp=0.9, hp=0.97, seed=rnd.randint(0, 9999)), t0 + (k + swing) * beat, 0.035, wrap=True)
                add(mix, noise(0.3, 9, attack=0.05, lp=0.4, hp=0.9, seed=rnd.randint(0, 9999)), t0 + k * beat, 0.05, wrap=True)
            if k in (0, 2):
                add(mix, tone(55, 0.25, 18), t0 + k * beat, 0.25, wrap=True)
        # Melodie (Vibraphon) aus Akkordtoenen + Pentatonik
        if melody and bar % 4 != 3:
            pos = 0.0
            while pos < 4:
                ln = rnd.choice((0.5, 1.0, 1.0, 1.5))
                if rnd.random() < 0.78:
                    m = rnd.choice(chord[1:] + [chord[0] + 14, chord[0] + 12]) + 12
                    off = pos + (swing - 0.5 if (pos % 1) else 0)
                    add(mix, vibes(midi(m), ln * beat + 0.8), t0 + off * beat, 0.16, wrap=True)
                pos += ln
    write(name, mix)


def music():
    # ii-V-I-vi in F-Dur (Lounge-Jazz)
    maj7, m7, dom7 = (0, 4, 7, 11), (0, 3, 7, 10), (0, 4, 7, 10)
    casino = [(55, m7), (60, dom7), (53, maj7), (62, m7), (58, maj7), (60, dom7), (53, maj7), (50, m7)]
    write_song = song
    write_song("music_casino", casino, 104, 16, seed=11)
    menu = [(53, maj7), (58, maj7), (55, m7), (60, dom7)]
    write_song("music_menu", menu, 84, 12, seed=4, melody=True, pad=True)
    gover = [(57, m7), (53, maj7), (55, m7), (52, dom7)]
    write_song("music_gameover", gover, 70, 4, seed=2, melody=False, pad=True)


if __name__ == "__main__":
    sfx()
    music()
    print("Audio erzeugt in", OUT)
