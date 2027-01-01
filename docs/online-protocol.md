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
| `hello` | `v: 1`, `device: string` (random id made on first launch, no personal data), optional `pid: string`, `secret: string` (the profile credentials from an earlier `welcome`) | first message |
| `queue` | `deck: [12 card ids]`, `commander: string`, `letter: string` (`""` if none), optional `bots: bool` (default `true`; `false` = never match me with a server bot) | find a match |
| `cancel_queue` | – | leave the queue |
| `create_room` | `deck`, `commander`, `letter` (same as `queue`) | open a friend room |
| `join_room` | `code: string` (case-insensitive), `deck`, `commander`, `letter` | join a friend's room |
| `cancel_room` | – | close your open room (no reply) |
| `submit` | `turn: int`, `actions: [PlayAction dicts]` (`card_uid`, `location`, optional `farman: true`) | lock in this turn |
| `rajaz` | `turn: int` | call rajaz (before submitting) |
| `retreat` | – | give up the match |
| `emote` | `id: int` (0-7) | send a ready-made phrase to the opponent; the texts live in the client. At most one every 2.5 s; anything else is dropped silently |
| `resume` | `token: string` | after reconnecting |
| `get_recovery` | – | ask for this profile's recovery code |
| `recover` | `code: string` (with or without dashes, any case) | take over a profile on a new device |
| `set_name` | `name: string` | choose the display name (3-16 letters/digits, unique; once a day after the first choice) |
| `set_avatar` | `avatar: string` (`[a-z][a-z0-9_]{1,23}`) | the face the player picked (`Avatars` in the game). Only when `welcome` had `avatars: true`. Answer `avatar_ok{avatar}`; shares the 10-a-minute limit of `set_name` |
| `signup` | `name: string`, `key: string` (64 hex) | make this guest an account |
| `login` | `name`, `key` | take over an account on a new phone |
| `set_password` | `key`, optional `old: string` | new password; `old` is not needed right after `recover` |
| `friends` | – | my friends and waiting requests; answer `friends` |
| `friend_add` | `name: string` | ask a player by name (both need a chosen name; 20 an hour). Answer `friend_added{result: sent/accepted/already, name}` + `friends`, or `error{no_player, need_name, friends_full, rate_limited}`. A refused player also gets `sent` |
| `friend_answer` | `id`, `yes: bool` | accept or refuse a request; answer `friends` |
| `friend_remove` | `id` | end the friendship on both sides; answer `friends` |
| `friend_invite` | `id` | call a friend into my open room; answer `friend_invite_ok{online: bool}` or `error{room_not_found, no_player}` |
| `report` | `version`, `os`, `model`, `items: [{msg, where, count}]` (max 20) | anonymous error report, only with the player's consent; answer `report_ok` |
| `feedback` | `mood: 0..3` (1 unhappy, 3 happy), `text` (3..600 chars), `version`, `os`, `model` | anonymous note to the maker; answer `feedback_ok`, or `error{rate_limited}` |
| `google_start` | – | begin "sign in with Google" for this profile |
| `google_code` | `code: string` (6 digits from the browser page) | finish it on the phone that started it |
| `google_switch` | – | after `google_account`: continue as that profile |
| `google_unlink` | – | detach the Google account (answer `google_ok`) |
| `backup` | `blob: string` (the save, at most 64 KiB = 65,536 bytes UTF-8) | store the save in the cloud |
| `restore` | – | fetch the stored save |
| `leaderboard` | – | this week's ranking |
| `verify_purchase` | `sku: string`, `token: string` (the Myket purchase token) | ask the server to check a Myket purchase before the client grants the reward |
| `ping` | – | keep-alive, only after 25 s without any other client message (the server closes a socket silent for 60 s) |

`get_recovery`, `recover`, `backup`, `restore` and `leaderboard` need a welcomed connection and work in the lobby and during a match.

## Server → client

