"""Synthesizes Hirtashk's sound effects from scratch (no samples), so they are our own work.

Run: python3 tools/make_sfx.py <rawdir>   (needs numpy)
Writes <rawdir>/<id>.wav (raw 44.1 kHz mono). tools/build_audio.py then trims, loudness-matches,
mixes them with the CC0 samples and encodes assets/audio/sfx/<id>.ogg. Timbres: plucked santur/tar strings (Karplus-Strong),
daf frame drum (pitched membrane + noise slap), metal shimmer and filtered noise.
"""
import os
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.005, decay=0.3):
    x = np.arange(n) / SR
    a = np.clip(x / max(attack, 1e-4), 0, 1)
    return a * np.exp(-x / decay)


def pluck(freq, sec, bright=0.5, damp=0.996):
    """Karplus-Strong string (santur-like when bright, tar-like when darker)."""
    n = int(SR * sec)
    period = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = damp * (bright * buf[i % period] + (1 - bright) * 0.5 * (buf[i % period] + nxt))
    return out


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def daf(sec=0.6, pitch=90.0, slap=0.5):
    x = t(sec)
    body = np.sin(2 * np.pi * pitch * x * (1 + 0.6 * np.exp(-x * 30))) * env(len(x), 0.002, 0.18)
    noise = lowpass(rng.uniform(-1, 1, len(x)), 2500) * env(len(x), 0.001, 0.03) * slap
    jingles = rng.uniform(-1, 1, len(x)) * env(len(x), 0.002, 0.12) * 0.12
    jingles = jingles - lowpass(jingles, 5000)
    return body + noise + jingles


def shimmer(sec, f0, f1, density=14):
    x = t(sec)
    out = np.zeros(len(x))
    for k in range(density):
        start = int(len(x) * k / density * 0.8)
        f = f0 * (f1 / f0) ** (k / density) * rng.uniform(0.98, 1.02)
        seg = np.sin(2 * np.pi * f * x[: len(x) - start]) * env(len(x) - start, 0.002, 0.15)
        seg += 0.4 * np.sin(2 * np.pi * f * 2.76 * x[: len(x) - start]) * env(len(x) - start, 0.002, 0.07)
        out[start:] += seg
    return out / density * 3


def mix(*parts):
    n = max(len(p) for _, p in parts)
    out = np.zeros(n)
    for offset, p in parts:
        s = int(offset * SR)
        end = min(n, s + len(p))
        if s < n:
            out[s:end] += p[: end - s]
    return out


def pad(x, sec):
    return np.concatenate([x, np.zeros(int(SR * sec))])


def norm(x, peak=0.85):
    m = np.max(np.abs(x)) or 1.0
    fade = np.ones(len(x))
    k = min(len(x), int(SR * 0.02))
    fade[-k:] = np.linspace(1, 0, k)
    return x / m * peak * fade


# Shur-flavoured notes (Hz): D, Eb-half-flat (koron), F, G, A, Bb, C, D
SHUR = [293.7, 320.0, 349.2, 392.0, 440.0, 466.2, 523.3, 587.3]


