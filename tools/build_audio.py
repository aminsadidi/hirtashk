"""Builds assets/audio/sfx/*.ogg and assets/audio/music/*.ogg.

Usage: python3 tools/build_audio.py <rawdir> <srcdir> [outdir=assets/audio]
  rawdir: output of tools/make_sfx.py (our synthesized sounds) and tools/make_music.py (music loops), WAV
  srcdir: folder with the unpacked CC0 downloads (see docs/THIRD_PARTY.md for URLs)
Needs numpy and ffmpeg with libvorbis. Every sfx is: mixed from its recipe layers, silence-trimmed,
given a short fade-out, matched to a per-sound loudness (active RMS) with a -1.5 dBFS peak ceiling,
and encoded as mono 44.1 kHz Ogg Vorbis. Music comes from tools/make_music.py (a ready loop) and is encoded as stereo Ogg Vorbis.
"""
import os
import subprocess
import sys

import numpy as np

SR = 44100
IF = "interface-sounds/x/Audio/"
RPG = "50-rpg-sound-effects/x/OGG/"
CAS = "54-casino-sound-effects-cards-dice-chips/x/Audio/"
BRK = "breaking/x/"

MUSIC_LUFS = -20.0  # music sits under the effects
UI, MID, HIGH = -24.0, -19.0, -16.0  # target active-RMS in dBFS by sound class

# id: (target dBFS, max seconds, [(source, gain_db, offset_s, ffmpeg_filter)])
SFX = {
    # synthesized originals (kept)
    "button": (UI, 0.2, [("syn:button", 0, 0, "")]),
    "card_reveal": (MID, 0.8, [("syn:card_reveal", 0, 0, "")]),
    "power_up": (MID, 0.8, [("syn:power_up", 0, 0, "")]),
    "power_down": (MID, 0.8, [("syn:power_down", 0, 0, "")]),
    "rajaz": (HIGH, 1.2, [("syn:rajaz", 0, 0, "")]),
    "win": (HIGH, 2.2, [("syn:win", 0, 0, "")]),
    "lose": (MID, 2.2, [("syn:lose", 0, 0, "")]),
    "chest_shake": (MID, 0.4, [("syn:chest_shake", 0, 0, "")]),
    "chest_open": (HIGH, 2.2, [("syn:chest_open", 0, 0, "")]),
    # recorded + synthesized layers
    "card_place": (MID, 0.6, [(CAS + "card-place-2.ogg", 0, 0, ""), ("syn:layer_thump", -9, 0, "")]),
    "destroy": (HIGH, 0.9, [("syn:destroy", 0, 0, ""), (BRK + "bfh1_rock_breaking_02.ogg", -4, 0, "")]),
    # new events
    "card_move": (MID, 0.6, [(CAS + "card-slide-3.ogg", 0, 0, "")]),
    "card_return": (MID, 0.6, [(CAS + "card-slide-1.ogg", 0, 0, "areverse")]),
    "card_hide": (MID, 0.6, [(CAS + "card-shove-1.ogg", 0, 0, "lowpass=f=2400")]),
    "zoom": (UI, 0.5, [(IF + "maximize_004.ogg", 0, 0, "")]),
    "end_turn": (HIGH, 0.6, [(RPG + "metalLatch.ogg", 0, 0, ""), ("syn:layer_thump", -5, 0, "")]),
    "turn_start": (MID, 0.8, [("syn:turn_start", 0, 0, "")]),
    "timer_tick": (-20.0, 0.1, [("syn:timer_tick", 0, 0, "")]),
    "invalid": (UI, 0.3, [(IF + "error_001.ogg", 0, 0, "")]),
    "error": (MID, 0.8, [(IF + "error_003.ogg", 0, 0, "")]),
    "farman": (HIGH, 1.6, [("syn:farman", 0, 0, "")]),
    "retreat": (MID, 1.0, [("syn:retreat", 0, 0, ""), (RPG + "clothBelt2.ogg", -8, 0.0, "")]),
    "match_found": (HIGH, 2.2, [("syn:match_found", 0, 0, "")]),
    "opponent_away": (MID, 1.0, [("syn:opponent_away", 0, 0, "")]),
    "opponent_back": (MID, 1.0, [("syn:opponent_back", 0, 0, "")]),
    "reward": (HIGH, 1.4, [("syn:reward", 0, 0, ""), (RPG + "handleCoins2.ogg", -6, 0.0, "")]),
    "mission": (MID, 1.2, [("syn:mission", 0, 0, "")]),
    "coins": (MID, 0.9, [(RPG + "handleCoins.ogg", 0, 0, ""), ("syn:layer_ping", -12, 0.05, "")]),
    "purchase": (HIGH, 1.2, [(CAS + "chips-stack-3.ogg", 0, 0, ""), (RPG + "handleCoins2.ogg", -3, 0.12, ""), ("syn:layer_ping", -9, 0.2, "")]),
    "tier_up": (HIGH, 1.6, [("syn:tier_up", 0, 0, "")]),
    "select": (UI, 0.4, [(IF + "pluck_002.ogg", 0, 0, "")]),
    "tab": (UI, 0.3, [(IF + "click_004.ogg", 0, 0, ""), ("syn:layer_ping", -14, 0, "")]),
    "toggle": (UI, 0.3, [(IF + "toggle_002.ogg", 0, 0, "")]),
    "back": (UI, 0.3, [(IF + "back_002.ogg", 0, 0, "")]),
}

