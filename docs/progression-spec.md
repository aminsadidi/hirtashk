# Progression spec (M3-d): collection, card levels, chests

Pure logic in `src/core/progress/`, no nodes, no `Time`/`OS` calls: the current time is passed in as `now: int` (unix seconds) and randomness comes from `Pcg32`. Everything serializes with `to_dict()` / `from_dict()`. Integers only.

## Card levels (cosmetic)

- Levels 1..10. **Levels never change power or cost in a match** (fair PvP; engine and golden matches are untouched). A level shows as a card frame/badge in the UI.
- Level up from L to L+1 needs copies and coins (index = current level):
  - `COPIES` depends on the rarity (cards come fast at the start, upgrades get steadily harder):
    common `[0, 2, 5, 12, 26, 50, 90, 150, 270, 520]`, rare `[0, 1, 3, 7, 14, 27, 48, 78, 135, 260]`,
    epic `[0, 1, 2, 4, 6, 10, 16, 24, 38, 72]`, legendary `[0, 1, 1, 1, 2, 3, 3, 4, 6, 12]`
  - Goal: the first level-10 card takes at least 6 months for a paying player (100 bought gems a day plus bought packs in every free slot). Someone who burns 1000 gems a day is allowed to be faster (about 3.5 months). Check with `tools/economy_sim.gd` after any change to packs, odds, timers or costs.
  - `COINS  = [0, 20, 60, 140, 280, 500, 800, 1200, 1900, 3000]`
- `Collection`: `cards: Dictionary` id -> `{"level": int, "copies": int}`; `coins: int`. Starter 12 owned at level 1.
- `can_level_up(id)`, `level_up(id) -> String` (error code or ""): `not_owned`, `max_level`, `not_enough_copies`, `not_enough_coins`.

## Rewards: card packs and gold pouches

Every reward is one thing: a pack gives only cards, a pouch gives only coins. A rarer card comes with fewer copies; the last card of a bigger pack has a rarity floor.

| type | name | unlock seconds | cards | copies per card (common/rare/epic/legendary) | last card at least |
|---|---|---|---|---|---|
| pack_s | بسته‌ی فیروزه | 900 (15 min) | 3 | 2/1/1/1 | – |
| pack_m | بسته‌ی لاجورد | 10800 (3 h) | 4 | 3/2/1/1 | rare |
| pack_l | بسته‌ی یاقوت | 28800 (8 h) | 5 | 5/3/2/1 | epic |

| type | name | unlock seconds | coins |
|---|---|---|---|
| pouch_s | کیسه‌ی سکه | 900 | 40–60 |
| pouch_m | کیسه‌ی زر | 10800 | 100–150 |

- Old saves: `wood`/`silver`/`gold` slots load as `pack_s`/`pack_m`/`pack_l` with the same timer.
- `BotCollection` still simulates the old chests (`ChestRoll.CHESTS`) because the server has a port of it; do not change one without the other.
- `ChestSlots`: 4 slots; each `{"type", "state": "locked"|"unlocking"|"ready", "ready_at": int}`. Only one chest unlocks at a time.
- `add(type) -> bool` (false if full). `start_unlock(slot, now)`: error `busy` if another is unlocking, `not_locked`. `status(slot, now)` turns `unlocking` into `ready` when `now >= ready_at`. `seconds_left(slot, now)`.
- `skip(slot, now)`: instant open costs gems later; out of scope (no gems yet).
- Welcome gifts: the first 6 wins give `Profile.WELCOME` = `["pack_s","pack_s","pouch_s","pack_m","pouch_s","pack_l"]` instead of the cycle. They are `ready` at once (`"fresh": true` in the slot), their packs hold only cards the player does not own, and the big pack starts with a legendary: about 27 of the 39 cards after 6 wins, enough to build a deck. Counter `welcome` in the profile; a save without it that already has more than 18 cards counts as finished.
- After that, drop on a win: fixed cycle of 12 `["pack_s","pouch_s","pack_m","pouch_s","pack_s","pouch_m","pack_s","pack_l","pouch_s","pack_m","pack_s","pouch_m"]`, index `cycle_pos` stored in the profile; no drop if slots full (`cycle_pos` does not advance).

