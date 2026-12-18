class_name BotCatalog
extends RefCounted
## فهرست سطح‌ها، شخصیت‌ها و دسته‌های بات از data/bots/*.json با اعتبارسنجی.

const LEVELS_PATH: String = "res://data/bots/levels.json"
const PERSONALITIES_PATH: String = "res://data/bots/personalities.json"
const DECKS_PATH: String = "res://data/bots/decks.json"
const BRACKETS_PATH: String = "res://data/bots/brackets.json"
const MIN_TIER: int = 1
const MAX_TIER: int = 5

var levels: Array[Dictionary] = []
var personalities: Array[Dictionary] = []
var decks: Array[Dictionary] = []
var tier_elo: Dictionary = {}
var brackets: Array[Dictionary] = []
var db: ContentDb
var errors: Array[String] = []


## همه‌ی فایل‌ها را می‌خواند؛ خطاها در errors (و برگشتی) جمع می‌شوند.
func load_all(content: ContentDb, levels_path: String = LEVELS_PATH, personalities_path: String = PERSONALITIES_PATH, decks_path: String = DECKS_PATH) -> Array[String]:
	errors.clear()
	db = content
	brackets = _read_list(BRACKETS_PATH, "brackets")
	levels = _read_list(levels_path, "levels")
	personalities = _read_list(personalities_path, "personalities")
	var deck_file: Dictionary = _read_json(decks_path)
	decks = _read_list(decks_path, "decks")
	tier_elo = deck_file.get("tier_elo", {})
	_validate(content)
	return errors


## پروفایل سطح level با شخصیت personality_id؛ null اگر وجود نداشته باشند.
func profile(level: int, personality_id: String = "balanced") -> BotProfile:
	var lv: Dictionary = _find(levels, "level", level)
	var pe: Dictionary = _find(personalities, "id", personality_id)
	if lv.is_empty() or pe.is_empty():
		return null
	return BotProfile.from_dict(lv, pe)


## بات خبره‌ی سطح level.
func make_bot(level: int, personality_id: String, seed_value: int) -> ExpertBot:
	var p: BotProfile = profile(level, personality_id)
	return null if p == null else ExpertBot.new(p, seed_value)


## یکی از دسته‌های درجه‌ی tier (با rng قطعی)؛ فهرست خالی اگر دسته‌ای نباشد.
func pick_deck(tier: int, rng: Pcg32) -> Array[String]:
	var ids: Array[String] = []
	for d: Dictionary in decks:
		if int(d["tier"]) == tier:
			ids.append(String(d["id"]))
	var out: Array[String] = []
	if ids.is_empty():
		return out
	return deck_cards(ids[rng.range_int(0, ids.size() - 1)])


func deck_cards(deck_id: String) -> Array[String]:
	var out: Array[String] = []
	for c: Variant in _find(decks, "id", deck_id).get("cards", []):
		out.append(String(c))
	return out


## ردیف تجربه‌ی بازیکنی با matches_played بازی: آخرین ردیف با min_matches ≤ آن.
func bracket_for(matches_played: int) -> Dictionary:
	var out: Dictionary = {}
	for b: Dictionary in brackets:
		if int(b["min_matches"]) <= matches_played:
			out = b
	return out


## دسته‌ی درجه‌ی tier که فقط از کارت‌های owned ساخته شده: دسته‌ی با بیشترین هم‌پوشانی (تساوی با rng)،
## هر کارت ناموجود با نزدیک‌ترین کارت owned جایگزین می‌شود (هم‌دوره، نزدیک‌ترین هزینه، نزدیک‌ترین قدرت، شناسه). خالی اگر owned کم باشد.
func deck_for(tier: int, owned: Array[String], rng: Pcg32) -> Array[String]:
	var out: Array[String] = []
	if owned.size() < MatchConfig.DECK_SIZE:
		return out
	var pool: Array[Dictionary] = []
	for d: Dictionary in decks:
		if int(d["tier"]) == tier:
			pool.append(d)
	if pool.is_empty():
		pool = decks
	var best: int = -1
	var tied: Array[Dictionary] = []
	for d: Dictionary in pool:
		var overlap: int = 0
		for c: Variant in d["cards"]:
			if owned.has(String(c)):
				overlap += 1
		if overlap > best:
			best = overlap
			tied = [d]
		elif overlap == best:
			tied.append(d)
	var chosen: Dictionary = tied[rng.range_int(0, tied.size() - 1)]
	var missing: Array[String] = []
	for c: Variant in chosen["cards"]:
		if owned.has(String(c)):
			out.append(String(c))
		else:
			missing.append(String(c))
	var order: Array[String] = []
	for c: Variant in chosen["cards"]:
		order.append(String(c))
	for id: String in missing:
		var pick: String = _closest(id, owned, out)
		out.append(pick)
		order[order.find(id)] = pick
	return order


