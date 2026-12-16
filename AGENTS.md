# AGENTS.md — rules for any coding agent in this repo

Hirtashk (هیرتاشک) is a Persian mobile card game: Godot **4.8**, GDScript, Compatibility renderer, Android, sold on the Myket store.
Read this file fully before writing code. If a task conflicts with this file, stop and ask.

## 1. Game rules in one screen (source of truth for the engine)

- 2 players, **simultaneous turns**, **6 turns**, 3 locations ("sangar").
- Deck: 12 cards, no duplicates. Start hand 3. Each turn: draw 1 (hand max 7; if full, the draw is skipped).
- Energy is called **farr**: farr = turn number (1..6). Unused farr is lost.
- Each player has max **4 slots per location** (some locations/cards change this).
- Locations start hidden; location 0 reveals on turn 1, location 1 on turn 2, location 2 on turn 3. Cards can be played on hidden locations; hidden locations have no rule effect.
- Both players submit actions secretly, then reveal: the player **leading in total power** reveals first (tie: seeded random), each player's cards in the order they were played.
- Ability keywords (only three): `on_reveal` (once, when revealed), `ongoing` (while on board), `bond` (conditional on era/other cards).
- **Era bond**: 3+ of your cards of the same era in one location gives that location +3 for you.
- Resolution order: location effects -> on_reveal in reveal order -> recompute all ongoing/bond power.
- End: after turn 6, win a location by having more power there. Win 2 of 3 locations. Tie in locations -> higher total power wins -> else draw.
- **Commander** (off-board): one "farman" per match, used during any turn's action phase.
- **Rajaz** (stake): base stake 1; last turn auto-doubles. Each player may rajaz once per turn to double the stake (applies from next turn). **Retreat** any time: loser pays only the current stake.
- Card data (39 cards, 8 locations, 5 commanders) is in `docs/content.md`; numbers are first guesses and will be balanced later, so they live in data files, never in code.

## 2. Architecture

```
src/core/      Rules engine. PURE: extends RefCounted, no Node, no scene, no signals, no I/O, no time.
src/core/effects/  One small file per effect type (registry pattern).
src/data/      Loading + validating JSON data into core types.
src/ai/        Bots. Use only the public engine API.
src/game/      Scenes/UI glue (card-framework, animations). Reads engine events; never edits state.
src/platform/  Myket billing, saves, Android specifics.
data/cards/*.json, data/locations/*.json, data/commanders/*.json   Game content.
test/          gdUnit4 tests, mirroring src/ folders. test/golden/ = recorded matches.
scenes/        .tscn files.
```

Engine API shape (keep it this simple):

```gdscript
var state: MatchState = RulesEngine.new_match(config: MatchConfig, seed: int)
var start: TurnResult = RulesEngine.begin_turn(state)   # draw, farr, reveal location; then players choose
var result: TurnResult = RulesEngine.resolve_turn(start.state, actions_p0: Array[PlayAction], actions_p1: Array[PlayAction])
# result.state = new state (input untouched), result.events = Array[GameEvent] for the UI, result.error = code or ""
```

Why this matters: the same engine will be re-written in TypeScript for the online server. Both must give **identical results** for the same seed + actions. So:

- **Deterministic**: all randomness comes from `src/core/rng.gd` (our own PCG32, seeded). Never use `randi()`, `randf()`, `RandomNumberGenerator`, `Array.shuffle()`, `Time`, or `OS` inside `src/core/`.
- **Integers only** in core (power, cost, ids). No floats.
- Never rely on Dictionary iteration order for game logic; iterate arrays or sorted keys.
- State must serialize to plain Dictionary/JSON (`to_dict()` / `from_dict()`), so golden tests and the server can compare it.
- Content is data: a new card should usually need only a JSON entry. Effects are generic (`add_power`, `draw`, `destroy`, `move`, `cost_mod`, `extra_slot`...) with params. A truly unique ability gets a named effect in `src/core/effects/`, never an `if card.id == "rostam"` inside engine logic.
- Card/location/commander ids are lowercase ASCII snake_case (`kaveh_ahangar`). Persian names go in `name_fa`.

## 3. GDScript style (Godot 4.8, NOT Godot 3)

