# Sounds

`Sfx.play(id)` plays `<id>.ogg` on the `SFX` bus; `<id>_2.ogg` and `<id>_3.ogg` are other takes of the same sound
(picked at random without repeating, or by step for rising chains: `Sfx.play("power_up", 2)`). A missing file is skipped silently.
Big sounds duck the music, and a button that has its own sound cuts the generic tap.

Music is in `assets/audio/music/` and is played by the `MusicPlayer` autoload: `menu` (Shur), `battle` + `battle_high`
(Homayoun, 6/8; two layers in sync, the second fades in near the end or after a rajaz) and `boss` (Esfahan, calm 4/4, about 63 bpm). All loop seamlessly.

The hit of these sounds is not at the start, so start them early: `hero_*` 0.45 s, `match_found` 0.6 s, `tier_up` 0.8 s, `climax` 0.5 s.
A new legendary card needs a `hero_<card id>.ogg` with its hit at 0.45 s and a colour in `EventAnimator.HERO_COLORS`.

Rebuild (needs numpy, scipy, soundfile, ffmpeg): unpack the CC0 sources listed in `docs/THIRD_PARTY.md` as `tools/audio/bank.py` expects, then
`bank.py`, `songs.py menu|battle|boss|win|lose`, `sfx.py 0 1`. Outside sounds must be CC0 and recorded in `docs/THIRD_PARTY.md`.

`legendary*` and the music layer of `chest_open` are cut from a Gemini file (see `docs/THIRD_PARTY.md`); `sfx.py` would write over them, so leave these two out of a rebuild.
