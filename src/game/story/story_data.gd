class_name StoryData
extends RefCounted
## بارگذاری و اعتبارسنجی فصل داستان از JSON؛ خطاها پیام خوانا هستند و کرش نمی‌کنند.

## هر خوان چند میدان پشت سر هم دارد؛ آخری حریف اصلی است و پیش از آن همراهانش می‌آیند.
const MAX_STAGES: int = 4
## دورِ زرین (پس از پایان داستان): هر خوان با حریفِ در اوج توان.
const GOLD_LEVEL: int = 10
const GOLD_EDGE: int = 2
const MAX_EDGE: int = 5 # نوبت ۱ همیشه برابر است
const CHAPTERS: String = "res://data/story/chapters.json"
const CHAPTER_1: String = "res://data/story/chapter_1.json"
## تعداد خوان هر فصل؛ story_khan شمارش کل خوان‌های تمام‌شده در همه‌ی فصل‌هاست (فصل ۲ = خوان ۸ تا ۱۴، فصل ۳ = ۱۵ تا ۲۱).
const KHAN_COUNT: int = 7
const BOTS: Array[String] = ["random", "greedy", "hard"]
const TAUNT_KEYS: Array[String] = ["start", "losing", "winning"]
## از این خوان به بعد تیکه‌ی حریف الزامی است.
const FIRST_TAUNT_KHAN: int = 5
const TEXT_KEYS: Array[String] = ["id", "title_fa", "intro_fa", "win_fa"]

var id: String = ""
var title_fa: String = ""
var khans: Array[Dictionary] = []
var errors: Array[String] = []
var _catalog: BotCatalog
var _difficulty: StoryDifficulty


## مسیر فایل فصل‌ها به ترتیب، از data/story/chapters.json.
static func chapter_paths() -> Array[String]:
	var parsed: Variant = JSON.parse_string(ContentFiles.read(CHAPTERS)) if ContentFiles.exists(CHAPTERS) else null
	var paths: Array[String] = []
	if parsed is Dictionary and (parsed as Dictionary).get("chapters") is Array:
		for p: Variant in (parsed as Dictionary)["chapters"]:
			paths.append(str(p))
	return paths


## فصل شماره‌ی index (از ۰)؛ اگر نباشد، فصل خالی با خطا.
static func load_index(index: int, db: ContentDb = null) -> StoryData:
	var paths: Array[String] = chapter_paths()
	if index < 0 or index >= paths.size():
		var story: StoryData = StoryData.new()
		story.errors.append("فصل %d در فهرست فصل‌ها نیست" % (index + 1))
		return story
	return load_chapter(paths[index], db)


## شماره‌ی فصل (از ۰) خوانِ کلِ n (از ۱).
static func chapter_of(khan: int) -> int:
	return int(floorf(float(khan - 1) / KHAN_COUNT))


## شماره‌ی خوان n در فصل خودش (۱ تا ۷).
static func local_khan(khan: int) -> int:
	return (khan - 1) % KHAN_COUNT + 1


## فصل index باز است اگر همه‌ی فصل‌های قبلی تمام شده باشند.
static func chapter_open(index: int, save: SaveData) -> bool:
	return index >= 0 and save.story_khan >= index * KHAN_COUNT


## فصل را می‌خواند و با ContentDb می‌سنجد؛ db خالی یعنی خودش بارگذاری شود.
static func load_chapter(path: String = CHAPTER_1, db: ContentDb = null) -> StoryData:
	var story: StoryData = StoryData.new()
	if db == null:
		db = ContentDb.shared()
	story._catalog = BotCatalog.new()
	story._catalog.load_all(db)
	var parsed: Variant = JSON.parse_string(ContentFiles.read(path)) if ContentFiles.exists(path) else null
	if not parsed is Dictionary:
		story.errors.append("%s: فایل خوانده نشد یا JSON نامعتبر است" % path)
		return story
	var d: Dictionary = parsed
	story.id = str(d.get("id", ""))
	story.title_fa = str(d.get("title_fa", ""))
	var raw: Variant = d.get("khans")
	if not raw is Array or (raw as Array).size() != KHAN_COUNT:
		story.errors.append("%s: باید دقیقاً %d خوان داشته باشد" % [path, KHAN_COUNT])
		return story
	for i: int in (raw as Array).size():
		var k: Variant = (raw as Array)[i]
		if not k is Dictionary:
			story.errors.append("خوان %d: باید شیء باشد" % (i + 1))
			continue
		story.errors.append_array(_check_khan(i + 1, k, db, story._catalog))
		story.khans.append(k)
	return story