# id: (source wav made by tools/make_music.py, unused, kbps)
MUSIC = {
    "menu": ("raw:music_menu.wav", None, 80),
    "battle": ("raw:music_battle.wav", None, 80),
}


def load(path, af=""):
    cmd = ["ffmpeg", "-v", "error", "-i", path]
    if af:
        cmd += ["-af", af]
    cmd += ["-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, check=True, capture_output=True).stdout, dtype=np.float32).astype(np.float64)


def db(x):
    return 10 ** (x / 20.0)


def trim(x):
    a = np.abs(x)
    peak = a.max()
    if peak <= 0:
        return x
    idx = np.nonzero(a > peak * db(-48))[0]
    start = max(0, idx[0] - int(0.002 * SR))
    end = min(len(x), idx[-1] + int(0.01 * SR))
    return x[start:end]


def build_sfx(name, spec, raw, src, outdir):
    target, max_s, layers = spec
    parts = []
    for source, gain, offset, af in layers:
        path = os.path.join(raw, source[4:] + ".wav") if source.startswith("syn:") else os.path.join(src, source)
        x = trim(load(path, af)) * db(gain)
        parts.append((int(offset * SR), x))
    n = max(o + len(x) for o, x in parts)
    mixed = np.zeros(n)
    for o, x in parts:
        mixed[o:o + len(x)] += x
    mixed = trim(mixed)[: int(max_s * SR)]
    fade = min(len(mixed), int(0.03 * SR) if len(mixed) < SR * 0.4 else int(0.08 * SR))
    mixed[-fade:] *= np.linspace(1, 0, fade)
    # active RMS: samples above -40 dB of the peak
    peak = np.abs(mixed).max()
    active = mixed[np.abs(mixed) > peak * db(-40)]
    rms = np.sqrt(np.mean(active ** 2))
    gain = min(db(target) / rms, db(-1.5) / peak)
    out = np.clip(mixed * gain, -1, 1)
    pcm = (out * 32767).astype("<i2").tobytes()
    dest = os.path.join(outdir, "sfx", name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", dest], input=pcm, check=True)
    return len(out) / SR, 20 * np.log10(np.abs(out).max()), os.path.getsize(dest)


def build_music(name, spec, raw, src, outdir):
    source, _, kbps = spec
    path = os.path.join(raw, source[4:]) if source.startswith("raw:") else os.path.join(src, source)
    dest = os.path.join(outdir, "music", name + ".ogg")
    # measure integrated loudness, then apply one fixed gain (no adaptive normalisation, so the loop stays seamless)
    log = subprocess.run(["ffmpeg", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    summary = log[log.rindex("Summary:"):]
    lufs = float(summary.split("I:")[1].split("LUFS")[0])
    peak = float(summary.split("Peak:")[1].split("dBFS")[0])
    gain = min(MUSIC_LUFS - lufs, -1.5 - peak)
    # 4 ms fades at both ends hide any seam click without an audible dip
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                               capture_output=True, text=True).stdout)
    af = f"volume={gain:.2f}dB,afade=t=in:d=0.004,afade=t=out:st={dur - 0.004:.4f}:d=0.004"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", path, "-af", af, "-ar", "44100", "-c:a", "libvorbis",
                    "-b:a", f"{kbps}k", dest], check=True)
    print(f"  {name}: {lufs:.1f} LUFS, peak {peak:.1f} dBFS, gain {gain:+.1f} dB, loop {dur:.2f} s")
    return os.path.getsize(dest)


if __name__ == "__main__":
    raw, src = sys.argv[1], sys.argv[2]
    outdir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
    os.makedirs(os.path.join(outdir, "sfx"), exist_ok=True)
    os.makedirs(os.path.join(outdir, "music"), exist_ok=True)
    total = 0
    for name, spec in SFX.items():
        dur, pk, size = build_sfx(name, spec, raw, src, outdir)
        total += size
        print(f"{name:14s} {dur:5.2f}s peak {pk:6.1f} dB {size:6d} B")
    for name, spec in MUSIC.items():
        size = build_music(name, spec, raw, src, outdir)
        total += size
        print(f"music {name:8s} {size:8d} B")
    print("total", total)