## Opening a reward (`ChestRoll.open(profile, type, rng)`)

1. Pouch: coins `rng.range_int(min, max)`, no cards, pity unchanged. Pack: no coins, steps below.
2. Card picks: `picks` cards. Each pick: roll rarity with odds (per mille): common 600, rare 280, epic 100, legendary 20. Then a uniform card id of that rarity from `ContentDb` (sorted ids). Cards in one pack are all different. Copies per card come from the table.
3. **Pity:** `profile.pity` counts opened packs since the last legendary. If `pity >= 30`, the first pick is forced legendary. Any legendary pick resets pity to 0; otherwise +1 per pack.
4. A card not yet owned becomes owned at level 1; its copies from that pick go to `copies` (a new card also counts as owning it, copies still added).
5. Returns a `rewards` Dictionary: `{"coins": int, "cards": [{"id", "copies", "new": bool}]}`.

## Profile

`Profile` = `{collection, chests, cycle_pos, pity, welcome, rng}` (`rng` = Pcg32 state, seeded once at profile creation). `on_win(profile) -> String` (chest type dropped or ""). `open_ready(profile, slot, now) -> Dictionary` (rewards or `{}` if not ready). Same inputs → same outputs (deterministic tests).

## Clarifications (implementation)

- `Profile` holds a non-serialized `db: ContentDb` ref; `Profile.from_dict(d, db)`. `ChestRoll.open` uses `profile.db` and applies coins/cards/pity to the profile.
- `ChestSlots.start_unlock` also returns `empty` for an empty slot. A chest whose `ready_at` has passed does not count as busy. `status()` lazily flips `unlocking` to `ready`.
- Rarity roll always consumes one rng draw per pick (even when pity forces the first pick legendary) so streams stay simple. Order of draws: coins, then per pick rarity then card index.
- A chest whose type picks end with a legendary in any pick resets pity (forced or natural).


## Daily missions (`Missions`, `src/core/progress/missions.gd`)

- 3 missions per day, picked from `Missions.POOL` (8 entries: win 2/3, 3 kings cards in a location + win, rajaz + win, 5 myth cards, 5 modern cards, win a location with 10+ power, play 12 cards). Rewards 20-50 coins. Day = `now / 86400` (UTC). Pick = `Pcg32(seed + day).shuffle(pool indices)`, first 3; `seed` is stored in the missions dict on first use (player-specific, stable).
- State (`SaveData.missions`): `{"day", "seed", "list": [{"id", "progress", "claimed"}]}`. `Missions.ensure(d, now, seed)` regenerates on a new day or a broken dict (JSON floats are coerced to int). `seconds_left(now)` drives the «تازه شدن در ۰۵:۱۲:۳۰» countdown.
- `Missions.record(d, summary, now)` applies a match summary `{won, rajaz_used, cards_played_by_era, max_location_power_won, kings_in_one_location}`; progress is clamped to the goal. `Missions.claim(d, i, collection)` adds coins once (returns coins or 0).
- `Missions.summarize(state, player, rajaz_used)` builds the summary from a final `MatchState`. Cards played = cards still on the board at the end; `rajaz_used` must come from the match events (`rajaz` with `player == 0`) because `MatchState.rajaz_used` only covers the current turn.
- Wiring after a match: `PlayerData.record_missions(Missions.summarize(state, 0, rajaz_flag))`.
- `SaveData.tutorial_done: bool` is the tutorial flag (lenient load).