- Static typing everywhere: `var power: int = 0`, `func play(card: CardInstance) -> bool:`, typed arrays `Array[CardInstance]`.
- Tabs for indentation. `snake_case` for files/functions/vars, `PascalCase` for `class_name`, `UPPER_SNAKE` for consts.
- One `class_name` per file; file name = snake_case of class name (`match_state.gd` -> `class_name MatchState`).
- Godot 4 APIs only: `await` (not `yield`), `@export`/`@onready` (not `export`/`onready`), `FileAccess.open()` (not `File.new()`), `JSON.parse_string()`, `super()` , `Callable`/`signal.connect(func)`.
- Prefer `##` doc comments on public classes/functions. Comments may be Persian or English.
- No unused code, no speculative abstractions. Small functions. Keep each PR small.
- Treat warnings as errors in new code (unused vars, shadowing, untyped declarations).

## 4. Tests (gdUnit4)

- Every core change comes with tests in `test/` (same folder layout as `src/`). Test files: `*_test.gd`, `extends GdUnitTestSuite`.
- Test behavior with small hand-built states, plus edge cases (full hand, 0 power, ties, hidden location).
- Golden tests: `test/golden/*.json` = {seed, decks, actions per turn, expected final state}. Never edit an expected result just to make a test pass; explain in the PR if a rule change makes it differ.
- Run all tests before every commit:

```bash
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test --ignoreHeadlessMode
```

(On Windows use the full path to the Godot console exe, e.g. `Godot_v4.8-stable_win64_console.exe`.) Run `godot --headless --import` once first if classes are not found.

## 5. UI and Persian text

- All player-facing text is Persian, right-to-left: set `layout_direction = LAYOUT_DIRECTION_RTL` on root Controls. Use Persian digits in UI (helper in `src/game/fa.gd`), but ASCII digits in data and code.
- Fonts: Vazirmatn (body), Lalezar/Estedad (titles) in `assets/fonts/`. Do not add fonts or assets without an OFL/MIT/CC0-style license, and record it in `docs/THIRD_PARTY.md`.
- Portrait 720x1280 base, touch first. Minimal animation (place, reveal, number change, small shake/glow).
- Use `addons/card-framework` for hand/drag/drop. Do not edit files inside `addons/`; wrap them instead.

### UI text

All UI strings (everything under `src/game/` and `scenes/`) live in `assets/i18n/strings.csv` (columns `keys,fa`; add a column such as `en` for another language). In code use `tr("KEY")` (`TranslationServer.translate` in `RefCounted` classes), keeping `%s`/`%d` placeholders and `Fa.digits` for numbers; in `.tscn` set the node text to the key. Keys are UPPER_SNAKE with a screen prefix (`MENU_PLAY`, `RESULT_WIN`). Never hardcode Persian text in scripts or scenes; `test/game/strings_test.gd` checks that every used key exists. Card, location and commander text stays in `data/*.json` (`name_fa`, `text_fa`, `intro_fa`), not in the CSV. After editing the CSV run `godot --headless --import`.

## 6. Hard rules (never break)

- **No secrets in the repo** (it is public): no API keys, keystores, Myket access tokens, passwords, `.env`. Server-side code (purchase verification, chest rolls, anti-cheat) lives in a separate private repo, not here.
- **Payments only via Myket billing** (`addons/MyketInAppBilling`). No other gateway, no links to outside payment.
- **Never reward ratings or reviews** (no "rate us for coins").
- Minimum Android permissions; no personal data collection without visible consent; guest play must always work; provide "restore purchases".
- No recent political/military figures in content. Only licensed assets.

## 7. Workflow

- Tasks: `docs/tasks.md`. Content: `docs/content.md`. Effect format: `docs/effects.md`. Exact engine order (RNG, events): `docs/engine-spec.md` — update it with every engine change.
- One task from `docs/tasks.md` per branch: `task/<NN>-<short-name>`. Do only that task; list anything else you noticed under "Follow-ups" in the PR.
- Before finishing: all tests pass, no new warnings, `git diff` reviewed for leftovers/debug prints.
- PR description: what changed, how it was tested (paste test summary), any rule you had to interpret.
- If the spec is ambiguous, pick the simplest reading, write it in the PR under "Assumptions", and keep going.
