# Engine spec (contract for the TypeScript server)

The GDScript engine in `src/core/` and the future TypeScript server must produce **identical** state and events
for the same seed + actions. This file fixes every order that matters. If code and this file disagree, it is a bug.

## RNG (`Pcg32`, stream 54)

- `range_int(lo, hi)` consumes **one or more** `next_u32()` (rejection sampling: retry while `r < (2^32 - bound) % bound`).
- `shuffle(arr)`: Fisher–Yates from the end: `for i = n-1 down to 1: j = range_int(0, i); swap(arr[i], arr[j])`.
- Every RNG call in a match, in order (nothing else may touch the RNG):
  1. `new_match`: shuffle deck of player 0, then shuffle deck of player 1 (each `range_int` call for i = 11..1).
  2. `new_match`: shuffle the **whole** location candidate list (`config.location_pool`, or all location ids sorted
     ascending when empty) — `n-1` calls even though only the first 3 are used. Locations = first 3 after shuffle.
  3. `resolve_turn`: one `range_int(0, 1)` **only** when total powers tie (reveal order).
  4. `resolve_turn`: one `range_int(0, n-1)` per `random_*` target **only** when it has `n >= 1` candidates.

## Setup (`new_match`)

uids start at 1: player 0's deck in config order gets 1..12, player 1's gets 13..24, then decks are shuffled.
Deck top = index 0. Start hand = first `start_hand` (3) cards popped from the top. `turn = 0`, `phase = "setup"`.

## Turn start (`begin_turn`)

Allowed when `phase` is `setup` or `resolved` and `turn < 6`, else error `wrong_phase` / `match_over`.

1. `turn += 1`, `phase = "action"`. Event `turn_started {turn}`.
2. If `turn <= 3`: location `turn-1` becomes revealed. Event `location_revealed {location, def_id}`.
3. Player 0 draws, then player 1: hand size >= 7 -> `draw_skipped {player, reason: "hand_full"}`;
   empty deck -> `draw_skipped {player, reason: "deck_empty"}`; else top card to the end of the hand, `card_drawn {player, uid}`.
4. Each player's `farr = turn + farr_next`, then `farr_next = 0` (`add_farr` with `delay_turns`, e.g. Amir Kabir).

## Action validation (`validate_actions(state, player, actions)`)

