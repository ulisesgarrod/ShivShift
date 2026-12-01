"""Generates every sound effect and music track of ShivShift with simple chiptune synthesis.

Everything is made from scratch here, so there are no licenses to credit.
Run from the project root:  python3 tools/generate_audio.py
Needs numpy, and ffmpeg (with libvorbis) for the music .ogg files.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
rng = np.random.default_rng(1234)  # Same sounds every time


# ---------- building blocks ----------

def t(dur):
    return np.arange(int(SR * dur)) / SR


def sweep(f0, f1, dur, curve=1.0):
    """Frequency going from f0 to f1 over dur (curve > 1 = drops fast at the start)."""
    x = np.linspace(0, 1, int(SR * dur)) ** curve
    return f0 + (f1 - f0) * x


def osc(kind, freq, dur=None, duty=0.5):
    if np.isscalar(freq):
        freq = np.full(int(SR * dur), float(freq))
    phase = np.cumsum(freq) / SR
    frac = phase % 1.0
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    if kind == "square":
        return np.where(frac < duty, 1.0, -1.0)
    if kind == "triangle":
        return 4 * np.abs(frac - 0.5) - 1
    if kind == "saw":
        return 2 * frac - 1
    raise ValueError(kind)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(signal, cutoff):
    """One pole low pass. cutoff can be a number or an array (a filter sweep)."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), signal.shape)
    alpha = 1 - np.exp(-2 * np.pi * cutoff / SR)
    out = np.empty_like(signal)
    acc = 0.0
    for i in range(len(signal)):
        acc += alpha[i] * (signal[i] - acc)
        out[i] = acc
    return out


def highpass(signal, cutoff):
    return signal - lowpass(signal, cutoff)


def env(n, attack=0.005, decay=1.0, power=1.0):
    """Fast attack and a decay that reaches 0 at the end."""
    n = int(n)
    a = max(1, int(SR * attack))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    tail = np.linspace(1, 0, n - a) ** (power * decay)
    e[a:] = tail
    return e


def adsr(n, a=0.01, d=0.05, s=0.6, r=0.05):
    n = int(n)
    a, d, r = int(SR * a), int(SR * d), int(SR * r)
    sus = max(0, n - a - d - r)
    e = np.concatenate([
        np.linspace(0, 1, a, endpoint=False),
        np.linspace(1, s, d, endpoint=False),
        np.full(sus, s),
        np.linspace(s, 0, r),
    ])
    return np.pad(e, (0, max(0, n - len(e))))[:n]


def mix(*parts):
    length = max(len(p) for p in parts)
    out = np.zeros(length)
    for p in parts:
        out[:len(p)] += p
    return out


def concat(*parts):
    return np.concatenate(parts)


def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def normalize(signal, peak=0.9):
    m = np.max(np.abs(signal))
    return signal if m == 0 else signal / m * peak


def save_wav(path, signal, peak=0.9):
    signal = normalize(signal, peak)
    data = (np.clip(signal, -1, 1) * 32767).astype(np.int16)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(data.tobytes())
    print("wrote", os.path.relpath(path, ROOT))


def save_ogg(path, signal, peak=0.8):
    tmp = path + ".tmp.wav"
    save_wav(tmp, signal, peak)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    os.remove(tmp)
    print("wrote", os.path.relpath(path, ROOT))


# ---------- sound effects ----------

def sfx_dash():
    d = 0.28
    n = noise(d)
    s = lowpass(n, sweep(600, 5000, d, 0.6)) * env(len(n), attack=0.05, power=1.5)
    return s


def sfx_perfect():
    a = osc("square", midi(88), 0.09, duty=0.25) * env(SR * 0.09)
    b = osc("square", midi(95), 0.3, duty=0.25) * env(SR * 0.3, power=2)
    shine = osc("sine", midi(100), 0.3) * env(SR * 0.3, power=3) * 0.4
    return concat(a, mix(b, shine))


def sfx_hit():
    d = 0.13
    body = osc("sine", sweep(220, 55, d, 0.4)) * env(SR * d, power=1.5)
    click = lowpass(noise(0.03), 3000) * env(SR * 0.03) * 0.6
    return mix(body, click)


def sfx_enemy_death():
    d = 0.22
    drop = osc("square", sweep(700, 90, d, 0.5), duty=0.3) * env(SR * d, power=1.5) * 0.6
    crunch = lowpass(noise(0.12), 2500) * env(SR * 0.12, power=2) * 0.7
    return mix(drop, crunch)


def sfx_player_hurt():
    d = 0.3
    vib = 110 + 18 * np.sin(2 * np.pi * 30 * t(d))
    buzz = lowpass(osc("saw", vib), 1400) * env(SR * d, power=1.2)
    return buzz


def sfx_xp():
    d = 0.07
    return osc("triangle", sweep(1300, 2000, d)) * env(SR * d, attack=0.002)


def sfx_level_up():
    notes = [72, 76, 79, 84]
    parts = [osc("square", midi(n), 0.075, duty=0.25) * env(SR * 0.075, power=0.5) for n in notes]
    last = osc("square", midi(88), 0.4, duty=0.25) * env(SR * 0.4, power=1.5)
    harmony = osc("triangle", midi(84), 0.4) * env(SR * 0.4, power=1.5) * 0.6
    return concat(*parts, mix(last, harmony))


def sfx_shiv():
    d = 0.12
    swish = highpass(noise(d), 2500) * env(SR * d, attack=0.02, power=2)
    ping = osc("sine", 2600, 0.15) * env(SR * 0.15, power=4) * 0.5
    return mix(swish, ping)


