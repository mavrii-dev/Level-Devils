#!/usr/bin/env python3
"""Synthesize all original BAITFALL audio from scratch (numpy only).

Outputs:
  assets/audio/sfx/*.wav         (16-bit mono)
  assets/audio/music/menu_theme.ogg
  assets/audio/music/level_theme.ogg  (encoded with ffmpeg/libvorbis)
"""
from pathlib import Path
import subprocess
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MUS_DIR = ROOT / "assets" / "audio" / "music"
SR = 44100


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def t(dur: float) -> np.ndarray:
    return np.arange(int(dur * SR)) / SR


def midi(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def phase_of(freq, dur=None, sr=SR):
    """freq: scalar or array (Hz). Returns phase array (radians)."""
    if np.isscalar(freq):
        n = int(dur * sr)
        return 2 * np.pi * freq * np.arange(n) / sr
    return 2 * np.pi * np.cumsum(freq) / sr


def osc(wave_name: str, ph: np.ndarray, duty: float = 0.5) -> np.ndarray:
    frac = (ph / (2 * np.pi)) % 1.0
    if wave_name == "sine":
        return np.sin(ph)
    if wave_name == "square":
        return np.where(frac < duty, 1.0, -1.0)
    if wave_name == "tri":
        return 2.0 * np.abs(2.0 * frac - 1.0) - 1.0
    if wave_name == "saw":
        return 2.0 * frac - 1.0
    raise ValueError(wave_name)


def adsr(n: int, a: float, d: float, s: float, r: float, sr: int = SR) -> np.ndarray:
    a_n, d_n, r_n = int(a * sr), int(d * sr), int(r * sr)
    s_n = max(n - a_n - d_n - r_n, 0)
    env = np.concatenate([
        np.linspace(0, 1, max(a_n, 1), endpoint=False),
        np.linspace(1, s, max(d_n, 1), endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, max(r_n, 1)),
    ])
    if len(env) < n:
        env = np.pad(env, (0, n - len(env)))
    return env[:n]


def tone(freq, dur, wave_name="square", vol=0.3, duty=0.5, a=0.004, d=0.04, s=0.6, r=0.05,
         vibrato=0.0, vib_rate=6.0, slide_to=None, decay_pow=0.0, sr=SR):
    n = int(dur * sr)
    fr = np.full(n, float(freq))
    if slide_to is not None:
        fr = np.geomspace(freq, slide_to, n)
    if vibrato > 0:
        fr = fr * (1.0 + vibrato * np.sin(2 * np.pi * vib_rate * np.arange(n) / sr))
    ph = 2 * np.pi * np.cumsum(fr) / sr
    sig = osc(wave_name, ph, duty) * adsr(n, a, d, s, r, sr)
    if decay_pow > 0:
        sig *= (1.0 - np.linspace(0, 1, n)) ** decay_pow
    return sig * vol


def noise(dur, vol=0.3, a=0.002, d=0.05, s=0.0, r=0.05, seed=1, sr=SR):
    rng = np.random.default_rng(seed)
    n = int(dur * sr)
    sig = rng.uniform(-1, 1, n) * adsr(n, a, d, s, r, sr)
    return sig * vol


def lowpass(x: np.ndarray, cutoff: float, sr: int = SR) -> np.ndarray:
    """One-pole low-pass."""
    if cutoff >= sr / 2:
        return x
    alpha = 1.0 - np.exp(-2 * np.pi * cutoff / sr)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def lowpass_fast(x: np.ndarray, cutoff: float, sr: int = SR) -> np.ndarray:
    """FFT brick-ish low-pass with smooth rolloff (fast for long buffers)."""
    n = len(x)
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1 / sr)
    gain = 1.0 / (1.0 + (freqs / cutoff) ** 4)
    return np.fft.irfft(spec * gain, n)


def highpass_fast(x: np.ndarray, cutoff: float, sr: int = SR) -> np.ndarray:
    n = len(x)
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1 / sr)
    gain = (freqs / cutoff) ** 4 / (1.0 + (freqs / cutoff) ** 4)
    return np.fft.irfft(spec * gain, n)


def mix_at(buf: np.ndarray, sig: np.ndarray, start: float, sr: int = SR, wrap: bool = False) -> None:
    """Add sig into buf at time `start` (seconds). Optionally wrap around for loops."""
    i0 = int(round(start * sr))
    n = len(buf)
    if not wrap:
        i1 = min(i0 + len(sig), n)
        if i1 > i0:
            buf[max(i0, 0):i1] += sig[max(-i0, 0):max(-i0, 0) + (i1 - max(i0, 0))]
        return
    idx = (i0 + np.arange(len(sig))) % n
    np.add.at(buf, idx, sig)


