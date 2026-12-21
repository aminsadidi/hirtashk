# SFX files

`Sfx.play(id)` loads `res://assets/audio/sfx/<id>.ogg` if the file exists and plays it on the `SFX` bus.
A missing file is silently skipped. `Sfx` throttles repeated ids (40 ms; power_up/down 140 ms, timer_tick 300 ms)
and gives some ids a +-5 % pitch wobble. Music (`menu.ogg`, `battle.ogg`; santur recording CC BY 4.0 by xserra + RastSound percussion CC0, arranged by `tools/make_music.py`) lives in `assets/audio/music/` and is played by the `MusicPlayer` autoload
(`src/game/audio/music.gd`) on the `Music` bus.

Rebuild everything: `python3 tools/make_sfx.py <rawdir>` (our synthesis), then
`python3 tools/build_audio.py <rawdir> <srcdir>` where `<srcdir>` holds the unpacked CC0 downloads listed in
`docs/THIRD_PARTY.md`. Every file is mono 44.1 kHz Ogg Vorbis, trimmed, with a short fade-out and a per-class loudness.
Any outside sound must be CC0 (or similar) licensed and recorded in `docs/THIRD_PARTY.md`.

Source: `syn` = our own synthesis (tools/make_sfx.py); `Kenney` = CC0 packs by Kenney (via OpenGameArt);
`rubberduck` = CC0 "75 CC0 breaking / falling / hit sfx". `+` means layered.

| file | when | source |
|---|---|---|
| `button.ogg` | any button press | syn |
| `card_place.ogg` | player drops a card on a location (also adds a card to the deck) | Kenney casino card-place-2 + syn thump |
| `card_move.ogg` | a pending card is moved to another location; a card is moved by an ability | Kenney casino card-slide-3 |
| `card_return.ogg` | card goes back to hand (undo, bounce ability, removed from deck) | Kenney casino card-slide-1 reversed |
| `card_hide.ogg` | a card is turned face-down / hidden by an ability | Kenney casino card-shove-1, low-passed |
| `card_reveal.ogg` | a card or location is revealed | syn |
| `power_up.ogg` / `power_down.ogg` | a card's power goes up / down (card upgrade without a new tier) | syn |
| `destroy.ogg` | a card is destroyed | syn + rubberduck rock_breaking_02 |
| `rajaz.ogg` | rajaz (stake doubled) | syn |
| `farman.ogg` | commander power used | syn |
| `retreat.ogg` | player retreats | syn + Kenney RPG clothBelt2 |
| `end_turn.ogg` | end-turn button pressed | Kenney RPG metalLatch + syn thump |
| `turn_start.ogg` | a new turn begins | syn |
| `timer_tick.ogg` | last 5 seconds of a timed turn, once per second | syn |
| `invalid.ogg` | card drop rejected, farman fizzled | Kenney interface error_001 |
| `zoom.ogg` | card zoom opens | Kenney interface maximize_004 |
| `match_found.ogg` | versus splash after matchmaking / story fight start | syn |
| `opponent_away.ogg` / `opponent_back.ogg` | opponent disconnects / returns | syn |
| `win.ogg` / `lose.ogg` | match won / lost | syn |
| `reward.ogg` | daily reward claimed | syn + Kenney RPG handleCoins2 |
| `mission.ogg` | mission reward claimed | syn |
| `coins.ogg` | coins gained from a chest | Kenney RPG handleCoins + syn ping |
| `purchase.ogg` | shop purchase succeeded | Kenney casino chips-stack-3 + RPG handleCoins2 + syn ping |
| `tier_up.ogg` | card reaches a new art tier | syn |
| `select.ogg` | commander / letter chosen, deck saved, chest unlock started | Kenney interface pluck_002 |
| `tab.ogg` | collection tabs and era filter | Kenney interface click_004 + syn ping |
| `toggle.ogg` | settings switch | Kenney interface toggle_002 |
| `back.ogg` | back from a sub screen | Kenney interface back_002 |
| `error.ogg` | shop failure, online connection error | Kenney interface error_003 |
| `chest_shake.ogg` / `chest_open.ogg` | chest charge beats / lid bursts open | syn |