| t | fields | meaning |
|---|--------|---------|
| `welcome` | `v: 1`, `profile: {pid, name, named, rating, wins, losses, draws, season, peak, season_games, last_season}`, `secret` (only when the profile was just created), `recoverable: true` (only when the profile has a recovery code or a Google account; the client then keeps its cloud save on), `google_login: true` (only when sign in with Google is set up), `content: {rev, sha, size}` (the game data revision of the server; a client with an older one downloads `GET /content` before queueing, see content.md; additive) | hello accepted |
| `profile` | `profile` (as in `welcome`) | sent right after `match_end` of a rated match. Additive: old clients ignore it |
| `recovery` | `code` (`XXXX-XXXX-XXXX`) | answer to `get_recovery` |
| `recovered` | `pid`, `secret` (new), `profile` (as in `welcome`) | answer to `recover`; this connection now is that profile |
| `name_ok` | `profile` (as in `welcome`) | the name is set. Errors: `bad_name`, `name_taken`, `name_wait` |
| `account_ok` | `profile` (with `account: true`), `code` (new recovery code), `secret` (after `set_password`) | account made or password changed |
| `google_url` | `url` | open it in the phone's browser |
| `google_ok` | `profile` (as in `welcome`, plus `google: true` while linked) | linked or detached |
| `google_account` | `name`, `rating` | the Google account already has this other profile; ask the player, then `google_switch` → `recovered` |
| `backup_ok` | `at` (unix seconds) | the save is stored |
| `restore_data` | `blob: string \| null`, `at` (unix seconds, absent when `blob` is null) | answer to `restore` |
| `friends` | `list: [{id, name, rating, state: online/playing/offline, code?}]`, `asks: [{id, name}]` | `id` is a one-way id, never the pid; `code` = that friend's open room that waits for me |
| `friends_changed` | – | a request, an answer, a removal or a withdrawn call: ask `friends` again |
| `friend_invited` | `id`, `name`, `code` | a friend calls you to a match (`join_room`) |
| `leaderboard` | `week: "2026-W51"`, `top: [{rank, name, rating, wins}]` (up to 50), `me: {rank, rating, wins} \| null` | answer to `leaderboard` |
| `purchase_verified` | `sku`, `token`, `valid: bool`, `purchaseTime` (when valid) or `reason` (when not) | answer to `verify_purchase`. `reason` is one of `not_configured`, `not_found`, `not_purchased`, `token_used`, `unavailable`, `bad_request`. The server binds a valid token to the first profile (`pid`) that verifies it |
| `queued` | – | waiting for an opponent |
| `room_created` | `code` (6 chars) | your friend room is open; share the code |
| `match_start` | `match_id`, `token` (for `resume`), `view`, `events`, `deadline_ms`, `opponent: {name, rating, avatar?}` | match begins, turn 1 is open. The message is the same for a human and a server bot (the client is not told which; older servers also sent `vs_bot`, which the client ignores). `opponent` is the opponent's display name and current rating (for a bot: a generated name and a rating within 50 of yours); repeated on `resume`, not sent with `turn` |
| `opponent_locked` | `turn` | the opponent has submitted (no content) |
| `opponent_status` | `connected: bool`, `grace_ms` (with `false`) | the opponent's socket dropped (30 s to `resume`) or returned; `match_start` on `resume` also carries `opponent_connected`. Additive: old clients ignore it |
| `emote` | `id: int` | the opponent sent a ready-made phrase. Server bots never send one. Additive: old clients ignore it |
| `rajaz` | `view`, `events` | someone called rajaz (events say who) |
| `turn` | `view`, `events`, `deadline_ms` | turn resolved; the next turn is open |
| `match_end` | `view`, `events`, `winner` (0 = you, 1 = opponent, 2 = draw, -1 = no result), `reason` | match over |
| `error` | `code`, `msg` | see codes below |
| `pong` | – | reply to ping |

`deadline_ms` is the time left to submit, in milliseconds (server clock not exposed).