def sounds():
    s = {}
    s["button"] = norm(pluck(880, 0.12, 0.3, 0.99) * env(int(SR * 0.12), 0.001, 0.04), 0.5)
    s["card_place"] = norm(mix((0, daf(0.35, 70, 0.9)), (0, lowpass(rng.uniform(-1, 1, int(SR * 0.08)), 900) * env(int(SR * 0.08), 0.001, 0.02))), 0.8)
    whoosh_n = int(SR * 0.25)
    whoosh = lowpass(rng.uniform(-1, 1, whoosh_n), 1800) * np.sin(np.linspace(0, np.pi, whoosh_n)) * 0.6
    s["card_reveal"] = norm(mix((0, whoosh), (0.18, daf(0.4, 85, 0.7)), (0.2, pluck(SHUR[4] * 2, 0.6, 0.6) * 0.5)))
    s["power_up"] = norm(mix((0, shimmer(0.5, 600, 1800)), (0, pluck(SHUR[0] * 2, 0.6, 0.6) * 0.4), (0.08, pluck(SHUR[4] * 2, 0.6, 0.6) * 0.4)), 0.7)
    s["power_down"] = norm(mix((0, shimmer(0.45, 900, 300)), (0, pluck(SHUR[1], 0.6, 0.4) * 0.5)), 0.6)
    crunch_n = int(SR * 0.4)
    crunch = lowpass(rng.uniform(-1, 1, crunch_n), 1200) * env(crunch_n, 0.001, 0.12)
    s["destroy"] = norm(mix((0, crunch), (0, daf(0.5, 55, 1.0))), 0.9)
    s["rajaz"] = norm(mix((0, daf(0.7, 60, 1.0)), (0.22, daf(0.7, 60, 1.0)), (0.44, daf(0.9, 52, 1.0) * 1.2), (0.44, pluck(SHUR[0] / 2, 1.0, 0.3) * 0.6)), 0.9)
    win_notes = [SHUR[0], SHUR[2], SHUR[4], SHUR[7], SHUR[4] * 2]
    win = [(i * 0.13, pluck(f * 2, 1.2, 0.6) * 0.6) for i, f in enumerate(win_notes)]
    win += [(0, daf(0.5, 80, 0.6)), (0.52, daf(0.8, 70, 0.9)), (0.52, shimmer(1.0, 800, 2400) * 0.5)]
    s["win"] = norm(pad(mix(*win), 0.3))
    lose_notes = [SHUR[4], SHUR[3], SHUR[1], SHUR[0]]
    lose = [(i * 0.22, pluck(f, 1.2, 0.35) * 0.7) for i, f in enumerate(lose_notes)]
    lose += [(0.66, daf(0.9, 55, 0.4))]
    s["lose"] = norm(pad(mix(*lose), 0.3), 0.7)
    rattle_n = int(SR * 0.22)
    rattle = sum((lowpass(rng.uniform(-1, 1, rattle_n), 1500) * env(rattle_n, 0.001, 0.02)) for _ in range(1))
    s["chest_shake"] = norm(mix((0, rattle), (0.06, rattle * 0.7), (0.12, rattle * 0.5), (0, daf(0.25, 120, 0.3) * 0.5)), 0.6)
    s["chest_open"] = norm(pad(mix((0, daf(0.6, 65, 1.0)), (0.03, shimmer(1.1, 700, 2600)), (0.05, pluck(SHUR[0] * 2, 1.2, 0.6) * 0.5), (0.12, pluck(SHUR[4] * 2, 1.2, 0.6) * 0.5), (0.19, pluck(SHUR[7] * 2, 1.2, 0.6) * 0.5)), 0.2))
    return s


def gong(freq, sec, amp=1.0):
    """Bell/gong: inharmonic partials with long, staggered decays."""
    x = t(sec)
    out = np.zeros(len(x))
    for ratio, a, d in [(1.0, 1.0, 0.9), (1.51, 0.6, 0.6), (2.0, 0.5, 0.5), (2.76, 0.4, 0.35), (4.1, 0.2, 0.2)]:
        out += a * np.sin(2 * np.pi * freq * ratio * x) * env(len(x), 0.003, d)
    return out * amp * 0.4


def rim(sec=0.07, f=900.0):
    """Short tombak/daf rim click used for the timer tick."""
    x = t(sec)
    body = np.sin(2 * np.pi * f * x * (1 + 0.5 * np.exp(-x * 90))) * env(len(x), 0.0005, 0.02)
    click = rng.uniform(-1, 1, len(x)) * env(len(x), 0.0003, 0.006) * 0.5
    return body + click


def whoosh_down(sec, f0=3000.0, f1=400.0):
    n = int(SR * sec)
    noise = rng.uniform(-1, 1, n)
    out = np.zeros(n)
    for k in range(8):  # stepped low-pass sweep, cheap and good enough for a swish
        a, b = int(n * k / 8), int(n * (k + 1) / 8)
        out[a:b] = lowpass(noise, f0 * (f1 / f0) ** (k / 7))[a:b]
    return out * np.sin(np.linspace(0, np.pi, n)) ** 0.7