static func _check_khan(n: int, k: Dictionary, db: ContentDb, catalog: BotCatalog = null) -> Array[String]:
	var errs: Array[String] = []
	var tag: String = "خوان %d" % n
	for key: String in TEXT_KEYS:
		if str(k.get(key, "")).is_empty():
			errs.append("%s: فیلد %s خالی است" % [tag, key])
	if not BOTS.has(str(k.get("bot", ""))):
		errs.append("%s: بات نامعتبر" % tag)
	errs.append_array(_check_difficulty(tag, k, catalog))
	if not db.commanders.has(str(k.get("commander", ""))):
		errs.append("%s: فرمانده نامعتبر" % tag)
	var deck: Array = k.get("deck", []) if k.get("deck") is Array else []
	if deck.size() != MatchConfig.DECK_SIZE or _unique(deck) != deck.size():
		errs.append("%s: دسته باید ۱۲ کارت متمایز باشد" % tag)
	for c: Variant in deck:
		if not db.cards.has(str(c)):
			errs.append("%s: کارت ناشناس %s" % [tag, str(c)])
	var locs: Array = k.get("locations", []) if k.get("locations") is Array else []
	if locs.size() < MatchConfig.LOCATION_COUNT:
		errs.append("%s: دست‌کم ۳ سنگر لازم است" % tag)
	for l: Variant in locs:
		if not db.locations.has(str(l)):
			errs.append("%s: سنگر ناشناس %s" % [tag, str(l)])
	errs.append_array(_check_taunts(n, k))
	return errs


## level (۱ تا ۱۰) الزامی؛ boss بولین اختیاری؛ personality اختیاری و باید در فهرست شخصیت‌ها باشد.
static func _check_difficulty(tag: String, k: Dictionary, catalog: BotCatalog) -> Array[String]:
	var errs: Array[String] = []
	var lv: Variant = k.get("level")
	if not (lv is int or (lv is float and float(lv) == floorf(lv))) or int(lv) < 1 or int(lv) > BotProfile.MAX_LEVEL:
		errs.append("%s: level باید ۱ تا %d باشد" % [tag, BotProfile.MAX_LEVEL])
	var edge: Variant = k.get("edge", 0)
	if not (edge is int or (edge is float and float(edge) == floorf(edge))) or int(edge) < 0 or int(edge) > MAX_EDGE:
		errs.append("%s: edge باید ۰ تا %d باشد" % [tag, MAX_EDGE])
	var st: Variant = k.get("stages", 1)
	if not (st is int or (st is float and float(st) == floorf(st))) or int(st) < 1 or int(st) > MAX_STAGES:
		errs.append("%s: stages باید ۱ تا %d باشد" % [tag, MAX_STAGES])
	if k.has("boss") and not k["boss"] is bool:
		errs.append("%s: boss باید بولین باشد" % tag)
	if k.has("personality") and catalog != null:
		var found: bool = false
		for pe: Dictionary in catalog.personalities:
			found = found or pe.get("id") == k["personality"]
		if not found:
			errs.append("%s: شخصیت ناشناس" % tag)
	return errs