If the match ended while you were offline, `resume` is answered with that player's `match_end` (kept 2 min) instead of `bad_token`. If both players miss two turns in a row the match ends with `winner: -1`, `reason: "abandoned"` (no result).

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
- Matchmaking: two humans in the queue are paired when their rating difference is at most `100 + 50 * floor(waited_s / 5)`
  (the longer waiter's time counts); the closest ratings are paired first, and the queue is re-checked every second. New
  players all start at 1000, so they pair at once. A player who has waited `BOT_AFTER_MS` (default 20 s, env
  overridable) in the queue with no human opponent is paired with a **server bot** (unless they sent
  `bots: false`); `match_start` looks exactly like a human match (no bot flag).
  **The queue never pairs two players on the same IP** (IPv6: same /64): they stay queued and, like anyone with no
  opponent, get a server bot after the bot delay. Unknown and loopback addresses are not compared (local dev/tests still
  pair). Setting the env `RATED_ALLOW_SAME_IP=1` lifts the restriction.
  The bot has a level and an Elo near the player's (it follows the win/loss streak), plays its own deck, thinks for a
  human-like time and may call `rajaz` or retreat. A bot match is a normal match (same timers, `resume`, `match_end`) and is logged server-side with `vs_bot: true` (never sent to the client).
- Friend rooms: `create_room{deck, commander, letter}` → `room_created{code}`. The code is 6 characters from
  `23456789ABCDEFGHJKMNPQRSTUVWXYZ` (no 0/O/1/I/L), unique among rooms that are open or running. The friend sends
  `join_room{code, deck, commander, letter}` (code is case-insensitive); both players then get `match_start`.
  A connection may hold at most one open room (a second `create_room` gets `bad_message`), and cannot create/join a room
  while queued or in a match (and cannot `queue` while it has an open room). `cancel_room` closes it; closing the socket does too.
  A room that nobody joined within `ROOM_TTL_MS` (default 10 min) is removed and the creator gets `error{code:"room_expired"}`.
  While the room's match runs, the code stays reserved: another `join_room` gets `room_full`; after the match ends it is
  `room_not_found`. Friend rooms are **always unrated** (no rating, wins/losses or leaderboard change; the client shows
  "بازی دوستانه امتیازی ندارد") and may pair players on the same IP. Joining your own room gets `bad_message`. A bad deck on join gets `bad_deck` and leaves the room open.

## Profiles, rating, backup, leaderboard

- **Profile.** `hello` without `pid`/`secret` (or with ones that do not match a stored profile) creates a guest profile:
  `pid` = 12 chars `[a-z0-9]`, `secret` = 32 hex chars, `name` = `"پهلوان "` + 4 Persian digits (۰-۹), rating 1000. The server
  stores only a SHA-256 of the secret. `welcome.secret` is sent **only** for a newly created profile: the client must save
  `pid` and `secret` (a wrong secret silently yields a new profile, so the client sees a different `pid` and a `secret`).
  A new profile is kept in server memory only until it matters (first `get_recovery`, `backup`, or finished rated/bot match); a guest that never does any of these is forgotten, and a later `hello` with its pid gets a fresh profile. If an IP already stored 30 new profiles in the last hour, further ones are never stored: `get_recovery`/`backup` then answer `rate_limited`. `recover` is also limited to 10 attempts per IP per 10 minutes. The name is generated; the player may replace it with `set_name` (`named: true`). No real name, e-mail, phone, IP or device id is stored in the profile.
  Messages sent right after `hello` are handled after `welcome`.
- **Rating.** Elo, K = 32, start 1000, for matches found by `queue`, against a human or a server bot (rated at its own Elo). Winner by the match result
  (a `retreat`, disconnect past the reconnect window or two missed turns is a loss for that player; a draw is a draw).
  `server_shutdown` (winner -1) changes nothing. **Friend-room matches change no rating** and are not on the
  leaderboard. `profile` in `welcome` shows `rating/wins/losses/draws` (rated matches only).
  Anti-cheat: a match between two humans is rated only if both players have finished at least 3 matches (bot, friend or PvP), they are
  not on the same IP (IPv6: same /64), and it did not end by retreat/forfeit before turn 3. Other PvP matches change no
  rating, wins or losses. A turn is forfeited after two missed turns **in a row**.
- **League seasons.** A season is one Jalali month in Tehran time (`season: "1405-10"`). `peak` is the best rating and
  `season_games` the number of rated matches in it. When a profile is first used in a new month, a rating above 1000 moves
  halfway back to 1000 and the win/loss streak is cleared; if it had at least 5 rated matches, `last_season` becomes
  `{season, league}` with the league of its peak (`clay` 0, `copper` 1000, `silver` 1100, `gold` 1250, `lapis` 1400,
  `simorgh` 1600), otherwise it keeps its old value (`null` if none). The phone pays each `last_season` once.
- **Recovery.** `get_recovery` → `recovery{code}`: 12 chars from `23456789ABCDEFGHJKMNPQRSTUVWXYZ`, shown as
  `XXXX-XXXX-XXXX`; created on the first call and the same afterwards. `recover{code}` (dashes/case ignored) →
  `recovered{pid, secret, profile}` with a **new** secret: the old secret (and so the old device) no longer logs in, and
  the connection continues as that profile. Unknown code → `error{bad_code}`. More than 5 `recover` attempts per
  connection per minute → `error{rate_limited}` (the socket stays open).
- **Name + password.** The password never leaves the phone: `key` = PBKDF2-HMAC-SHA256 (50,000 rounds, fixed salt, `pass_key.gd`), hashed again on
  the server with a random salt. `signup` → `account_ok`; `login` → `recovered`, or `error{bad_login}` for a wrong name, a wrong password and an account
  without one alike. Wrong tries are counted before the password is looked at: 5 per address and account in 15 min, 20 per address in 10 min, 30 per
  account per hour and 100 per day from everywhere → `error{login_wait}`; the recovery code still works then. A login or a new password ends every other
  open connection with `error{signed_out}`; a new password also replaces the recovery code.
- **Sign in with Google.** Offered only when `welcome` has `google_login: true`. `google_start` → `google_url`; the browser signs in and Google
  returns to `GET /google`, which shows 6 digits and opens `hirtashk://google/<digits>`. The game reconnects and sends `google_code`: new Google
  account → `google_ok`; known one → `google_account`. The digits work only for the profile that started, within 15 minutes, five tries
  (`error{bad_google_code}`), so a start link sent to somebody else is useless. A profile holds one Google account (`error{google_other}`).
  Only a one-way hash of the Google id is stored. Not set up → `error{google_off}`.
- **Backup.** `backup{blob}` stores the string for the connection's profile (replacing the previous one) and answers
  `backup_ok{at}`; a blob over 65,536 bytes gets `too_large`, a non-string `bad_message`. `restore` → `restore_data{blob, at}`
  or `restore_data{blob: null}`. A `backup` frame may be up to 256 KB on the wire; every other message is still limited to 16 KB.
- **Leaderboard.** Weekly (ISO week, UTC, e.g. `2026-W51`). Every rated match updates the entry (name, current rating,
  weekly wins) of both players; players are ranked by rating, then weekly wins. `top` has at most 50 entries; `me` is
  `null` if you have not played a rated match this week. At most about 10,000 entries are kept per week (the lowest
  rated are dropped); a new week starts empty.

## Compatibility

New fields (`hello.pid/secret`, `welcome.profile/secret`, `match_start.opponent`) are optional/additive and the new
messages are new `t` values, so the protocol stays **v1**: an old client works unchanged (it ignores the extra fields) and
gets a fresh anonymous profile on each connection.

## Error codes

`bad_message`, `bad_version`, `bad_deck`, `not_in_match`, `bad_turn`, `bad_actions`,
`daily_rest` (the free daily capacity is used up; online opens again at 00:00 UTC), `already_submitted`, `bad_token`, `server_full`, `too_many_connections`, `rate_limited` (socket is then closed, except for `recover` attempts),
`idle_timeout` (closed), `queue_full`, `bad_code`, `too_large`, `room_not_found` (also `cancel_room` without a room), `room_full`, `room_expired`.

`bad_turn` with an older turn than the server's is sent right after a fresh `match_start` (same fields as after `resume`), so a phone that missed a turn catches up.

`match_end` with `reason: "server_shutdown"` has `winner: -1`: the server is restarting, the match has no result (the client must not
count a win, loss or draw).

`GET /health` on the same port returns JSON status (see README).

## Configuration

- Client: project setting `hirtashk/server_url` (empty in the repo → the online button shows
  «به‌زودی»). Android needs the `INTERNET` permission only.
- Server: `PORT` (default 8080) and the abuse-limit variables listed in the README. No server secrets are needed. Node keeps profiles in `DATA_FILE` (default `./data/store.json`); the Cloudflare Worker uses Durable Object storage.
