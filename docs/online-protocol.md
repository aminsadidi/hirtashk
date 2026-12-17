# Online protocol (v1)

Two players play one match through the server. The server is the only judge: it holds
the real `MatchState`, runs the rules engine (TypeScript port, same results as GDScript)
and sends each player only what that player may see.

Transport: one WebSocket per client, UTF-8 JSON text frames. Every message is an object
with a type field `t`. Unknown fields are ignored; unknown `t` gets an `error`.

## Seats and views

- The server seats players as 0 and 1. **Every view and event a client receives is
  rotated so that the receiving client is player 0** and the opponent is player 1.
  The client never needs to know its real seat; its board code stays the offline code.
- Rotation swaps: `players[0]`/`players[1]`, each location's `cards[0]`/`cards[1]`,
  `extra_slots`, `played`, `next_card_buffs[].owner`, `rajaz_used`, every card's `owner`, `winner` (0↔1; -1 and 2 = draw stay) and every
  player index inside event data (`player`, `owner`, `winner`, ...).
- A **view** is `MatchState.to_dict()` of the real state, rotated, then redacted:
  - opponent `hand` → `[]`, plus `opponent_hand_count: int` at the top level;
  - both `deck` lists → `[]`, plus `deck_counts: [mine, theirs]`;
  - `seed` → `"0000000000000000"` and `rng` → `{state, inc}` both `"0000000000000000"` (clients cannot predict draws or random targets);
  - `pending` → `[]`;
  - a location with `revealed: false` keeps `def_id` = `"hidden"`; the client shows it as «؟»
    and must not look it up in the content DB;
  - an opponent card hidden by Gordafarid (`hidden_until >= turn`) gets `def_id` = `"hidden"` and
    `power_base`, `power_mods`, `cost_mod`, `power_ongoing` = 0 (`uid`, `owner`, `hidden_until` stay); the client shows a card back.
    Your own hidden cards and expired ones (`hidden_until < turn`) are sent unchanged.
- Events are rotated the same way. A `card_drawn` (or any event that names a card the
  opponent receives into hand) is sent to the opponent with the card `uid` removed (v1: only `card_drawn`;
  `player` is rotated like every event). Event fields rotated: `player`, `owner`, `winner`, `first`.

The client loads a view with `MatchState.from_dict` after restoring the removed lists as
empty arrays. Local helpers (`can_play`, `preview`, farr left, farman candidates) only
read the player's own hand, the board and farr, so they keep working on a view.
`preview` is a hint only; the server result is the truth.

## Client → server

| t | fields | when |
|---|--------|------|
| `hello` | `v: 1`, `device: string` (random id made on first launch, no personal data) | first message |
| `queue` | `deck: [12 card ids]`, `commander: string`, `letter: string` (`""` if none) | find a match |
| `cancel_queue` | – | leave the queue |
| `submit` | `turn: int`, `actions: [PlayAction dicts]` (`card_uid`, `location`, optional `farman: true`) | lock in this turn |
| `rajaz` | `turn: int` | call rajaz (before submitting) |
| `retreat` | – | give up the match |
| `resume` | `token: string` | after reconnecting |
| `ping` | – | keep-alive, every 15 s |

## Server → client

| t | fields | meaning |
|---|--------|---------|
| `welcome` | `v: 1` | hello accepted |
| `queued` | – | waiting for an opponent |
| `match_start` | `match_id`, `token` (for `resume`), `view`, `events`, `deadline_ms` | match begins, turn 1 is open |
| `opponent_locked` | `turn` | the opponent has submitted (no content) |
| `rajaz` | `view`, `events` | someone called rajaz (events say who) |
| `turn` | `view`, `events`, `deadline_ms` | turn resolved; the next turn is open |
| `match_end` | `view`, `events`, `winner` (0 = you, 1 = opponent, 2 = draw, -1 = no result), `reason` | match over |
| `error` | `code`, `msg` | see codes below |
| `pong` | – | reply to ping |

`deadline_ms` is the time left to submit, in milliseconds (server clock not exposed).

`resume` is answered with a `match_start` carrying the current view (`events: []`, the same `token`,
the remaining `deadline_ms`) plus `locked` / `opponent_locked` booleans. A second `resume` for the same token
takes over the seat and closes the older socket. `turn.events` contain the events of the resolved turn followed
by the next `begin_turn` events. `match_start`/`turn` repeat for every turn; `rajaz` is rejected with
`bad_actions` (msg = engine code, e.g. `rajaz_used`) and, like `submit`, with `already_submitted` after locking.

## Rules the server enforces

- A deck must be 12 known card ids; the commander must exist. The letter must be `""` or a letter id in the content DB (`data/letters`); an unknown letter gets
  `bad_deck`. A Hirtashk player's farman comes from the letter; `players[i].letter_id` appears in views only when non-empty. Card ownership is not checked in v1 (levels are cosmetic only).
- `submit` is checked with `validate_actions`; an invalid submit gets
  `error{code:"bad_actions"}` and the player may submit again until the deadline. A valid submit locks the turn: a second `submit` gets
  `already_submitted`.
- Turn timer: 40 s after a turn opens (the client shows 30 s). At the deadline a player who
  has not submitted is submitted with no actions.
- Disconnect: the player has 30 s to reconnect and `resume`. If not, it counts as `retreat`.
  Two missed turns in a row (no submit at all) also count as `retreat`.
- Matchmaking v1: first come, first served. After 20 s in the queue with no opponent the
  client may offer a bot match offline; the server does not run bots.

## Error codes

`bad_message`, `bad_version`, `bad_deck`, `not_in_match`, `bad_turn`, `bad_actions`,
`already_submitted`, `bad_token`, `server_full`, `too_many_connections`, `rate_limited` (socket is then closed),
`idle_timeout` (closed), `queue_full`.

`match_end` with `reason: "server_shutdown"` has `winner: -1`: the server is restarting, the match has no result (the client must not
count a win, loss or draw).

`GET /health` on the same port returns JSON status (see README).

## Configuration

- Client: project setting `hirtashk/server_url` (empty in the repo → the online button shows
  «به‌زودی»). Android needs the `INTERNET` permission only.
- Server: `PORT` (default 8080) and the abuse-limit variables listed in the README. No secrets are needed for v1.
