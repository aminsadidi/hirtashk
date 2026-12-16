# SFX files

`Sfx.play(id)` loads `res://assets/audio/sfx/<id>.ogg` if the file exists and plays it on the `SFX` bus.
A missing file is silently skipped. Add only CC0/OFL-style licensed sounds and record them in `docs/THIRD_PARTY.md`.

Expected files (short, under 1 s, mono OGG Vorbis):

| file | when |
|---|---|
| `card_place.ogg` | player drops a card on a location |
| `card_reveal.ogg` | a card is revealed after end turn |
| `power_up.ogg` | a card's power goes up |
| `power_down.ogg` | a card's power goes down |
| `destroy.ogg` | a card is destroyed |
| `rajaz.ogg` | rajaz (stake doubled) |
| `win.ogg` | match won |
| `lose.ogg` | match lost |
| `button.ogg` | button press |
