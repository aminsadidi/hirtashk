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
  3. (Task 04) further calls are listed in "Resolve turn".

## Setup (`new_match`)

uids start at 1: player 0's deck in config order gets 1..12, player 1's gets 13..24, then decks are shuffled.
Deck top = index 0. Start hand = first `start_hand` (3) cards popped from the top. `turn = 0`, `phase = "setup"`.

## Turn start (`begin_turn`)

Allowed when `phase` is `setup` or `resolved` and `turn < 6`, else error `wrong_phase` / `match_over`.

1. `turn += 1`, `phase = "action"`. Event `turn_started {turn}`.
2. If `turn <= 3`: location `turn-1` becomes revealed. Event `location_revealed {location, def_id}`.
3. Player 0 draws, then player 1: hand size >= 7 -> `draw_skipped {player, reason: "hand_full"}`;
   empty deck -> `draw_skipped {player, reason: "deck_empty"}`; else top card to the end of the hand, `card_drawn {player, uid}`.
4. Each player's `farr = turn`.

## Action validation (`validate_actions(state, player, actions)`)

Returns `""` or the **first** error code, checking actions in order; state is never changed.
Per action, in this order: `bad_location` (index not 0..2), `duplicate_card` (same uid twice), `not_in_hand`,
`location_forbidden` (see below), `location_full` (cards already there + this turn's plays there > slots + extra_slots[player]).
After all actions: `over_budget` (sum of card costs > farr). Phase must be `action`, else `wrong_phase`.

A hidden location has no rule effect: playing there is always allowed. A revealed location whose rule is
`forbid_play` blocks plays when the current turn is in `rule.condition.turns`.
