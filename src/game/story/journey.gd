class_name Journey
extends RefCounted
## «هفت‌خان»: هر فصلِ داستان یک سفر است. بازیکن چند جان دارد، پس از هر خوان یکی از سه توشه را برمی‌دارد که تا پایان همان
## فصل با اوست، هر خوان قانون خودش را دارد، و با تمام شدن جان‌ها به آخرین منزل‌گاه (نه اول فصل) برمی‌گردد.
## هر برگشت یک توشه‌ی تازه و یک جان بیشتر می‌دهد تا هیچ‌کس گیر نکند؛ جان خریدنی نیست.
## story_khan (بهترین پیشرفت، پایه‌ی باز شدن‌ها) هیچ‌وقت کم نمی‌شود؛ عقب‌نشینی در journey["back"] است.
## همه‌ی عددها و متن‌ها در data/story/journey.json.

const PATH: String = "res://data/story/journey.json"
const JOIN: String = "join:"
const MIGHT: String = "might:"
## بازیکنی که پیش از این نسخه وسط فصلی بوده، حداکثر این تعداد توشه برای خوان‌های رفته می‌گیرد.
const CATCH_UP: int = 3

static var _data: Dictionary = {}
static var _rev: int = -1


static func data() -> Dictionary:
	if _data.is_empty() or _rev != ContentFiles.rev(): # بسته‌ی داده‌ی تازه رسیده باشد از نو خوانده می‌شود
		_rev = ContentFiles.rev()
		var parsed: Variant = JSON.parse_string(ContentFiles.read(PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## فهرست خطاهای فایل؛ خالی = معتبر (در تست سنجیده می‌شود).
static func check(d: Dictionary, db: ContentDb) -> Array[String]:
	var errs: Array[String] = []
	for n: int in range(1, SaveData.MAX_KHAN + 1):
		var r: Variant = (d.get("rules", {}) as Dictionary).get(str(n))
		if not r is Dictionary or str((r as Dictionary).get("text_fa", "")).is_empty() or str((r as Dictionary).get("short_fa", "")).is_empty():
			errs.append("خوان %d: قانون ندارد" % n)
			continue
		for o: Dictionary in r["ops"]:
			errs.append_array(KhanRules.check(o, db))
	for t: Dictionary in d.get("talismans", []):
		for o: Dictionary in t["ops"]:
			errs.append_array(KhanRules.check(o, db))
	for pool: Array in d.get("companions", []):
		for id: Variant in pool:
			if not db.cards.has(str(id)):
				errs.append("همراه ناشناخته «%s»" % str(id))
	return errs


## خوانی که نوبتش است (بدون دورِ زرین).
static func front(save: SaveData) -> int:
	return save.story_khan - back(save) + 1


static func back(save: SaveData) -> int:
	return clampi(Lenient.int_or(save.journey.get("back"), 0), 0, save.story_khan % StoryData.KHAN_COUNT)


## سفر فقط در داستانِ تمام‌نشده جریان دارد؛ دورِ زرین و خوان‌های گذشته بی‌جان و بی‌توشه‌اند.
static func on_road(save: SaveData, khan: int) -> bool:
	return save.story_khan < SaveData.MAX_KHAN and khan == front(save)


## حالت سفرِ فصل جاری؛ با رسیدن به فصل تازه (یا اولین بار) از نو ساخته می‌شود.
static func state(save: SaveData) -> Dictionary:
	var chapter: int = StoryData.chapter_of(save.story_khan + 1)
	var j: Dictionary = save.journey
	if j.get("boons") is Array and Lenient.int_or(j.get("chapter"), -1) == chapter:
		return j
	var gone: int = save.story_khan - chapter * StoryData.KHAN_COUNT
	save.journey = {"chapter": chapter, "lives": full_lives(chapter, 0), "back": 0, "falls": 0, "boons": [], "offer": [],
		"owed": mini(gone, CATCH_UP), "feather": true, "open": 0, "pardon": true}
	return save.journey


static func full_lives(chapter: int, falls: int) -> int:
	var by_chapter: Array = data().get("lives", [5])
	return mini(int(by_chapter[mini(chapter, by_chapter.size() - 1)]) + falls, int(data().get("max_lives", 8)))


## از دومین برگشت به منزل در یک فصل، هر برگشت حریف‌های راه را یک پله نرم‌تر می‌کند (تا سه پله)؛ هیچ‌کس پشت یک فصل نمی‌ماند.
static func mercy(save: SaveData, khan: int) -> int:
	return clampi(Lenient.int_or(state(save).get("falls"), 0) - 1, 0, 3) if on_road(save, khan) else 0


static func lives(save: SaveData) -> int:
	return maxi(0, Lenient.int_or(state(save).get("lives"), 1))


static func boons(save: SaveData) -> Array:
	return state(save)["boons"]


## منزل‌گاه‌ها: خوان‌هایی (۱ تا ۷) که پس از تمام شدن جان‌ها از یکی‌شان دوباره شروع می‌شود.
static func is_rest(local: int) -> bool:
	return (data().get("rests", [1]) as Array).any(func(r: Variant) -> bool: return int(r) == local)


## آخرین منزل‌گاه پیش از (یا خودِ) این خوان؛ شماره‌ی کل.
static func rest_before(khan: int) -> int:
	var local: int = StoryData.local_khan(khan)
	var best: int = 1
	for r: Variant in data().get("rests", [1]):
		if int(r) <= local:
			best = maxi(best, int(r))
	return khan - local + best


static func rule(khan: int) -> Dictionary:
	var r: Variant = (data().get("rules", {}) as Dictionary).get(str(khan))
	return r if r is Dictionary else {}


static func talisman(id: String) -> Dictionary:
	for t: Dictionary in data().get("talismans", []):
		if t["id"] == id:
			return t
	return {}


## همه‌ی اثرهای این نبرد: قانون خوان (منهای آنچه طلسم‌ها دور می‌کنند) و توشه‌های بازیکن اگر خوان روی راه است.
static func ops_for(save: SaveData, khan: int) -> Array:
	var foe_ops: Array = rule(khan).get("ops", [])
	if not on_road(save, khan):
		return foe_ops.duplicate()
	var mine: Array = []
	var shields: Array = []
	for id: Variant in boons(save):
		var t: Dictionary = talisman(str(id))
		shields.append_array(t.get("shields", []))
		mine.append_array(t.get("ops", _card_ops(str(id))))
	return KhanRules.shielded(foe_ops, shields) + mine


static func _card_ops(id: String) -> Array:
	if id.begins_with(JOIN):
		return [{"op": "join", "who": "me", "card": id.trim_prefix(JOIN), "n": int(data().get("join", 1)), "at": 1}]
	if id.begins_with(MIGHT):
		return [{"op": "power", "who": "me", "card": id.trim_prefix(MIGHT), "n": int(data().get("might", 3))}]
	return []


## کارتِ یک توشه (همراه یا نیرو)؛ "" برای طلسم.
static func card_of(id: String) -> String:
	return id.get_slice(":", 1) if id.contains(":") else ""


# --- توشه -------------------------------------------------------------------

## سه توشه‌ای که حالا باید یکی‌شان انتخاب شود؛ [] اگر چیزی طلب نیست. پیشنهاد در ذخیره می‌ماند تا با بستن بازی عوض نشود.
static func offer(save: SaveData) -> Array:
	var j: Dictionary = state(save)
	if Lenient.int_or(j.get("owed"), 0) <= 0:
		return []
	if (j["boons"] as Array).size() >= int(data().get("max_boons", 9)):
		j["owed"] = 0
		return []
	if not j.get("offer") is Array or (j["offer"] as Array).is_empty():
		j["offer"] = _deal(save, j)
	return j["offer"]


static func take(save: SaveData, id: String) -> bool:
	if not offer(save).has(id):
		return false
	var j: Dictionary = state(save)
	(j["boons"] as Array).append(id)
	j["offer"] = []
	j["owed"] = maxi(0, int(j["owed"]) - 1)
	j["lives"] = mini(int(j["lives"]) + int(talisman(id).get("lives", 0)), int(data().get("max_lives", 8)))
	DayStats.add("boons")
	return true


## یکی از هر نوع: همراه، نیرو، طلسم؛ هیچ توشه‌ای دو بار نمی‌آید.
static func _deal(save: SaveData, j: Dictionary) -> Array:
	var have: Array = j["boons"]
	var rng: Pcg32 = Pcg32.new(save.story_khan * 7919 + have.size() * 131 + int(j["falls"]) * 17 + save.wins)
	var out: Array = []
	var friends: Array[String] = []
	for id: Variant in (data()["companions"] as Array)[mini(int(j["chapter"]), (data()["companions"] as Array).size() - 1)]:
		if not save.deck.has(str(id)) and not have.has(JOIN + str(id)):
			friends.append(JOIN + str(id))
	if friends.is_empty():
		var ids: Array = PlayerData.content().cards.keys()
		ids.sort()
		for id: Variant in ids:
			if not save.deck.has(str(id)) and not have.has(JOIN + str(id)):
				friends.append(JOIN + str(id))
	if not friends.is_empty():
		out.append(friends[rng.range_int(0, friends.size() - 1)])
	var mights: Array[String] = []
	for id: String in save.deck:
		if not have.has(MIGHT + id):
			mights.append(MIGHT + id)
	if not mights.is_empty():
		out.append(mights[rng.range_int(0, mights.size() - 1)])
	var charms: Array[String] = []
	for t: Dictionary in data()["talismans"]:
		if not have.has(t["id"]) and _useful(save, t):
			charms.append(str(t["id"]))
	rng.shuffle(charms)
	while out.size() < 3 and not charms.is_empty():
		out.append(charms.pop_back())
	return out


## طلسمی که با این دسته هیچ کاری نمی‌کند (مثلاً «مُهرِ شاهان» بی‌هیچ شاهی) پیشنهاد نمی‌شود.
static func _useful(save: SaveData, t: Dictionary) -> bool:
	for o: Dictionary in t["ops"]:
		if o["op"] != "power" or o.get("who", "me") != "me":
			continue
		var hits: int = 0
		for id: String in save.deck:
			var def: CardDef = PlayerData.content().cards.get(id) as CardDef
			if def != null and (not o.has("era") or o["era"] == def.era) and def.cost >= int(o.get("min_cost", 0)) and def.cost <= int(o.get("max_cost", 99)):
				hits += 1
		if hits < 2:
			return false
	return true


# --- نتیجه‌ی نبرد ------------------------------------------------------------

## خوانِ روی راه کامل شد. بهترین پیشرفت را StoryRun بالا می‌برد؛ اینجا فقط راه: رسیدن به منزل جان‌ها را پر می‌کند و خوانِ
## تازه (نه تکرارِ پس از برگشت) یک توشه طلب دارد.
static func khan_won(save: SaveData, khan: int, first_time: bool) -> void:
	var j: Dictionary = state(save)
	if not first_time:
		j["back"] = maxi(0, back(save) - 1)
	elif StoryData.local_khan(khan) < StoryData.KHAN_COUNT:
		j["owed"] = Lenient.int_or(j.get("owed"), 0) + 1
	if StoryData.local_khan(khan) < StoryData.KHAN_COUNT and is_rest(StoryData.local_khan(khan) + 1):
		j["lives"] = maxi(lives(save), full_lives(int(j["chapter"]), int(j["falls"])))
		j["feather"] = true
		j["pardon"] = true


## یک باخت روی راه. "feather" = پر سیمرغ جان را نگه داشت، "life" = یک جان رفت، "fall" = جان‌ها تمام شد و به منزل برگشت.
static func lost(save: SaveData, khan: int) -> String:
	var j: Dictionary = state(save)
	if j.get("feather") == true and (j["boons"] as Array).any(func(id: Variant) -> bool: return talisman(str(id)).get("guard_life") == true):
		j["feather"] = false
		return "feather"
	j["lives"] = lives(save) - 1
	if int(j["lives"]) > 0:
		return "life"
	j["falls"] = Lenient.int_or(j.get("falls"), 0) + 1
	j["lives"] = full_lives(int(j["chapter"]), int(j["falls"]))
	j["back"] = save.story_khan + 1 - rest_before(khan)
	j["owed"] = Lenient.int_or(j.get("owed"), 0) + 1
	j["feather"] = true
	j["pardon"] = true
	save.story_stage = 0
	return "fall"


## پیش از نبرد: نبردی که وسطش بازی بسته شود یک بار میان دو منزل بخشیده می‌شود و پس از آن باخت است.
static func open_battle(save: SaveData, khan: int) -> void:
	state(save)["open"] = khan


static func close_battle(save: SaveData) -> void:
	state(save)["open"] = 0


## نبردِ نیمه‌کاره‌ی دفعه‌ی پیش را حساب می‌کند: "" = نبود، "pardon" = بخشیده شد، وگرنه همان نتیجه‌ی lost.
static func settle_open(save: SaveData) -> String:
	var j: Dictionary = state(save)
	var khan: int = Lenient.int_or(j.get("open"), 0)
	j["open"] = 0
	if khan <= 0 or not on_road(save, khan):
		return ""
	if j.get("pardon") == true:
		j["pardon"] = false
		return "pardon"
	save.losses += 1
	return lost(save, khan)