def fade_edges(x: np.ndarray, fin=0.003, fout=0.01, sr: int = SR) -> np.ndarray:
    y = x.copy()
    a = int(fin * sr)
    b = int(fout * sr)
    if a > 0:
        y[:a] *= np.linspace(0, 1, a)
    if b > 0:
        y[-b:] *= np.linspace(1, 0, b)
    return y


def write_wav(path: Path, data: np.ndarray, peak: float = 0.88) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    m = np.max(np.abs(data)) or 1.0
    data = data / m * peak
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def write_ogg(path: Path, stereo: np.ndarray, peak: float = 0.85) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    m = np.max(np.abs(stereo)) or 1.0
    stereo = stereo / m * peak
    tmp = path.with_suffix(".tmp.wav")
    pcm = (np.clip(stereo.T, -1, 1) * 32767).astype("<i2")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run([
        "ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp),
        "-c:a", "libvorbis", "-q:a", "5", str(path)
    ], check=True)
    tmp.unlink()


def echo(buf: np.ndarray, delay: float, gain: float, repeats: int = 3, wrap: bool = False, damp: float = 4500) -> np.ndarray:
    out = buf.copy()
    d = int(delay * SR)
    wet = lowpass_fast(buf, damp) if len(buf) > 2048 else buf
    for i in range(1, repeats + 1):
        g = gain ** i
        if wrap:
            out += g * np.roll(wet, d * i)
        else:
            shifted = np.zeros_like(buf)
            if d * i < len(buf):
                shifted[d * i:] = wet[:len(buf) - d * i]
            out += g * shifted
    return out


# ----------------------------------------------------------------------------
# sound effects
# ----------------------------------------------------------------------------
def sfx_jump():
    return tone(300, 0.14, "square", 0.5, duty=0.35, slide_to=640, a=0.002, d=0.05, s=0.55, r=0.05)


def sfx_land():
    a = tone(130, 0.09, "tri", 0.8, slide_to=62, a=0.001, d=0.05, s=0.2, r=0.04)
    b = lowpass_fast(noise(0.07, 0.35, a=0.001, d=0.04, r=0.02, seed=3), 900)
    b = np.pad(b, (0, max(0, len(a) - len(b))))
    return a + b[:len(a)]


def sfx_death():
    a = tone(560, 0.42, "square", 0.5, duty=0.3, slide_to=70, a=0.002, d=0.12, s=0.5, r=0.12, vibrato=0.03, vib_rate=22)
    b = noise(0.16, 0.4, a=0.001, d=0.09, r=0.06, seed=5)
    c = tone(90, 0.3, "tri", 0.5, slide_to=45, a=0.002, d=0.1, s=0.3, r=0.15)
    out = a.copy()
    out[:len(b)] += b
    out[:len(c)] += c
    return out