def sounds_extra():
    s = {}
    # farman: the commander speaks; two deep daf hits under a gong and a D-G-A tar chord
    s["farman"] = norm(pad(mix((0, daf(0.6, 58, 1.0)), (0.17, daf(0.8, 52, 1.0)), (0.17, gong(SHUR[0] / 2, 1.3)),
                               (0.0, pluck(SHUR[0], 1.0, 0.5) * 0.5), (0.05, pluck(SHUR[3], 1.0, 0.5) * 0.5),
                               (0.1, pluck(SHUR[4], 1.0, 0.5) * 0.5), (0.2, shimmer(0.9, 500, 2200) * 0.4)), 0.2), 0.9)
    # retreat: falling tar notes, a swish and a low drum
    ret = [(i * 0.11, pluck(f, 0.7, 0.3) * 0.6) for i, f in enumerate([SHUR[7], SHUR[5], SHUR[3], SHUR[0]])]
    s["retreat"] = norm(pad(mix(*ret, (0, whoosh_down(0.55) * 0.5), (0.4, daf(0.5, 62, 0.5) * 0.9)), 0.1), 0.75)
    # match_found: gong, rolling daf and a rising santur flourish
    flourish = [(0.62 + i * 0.07, pluck(f * 2, 0.9, 0.7) * 0.5) for i, f in enumerate([SHUR[0], SHUR[2], SHUR[4], SHUR[7], SHUR[4] * 2])]
    s["match_found"] = norm(pad(mix((0, gong(SHUR[0], 1.8)), (0, daf(0.5, 70, 0.9)), (0.2, daf(0.4, 78, 0.8)),
                                    (0.4, daf(0.4, 78, 0.8)), (0.52, daf(0.7, 60, 1.0)), (0.6, shimmer(1.0, 700, 2800) * 0.4), *flourish), 0.2), 0.9)
    # tier_up: rising arpeggio, shimmer, a big gong landing
    arp = [(i * 0.1, pluck(f * 2, 1.0, 0.65) * 0.55) for i, f in enumerate([SHUR[0], SHUR[2], SHUR[4], SHUR[6], SHUR[7]])]
    s["tier_up"] = norm(pad(mix(*arp, (0, shimmer(0.9, 500, 3000) * 0.5), (0.52, gong(SHUR[0], 1.2)), (0.52, daf(0.7, 64, 1.0))), 0.2), 0.9)
    # reward: bright three-note rise with coin-like pings
    pings = [(0.05 + i * 0.09, gong(f * 4, 0.5, 0.35)) for i, f in enumerate([SHUR[4], SHUR[6], SHUR[7]])]
    s["reward"] = norm(pad(mix((0, pluck(SHUR[4], 0.9, 0.6) * 0.5), (0.1, pluck(SHUR[6], 0.9, 0.6) * 0.5), (0.2, pluck(SHUR[7], 0.9, 0.6) * 0.6),
                               (0.2, shimmer(0.7, 1200, 3200) * 0.5), *pings), 0.1), 0.85)
    # mission: two daf taps, then a short rising tar phrase
    s["mission"] = norm(pad(mix((0, daf(0.25, 85, 0.6)), (0.12, daf(0.25, 85, 0.6)),
                                (0.24, pluck(SHUR[2] * 2, 0.7, 0.6) * 0.6), (0.34, pluck(SHUR[4] * 2, 0.8, 0.6) * 0.6),
                                (0.44, pluck(SHUR[7] * 2, 0.9, 0.6) * 0.6)), 0.1), 0.8)
    # opponent away / back: soft falling or rising tar pair
    s["opponent_away"] = norm(mix((0, pluck(SHUR[4], 0.8, 0.3) * 0.7), (0.16, pluck(SHUR[1], 0.9, 0.3) * 0.7), (0.16, daf(0.4, 60, 0.3) * 0.5)), 0.6)
    s["opponent_back"] = norm(mix((0, pluck(SHUR[1], 0.8, 0.4) * 0.7), (0.14, pluck(SHUR[4], 0.8, 0.5) * 0.7), (0.14, shimmer(0.4, 900, 1800) * 0.3)), 0.6)
    # turn_start: crisp daf thump and one bright note
    s["turn_start"] = norm(mix((0, daf(0.35, 75, 0.8)), (0.03, pluck(SHUR[4], 0.6, 0.6) * 0.6)), 0.75)
    s["timer_tick"] = norm(rim(), 0.7)
    # layers used by build_audio.py when mixing with samples
    s["layer_thump"] = norm(daf(0.25, 60, 0.4), 0.8)
    s["layer_ping"] = norm(gong(SHUR[7] * 4, 0.45, 1.0), 0.6)
    return s


def write_wav(name, data, outdir):
    pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(outdir, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


if __name__ == "__main__":
    outdir = sys.argv[1]
    os.makedirs(outdir, exist_ok=True)
    allsounds = sounds()  # order matters: the seeded RNG makes the original sounds identical to before
    allsounds.update(sounds_extra())
    for name, data in allsounds.items():
        write_wav(name, data, outdir)
        print(name, round(len(data) / SR, 2), "s")