## Festivals (`Festival`, `src/core/progress/festival.gd`)
- Nowruz (1 Farvardin, 13 days), Tirgan (10 Tir, 8 days), Mehregan (13 Mehr, 8 days), Yalda (27 Azar, 11 days), by the Jalali date in Tehran.
- The «festival battle» (offline only, from the home banner) has one rule for both sides: Nowruz +1 farr every turn; Tirgan +3 farr on the last turn; Mehregan +1 power for myth cards; Yalda two more cards in the first hand. `Festival.bless` applies it after `begin_turn`; the engine, the golden tests and online matches do not know about it.
- Prizes at 1, 3 and 7 wins: 40 coins, a small pack (40 coins if the slots are full), 5 gems. Once per festival and year. Finished festivals count for two titles in the hall.

## Weekly event (`WeeklyEvent`, `src/core/progress/weekly_event.gd`)

- Week index = `(now / 86400 + 3) / 7`; event location = sorted non-story location ids (`story_only` true is skipped when the field exists) at `week % count`. `title_fa` = «هفته‌ی دماوند».
- `event_pool(now, db)` = event location + the next two ids (cyclic): a 3-location pool, so the event location is always in the match (`MatchSession.start(..., location_pool)`).
- Bonus: `bonus_for(state, won, now, db)` = +20 coins for a win in a match that has the event location. The main menu banner shows «رویداد هفته: دماوند — +۲۰ سکه برای برد».

## Tutorial (khan 0)

`scenes/tutorial/tutorial.tscn`: the real board with fixed seed, starter deck and `PassiveBot`, plus a coach panel driven by `TutorialFlow` (pure step machine, `src/game/tutorial/`). Action steps (play a card, end turn) advance by polling `session.pending` / `session.state.turn`; explanation steps use «بعدی». «رد کردن» or finishing sets `tutorial_done`; the first Story tap opens the tutorial until it is set.

## Story chapters (`StoryData`, `src/game/story/story_data.gd`)

