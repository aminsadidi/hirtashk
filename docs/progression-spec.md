# Progression spec (M3-d): collection, card levels, chests

Pure logic in `src/core/progress/`, no nodes, no `Time`/`OS` calls: the current time is passed in as `now: int` (unix seconds) and randomness comes from `Pcg32`. Everything serializes with `to_dict()` / `from_dict()`. Integers only.

## Card levels (cosmetic)

- Levels 1..10. **Levels never change power or cost in a match** (fair PvP; engine and golden matches are untouched). A level shows as a card frame/badge in the UI.
- Level up from L to L+1 needs copies and coins (index = current level):
  - `COPIES = [0, 2, 4, 8, 16, 30, 50, 80, 120, 200]`
  - `COINS  = [0, 10, 25, 50, 100, 200, 400, 800, 1500, 3000]`
- `Collection`: `cards: Dictionary` id -> `{"level": int, "copies": int}`; `coins: int`. Starter 12 owned at level 1.
- `can_level_up(id)`, `level_up(id) -> String` (error code or ""): `not_owned`, `max_level`, `not_enough_copies`, `not_enough_coins`.

## Chests

| type | unlock seconds | coins | card copies | picks |
|---|---|---|---|---|
| wood | 900 (15 min) | 10–20 | 3 | 1 |
| silver | 10800 (3 h) | 30–60 | 8 | 2 |
| gold | 28800 (8 h) | 80–150 | 20 | 3 |

- `ChestSlots`: 4 slots; each `{"type", "state": "locked"|"unlocking"|"ready", "ready_at": int}`. Only one chest unlocks at a time.
- `add(type) -> bool` (false if full). `start_unlock(slot, now)`: error `busy` if another is unlocking, `not_locked`. `status(slot, now)` turns `unlocking` into `ready` when `now >= ready_at`. `seconds_left(slot, now)`.
- `skip(slot, now)`: instant open costs gems later; out of scope (no gems yet).
- Drop on a win: fixed cycle of 12 `["wood","wood","silver","wood","wood","silver","wood","gold","wood","silver","wood","silver"]`, index `cycle_pos` stored in the profile; no drop if slots full (`cycle_pos` does not advance).

## Opening a chest (`ChestRoll.open(profile, type, rng)`)

1. Coins: `rng.range_int(min, max)`.
2. Card picks: `picks` cards. Each pick: roll rarity with odds (per mille): common 600, rare 280, epic 100, legendary 20. Then a uniform card id of that rarity from `ContentDb` (sorted ids). Copies split over picks: integer division, remainder to the first pick.
3. **Pity:** `profile.pity` counts opened chests since the last legendary. If `pity >= 30`, the first pick is forced legendary. Any legendary pick resets pity to 0; otherwise +1 per chest.
4. A card not yet owned becomes owned at level 1; its copies from that pick go to `copies` (a new card also counts as owning it, copies still added).
5. Returns a `rewards` Dictionary: `{"coins": int, "cards": [{"id", "copies", "new": bool}]}`.

## Profile

`Profile` = `{collection, chests, cycle_pos, pity, rng}` (`rng` = Pcg32 state, seeded once at profile creation). `on_win(profile) -> String` (chest type dropped or ""). `open_ready(profile, slot, now) -> Dictionary` (rewards or `{}` if not ready). Same inputs → same outputs (deterministic tests).

## Clarifications (implementation)

- `Profile` holds a non-serialized `db: ContentDb` ref; `Profile.from_dict(d, db)`. `ChestRoll.open` uses `profile.db` and applies coins/cards/pity to the profile.
- `ChestSlots.start_unlock` also returns `empty` for an empty slot. A chest whose `ready_at` has passed does not count as busy. `status()` lazily flips `unlocking` to `ready`.
- Rarity roll always consumes one rng draw per pick (even when pity forces the first pick legendary) so streams stay simple. Order of draws: coins, then per pick rarity then card index.
- A chest whose type picks end with a legendary in any pick resets pity (forced or natural).
