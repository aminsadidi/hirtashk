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
| `queue` | `deck: [12 card ids]`, `commander: string`, `letter: string` (`""` if none), optional `bots: bool` (default `true`; `false` = never match me with a server bot) | find a match |
| `cancel_queue` | – | leave the queue |
| `create_room` | `deck`, `commander`, `letter` (same as `queue`) | open a friend room |
| `join_room` | `code: string` (case-insensitive), `deck`, `commander`, `letter` | join a friend's room |
| `cancel_room` | – | close your open room (no reply) |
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
| `room_created` | `code` (6 chars) | your friend room is open; share the code |
| `match_start` | `match_id`, `token` (for `resume`), `view`, `events`, `deadline_ms`, `vs_bot: bool` | match begins, turn 1 is open. `vs_bot` is `true` when the opponent is a server bot, `false` for a human (also repeated on `resume`) |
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
- Matchmaking: first come, first served. A player who has waited `BOT_AFTER_MS` (default 20 s, env
  overridable) in the queue with no human opponent is paired with a **server bot** (unless they sent
  `bots: false`); the client sees `vs_bot: true` in `match_start` and must show that to the player.
  Two humans always pair immediately. The bot is the GreedyBot (TypeScript port, identical choices to the
  GDScript `GreedyBot`): it plays a copy of the player's deck/commander/letter, submits right after each turn opens
  (the player gets `opponent_locked` at once), never calls `rajaz` and never retreats; it does not use the
  commander's farman. A bot match is a normal match (same timers, `resume`, `match_end`) and is logged with `vs_bot: true`.
- Friend rooms: `create_room{deck, commander, letter}` → `room_created{code}`. The code is 6 characters from
  `23456789ABCDEFGHJKMNPQRSTUVWXYZ` (no 0/O/1/I/L), unique among rooms that are open or running. The friend sends
  `join_room{code, deck, commander, letter}` (code is case-insensitive); both players then get `match_start` with `vs_bot: false`.
  A connection may hold at most one open room (a second `create_room` gets `bad_message`), and cannot create/join a room
  while queued or in a match (and cannot `queue` while it has an open room). `cancel_room` closes it; closing the socket does too.
  A room that nobody joined within `ROOM_TTL_MS` (default 10 min) is removed and the creator gets `error{code:"room_expired"}`.
  While the room's match runs, the code stays reserved: another `join_room` gets `room_full`; after the match ends it is
  `room_not_found`. Joining your own room gets `bad_message`. A bad deck on join gets `bad_deck` and leaves the room open.

## Error codes

`bad_message`, `bad_version`, `bad_deck`, `not_in_match`, `bad_turn`, `bad_actions`,
`already_submitted`, `bad_token`, `server_full`, `too_many_connections`, `rate_limited` (socket is then closed),
`idle_timeout` (closed), `queue_full`, `room_not_found` (also `cancel_room` without a room), `room_full`, `room_expired`.

`match_end` with `reason: "server_shutdown"` has `winner: -1`: the server is restarting, the match has no result (the client must not
count a win, loss or draw).

`GET /health` on the same port returns JSON status (see README).

## Configuration

- Client: project setting `hirtashk/server_url` (empty in the repo → the online button shows
  «به‌زودی»). Android needs the `INTERNET` permission only.
- Server: `PORT` (default 8080) and the abuse-limit variables listed in the README. No secrets are needed for v1.