- `data/story/chapters.json` = `{"chapters": [paths in order]}`; `StoryData.load_index(i)` loads chapter `i`. Each chapter file has exactly 7 khans (`KHAN_COUNT`); the 7th is the boss. Chapter 1 = «هفت‌خوان رستم», chapter 2 = «کاوه و فریدون» (`chapter_2.json`: Zahhak's guards and divs, 5 greedy khans then 2 hard, boss at Damavand), chapter 3 = «سهراب و گردآفرید» (`chapter_3.json`: Sohrab's march, the White Castle and Gordafarid's trick, ending with the duel of Rostam and Sohrab told gently; khans 1-4 greedy, 5-7 hard with taunts, boss deck rostam/sohrab-heavy at Kavir-e Lut).
- `SaveData.story_khan` is the TOTAL number of khans cleared across chapters (chapter 1 = khans 1..7, chapter 2 = 8..14, chapter 3 = 15..21, chapter 4 = 22..28, chapter 5 = 29..35, chapter 6 = 36..42), so old saves, `Unlocks` and `HirtashkAge` keep working; no save version bump. Only the clamp ceiling `SaveData.MAX_KHAN` grows with each chapter (now 42); a test keeps it equal to chapters x 7, so adding a chapter file without raising it fails. `StoryRun.current_khan` is the same global number; `StoryData.chapter_of / local_khan` split it.
- A chapter is open when the previous one is finished: `StoryData.chapter_open(i, save)` = `story_khan >= i * 7`. A khan is playable if its global number <= `story_khan + 1`.
- **Story difficulty (current).** Three levers rise together: the khan `level`, the enemy deck, and `edge` (0-5): in the last `edge` turns the foe has one more farr. `edge` is written on the khan's intro panel, and every defeat in a row takes one turn off it (`StoryDifficulty.edge_for`), on top of the hidden-skill level drop, so nobody gets stuck. Chapter 1 has no edge. Measured with stages (`expert8` as the player, 2-6 runs per khan, khan 26 with 36): first-try wins against the khan's own foe 100% on khans 1-2, 67% on 3-7, 37% in chapter 2, 36% in chapter 3, 32% in chapter 4; the whole story takes about 135 battles (about 50 before stages).
- **Stages.** A khan is won in 1-4 battles in a row (`"stages"` in the chapter file, 140 battles in all). `StoryData.foe(n, stage)`: the last stage is the khan's own foe; before it come his allies, with half of his deck and half of another khan of the chapter, that khan's commander and locations, one level lower and without `edge`. `SaveData.story_stage` counts the stages won in the next khan; a defeat never takes one back. After a won stage the map opens the next stage by itself. Talks play before the first and after the last stage only.
- **Haft-khan journey (`Journey`, `KhanRules`, `data/story/journey.json`).** Each chapter is one journey. Every khan has its own rule, shown on the intro panel and again when it acts in the battle. Losing a battle on the road costs one of the chapter's lives (a draw costs none; replaying a finished khan is free). At zero lives the player goes back to the last rest (khans 1, 4 and 7 of a chapter), with full lives plus one more for every fall and an extra boon, so nobody gets stuck; reaching a rest refills the lives. After each new khan the player picks one of three boons (a companion card, +3 power for a deck card, a talisman) that last until the chapter ends. `story_khan` never goes down: unlocks and rewards are never taken back or paid twice (`journey.back` holds how far the player fell). A battle left by closing the app is forgiven once between two rests, then counts as a loss. Lives cannot be bought. The golden round keeps the rules but has no lives and no boons. Online play never touches any of this. Measure the length with `tools/journey_sim.gd`.
- **Golden round.** After khan 42 all khans can be won once more in order (`SaveData.story_gold`): foe level 10, `edge` + 2, one gem per khan and 3 for a boss.
- **Earlier tuning (history).** `data/bots/story_difficulty.json` `start_level` was 1, so a fresh save played every normal khan at bot level 1 until wins raised the hidden skill; the khan decks, commanders and locations in `chapter_1.json` carry the early curve. Measure with `godot --headless --path . -s res://tools/story_win_rates.gd -- 150 greedy 1` (also `expert1`): a starter-deck proxy. Targets: khans 1-2 >= 65% win (greedy), khans 3-4 >= 55%, later khans harder and smoothly falling; khans 1-2 stay under ~90% for `expert1`. Recorded (150 matches): greedy 81 / 71 / 62 / 61 / 53 / 41 / 44 %, expert1 85 / 73 / 70 / 72 / 51 / 49 / 54 % for khans 1-7 (about ±4 points of noise; note the deck order in the JSON changes the shuffle seeds).
- Story map: shows the current chapter (default = first unfinished one) with «فصل قبل / فصل بعد» buttons and a «قفل است؛ فصل قبل را تمام کن» label on a locked chapter (its khans stay disabled).
- Rewards per win are the same in every chapter (wins, chest). Unlock tables are unchanged: commanders at khans 2, 4, 5, 6 and letters at 3 and 7 all come from chapter 1; chapters 2 and 3 add no new unlock. `HirtashkAge` is unchanged (جوان from khan 7); stages do not continue into chapters 2 and 3.

## Commanders, letters and Hirtashk's age

Hirtashk is the player's guardian spirit (Simorgh-like). His farman comes from the equipped **letter** («نامه»); engine side in `docs/engine-spec.md` ("Letters").

**Save fields** (`SaveData`, lenient load, no version bump): `commander: String = "hirtashk"`, `letter: String = "simorgh_letter"`. Wrong types or empty strings fall back to the defaults. Nothing about unlocks is stored; it is derived from `story_khan` by `Unlocks` (`src/core/progress/unlocks.gd`). A saved choice that is locked or unknown is treated as the default (`Unlocks.effective_commander/effective_letter`).

| Commander | Unlocked after khan |
|---|---|
| hirtashk | start |
| gordafarid | 2 |
| pourya_vali | 4 |
| artemisia | 5 |
| zal | 6 |

| Letter | Effect | After khan |
|---|---|---|
| simorgh_letter «نامه‌ی سیمرغ» | +3 power to one chosen card of mine | start |
| kaveh_letter «نامه‌ی کاوه» | +1 power to all my cards with cost <= 3 | 3 |
| rostam_letter «نامه‌ی رستم» | +2 power to all my heroes | 7 |

The player side of quick play (`MatchSession.start_default`) and of story fights (`StoryRun.make_session`) uses the effective commander and letter; the opponent is unchanged.

**Main story and prologue** (`scenes/prologue/`, `src/game/story/prologue_stage.gd`): same story as the promo film. Iran is worn out by grief; the Demon of Forgetting («دیوِ فراموشی», id `thief`) takes the people's memories and with them their joy, and the heroes fade one by one. Rostam, the last to remember, burns the Simorgh's feather and entrusts a child to it. The Simorgh raises the child on Alborz and writes the tales in the Book of Memory; the demon steals the book, so the tales live only in that child: Hirtashk, the player. (Mahyar, the person Rostam keeps mentioning, is the demon's own forgotten name; it is revealed in chapter 4.) The Simorgh's voice is the guide. `Prologue.LINES` holds 24 short lines over twelve shots. **Nothing advances by itself**: a tap completes the text, the next tap brings the next line; each line lets its shot play up to a hold time, then only ambient motion goes on. The shot's part of `prologue.ogg` plays with it and the menu track fades in under a player who reads slowly. It opens once on the first start, then goes to the tutorial; the story map (chapter 1) can replay it.

**Night Tales («قصه‌های شب»)** (`data/story/tales.json`, `src/core/progress/tales.gd`, `src/game/story/tale_reader.gd`, `scenes/story/tales_screen`): serial tales retold from lesser-known parts of the Shahnameh, told in the Shahrzad way: each night stops at its peak. Three tales of seven nights so far: Haftvad's worm, Shapur in the donkey's skin, Gav and Talkhand (how chess was born). The first night is open; finishing `Tales.NEED` = 2 of the day's 3 missions opens one more night, at most one a day. A page is `text` or `verse`; verses are Ferdowsi's own words, checked against Ganjoor's text, and must never be invented or altered. Avoid the famous tales (Rostam and Sohrab, the Seven Labours). In the story, a tale left unfinished cannot be stolen, which is why the nights matter.

**Monthly path («راه هفت‌خوان»)** (`src/core/progress/month_path.gd`, `scenes/path/path_screen`): every Jalali month has seven khans with three free rewards each. A win gives 3 points, a loss 1, a finished daily mission 5; each step costs 25 points (about 3.5 weeks for 3 wins a day). A pouch is opened on the spot and never needs a slot; a card pack needs a free slot and waits until there is one (the screen says so with a toast). When the month changes, reached but unclaimed rewards are paid automatically (packs without a slot become coins). State lives in `missions["path"]`.

**Season hero and golden pass** (`src/core/progress/season_pass.gd`, `looks.gd`, `src/game/story/season_story.gd`): each Jalali month belongs to one hero (`HEROES`, from Farvardin). Reaching a khan opens one of the seven parts of that hero's story, free for everyone. The consumable `season_pass` adds a second reward row on the same 21 steps and the same points: 12 looks a year for card backs and 12 for the board rug, plus gems, coins, packs and copies of the season hero (4 common, 3 rare, 2 epic, 1 legendary per copy step). Buying late unlocks the steps already reached; under 7 days left the screen says so before the purchase. A purchase that arrives twice in one month counts for the next month, so no payment is lost. Unclaimed reached rewards are paid at the turn of the month. Looks never change the rules or power. The offer is hidden while Myket returns no price for the product. State: `Profile.pass_months` (year*12+month) and `missions["path"]["gold"]`.

**Book of Memory («دفتر یاد»)** (`src/core/progress/hero_book.gd`, `scenes/book/book_screen`): the story's book, made real. Each of the 25 heroes has a page that starts grey; `NEED` = 3 wins with that hero on the board at the end bring the name back and colour the page. A living page gives 15 coins once, and the 5th, 10th, 15th and 20th give 2, 3, 5 and 7 gems. It also shows battles, wins and the best win streak. State lives in `missions["book"]`.

**The secret thread:** the thief is Mahyar, who guarded Rostam's back and was left out of the tale. Clues: khan 6 (Rostam remembers someone saved him), 7 (one name still missing), 23 (a frame that was empty before the thief came), 24 (the White Div: "there were two of you"), 27 and 28 (the reveal). Keep them when editing dialogues.

**After the book (chapters 5 and 6):** Mahyar now walks with Hirtashk. When the glass broke, the great names came home; the small ones he had also taken left an ash that moves by itself. In «نام‌های گمشده» (khans 29-35, from the builders of Persepolis to Nader's faceless soldiers) and «راهِ بیداری» (36-42, from Amir Kabir to Takhti) each foe is a hero as an ash grey shadow who has forgotten himself; the win gives him back his colours. The ash ends when Mahyar takes the offered hand, and the answer is that not every name can be written, but a kindness stays warm in someone. Titles and intros of both chapters never name Mahyar, because the map shows them before the reveal. Pictures: `tools/story/make_chapters56.py`, faces: `make_faces.py`. Told as legend where history is not sure («می‌گویند»).

**Chapter 4 «دیوِ فراموشی»** (`chapter_4.json`) is the finale: the grey city, the hall of faded paintings, the returned White Div and Zahhak, Rostam's shadow, the gate of the book, and the thief, who was once a forgotten hero. Its pictures are composed from the game's paintings by `tools/story/make_chapter4.py`.

**Dialogues** (every khan has a `before`; `data/story/dialogues.json`, `StoryDialogue`): `khans[<global khan>].before/after` = `[[speaker, text], ...]`; an optional third element is a painting under `assets/art/` that hangs in place of the faces while the line is told (tale lines, or a hero whose portrait would show something they do not have yet, e.g. Fereydun before the ox-headed mace is forged). `back` is the scenery, `characters` gives name and picture. `before` plays when an unwon khan starts (once per run of the app), `after` plays on the map right after the first win (`StoryRun.just_won`). Both can be skipped.

**Hirtashk's age** («سن هیرتاشک») is cosmetic: `HirtashkAge.stage(wins, story_khan)` (`src/core/progress/hirtashk_age.gd`), the highest stage that applies:

| Stage | Name | Condition |
|---|---|---|
| 0 | نوزاد | default |
| 1 | نوجوان | khan >= 3 or wins >= 10 |
| 2 | جوان | khan >= 7 or wins >= 30 |
| 3 | خردمند | wins >= 100 |

Shown in the collection screen header and on the story map.

**UI**: the collection screen has a third tab «فرمانده» listing the 5 commanders (locked ones dimmed, with «پس از خوان N») and each farman's description; tapping an unlocked one saves it. While Hirtashk is selected, his letters are listed below (locked dimmed) and tapping an unlocked one equips it. Texts are in `assets/i18n/strings.csv` (`COMMANDER_DESC_*`, `LETTER_DESC_*`, `HIRTASHK_AGE_*`); names come from `name_fa` in the data.

## Gems
- `GemSkip`: opens an unlocking reward at once. Price = ceil(seconds left / 600) × 2^(uses today); back to normal at midnight, Tehran time. There is no hard cap. All of it is two saved numbers on the device (day, count): no timer and no server request.
- Gems are rare on purpose: a pouch holds gems instead of coins at 3% (pouch_s, 1 gem) and 8% (pouch_m, 2 gems); the first win over a boss gives 3. Login, missions and normal wins give none.
- Gems never buy cards, levels or battle power directly.
- `Skies` (`src/core/progress/skies.gd`, colours in `src/game/ui/sky_look.gd`): six palettes for the living background of menus and fights, chosen in the shop. Night is free, dawn opens after khan 7 and desert after khan 14; yalda and gulf cost 60 gems, golden 100. Looks only, no power. Every palette must stay dark enough for white text.

## Upgrade road (`src/core/progress/upgrade_road.gd`)

An upgrade does not change a card's power, so it needs another reason. Every upgrade walks `STEPS[new level]` steps on one endless
road; each stop gives a prize in the order card, coins, card, gem. "Card" is always a card the player does **not** own (lowest missing
rarity first), and becomes coins when nothing is missing. Only the number of claimed prizes is stored (`missions.road`); the steps are
derived from the card levels, so nothing can drift. `tools/economy_sim.gd` claims every prize at once: the earliest level 10 of the
"payer" stays above six months.

**Card tiers on the board** (`src/game/board/tier_entrance.gd`, `card_face.gdshader`): looks only, never power. Tier 2 (level 4): one 3D spin, a drop shadow behind the figure and a gentle constant lean; tier 3 (level 7): two spins, a light pillar, the figure breaks the frame with a golden rim; tier 4 (level 10): the figure leaps out of the card across the field and slams back (once per reveal round, off in light mode), holographic frame. Tapping a tier in the card window previews it.

## Witness codes (`src/game/story/witness.gd`, `scenes/witness/witness_screen`)

Each short video of the «شاهد» series hides four signs out of eight (star, boteh, lotus, cypress, sun, fish, pomegranate, flame). Entering them in order, first sign on the right, brings that witness and a four page story into the player's book. All witnesses together give the card back `back_witness`. Keepsakes only: no coins, cards or power, no condition to follow or rate anything. Works offline and as a guest.

`data/story/witness.json` holds the stories and salted SHA-256 hashes, never the plain codes; with only 4096 combinations this hides them from readers, it is not strong protection, which is fine for keepsakes. New witnesses arrive with the game data. Five wrong codes in a row start a pause of 20 seconds that doubles up to 5 minutes. The `codes` switch closes the lock and leaves the book open. State: `missions["witness"]["found"]`.

## Legendary wins («پیروزی ماندگار»)

`src/core/progress/legend_win.gd` decides, `src/game/match/legend_keeper.gd` keeps, `scenes/match/legend_moment.gd` plays the moment (the board leans to the card that made the win, then its painting takes the screen), `scenes/match/legend_poster.gd` is the picture that hangs in the hall and can be saved to the gallery. No reward of any kind.

- Reasons: the first win over a chapter's boss, a rated foe 250 or more above, a comeback (behind in two places and by 8 or more in total before the last turn), or every won place won by exactly one power with a stake of 4 or more. A foe's retreat never counts.
- Rare on purpose: at most one in 7 days on `GameClock` (setting the phone's clock does not help), and none before 5 wins except for a boss. Measured with `tools/legend_sim.gd` on 1020 wins of equal bots: comeback 1.5%, by a hair 0.4%. A player of about five battles a day sees it once or twice a month.
- State: `missions["legends"]["list"]`, newest first, 12 kept. Older versions of the game ignore it.

## The Nowruz table («سفره‌ی نوروز»)

`src/game/festival/nowruz_table.gd`: during Nowruz the festival window shows our Nowruz painting asleep in grey. Each festival win lights one thing in its own colours (greens, apple, garlic, sumac, vinegar, hyacinth) and says one line about it; the seventh, the mirror, wakes the whole table. A touch on a lit thing repeats its line. The seventh win also gives the card back `back_nowruz` (`Festival.LOOKS`), only in those days. Coins, pack and gems of the steps are unchanged.

## Card seals («مهر کارت»)

`src/core/progress/mastery.gd`: every card on the board at the end of a win counts one win for itself. Seals at 10 (نوچه), 30 (پهلوان) and 75 (جهان‌پهلوان) wins. Pride only: shown in the empty space beside the big card in its detail window (`src/game/ui/mastery_seal.gd`) and told once on the result screen; never on the cards in battle. State: `missions["mastery"]`.
