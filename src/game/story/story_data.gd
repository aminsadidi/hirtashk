class_name StoryData
extends RefCounted
## بارگذاری و اعتبارسنجی فصل داستان از JSON؛ خطاها پیام خوانا هستند و کرش نمی‌کنند.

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


## مسیر فایل فصل‌ها به ترتیب، از data/story/chapters.json.
static func chapter_paths() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS)) if FileAccess.file_exists(CHAPTERS) else null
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
		db = ContentDb.new()
		db.load_all()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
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
		story.errors.append_array(_check_khan(i + 1, k, db))
		story.khans.append(k)
	return story


static func _check_khan(n: int, k: Dictionary, db: ContentDb) -> Array[String]:
	var errs: Array[String] = []
	var tag: String = "خوان %d" % n
	for key: String in TEXT_KEYS:
		if str(k.get(key, "")).is_empty():
			errs.append("%s: فیلد %s خالی است" % [tag, key])
	if not BOTS.has(str(k.get("bot", ""))):
		errs.append("%s: بات نامعتبر" % tag)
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


## بات خوان n (۱ تا ۷)؛ بذر برای بات تصادفی.
func make_bot(n: int, seed_value: int) -> Bot:
	if str(khans[n - 1]["bot"]) == "random":
		return RandomBot.new(seed_value)
	if str(khans[n - 1]["bot"]) == "hard":
		return HardBot.new(seed_value)
	return GreedyBot.new()


## تیکه‌ی حریف خوان n برای key = start / losing / winning؛ "" اگر نباشد.
func taunt(n: int, key: String) -> String:
	var t: Variant = khans[n - 1].get("taunts")
	return str((t as Dictionary).get(key, "")) if t is Dictionary else ""


## خوان کلِ n (۱ تا ۷ در فصل ۱، ۸ تا ۱۴ در فصل ۲، ۱۵ تا ۲۱ در فصل ۳) باز است اگر بازیکن تا خوان قبلی رسیده باشد.
static func is_unlocked(n: int, save: SaveData) -> bool:
	return n >= 1 and n <= save.story_khan + 1