def sfx_trap_click():
    a = tone(1250, 0.022, "square", 0.5, duty=0.5, a=0.001, d=0.01, s=0.3, r=0.01)
    b = tone(880, 0.022, "square", 0.4, duty=0.5, a=0.001, d=0.01, s=0.3, r=0.01)
    out = np.zeros(int(0.085 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.035)
    mix_at(out, a * 0.6, 0.06)
    return out


def sfx_pop_spikes():
    a = tone(260, 0.16, "saw", 0.45, slide_to=920, a=0.001, d=0.05, s=0.4, r=0.07)
    b = np.concatenate([noise(0.1, 0.5, a=0.001, d=0.04, r=0.04, seed=11), np.zeros(int(0.08 * SR))])
    b = highpass_fast(b, 1800)
    c = tone(180, 0.12, "square", 0.35, slide_to=95, a=0.001, d=0.05, s=0.2, r=0.04)
    out = a.copy()
    out[:len(b)] += b[:len(out)] if len(b) >= len(out) else np.pad(b, (0, len(out) - len(b)))
    out[:len(c)] += c
    return out


def sfx_crumble_crack():
    parts = []
    for i, (st, ln, sd) in enumerate([(0.0, 0.03, 21), (0.04, 0.025, 22), (0.075, 0.04, 23), (0.13, 0.05, 24)]):
        n = noise(ln, 0.5, a=0.001, d=ln * 0.7, r=ln * 0.2, seed=sd)
        parts.append((st, n))
    out = np.zeros(int(0.22 * SR))
    for st, n in parts:
        mix_at(out, n, st)
    return lowpass_fast(out, 2400) + out * 0.5


def sfx_crumble_fall():
    n = int(0.42 * SR)
    rng = np.random.default_rng(31)
    x = rng.uniform(-1, 1, n)
    # falling rumble: low noise with tremolo
    env = np.linspace(1, 0, n) ** 1.2 * (0.6 + 0.4 * np.sin(2 * np.pi * 26 * np.arange(n) / SR))
    a = lowpass_fast(x * env, 500) * 1.6
    b = tone(160, 0.42, "tri", 0.35, slide_to=48, a=0.002, d=0.1, s=0.5, r=0.2)
    return a + b


def sfx_trapdoor_open():
    n = int(0.26 * SR)
    rng = np.random.default_rng(41)
    x = rng.uniform(-1, 1, n)
    env = np.exp(-np.linspace(0, 4, n))
    slide = lowpass_fast(x * env, 1600) * 0.8
    clunk = tone(120, 0.12, "square", 0.5, slide_to=60, a=0.001, d=0.05, s=0.3, r=0.05)
    out = slide.copy()
    mix_at(out, clunk, 0.0, wrap=False)
    return out


def sfx_block_slam():
    thump = tone(95, 0.42, "sine", 0.95, slide_to=38, a=0.001, d=0.16, s=0.35, r=0.2, decay_pow=0.5)
    crunch = lowpass_fast(noise(0.3, 0.7, a=0.001, d=0.12, r=0.15, seed=51), 1400)
    out = thump.copy()
    out[:len(crunch)] += crunch
    return out


def sfx_spring():
    return tone(190, 0.32, "tri", 0.6, slide_to=760, a=0.002, d=0.08, s=0.4, r=0.18, vibrato=0.06, vib_rate=28) + \
        tone(380, 0.32, "square", 0.12, duty=0.3, slide_to=1500, a=0.002, d=0.08, s=0.2, r=0.18, vibrato=0.06, vib_rate=28)


def sfx_door_taunt():
    # "nuh-uh": two descending nasal square notes
    a = tone(midi(76), 0.11, "square", 0.4, duty=0.4, a=0.004, d=0.03, s=0.7, r=0.04)
    b = tone(midi(70), 0.16, "square", 0.4, duty=0.4, a=0.004, d=0.04, s=0.7, r=0.08, vibrato=0.01, vib_rate=18)
    out = np.zeros(int(0.30 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.115)
    return out


def sfx_door_dash():
    n = int(0.26 * SR)
    rng = np.random.default_rng(61)
    x = rng.uniform(-1, 1, n)
    env = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    whoosh = lowpass_fast(highpass_fast(x, 500), 1900) * env * 1.6
    sweep = tone(900, 0.24, "tri", 0.2, slide_to=300, a=0.01, d=0.08, s=0.4, r=0.08)
    mix_at(whoosh, sweep, 0.01)
    return whoosh


def sfx_door_open():
    notes = [74, 77, 81, 86, 89, 93]
    out = np.zeros(int(0.75 * SR))
    for i, m in enumerate(notes):
        s = tone(midi(m), 0.34, "tri", 0.4, a=0.003, d=0.08, s=0.35, r=0.2) + \
            tone(midi(m), 0.34, "square", 0.10, duty=0.25, a=0.003, d=0.06, s=0.3, r=0.2)
        mix_at(out, s, i * 0.055)
    pad = tone(midi(62), 0.7, "tri", 0.22, a=0.1, d=0.1, s=0.6, r=0.3)
    mix_at(out, pad, 0.0)
    return out


def sfx_checkpoint():
    a = tone(midi(76), 0.22, "tri", 0.55, a=0.002, d=0.06, s=0.35, r=0.12) + tone(midi(76), 0.22, "square", 0.10, duty=0.25)
    b = tone(midi(83), 0.34, "tri", 0.55, a=0.002, d=0.08, s=0.35, r=0.22) + tone(midi(83), 0.34, "square", 0.10, duty=0.25)
    out = np.zeros(int(0.5 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.11)
    return out


def sfx_coin():
    a = tone(midi(83), 0.07, "square", 0.35, duty=0.25, a=0.002, d=0.02, s=0.5, r=0.02)
    b = tone(midi(88), 0.16, "square", 0.35, duty=0.25, a=0.002, d=0.05, s=0.4, r=0.08)
    out = np.zeros(int(0.24 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.07)
    return out


def sfx_complete():
    bpm = 150.0
    beat = 60.0 / bpm
    total = 3.2
    out = np.zeros(int(total * SR))
    # melody (beats, midi)
    lead = [(0.0, 77, 0.5), (0.5, 81, 0.5), (1.0, 84, 0.5), (1.5, 82, 0.5), (2.0, 81, 0.5),
            (2.5, 84, 0.5), (3.0, 86, 0.75), (3.75, 89, 1.5), (5.25, 84, 0.5), (5.75, 86, 0.5),
            (6.25, 89, 0.75), (7.0, 88, 0.5), (7.5, 86, 0.5), (8.0, 81, 0.5), (8.5, 84, 0.5)]
    for (b, m, d) in lead:
        s = tone(midi(m), d * beat * 1.05, "square", 0.30, duty=0.35, a=0.003, d=0.05, s=0.65, r=0.06)
        s += tone(midi(m + 12), d * beat * 1.05, "tri", 0.12, a=0.003, d=0.05, s=0.5, r=0.06)
        mix_at(out, s, b * beat)
    bass = [(0.0, 41), (1.0, 41), (2.0, 41), (3.0, 48), (4.0, 46), (5.0, 46), (6.0, 50), (7.0, 45), (8.0, 41), (9.0, 48)]
    for (b, m) in bass:
        s = tone(midi(m), beat * 0.95, "tri", 0.5, a=0.004, d=0.08, s=0.55, r=0.08)
        mix_at(out, s, b * beat)
    # chime arpeggio + final chord
    for i, m in enumerate([77, 81, 84, 89, 93]):
        mix_at(out, tone(midi(m), 0.5, "tri", 0.2, a=0.004, d=0.1, s=0.3, r=0.3), (8.6 + i * 0.07) * beat)
    for m in [65, 69, 72, 77]:
        mix_at(out, tone(midi(m + 12), 1.2, "tri", 0.2, a=0.01, d=0.2, s=0.4, r=0.6), 9.5 * beat)
    return out[:int(9.5 * beat + 1.2) * SR if False else int((9.5 * beat + 1.2) * SR)]


def sfx_ui_move():
    return tone(880, 0.05, "square", 0.3, duty=0.25, a=0.001, d=0.02, s=0.3, r=0.02)


def sfx_ui_select():
    a = tone(660, 0.055, "square", 0.32, duty=0.25, a=0.001, d=0.02, s=0.5, r=0.02)
    b = tone(990, 0.1, "square", 0.32, duty=0.25, a=0.001, d=0.04, s=0.4, r=0.05)
    out = np.zeros(int(0.16 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.055)
    return out


def sfx_ui_back():
    a = tone(520, 0.05, "square", 0.3, duty=0.25, a=0.001, d=0.02, s=0.5, r=0.02)
    b = tone(350, 0.09, "square", 0.3, duty=0.25, a=0.001, d=0.03, s=0.4, r=0.05)
    out = np.zeros(int(0.14 * SR))
    mix_at(out, a, 0.0)
    mix_at(out, b, 0.05)
    return out


def sfx_intro_fall():
    return tone(920, 0.55, "sine", 0.5, slide_to=160, a=0.02, d=0.1, s=0.7, r=0.12, vibrato=0.02, vib_rate=14)


def sfx_intro_title():
    boom = tone(110, 0.7, "sine", 0.9, slide_to=42, a=0.002, d=0.2, s=0.4, r=0.35, decay_pow=0.6)
    crash = lowpass_fast(noise(0.35, 0.5, a=0.002, d=0.15, r=0.15, seed=71), 3000)
    out = boom.copy()
    out[:len(crash)] += crash
    for i, m in enumerate([74, 81, 86]):
        mix_at(out, tone(midi(m), 0.5, "tri", 0.16, a=0.004, d=0.1, s=0.3, r=0.3), 0.03 + i * 0.05)
    return out


def sfx_respawn():
    a = tone(280, 0.2, "tri", 0.4, slide_to=760, a=0.01, d=0.08, s=0.4, r=0.08)
    b = tone(560, 0.2, "square", 0.08, duty=0.25, slide_to=1500, a=0.01, d=0.08, s=0.3, r=0.08)
    return a + b


# ----------------------------------------------------------------------------
# music
# ----------------------------------------------------------------------------
def make_menu_theme() -> np.ndarray:
    """Moody ambient loop, 96 BPM, D minor, 16 bars = 40 s."""
    bpm = 96.0
    beat = 60.0 / bpm
    bars = 16
    total = bars * 4 * beat
    n = int(round(total * SR))
    pad_l = np.zeros(n)
    pad_r = np.zeros(n)
    arp = np.zeros(n)
    bass = np.zeros(n)
    lead = np.zeros(n)
    drums = np.zeros(n)

    # chord per bar (midi notes), D minor world
    Dm = [50, 57, 62, 65]      # D3 A3 D4 F4
    Bb = [46, 53, 58, 62, 65]  # Bb2 F3 Bb3 D4 F4
    Gm = [43, 55, 58, 62]      # G2 G3 Bb3 D4
    A_ = [45, 52, 57, 61, 64]  # A2 E3 A3 C#4 E4
    F_ = [41, 53, 57, 60, 65]  # F2 F3 A3 C4 F4
    C_ = [36, 48, 55, 60, 64]  # C2 C3 G3 C4 E4
    prog = [Dm, Dm, Bb, Bb, Gm, Gm, A_, A_, Dm, F_, Bb, Bb, Gm, A_, Dm, Dm]

    for b, chord in enumerate(prog):
        t0 = b * 4 * beat
        # pad: two slightly detuned soft saw/tri layers panned L/R
        dur = 4 * beat + 0.4
        for i, m in enumerate(chord):
            f = midi(m)
            s1 = tone(f, dur, "tri", 0.085, a=0.35, d=0.3, s=0.75, r=0.5)
            s2 = tone(f * 1.004, dur, "sine", 0.07, a=0.4, d=0.3, s=0.75, r=0.5)
            mix_at(pad_l, s1, t0, wrap=True)
            mix_at(pad_r, s2, t0, wrap=True)
        # arpeggio 8th notes: rising pattern through the chord
        pat = [chord[0] + 12, chord[1] + 12, chord[min(2, len(chord) - 1)] + 12, chord[1] + 12,
               chord[-1] + 12, chord[min(2, len(chord) - 1)] + 12, chord[1] + 12, chord[0] + 12]
        for i in range(8):
            m = pat[i]
            acc = 0.13 if i % 4 == 0 else 0.085
            s = tone(midi(m), beat * 0.46, "tri", acc, a=0.004, d=0.12, s=0.25, r=0.1, decay_pow=1.2)
            s += tone(midi(m), beat * 0.46, "square", acc * 0.22, duty=0.25, a=0.004, d=0.08, s=0.2, r=0.1)
            mix_at(arp, s, t0 + i * beat * 0.5, wrap=True)
        # bass: soft root on beat 1 and a pickup on 3.5
        root = chord[0] - 12 if chord[0] > 40 else chord[0]
        mix_at(bass, tone(midi(root), beat * 1.8, "tri", 0.30, a=0.02, d=0.3, s=0.5, r=0.3), t0, wrap=True)
        mix_at(bass, tone(midi(root + 7), beat * 0.9, "tri", 0.20, a=0.02, d=0.2, s=0.4, r=0.25), t0 + 2.5 * beat, wrap=True)
        # heartbeat-like soft kick on beats 1 and 3 in the second half
        if b >= 8:
            for bb in (0.0, 2.0):
                mix_at(drums, lowpass_fast(tone(70, 0.22, "sine", 0.5, slide_to=40, a=0.002, d=0.09, s=0.3, r=0.1, decay_pow=0.6), 220), t0 + bb * beat, wrap=True)

    # music-box lead motif: two 8-bar phrases
    motif_a = [
        (0.0, 74, 1.5), (1.5, 77, 0.5), (2.0, 81, 1.0), (3.0, 79, 0.5), (3.5, 77, 0.5),
        (4.0, 76, 1.0), (5.0, 74, 1.0), (6.0, 72, 0.5), (6.5, 74, 1.5),
        (8.0, 77, 1.0), (9.0, 74, 0.5), (9.5, 72, 0.5), (10.0, 70, 1.0), (11.0, 72, 1.0),
        (12.0, 74, 2.0), (14.0, 69, 0.5), (14.5, 72, 0.5), (15.0, 74, 1.0),
        (16.0, 77, 1.5), (17.5, 81, 0.5), (18.0, 84, 1.0), (19.0, 82, 0.5), (19.5, 81, 0.5),
        (20.0, 77, 1.0), (21.0, 74, 1.0), (22.0, 76, 0.5), (22.5, 77, 1.5),
        (24.0, 79, 1.0), (25.0, 77, 0.5), (25.5, 74, 0.5), (26.0, 72, 1.0), (27.0, 70, 1.0),
        (28.0, 69, 1.0), (29.0, 73, 1.0), (30.0, 74, 2.0),
    ]
    motif_b = [
        (32.0, 81, 1.5), (33.5, 77, 0.5), (34.0, 74, 1.0), (35.0, 77, 0.5), (35.5, 81, 0.5),
        (36.0, 82, 1.0), (37.0, 81, 0.5), (37.5, 77, 0.5), (38.0, 74, 1.5),
        (40.0, 79, 1.0), (41.0, 76, 0.5), (41.5, 72, 0.5), (42.0, 76, 1.0), (43.0, 79, 1.0),
        (44.0, 77, 2.0), (46.0, 74, 0.5), (46.5, 77, 0.5), (47.0, 81, 1.0),
        (48.0, 82, 1.5), (49.5, 81, 0.5), (50.0, 79, 1.0), (51.0, 76, 0.5), (51.5, 72, 0.5),
        (52.0, 74, 1.0), (53.0, 72, 1.0), (54.0, 70, 1.0), (55.0, 69, 1.0),
        (56.0, 64, 1.0), (57.0, 67, 0.5), (57.5, 69, 0.5), (58.0, 74, 2.0),
        (60.0, 69, 1.0), (61.0, 74, 1.0), (62.0, 73, 0.5), (62.5, 74, 1.5),
    ]
    for (bt, m, d) in motif_a + motif_b:
        s = tone(midi(m), d * beat * 0.9, "sine", 0.22, a=0.004, d=0.12, s=0.25, r=min(0.4, d * beat * 0.5), decay_pow=1.6)
        s += tone(midi(m), d * beat * 0.9, "tri", 0.10, a=0.004, d=0.1, s=0.2, r=min(0.4, d * beat * 0.5), decay_pow=1.6)
        mix_at(lead, s, bt * beat, wrap=True)

    # ambience: very soft filtered noise "air"
    rng = np.random.default_rng(5)
    air = lowpass_fast(highpass_fast(rng.uniform(-1, 1, n), 200), 900) * 0.05 * (1.0 + 0.3 * np.sin(2 * np.pi * np.arange(n) / n * 4))

    lead_e = echo(lead, beat * 0.75, 0.34, repeats=4, wrap=True)
    arp_e = echo(arp, beat * 0.5, 0.25, repeats=3, wrap=True)
    pad = pad_l + pad_r
    L = pad * 0.9 + arp_e * 0.85 + bass * 0.78 + lead_e * 0.9 + drums * 0.6 + air
    R = pad_l * 0.6 + pad_r * 0.95 + np.roll(arp_e, int(0.012 * SR)) * 0.85 + bass * 0.78 + np.roll(lead_e, int(0.016 * SR)) * 0.9 + drums * 0.6 + np.roll(air, 4000)
    st = np.stack([L, R])
    st = np.tanh(st * 1.15)
    return st


def make_level_theme() -> np.ndarray:
    """Sneaky, driving chip loop. 140 BPM, D minor, 24 bars."""
    bpm = 140.0
    beat = 60.0 / bpm
    bars = 24
    total = bars * 4 * beat
    n = int(round(total * SR))
    lead = np.zeros(n)
    lead2 = np.zeros(n)
    bass = np.zeros(n)
    arp = np.zeros(n)
    drums = np.zeros(n)

    # chord roots per bar (bass midi) + chord tones for arp
    # A: Dm Dm Bb Bb C C Dm A  (8 bars)  B: F F C C Dm Dm Bb A (8)  A': Dm Dm Bb Bb C C Dm A (8)
    Dm, Bb, C_, A_, F_ = 38, 34, 36, 33, 41  # low roots: D2, Bb1, C2, A1, F1(use 41 F2)
    chords = {
        "Dm": ([50, 57, 62, 65], Dm),
        "Bb": ([46, 53, 58, 62], 46),
        "C": ([48, 55, 60, 64], 48),
        "A": ([45, 52, 57, 61], 45),
        "F": ([53, 57, 60, 65], 41),
    }
    prog = ["Dm", "Dm", "Bb", "Bb", "C", "C", "Dm", "A",
            "F", "F", "C", "C", "Dm", "Dm", "Bb", "A",
            "Dm", "Dm", "Bb", "Bb", "C", "C", "Dm", "A"]

    for b, name in enumerate(prog):
        tones, root = chords[name]
        t0 = b * 4 * beat
        # bass ostinato in 8ths: root root root+12 root | root root+7 root+12 root+7
        pat = [root, root, root + 12, root, root, root + 7, root + 12, root + 7]
        for i, m in enumerate(pat):
            acc = 0.42 if i in (0, 4) else 0.32
            s = tone(midi(m), beat * 0.42, "tri", acc, a=0.003, d=0.06, s=0.75, r=0.04)
            s += tone(midi(m), beat * 0.42, "square", acc * 0.18, duty=0.5, a=0.003, d=0.05, s=0.6, r=0.04)
            mix_at(bass, s, t0 + i * beat * 0.5, wrap=True)
        # arp: 16th note plucks alternating chord tones, quiet
        for i in range(16):
            m = tones[(i * 3 + (0 if i % 4 else 1)) % len(tones)] + 12
            acc = 0.055 if i % 4 else 0.075
            s = tone(midi(m), beat * 0.22, "square", acc, duty=0.25, a=0.002, d=0.04, s=0.25, r=0.04)
            mix_at(arp, s, t0 + i * beat * 0.25, wrap=True)
        # drums
        for i in range(8):  # 8th hats
            hv = 0.10 if i % 2 == 1 else 0.055
            hat = highpass_fast(noise(0.035, hv, a=0.001, d=0.015, r=0.015, seed=100 + i), 6500)
            mix_at(drums, hat, t0 + i * beat * 0.5, wrap=True)
        for bb in (1.0, 3.0):  # snare-ish on 2 and 4
            sn = highpass_fast(noise(0.11, 0.20, a=0.001, d=0.05, r=0.05, seed=7), 1200)
            sn_lo = tone(190, 0.11, "tri", 0.16, slide_to=120, a=0.001, d=0.03, s=0.3, r=0.03)
            sn = sn + sn_lo[:len(sn)]
            mix_at(drums, sn, t0 + bb * beat, wrap=True)
        for bb in (0.0, 1.5, 2.0, 3.5 if b % 4 == 3 else 2.0):
            kick = lowpass_fast(tone(100, 0.16, "sine", 0.55, slide_to=45, a=0.001, d=0.06, s=0.2, r=0.06, decay_pow=0.7), 260)
            mix_at(drums, kick, t0 + bb * beat, wrap=True)

    # ---- lead melody (beats from start, midi, dur in beats) ----------------
    m_a = [
        (0.0, 74, 0.5), (0.5, 74, 0.25), (0.75, 77, 0.25), (1.0, 76, 0.5), (1.5, 74, 0.5), (2.0, 81, 0.5), (2.5, 79, 0.5), (3.0, 77, 0.5), (3.5, 76, 0.5),
        (4.0, 74, 0.5), (4.5, 72, 0.5), (5.0, 74, 0.5), (5.5, 77, 0.5), (6.0, 74, 1.0), (7.0, 69, 0.5), (7.5, 72, 0.5),
        (8.0, 74, 0.5), (8.5, 74, 0.25), (8.75, 77, 0.25), (9.0, 79, 0.5), (9.5, 77, 0.5), (10.0, 81, 0.5), (10.5, 82, 0.5), (11.0, 81, 0.5), (11.5, 79, 0.5),
        (12.0, 77, 0.5), (12.5, 74, 0.5), (13.0, 76, 0.5), (13.5, 74, 0.5), (14.0, 72, 0.5), (14.5, 74, 0.5), (15.0, 76, 0.5), (15.5, 79, 0.5),
        (16.0, 79, 0.5), (16.5, 76, 0.5), (17.0, 72, 0.5), (17.5, 76, 0.5), (18.0, 79, 0.5), (18.5, 84, 0.5), (19.0, 82, 0.5), (19.5, 79, 0.5),
        (20.0, 81, 0.5), (20.5, 79, 0.5), (21.0, 77, 0.5), (21.5, 74, 0.5), (22.0, 72, 0.5), (22.5, 74, 0.5), (23.0, 77, 0.5), (23.5, 74, 0.5),
        (24.0, 74, 0.5), (24.5, 77, 0.5), (25.0, 81, 0.5), (25.5, 84, 0.5), (26.0, 82, 0.75), (26.75, 81, 0.25), (27.0, 79, 0.5), (27.5, 77, 0.5),
        (28.0, 74, 0.5), (28.5, 76, 0.5), (29.0, 77, 0.5), (29.5, 79, 0.5), (30.0, 81, 1.0), (31.0, 76, 0.5), (31.5, 73, 0.5),
    ]
    m_b = [
        (32.0, 77, 0.5), (32.5, 81, 0.5), (33.0, 84, 0.5), (33.5, 81, 0.5), (34.0, 77, 0.5), (34.5, 76, 0.5), (35.0, 77, 0.5), (35.5, 79, 0.5),
        (36.0, 81, 0.5), (36.5, 79, 0.5), (37.0, 76, 0.5), (37.5, 72, 0.5), (38.0, 76, 0.5), (38.5, 79, 0.5), (39.0, 81, 0.5), (39.5, 84, 0.5),
        (40.0, 84, 0.5), (40.5, 81, 0.5), (41.0, 79, 0.5), (41.5, 76, 0.5), (42.0, 79, 0.5), (42.5, 76, 0.5), (43.0, 72, 0.5), (43.5, 76, 0.5),
        (44.0, 77, 0.5), (44.5, 74, 0.5), (45.0, 77, 0.5), (45.5, 81, 0.5), (46.0, 79, 0.5), (46.5, 76, 0.5), (47.0, 74, 0.5), (47.5, 72, 0.5),
        (48.0, 74, 0.5), (48.5, 77, 0.5), (49.0, 81, 0.5), (49.5, 77, 0.5), (50.0, 76, 0.5), (50.5, 74, 0.5), (51.0, 76, 0.5), (51.5, 77, 0.5),
        (52.0, 74, 0.5), (52.5, 72, 0.5), (53.0, 74, 0.5), (53.5, 77, 0.5), (54.0, 79, 0.5), (54.5, 77, 0.5), (55.0, 76, 0.5), (55.5, 73, 0.5),
        (56.0, 74, 0.5), (56.5, 74, 0.25), (56.75, 77, 0.25), (57.0, 79, 0.5), (57.5, 77, 0.5), (58.0, 76, 0.5), (58.5, 74, 0.5), (59.0, 72, 0.5), (59.5, 74, 0.5),
        (60.0, 74, 0.5), (60.5, 77, 0.5), (61.0, 81, 0.5), (61.5, 79, 0.5), (62.0, 77, 0.5), (62.5, 76, 0.5), (63.0, 73, 0.75), (63.75, 76, 0.25),
    ]
    m_a2 = [
        (64.0, 74, 0.5), (64.5, 74, 0.25), (64.75, 77, 0.25), (65.0, 76, 0.5), (65.5, 74, 0.5), (66.0, 81, 0.5), (66.5, 79, 0.5), (67.0, 77, 0.5), (67.5, 76, 0.5),
        (68.0, 74, 0.5), (68.5, 72, 0.5), (69.0, 74, 0.5), (69.5, 77, 0.5), (70.0, 79, 0.5), (70.5, 81, 0.5), (71.0, 84, 0.5), (71.5, 81, 0.5),
        (72.0, 82, 0.5), (72.5, 82, 0.25), (72.75, 81, 0.25), (73.0, 79, 0.5), (73.5, 77, 0.5), (74.0, 79, 0.5), (74.5, 81, 0.5), (75.0, 82, 0.5), (75.5, 81, 0.5),
        (76.0, 77, 0.5), (76.5, 74, 0.5), (77.0, 76, 0.5), (77.5, 74, 0.5), (78.0, 72, 0.5), (78.5, 69, 0.5), (79.0, 72, 0.5), (79.5, 76, 0.5),
        (80.0, 72, 0.5), (80.5, 76, 0.5), (81.0, 84, 0.5), (81.5, 81, 0.5), (82.0, 79, 0.5), (82.5, 76, 0.5), (83.0, 79, 0.5), (83.5, 84, 0.5),
        (84.0, 81, 0.5), (84.5, 79, 0.5), (85.0, 76, 0.5), (85.5, 79, 0.5), (86.0, 81, 0.5), (86.5, 79, 0.5), (87.0, 76, 0.5), (87.5, 72, 0.5),
        (88.0, 77, 0.5), (88.5, 74, 0.5), (89.0, 77, 0.5), (89.5, 81, 0.5), (90.0, 79, 0.5), (90.5, 76, 0.5), (91.0, 74, 0.5), (91.5, 77, 0.5),
        (92.0, 76, 0.5), (92.5, 73, 0.5), (93.0, 76, 0.5), (93.5, 81, 0.5), (94.0, 85, 0.5), (94.5, 88, 0.5), (95.0, 85, 0.5), (95.5, 76, 0.5),
    ]
    for (bt, m, d) in m_a + m_b + m_a2:
        ln = d * beat * 0.92
        s = tone(midi(m), ln, "square", 0.20, duty=0.3, a=0.004, d=0.07, s=0.62, r=min(0.07, ln * 0.4))
        s += tone(midi(m), ln, "tri", 0.15, a=0.004, d=0.07, s=0.7, r=min(0.07, ln * 0.4))
        mix_at(lead, s, bt * beat, wrap=True)
        # echo/answer voice a 3rd below at lower level on longer notes
        if d >= 0.5:
            s2 = tone(midi(m - 12), ln, "square", 0.07, duty=0.5, a=0.004, d=0.06, s=0.5, r=0.05)
            mix_at(lead2, s2, bt * beat + 0.25 * beat, wrap=True)

    lead_e = echo(lead, beat * 0.75, 0.22, repeats=3, wrap=True, damp=3200)
    arp_e = echo(arp, beat * 0.5, 0.2, repeats=2, wrap=True)
    L = bass * 0.85 + drums * 0.72 + arp_e * 0.9 + lead_e * 0.95 + lead2 * 0.7
    R = bass * 0.85 + drums * 0.72 + np.roll(arp_e, int(0.011 * SR)) * 0.9 + np.roll(lead_e, int(0.017 * SR)) * 0.95 + np.roll(lead2, 600) * 0.7
    st = np.stack([L, R])
    st = np.tanh(st * 1.05)
    return st


# ----------------------------------------------------------------------------
def main() -> None:
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    MUS_DIR.mkdir(parents=True, exist_ok=True)
    sfx = {
        "jump": sfx_jump, "land": sfx_land, "death": sfx_death, "trap_click": sfx_trap_click,
        "pop_spikes": sfx_pop_spikes, "crumble_crack": sfx_crumble_crack, "crumble_fall": sfx_crumble_fall,
        "trapdoor_open": sfx_trapdoor_open, "block_slam": sfx_block_slam, "spring": sfx_spring,
        "door_taunt": sfx_door_taunt, "door_dash": sfx_door_dash, "door_open": sfx_door_open,
        "checkpoint": sfx_checkpoint, "coin": sfx_coin, "complete": sfx_complete,
        "ui_move": sfx_ui_move, "ui_select": sfx_ui_select, "ui_back": sfx_ui_back,
        "intro_fall": sfx_intro_fall, "intro_title": sfx_intro_title, "respawn": sfx_respawn,
    }
    for name, fn in sfx.items():
        data = fade_edges(np.asarray(fn(), dtype=np.float64), 0.002, 0.008)
        write_wav(SFX_DIR / f"{name}.wav", data)
        print(f"  sfx/{name}.wav  {len(data) / SR:.2f}s")

    menu = make_menu_theme()
    write_ogg(MUS_DIR / "menu_theme.ogg", menu)
    print(f"  music/menu_theme.ogg  {menu.shape[1] / SR:.2f}s")
    level = make_level_theme()
    write_ogg(MUS_DIR / "level_theme.ogg", level)
    print(f"  music/level_theme.ogg  {level.shape[1] / SR:.2f}s")
    print("audio generated")


if __name__ == "__main__":
    main()
