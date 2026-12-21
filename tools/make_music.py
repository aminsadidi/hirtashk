"""Arranges the two music loops from CC0 / CC-BY recordings of real Iranian instruments.

Usage: python3 tools/make_music.py <fsdir> <rawdir>
  fsdir: folder with santur_xserra.mp3 (Freesound 125654, CC BY 4.0) and perc_rast.mp3 (Freesound 322327, CC0)
         (the public "hq" previews from the sound pages, see docs/THIRD_PARTY.md)
  rawdir: output; writes music_menu.wav and music_battle.wav (stereo 44.1 kHz) for tools/build_audio.py.
menu   = santur improvisation (slowed to 92 %), D drone pad, hall reverb; free-time, calm and wide.
battle = the same santur played faster (112 %), the real 90 bpm percussion loop x5, our own daf/tombak
         pattern locked to it, a low D drone and a gentle compressor.
Both are made loop-safe: the santur layer is cross-faded onto itself, the rest repeats on a whole number of bars.
Editing (tempo, EQ, reverb, layering) is the only processing; no melody is invented.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import make_sfx as ms  # noqa: E402  (our synthesis helpers: daf, rim, pluck, lowpass)

SR = 44100
BPM = 90.0
BEAT = 60.0 / BPM
LOOP_BARS = 4
LOOP_LEN = int(round(LOOP_BARS * 4 * BEAT * SR))  # one real percussion loop = 4 bars
XFADE = int(3.0 * SR)


def load(path, af="", start=None, dur=None):
    cmd = ["ffmpeg", "-v", "error"]
    if start is not None:
        cmd += ["-ss", str(start)]
    if dur is not None:
        cmd += ["-t", str(dur)]
    cmd += ["-i", path]
    if af:
        cmd += ["-af", af]
    cmd += ["-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def seamless(x, length):
    """x has length+XFADE samples; returns `length` samples whose end flows into their start."""
    out = x[:length].copy()
    t = np.linspace(0, np.pi / 2, XFADE)[:, None]
    out[:XFADE] = x[:XFADE] * np.sin(t) + x[length:length + XFADE] * np.cos(t)
    return out


def reverb(x, wet=0.2, seconds=1.8, seed=3):
    """Hall-like reverb: convolution with decaying noise; the tail wraps around so a loop stays seamless."""
    r = np.random.default_rng(seed)
    n = int(seconds * SR)
    env = np.exp(-np.arange(n) / (SR * seconds / 5.0))
    out = np.zeros_like(x)
    for ch in range(2):
        ir = r.standard_normal(n) * env
        k = int(0.012 * SR)
        ir[:k] *= np.linspace(0, 1, k)
        ir /= np.sqrt(np.sum(ir ** 2))
        size = len(x) + n
        full = np.fft.irfft(np.fft.rfft(x[:, ch], size) * np.fft.rfft(ir, size), size)
        sig = full[: len(x)].copy()
        sig[:n] += full[len(x):len(x) + n]
        out[:, ch] = x[:, ch] * (1 - wet) + sig * wet
    return out


def drone(length, tonic=73.42, gain=1.0, lfo_cycles=6):
    """D2 + A2 + D3 pad; the slow breathing completes whole cycles so the loop is seamless."""
    t = np.arange(length) / SR
    sig = np.zeros(length)
    for ratio, amp in [(1.0, 1.0), (1.5, 0.55), (2.0, 0.5), (3.0, 0.2), (4.0, 0.1)]:
        sig += amp * np.sin(2 * np.pi * tonic * ratio * t + ratio)
        sig += amp * 0.4 * np.sin(2 * np.pi * tonic * ratio * 1.003 * t)
    sig *= 0.75 + 0.25 * np.sin(2 * np.pi * lfo_cycles * t / (length / SR))
    return np.stack([sig, sig], axis=1) * gain / 4.0


def place(buf, mono, at, gain=1.0, pan=0.0):
    s = int(at * SR)
    if s >= len(buf):
        return
    seg = mono[: len(buf) - s]
    buf[s:s + len(seg), 0] += seg * gain * (1 - max(0, pan))
    buf[s:s + len(seg), 1] += seg * gain * (1 + min(0, pan))


def groove(total_bars):
    """Our own daf/tombak pattern at 90 bpm in 4/4: dum on 1 and 3&, tak on 2 and 4, ghost eighths, fill every 4th bar."""
    buf = np.zeros((int(total_bars * 4 * BEAT * SR) + SR, 2))
    dum = ms.daf(0.45, 62, 0.35)
    dum2 = ms.daf(0.4, 74, 0.3)
    tak = ms.rim(0.09, 1250.0)
    ghost = ms.rim(0.05, 1700.0)
    for bar in range(total_bars):
        b0 = bar * 4 * BEAT
        place(buf, dum, b0, 0.9)
        place(buf, tak, b0 + 1 * BEAT, 0.5, 0.2)
        place(buf, dum2, b0 + 2 * BEAT, 0.7)
        place(buf, dum2, b0 + 2.5 * BEAT, 0.5)
        place(buf, tak, b0 + 3 * BEAT, 0.5, -0.2)
        for k in range(8):
            if k not in (0, 2, 4, 5, 6):
                place(buf, ghost, b0 + k * BEAT / 2, 0.18, 0.3 if k % 2 else -0.3)
        if bar % LOOP_BARS == LOOP_BARS - 1:  # fill: sixteenth roll climbing into the next downbeat
            for k in range(6):
                place(buf, ghost, b0 + 3 * BEAT + BEAT * (0.5 + k * 0.083), 0.2 + 0.07 * k)
            place(buf, dum, b0 + 3.75 * BEAT, 0.8)
    return buf[: int(total_bars * 4 * BEAT * SR)]


def shape(x, hp=45.0, lp=15000.0):
    af = f"highpass=f={hp},lowpass=f={lp}"
    p = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", af,
                        "-f", "f32le", "-"], input=x.astype(np.float32).tobytes(), capture_output=True, check=True)
    return np.frombuffer(p.stdout, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def write(path, x):
    peak = np.abs(x).max()
    x = x / peak * 0.89
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def menu(fs):
    length = int(56 * SR)
    # santur 20.5 s .. ~75 s of the recording, slowed to 92 % (so ~59 s long): calm and spacious
    x = load(os.path.join(fs, "santur_xserra.mp3"), "atempo=0.92", start=20.5, dur=(56 + 3) * 0.92 + 0.5)
    sant = seamless(x, length)
    mix = sant * 1.0 + drone(length, gain=0.07)
    mix = reverb(shape(mix), wet=0.22, seconds=2.2)
    return mix


def battle(fs):
    loops = 5
    length = loops * LOOP_LEN
    perc = load(os.path.join(fs, "perc_rast.mp3"), start=0.0, dur=LOOP_LEN / SR)
    perc = perc[:LOOP_LEN]
    if len(perc) < LOOP_LEN:
        perc = np.pad(perc, ((0, LOOP_LEN - len(perc)), (0, 0)))
    bed = np.tile(perc, (loops, 1)) * 4.0  # the recording is quiet; bring it up
    own = groove(loops * LOOP_BARS)[:length]
    x = load(os.path.join(fs, "santur_xserra.mp3"), "atempo=1.12", start=26.5, dur=(length + XFADE) / SR * 1.12 + 0.5)
    sant = seamless(x[: length + XFADE], length)
    mix = bed * 0.55 + own * 0.6 + sant * 2.5 + drone(length, gain=0.2, lfo_cycles=5)
    mix = shape(mix, hp=40.0)
    mix = reverb(mix, wet=0.1, seconds=1.2)
    return np.tanh(mix * 1.3) / 1.3  # soft saturation glues the layers


if __name__ == "__main__":
    fs, raw = sys.argv[1], sys.argv[2]
    os.makedirs(raw, exist_ok=True)
    write(os.path.join(raw, "music_menu.wav"), menu(fs))
    write(os.path.join(raw, "music_battle.wav"), battle(fs))
    print("ok")