## taunts اختیاری است (جز خوان ۵ تا ۷)؛ اگر باشد باید هر سه خط پر باشد.
static func _check_taunts(n: int, k: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	if not k.has("taunts"):
		if n >= FIRST_TAUNT_KHAN:
			errs.append("خوان %d: taunts لازم است" % n)
		return errs
	var t: Variant = k["taunts"]
	for key: String in TAUNT_KEYS:
		if not t is Dictionary or str((t as Dictionary).get(key, "")).is_empty():
			errs.append("خوان %d: taunts.%s خالی است" % [n, key])
	return errs


static func _unique(items: Array) -> int:
	var seen: Dictionary = {}
	for x: Variant in items:
		seen[str(x)] = true
	return seen.size()


## سطح پایه‌ی خوان n (۱ تا ۷ در فصل).
func base_level(n: int) -> int:
	return int(khans[n - 1]["level"])


func stages(n: int) -> int:
	return int(khans[n - 1].get("stages", 1))


## حریف میدانِ stage (از ۰) خوان n: میدان آخر خودِ خوان است؛ پیش از آن، همراهان با نیمی از دسته‌ی او و نیمی از دسته‌ی
## خوانی دیگر از همین فصل، و با فرمانده و سنگرهای همان خوان، تا هر میدان نبرد تازه‌ای باشد. {"deck", "commander", "locations"}
func foe(n: int, stage: int) -> Dictionary:
	var own: Dictionary = khans[n - 1]
	if stage >= stages(n) - 1:
		return {"deck": own["deck"], "commander": own["commander"], "locations": own["locations"]}
	var ally: Dictionary = khans[(n + stage) % KHAN_COUNT]
	var deck: Array = []
	for i: int in MatchConfig.DECK_SIZE:
		if (i % 2 == stage) if stage < 2 else i * 2 < MatchConfig.DECK_SIZE: # نیمه‌ی جفت، نیمه‌ی تاق، نیمه‌ی اول
			deck.append(own["deck"][i])
	# اول کارت‌هایی که حریف اصلی ندارد: از دسته‌ی همراه، بعد خوان‌های بعدترِ فصل؛ وگرنه میدان‌ها شبیه هم می‌شدند
	var fresh: Array = []
	for step: int in KHAN_COUNT:
		fresh.append_array(khans[(n + stage + step) % KHAN_COUNT]["deck"])
	for id: Variant in fresh.filter(func(c: Variant) -> bool: return not own["deck"].has(c)) + (own["deck"] as Array):
		if deck.size() < MatchConfig.DECK_SIZE and not deck.has(id):
			deck.append(id)
	return {"deck": deck, "commander": ally["commander"], "locations": ally["locations"]}


func is_boss(n: int) -> bool:
	return khans[n - 1].get("boss", false) == true


## جدول سختی تطبیقی؛ null اگر داده‌ها نامعتبر باشند.
func difficulty() -> StoryDifficulty:
	if _difficulty == null:
		_difficulty = StoryDifficulty.load_default()
	return _difficulty


## سطح این نبرد برای خوان محلی n و خوان کل global_khan، بر پایه‌ی مهارت پنهان ذخیره؛ بدون جدول معتبر همان سطح پایه.
## last = میدان آخر (حریف اصلی)؛ همراهان یک سطح پایین‌ترند.
func level_for(n: int, global_khan: int, save: SaveData, last: bool = true, gold: bool = false) -> int:
	var d: StoryDifficulty = difficulty()
	var base: int = GOLD_LEVEL if gold else (base_level(n) if last else maxi(base_level(n) - 1, 1))
	if not gold:
		base = maxi(base - Journey.mercy(save, global_khan), 1)
	if d == null:
		return base
	return d.level_for(base, is_boss(n) and last, save.story_skill, save.story_streak, int(save.boss_losses.get(str(global_khan), 0)))


## در چند نوبت آخرِ این نبرد حریف یک فر بیشتر دارد (۰ = هیچ)؛ با باخت‌های پیاپی کم می‌شود.
func edge_for(n: int, global_khan: int, save: SaveData, last: bool = true, gold: bool = false) -> int:
	var d: StoryDifficulty = difficulty()
	var base: int = int(khans[n - 1].get("edge", 0)) if last else 0
	if gold:
		base = mini(base + GOLD_EDGE, MAX_EDGE)
	else:
		base = maxi(base - Journey.mercy(save, global_khan), 0)
	if d == null:
		return base
	return d.edge_for(base, is_boss(n), save.story_streak, int(save.boss_losses.get(str(global_khan), 0)))


## شخصیت خوان n: مقدار داده یا انتخاب قطعی با بذر.
func personality_for(n: int, seed_value: int) -> String:
	var fixed: String = str(khans[n - 1].get("personality", ""))
	if not fixed.is_empty():
		return fixed
	return str(_catalog.personalities[Pcg32.new(seed_value).range_int(0, _catalog.personalities.size() - 1)]["id"])


## بات خبره‌ی خوان n با سطح level (۰ = سطح پایه)؛ بذر برای شخصیت و تصمیم‌های بات.
func make_bot(n: int, seed_value: int, level: int = 0) -> Bot:
	return _catalog.make_bot(level if level > 0 else base_level(n), personality_for(n, seed_value), seed_value)


## تیکه‌ی حریف خوان n برای key = start / losing / winning؛ "" اگر نباشد.
func taunt(n: int, key: String) -> String:
	var t: Variant = khans[n - 1].get("taunts")
	return str((t as Dictionary).get(key, "")) if t is Dictionary else ""


## خوان کلِ n (۱ تا ۷ در فصل ۱، ۸ تا ۱۴ در فصل ۲، ۱۵ تا ۲۱ در فصل ۳) باز است اگر بازیکن تا خوان قبلی رسیده باشد.
static func is_unlocked(n: int, save: SaveData) -> bool:
	return n >= 1 and n <= save.story_khan + (1 if Journey.back(save) == 0 else 0) # پس از برگشت به منزل، راهِ رفته دوباره طی می‌شود