def sfx_shockwave():
    d = 0.6
    boom = osc("sine", sweep(110, 32, d, 0.5)) * env(SR * d, power=1.3)
    rumble = lowpass(noise(d), sweep(1800, 120, d)) * env(SR * d, power=1.5) * 0.8
    return mix(boom, rumble)


def sfx_game_over():
    notes = [(67, 0.22), (64, 0.22), (60, 0.22), (55, 0.7)]
    parts = []
    for n, d in notes:
        tone = osc("square", midi(n), d, duty=0.5) * adsr(SR * d, 0.005, 0.05, 0.5, 0.08)
        parts.append(lowpass(tone, 2500))
    return concat(*parts)


def sfx_click():
    d = 0.04
    return osc("square", 1500, d, duty=0.5) * env(SR * d, attack=0.001, power=3)


# ---------- music ----------

def kick(d=0.18):
    return osc("sine", sweep(150, 40, d, 0.4)) * env(SR * d, power=2)


def snare(d=0.14):
    return mix(lowpass(noise(d), 5000) * env(SR * d, power=2), osc("triangle", 190, d) * env(SR * d, power=4) * 0.5)


def hat(d=0.04):
    return highpass(noise(d), 7000) * env(SR * d, power=3)


def render_track(bpm, chords, melody, drums=True, lead_volume=0.22, arp=True):
    step = 60 / bpm / 4  # one 16th note
    bar = step * 16
    total = np.zeros(int(SR * bar * len(chords)) + 1)

    def put(sound, at):
        start = int(SR * at)
        end = min(len(total), start + len(sound))
        total[start:end] += sound[:end - start]

    for b, chord in enumerate(chords):
        bar_start = b * bar
        root = chord[0]
        # Bass: root on eighths, octave jump on the off beats
        for i in range(8):
            n = root - 24 + (12 if i % 2 else 0)
            d = step * 2
            put(osc("triangle", midi(n), d) * adsr(SR * d, 0.005, 0.03, 0.7, 0.03) * 0.35, bar_start + i * d)
        # Arpeggio: quiet pulse cycling through the chord
        if arp:
            for i in range(16):
                n = chord[i % len(chord)] + 12
                put(osc("square", midi(n), step, duty=0.125) * env(SR * step, power=2) * 0.06, bar_start + i * step)
        # Drums
        if drums:
            for i in range(16):
                at = bar_start + i * step
                if i in (0, 8, 10):
                    put(kick() * 0.5, at)
                if i in (4, 12):
                    put(snare() * 0.28, at)
                if i % 2 == 0:
                    put(hat() * 0.12, at)
        # Lead melody
        for start, note, length in melody[b]:
            d = length * step
            tone = osc("square", midi(note) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t(d))), duty=0.25)
            put(tone * adsr(SR * d, 0.005, 0.04, 0.6, 0.04) * lead_volume, bar_start + start * step)

    return total[:int(SR * bar * len(chords))]


AM, F, C, G = [69, 72, 76], [65, 69, 72], [72, 76, 79], [67, 71, 74]

MELODY_A = [
    [(0, 69, 2), (2, 72, 2), (4, 76, 2), (6, 74, 1), (7, 72, 1), (8, 69, 3), (12, 64, 2), (14, 67, 2)],
    [(0, 65, 2), (2, 69, 2), (4, 72, 3), (8, 74, 2), (10, 72, 2), (12, 69, 4)],
    [(0, 67, 2), (2, 72, 2), (4, 76, 2), (6, 79, 2), (8, 76, 2), (10, 74, 2), (12, 72, 2), (14, 74, 2)],
    [(0, 71, 3), (4, 74, 2), (6, 71, 2), (8, 67, 4), (12, 69, 2), (14, 71, 2)],
]
MELODY_B = [
    [(0, 81, 2), (2, 79, 2), (4, 76, 4), (8, 72, 2), (10, 74, 2), (12, 76, 4)],
    [(0, 77, 3), (4, 76, 1), (5, 74, 1), (6, 72, 2), (8, 69, 2), (10, 72, 2), (12, 77, 4)],
    [(0, 79, 2), (2, 76, 2), (4, 72, 2), (6, 76, 2), (8, 79, 4), (12, 84, 4)],
    [(0, 83, 2), (2, 79, 2), (4, 74, 2), (6, 71, 2), (8, 74, 6), (14, 76, 2)],
]

MENU_MELODY = [
    [(0, 76, 6), (8, 72, 4), (12, 69, 4)],
    [(0, 72, 6), (8, 69, 4), (12, 65, 4)],
    [(0, 67, 6), (8, 72, 4), (12, 76, 4)],
    [(0, 74, 8), (8, 71, 8)],
]


def main():
    sfx = {
        "dash": sfx_dash, "perfect_dash": sfx_perfect, "hit": sfx_hit, "enemy_death": sfx_enemy_death,
        "player_hurt": sfx_player_hurt, "xp": sfx_xp, "level_up": sfx_level_up, "shiv": sfx_shiv,
        "shockwave": sfx_shockwave, "game_over": sfx_game_over, "click": sfx_click,
    }
    for name, make in sfx.items():
        save_wav(os.path.join(SFX_DIR, name + ".wav"), make())

    os.makedirs(MUSIC_DIR, exist_ok=True)
    #Main theme, a calmer part with no melody (only bass, arpeggio and drums) and the theme again
    chords = [AM, F, C, G] * 4
    game = render_track(140, chords, MELODY_A + MELODY_B + [[]] * 4 + MELODY_B)
    save_ogg(os.path.join(MUSIC_DIR, "game.ogg"), game)
    menu = render_track(90, [AM, F, C, G] * 2, MENU_MELODY * 2, drums=False, lead_volume=0.15)
    save_ogg(os.path.join(MUSIC_DIR, "menu.ogg"), menu)


if __name__ == "__main__":
    main()