func _closest(id: String, owned: Array[String], taken: Array[String]) -> String:
	var want: CardDef = db.cards[id]
	var best: String = ""
	var best_key: Array[int] = []
	var sorted_owned: Array[String] = owned.duplicate()
	sorted_owned.sort()
	for o: String in sorted_owned:
		if taken.has(o):
			continue
		var c: CardDef = db.cards[o]
		var key: Array[int] = [0 if c.era == want.era else 1, absi(c.cost - want.cost), absi(c.power - want.power)]
		if best.is_empty() or key < best_key:
			best = o
			best_key = key
	return best


## فرمانده‌ی باز شده تا خان max_khan، انتخاب با rng.
func commander_for(max_khan: int, rng: Pcg32) -> String:
	return _unlocked(Unlocks.COMMANDERS, max_khan, rng)


func letter_for(max_khan: int, rng: Pcg32) -> String:
	return _unlocked(Unlocks.LETTERS, max_khan, rng)


static func _unlocked(table: Array, max_khan: int, rng: Pcg32) -> String:
	var ids: Array[String] = []
	for row: Array in table:
		if int(row[1]) <= max_khan:
			ids.append(String(row[0]))
	return ids[rng.range_int(0, ids.size() - 1)]


func tier_elo_of(tier: int) -> int:
	return int(tier_elo.get(str(tier), 0))


func _validate(content: ContentDb) -> void:
	var seen_levels: Dictionary = {}
	for lv: Dictionary in levels:
		for e: String in BotProfile.validate_level(lv):
			errors.append("level %s: %s" % [lv.get("level"), e])
		seen_levels[int(lv.get("level", 0))] = true
	for n: int in range(1, BotProfile.MAX_LEVEL + 1):
		if not seen_levels.has(n):
			errors.append("level %d تعریف نشده" % n)
	if personalities.size() < 4:
		errors.append("حداقل ۴ شخصیت لازم است")
	for pe: Dictionary in personalities:
		for e: String in BotProfile.validate_personality(pe):
			errors.append("personality %s: %s" % [pe.get("id"), e])
	_validate_decks(content)


func _validate_decks(content: ContentDb) -> void:
	var ids: Dictionary = {}
	var tiers: Dictionary = {}
	for d: Dictionary in decks:
		var id: String = String(d.get("id", ""))
		if id.is_empty() or ids.has(id):
			errors.append("deck id خالی یا تکراری: «%s»" % id)
		ids[id] = true
		var tier: int = int(d.get("tier", 0))
		if tier < MIN_TIER or tier > MAX_TIER:
			errors.append("deck %s: tier نامعتبر" % id)
		tiers[tier] = true
		if String(d.get("style", "")).is_empty():
			errors.append("deck %s: style خالی" % id)
		var cards: Array = d.get("cards", [])
		if cards.size() != MatchConfig.DECK_SIZE:
			errors.append("deck %s: باید %d کارت باشد" % [id, MatchConfig.DECK_SIZE])
		var seen: Dictionary = {}
		for c: Variant in cards:
			if not c is String or not content.cards.has(c):
				errors.append("deck %s: کارت ناشناخته «%s»" % [id, c])
			elif seen.has(c):
				errors.append("deck %s: کارت تکراری «%s»" % [id, c])
			seen[c] = true
	if decks.size() < 10:
		errors.append("حداقل ۱۰ دسته لازم است")
	for t: int in range(MIN_TIER, MAX_TIER + 1):
		if not tiers.has(t):
			errors.append("برای tier %d دسته‌ای نیست" % t)


func _read_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		errors.append("%s: JSON نامعتبر یا خالی" % path)
		return {}
	return parsed


func _read_list(path: String, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Variant in _read_json(path).get(key, []):
		if e is Dictionary:
			out.append(e)
	return out


static func _find(list: Array[Dictionary], key: String, value: Variant) -> Dictionary:
	for e: Dictionary in list:
		if e.get(key) == value or (value is int and e.get(key) is float and int(e[key]) == value):
			return e
	return {}