Returns `""` or the **first** error code, checking actions in order; state is never changed.
Per action, in this order: `bad_location` (index not 0..2), `duplicate_card` (same uid twice), `not_in_hand`,
`location_forbidden` (see below), `location_full` (cards already there + this turn's plays there > slots + extra_slots[player] + `extra_slot` abilities of cards played there earlier in this list).
After all actions: `over_budget` (`RulesEngine.total_cost` > farr). Costs count in play order: `PlayerState.discount` is taken off the first card; a played card with `next_card_discount` makes the very next card of the same list cheaper, and one with `cost_mod` on `cards_in_hand_mine` makes every matching later card cheaper. When a card with `next_card_discount` was followed by another card in the same turn its discount is spent: it adds nothing to `discount` and gives no `discount_added` event. Phase must be `action`, else `wrong_phase`.

A hidden location has no rule effect: playing there is always allowed. A revealed location whose rule is
`forbid_play` blocks plays when the current turn is in `rule.condition.turns`.

## Resolve turn (`resolve_turn(state, actions_p0, actions_p1)`)

1. Validate player 0's actions, then player 1's (`validate_actions`). The first error fails the whole turn:
   `TurnResult.error` = code, `error_player` = that player, `state` = the untouched input. Nothing is applied.
2. Reveal order, decided **before** this turn's cards are placed: the player with the higher total power
   (sum of `power()` of all their cards on all locations) reveals first; on a tie `first = rng.range_int(0, 1)`.
   Event `reveal_order {first}`.
3. Place all cards face down: player 0's actions in order, then player 1's. Each card leaves the hand and is
   appended to `locations[loc].cards[p]`. Face-down cards are not targets of any effect.
   Each location counts plays per player (`played[p]`); a card that is its owner's first play there is a "first card".
4. Reveal: all actions of `first` in their order, then all actions of the other player. For each card:
   1. Event `card_revealed {player, uid, def_id, location}`.
   2. Pending "next card" buffs of this player on this location (`next_card_buffs`, oldest first) are applied
      to the card and removed (Kaveh). Buffs of the other player stay.
   3. Takht-e Jamshid (`first_card_each_side`, revealed location only): a "first card" gets `add_power amount`.
   4. Its `on_reveal` abilities run in array order through `EffectRegistry`. Unknown effects do nothing.
   During this step `power_ongoing` values are still those of the last recompute (new cards have 0).
5. `end_of_turn` rules of revealed locations, location 0..2 (Persian Gulf), applied like an ability whose source is the location.
6. Recompute ongoing power (below), then `phase = "resolved"`.

### Targets (`Targets.cards`)

Candidates are revealed cards only, in placement order; player 0 before player 1 where both sides are used.

| target | candidates |
|---|---|
| `self` | the source card |
| `cards_mine_this_location` / `other_cards_mine_this_location` | own cards here (the second without the source) |
| `enemy_cards_this_location` | enemy cards here |
| `cards_this_location` | all cards here |
| `cards_mine` / `cards_enemy` | all own / enemy cards, location 0 to 2 |
| `cards_in_hand_mine` | own hand, in hand order |
| `random_enemy_this_location` | one random enemy card here |
| `random_enemy_adjacent_location` | one random enemy card at location-1 then location+1 (the pool is built in that order) |
| `next_card_mine_this_location` | (add_power only) stored as a buff for the next own card revealed here |

`condition` filters candidates by card definition: `era`, `kind`, `card_id`, `cost` (base cost equal), `cost_max`.
Player targets (`draw`, `add_farr`): `player_mine` (default) or `player_enemy`.

### Effects (task 04)

| effect | result | events |
|---|---|---|
| `add_power` | `power_mods += amount` per target (power may go below 0) | `power_changed {uid, delta, power}` (none when amount is 0) |
| `draw` | `amount` (default 1) draws, same rules as turn start | `card_drawn` / `draw_skipped` |
| `destroy` | target leaves its location, `power_mods = cost_mod = 0`, goes to its owner's graveyard | `card_destroyed {player, uid, location}` |
| `cost_mod` | `cost_mod += amount`; effective cost = `max(0, base cost + cost_mod)` | `cost_changed {uid, delta, cost}` |
| `add_farr` | `farr += amount`, or `farr_next += amount` when `delay_turns >= 1` | `farr_added {player, amount, next_turn}` |

## Ongoing, bond and power (task 05)

`power() = power_base + power_mods + power_ongoing`. `power_mods` is permanent (on_reveal effects);
`power_ongoing` is rebuilt from scratch by `Ongoing.recompute` at the end of every `resolve_turn`.

**Sources**: every revealed card on the board, in order location 0..2, player 0 then 1, placement order.
Their `ongoing` and `bond` abilities (array order) are applied to `Targets.cards` (same targets/conditions as above):

- `add_power`: adds `amount` to the target's ongoing sum.
- `block_power_gain` (Rostam): target's ongoing sum, if positive, becomes 0.
- `prevent_power_loss` (Esfandiyar): target's ongoing sum, if negative, becomes 0.

Then for every card in the same order, if its new `power_ongoing` differs: event `power_changed {uid, delta, power}`.

The same two blockers also apply to **permanent** changes while they are on the board: an `add_power`
(or a Kaveh "next card" buff) with a positive delta on a gain-blocked card, or a negative delta on a
loss-protected card, does nothing and makes no event (the buff is still used up).

**Source conditions** (checked before targets; if false the ability does nothing):
`only_card_mine_this_location: true` (the source is the only own revealed card here),
`card_in_this_location: id` with `side` = `mine` (default) / `enemy` / `any`.

**Era bond**: `location_power(loc, p)` = sum of `power()` of p's cards there, **+3** if at least 3 of them share
an era. It counts on hidden locations too (it is not a location rule). `total_power` (reveal order) uses it.

## Location rules (task 06)

A location rule works only while the location is **revealed** (`RulesEngine.active_rule` returns `{}` for hidden ones).
A rule is applied like an ability whose source is the location itself (`source = null`, owner 0, both sides as targets).

| location | rule | where it is applied |
|---|---|---|
| damavand | ongoing `add_power` +2, `all_cards_this_location`, era myth | recompute |
| takht_jamshid | +3 to each player's first card played here | reveal step 4.3 |
| gilan_forest | `lock_cards`: cards here are not destroyed (later: not moved) | `destroy` |
| tange_pars | `slots = 3` once revealed; every hidden location has 4 slots, so the player cannot tell where it is | validation |
| bisotun | `double_ongoing`: `add_power` of **ongoing** card abilities whose source is here counts twice (bond does not) | recompute |
| kavir_lut | `forbid_play` on turns 4 and 5 | validation (`location_forbidden`) |
| persian_gulf | end of turn: cards here with **base** cost 1 get permanent +1 (both sides) | step 5 |
| arg_bam | ongoing `prevent_power_loss` for all cards here | recompute and permanent changes |
| chahkooh | ongoing `block_power_gain` for all cards here | recompute and permanent changes |
| lavan (tag `coastal`) | ongoing `add_power` +1, base cost 1 and 2 (`cost_max` 2) | recompute |
| gahar | ongoing `add_power` +1, heroes | recompute |
| sahand | ongoing `add_power` -1, all cards | recompute |
| shushtar_mills | end of turn: every card here gets permanent +1 (both sides) | step 5 |
| narin_castle | ongoing `add_power` +3, base cost 6 | recompute |
| white_div_cave | ongoing `add_power` -1, `cards_this_location` (both sides), era myth; `story_only` | recompute |

`LocationDef.story_only` (optional bool, default false): a story-only location is **not** in the default candidate pool
(`RulesEngine._location_candidates` skips it when `MatchConfig.location_pool` is empty), so default matches and the golden
matches are unchanged. It can appear only when `location_pool` lists it explicitly (story khan 7 lists it, so it is always played).

In recompute, for each location 0..2 the location's ongoing power rule comes first, then its cards.
Only `add_power`, `block_power_gain` and `prevent_power_loss` take part in recompute.

## Match end, rajaz and retreat (task 07)

- State fields: `stake` (starts 1), `stake_doubles`, `rajaz_used[2]`, `winner` (-1 = running, 0/1, `DRAW` = 2), `end_reason` (`locations` | `total` | `draw` | `retreat`). Phase `ended` after the match ends.
- `begin_turn`: fails with `match_over` if phase is ended or turn is already 6. Otherwise `stake <<= stake_doubles`; if the new turn is 6, `stake <<= 1` (last turn is automatically x2). A `stake_changed {stake}` event is emitted when it changes. `stake_doubles` and `rajaz_used` reset to 0/false.
- `rajaz(state, p)`: only in the action phase, not on turn 6, once per player per turn. Sets `rajaz_used[p]`, `stake_doubles += 1`; event `rajaz {player, stake_next}`. The doubling applies from the next turn.
- `retreat(state, p)`: any time before the end. Other player wins with reason `retreat` at the current stake.
- After `resolve_turn` on turn 6: the player who wins more locations wins (a tied location counts for nobody); else higher total power; else draw. Event `match_ended {winner, reason, stake}`.

## Commanders and farman (task 08)

- A farman is a `PlayAction` with `farman = true` (`to_dict` adds `"farman": true` only then). `card_uid` = chosen card (0 = none), `location` = destination (Artemisia only). It is free and usable once per match (`PlayerState.farman_used`).
- Validation, after the card plays (error codes): a second farman in the list or a used farman → `farman_used`. `chosen_card_mine`: a card of mine on the board or played in this list → else `bad_target`. Move: destination must exist and differ from the card's location (`bad_location`), neither side may be a `lock_cards` location (`location_locked`), and it needs room after this turn's plays, extra slots of this turn included (`location_full`). `chosen_card_enemy`: an enemy board card that is not hidden. `chosen_destroyed_card_mine`: in my graveyard, and the hand after this turn's plays must have room (`hand_full`).
- Timing: after all cards of the turn are revealed and before end-of-turn location rules, in reveal order (first player's farman first). Event `farman {player, commander, target}`. If the target is gone by then (or a move is blocked), event `farman_fizzled {player}` and the farman is still used. The same event comes when no card's power changed (`block_power_gain`, or no matching card); the board does not let the player queue such a farman.
- `effect_blocked {uid, source, reason}` (display only, from cards, never from location rules or a farman): the target could not be changed. Reasons: `no_gain`, `no_loss`, `locked`, `hand_full`, `no_room`.
- Ongoing shares are kept as gains and losses: `block_power_gain` removes only the gains, `prevent_power_loss` only the losses.
- Effects: hirtashk `add_power` +3 on the chosen card (permanent, via `AddPowerEffect.change`). pourya_vali `add_power` +1 on all my board cards with base cost ≤ 2 (normal `Targets`). artemisia `move` (`MoveEffect`: no move out of or into a `lock_cards` location or into a full one; event `card_moved {player, uid, from, to}`). gordafarid `hide_card`: `CardInstance.hidden_until = turn + duration_turns`; while `turn <= hidden_until` the card's power is not counted (nor for era bond), its abilities are off and it is not a target; event `card_hidden {uid, until_turn}`. zal `add_power` +1 on all my myth-era cards (normal `Targets`, condition era). The generic `return_destroyed` effect (unused by any commander now): the card leaves the graveyard and goes to hand (its power/cost mods were already reset on destroy); event `card_returned {player, uid}`.

## Letters (Hirtashk's farman)

- `data/letters/*.json` (`id`, `name_fa`, `farman`; loaded and validated by `ContentDb` into `db.letters`, same farman format as commanders): `simorgh_letter` (add_power +3 on a chosen card of mine = the old default), `kaveh_letter` (add_power +1 on all my board cards with base cost <= 3), `rostam_letter` (add_power +2 on all my board heroes). Only existing effects are used; no new engine branch.
- `MatchConfig.letters: Array[String]` (default `["", ""]`) -> `PlayerState.letter_id`. `""` means the commander's own farman. Unknown ids are a config error.
- `Farman.ability(s, p)`: if the commander is `hirtashk` and `letter_id` names a known letter, the letter's farman is used; otherwise the commander's. Letters are ignored for every other commander. Validation and timing are unchanged.
- `PlayerState.to_dict` adds `"letter_id"` only when non-empty, so states (and golden matches) of default configs are byte-identical.

## Remaining starter content (task 09)

All 39 cards are in `data/cards/`. New pieces:

- Targets: `strongest_enemy_this_location` (highest current power, tie = first placed), `weakest_mine_each_location` (one per location, lowest power, tie = first placed). Filter `power` = current power equal.
- Source conditions: `ally_here` {filter} (another revealed card of mine here matching era/kind/...), `behind_here` (sum of my revealed cards' power here < enemy's, era bond included, as shown on the board), `location_tag` (this location is revealed and has the tag), `card_mine_on_board` [ids] (another of my revealed cards anywhere).
- Effects: `set_power` (change to make power = amount, through `AddPowerEffect.change`), `move` with `to` = `random_other_location` (rng over allowed locations) or `most_empty_location` (most free slots, strictly more than now, tie = lower index); moves never leave or enter a `lock_cards` location or a full one. `return_to_hand` (not from a `lock_cards` location, not into a full hand; card resets to base). `extra_slot` (+amount slots for the owner here, `slot_added`). `next_card_discount` (the owner's next card is cheaper, in the same turn or later; see `RulesEngine.total_cost` above. `PlayerState.discount` holds what is left for a later turn). `delayed_power` (adds `MatchState.pending` entry; at the start of end-of-turn of the next turn, +amount if the card is still there and its owner placed no card there that turn). `limit_enemy_slots` (ongoing: enemy capacity at this location = min(capacity, amount); cards already there stay).
- Destroy: `revive_once` (first time, the card stays with power = amount, `card_revived`, `CardInstance.used = true`). Otherwise the card leaves the board (reset to base, `card_destroyed`); if its owner has a revealed, unused `return_first_destroyed` card (Simorgh; first in location 0..2, placement order) and room in hand, it goes to hand (`card_returned`, Simorgh `used`), else graveyard. Hidden cards' abilities don't apply.

## Golden matches (task 10)

`test/golden/matches/*.json` are the contract for the future server. Each file:
`{seed, decks: [[12 ids], [12 ids]], commanders: [id, id], turns: [{rajaz: [players], p0: [actions], p1: [actions]}], winner, final}`.
Replay (`GoldenMatch.replay`): `new_match` (default `location_pool`, `start_hand` 3), then per turn `begin_turn`, `rajaz` for each listed player in order, `resolve_turn(p0, p1)`. A turn may instead hold `retreat: player`. Every step must be accepted; `final` must equal `state.to_dict()` after both go through JSON with sorted keys, and `winner` must match.
Recorded by `test/golden/record_golden.gd` (random legal actions, rajaz and farman). Re-record only for an intended rule change, and say so in the PR.
