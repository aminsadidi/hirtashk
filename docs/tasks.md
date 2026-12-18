# Task list

Work top to bottom, one task per branch/PR (`task/<NN>-<name>`). Each task must keep all tests green.
Mark a task `[x]` in the same PR that finishes it.

## M1 — Rules engine (offline, no UI)

- [x] **01 Core foundation: RNG + data model + loader**
  - `src/core/rng.gd` `class_name Pcg32`: PCG32 XSH RR, same as the reference `pcg32_srandom_r(seed, seq)` / `pcg32_random_r` (multiplier 6364136223846793005, inc = (seq << 1) | 1; seeding: state=0, step, state += seed, step). API: `_init(seed: int, stream: int = 54)`, `next_u32() -> int`, `range_int(min_inclusive, max_inclusive) -> int` (unbiased, rejection sampling), `shuffle(arr: Array) -> void` (Fisher–Yates using `range_int`), `to_dict()/from_dict()`.
  - Note: GDScript `int` is signed 64-bit; do 64-bit math with wrap-around carefully and mask to 32 bits (`& 0xFFFFFFFF`) where needed; use unsigned right shift emulation for the 64-bit state.
  - `src/core/card_def.gd` (`CardDef`: id, name_fa, kind hero/soldier, rarity, era myth/kings/modern, cost, power, abilities: Array[Dictionary]), `location_def.gd` (`LocationDef`: id, name_fa, slots, rule: Dictionary), `commander_def.gd` (`CommanderDef`: id, name_fa, farman: Dictionary).
  - `src/data/content_db.gd` (`ContentDb`): loads `data/cards/*.json`, `data/locations/*.json`, `data/commanders/*.json`; validates required fields, allowed enums, unique ids, cost 0..6; returns a list of readable errors instead of crashing.
  - Data: the 12 starter cards + 8 locations + 5 commanders listed in `docs/content.md`, one JSON file per item, with `abilities` written in the effect format below (engine does not execute them yet).
  - Ability format: `{"trigger": "on_reveal|ongoing|bond", "effect": "add_power", "target": "self|this_location_mine|...", "amount": 2, "condition": {...}}`. Write the full format in `docs/effects.md`.
  - Accept: tests prove (a) `Pcg32.new(42, 54)` gives exactly `0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e` (official pcg32-demo output) and same seed -> same sequence; (b) `range_int` stays in bounds over 10k draws; (c) shuffle is deterministic; (d) all shipped JSON loads with zero errors; (e) a broken JSON (missing field, duplicate id, bad era) yields the right errors.

- [x] **02 Match state + setup**: `MatchConfig`, `MatchState`, `PlayerState`, `CardInstance` (uid, def_id, owner, power_base, power_mods), `LocationState`. `RulesEngine.new_match()` shuffles decks with Pcg32, draws 3, picks 3 random locations, turn = 0. Full `to_dict/from_dict` round-trip.
  - Accept: same seed -> identical `to_dict()`; deck of 11 or duplicate card is rejected; round-trip equality test.

- [x] **03 Turn start + action validation**: draw (max hand 7), farr = turn, location reveal schedule, `PlayAction` (card uid, location index), validation (in hand, total cost <= farr, free slot, location allows play). Invalid actions are rejected with a reason, never applied partially.
  - Accept: tests for over-budget, full location, card not in hand, full hand draw skip, hidden location play allowed.

- [x] **04 Reveal + on_reveal effects + events**: reveal order (leader first, tie by rng), play order per player, effect registry in `src/core/effects/` with `add_power`, `draw`, `destroy`, `cost_mod`. `resolve_turn()` returns `TurnResult` with `GameEvent` list (card_revealed, power_changed, card_destroyed, card_drawn...).
  - Accept: per-effect unit tests; reveal order test; events list matches expected sequence.

- [x] **05 Ongoing, bond, power recompute**: recompute power from base + mods each resolution; ongoing effects (incl. "power can't be reduced", "enemy gets no bonus here"); card bond conditions; era bond +3.
  - Accept: tests with Rostam, Esfandiar, Rakhsh+Rostam, Kourosh, era bond with exactly 2 vs 3 cards.

- [x] **06 Location rules**: the 8 sample locations (Damavand, Takht-e Jamshid, Gilan forest, Tange-ye Pars, Bisotun, Kavir-e Lut, Persian Gulf, Arg-e Bam).
  - Accept: one test per location.

- [x] **07 Match end + rajaz + retreat**: winner by locations, tiebreak by total, draw; stake doubling (once per player per turn, applies next turn, last turn auto x2); retreat.
  - Accept: tests for each tiebreak branch, stake 1→2→4→8, retreat stake.

- [x] **08 Commanders + farman**: 5 commanders, one farman per match, as `PlayAction` variant.
  - Accept: one test per commander; second farman rejected.

- [x] **09 Remaining starter content**: all 39 cards from `docs/content.md` in JSON; new effects only where needed (`move`, `return_to_hand`, `extra_slot`, ...).
  - Accept: every card has at least one test; content validation passes.

- [x] **10 Golden matches**: `test/golden/` runner + 5 recorded full matches (seed, decks, actions, expected final `to_dict()` and winner). These are the contract for the future TypeScript server.
  - Accept: runner replays all and matches exactly.

- [x] **11 Bots**: `src/ai/random_bot.gd` (random legal actions) and `greedy_bot.gd` (maximise location wins by simple scoring). Headless sim: 1000 bot-vs-bot matches without errors.
  - Accept: sim test (smaller count in CI), greedy beats random > 70%.

## M2 — Playable vs bot on phone

- [x] **12 Board scene**: portrait board, 3 locations x 4 slots per side, hand using card-framework, farr display, end-turn button, RTL Persian, placeholder card art (name, cost, power).
- [x] **13 Turn loop UI**: drag card to location (validate via engine), end turn, bot plays, animate engine events (reveal, number change, destroy), 30 s turn timer.
  - Controls: a card played this turn (still pending) can be dragged to another location (`MatchSession.move_pending`) or back to the hand (`unplay`) until End Turn; earlier cards, the opponent side, and everything while the turn resolves, a farman target is being picked, or the match is over are locked. Hold 0.4 s / right-click zooms a card; tapping a locked board card zooms it; Android back closes zoom, then cancels a drag, then leaves.
- [x] **14 Result screen + rajaz/retreat buttons**, Persian digits, replay button.
- [ ] **15 Phone test**: debug APK from CI installs and a full match runs on a real Android phone; fix touch/size issues.

## M3 — Later (split into tasks when we get there)

- [x] **M3-a Main menu + settings + contact screen** (#19)
- [x] **M3-b Save system** (#20)
- [x] **M3-c Story chapter 1** (#21)

Main menu (Maaack template), save system, story chapter 1 (7 khan, bot fights + boss), offline chests and card levels, Hirtashk aging and letters, Myket purchase sandbox + restore, settings, contact screen (email + phone, Myket rule), online server (separate private repo).
- [x] **M3-d Offline chests + card levels logic** (#22)
- [x] **M3-e Myket purchase (code + fake backend; phone sandbox test pending)** (#23)
- [x] **Progression UI: collection, deck, chests**
- [x] **Tutorial, daily missions, weekly event**
- [x] **Hard bot** (opponent model)
- [x] **Commander choice, Hirtashk letters and age**
- [x] **Online play client (server in private repo)**
- [x] **Story chapter 2 (Kaveh and Fereydun) + multi-chapter**
- [x] **Story chapter 3 (Sohrab and Gordafarid)**
