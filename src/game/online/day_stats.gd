class_name DayStats
extends RefCounted
## شمارش‌های بی‌نام یک روز (چند نبرد، چند بسته...) تا صاحب بازی بداند کجای بازی خوب است و کجا نه. هیچ نام، شناسه یا مشخصات گوشی در آن نیست.
## روز بعد همراه درخواست خبر (GameNews) می‌رود؛ با کلید «آمار بی‌نام» در تنظیمات بسته می‌شود.

const DEFAULT_PATH: String = "user://day_stats.json"
const IDLE_MSEC: int = 10 * 60 * 1000
const KEYS: Array[String] = ["battles", "wins", "story", "online", "puzzles", "chests", "shop", "buys", "minutes", "lost_lives", "falls", "boons", "codes"]

static var path: String = DEFAULT_PATH
static var _data: Dictionary = {}
static var _loaded: String = ""
static var _last_msec: int = 0
static var _spare_msec: int = 0


static func _load() -> Dictionary:
	if _loaded != path:
		_loaded = path
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_data = raw if raw is Dictionary else {}
	return _data


static func forget() -> void:
	_loaded = ""


static func _store() -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_data))


## یک چیز دیگر شمرده شد. فاصله از شمارش قبلی (تا ده دقیقه) زمان بازی حساب می‌شود.
static func add(key: String, n: int = 1, now: int = -1) -> void:
	assert(KEYS.has(key))
	var d: Dictionary = _load()
	var day: int = DayClock.day_of(now if now >= 0 else GameClock.now())
	if not d.has("first"):
		d["first"] = day
	if Lenient.int_or(d.get("day"), -1) != day:
		if d.get("n") is Dictionary and not (d["n"] as Dictionary).is_empty(): # روز تمام‌شده منتظر فرستادن می‌ماند
			d["old"] = {"day": d["day"], "n": d["n"]}
		d["day"] = day
		d["n"] = {}
	var counts: Dictionary = d["n"] if d.get("n") is Dictionary else {}
	counts[key] = Lenient.int_or(counts.get(key), 0) + n
	var msec: int = Time.get_ticks_msec()
	_spare_msec += clampi(msec - _last_msec, 0, IDLE_MSEC)
	_last_msec = msec
	if _spare_msec >= 60000:
		counts["minutes"] = Lenient.int_or(counts.get("minutes"), 0) + _spare_msec / 60000
		_spare_msec %= 60000
	d["n"] = counts
	_store()


## امروز هنوز چیزی فرستاده نشده؟
static func ready(now: int) -> bool:
	return Lenient.int_or(_load().get("sent"), -1) != DayClock.day_of(now)


## بسته‌ی یک بار در روز؛ {} اگر امروز رفته است.
static func parcel(now: int) -> Dictionary:
	var d: Dictionary = _load()
	var day: int = DayClock.day_of(now)
	if not d.has("first"):
		d["first"] = day
		_store()
	if not ready(now) or Lenient.int_or(d["first"], day) == day: # روز اول چیزی نمی‌رود، تا بازیکن فرصت دیدن کلیدش را داشته باشد
		return {}
	var counts: Dictionary = {}
	var old: Variant = d.get("old")
	if Lenient.int_or(d.get("day"), day) != day and d.get("n") is Dictionary:
		counts = d["n"]
	elif old is Dictionary and old.get("n") is Dictionary:
		counts = old["n"]
	return {"v": GameNews.version(), "age": maxi(0, day - Lenient.int_or(d["first"], day)), "khan": SaveStore.load_from(StoryRun.save_path).story_khan, "n": counts}


static func sent(now: int) -> void:
	var d: Dictionary = _load()
	var day: int = DayClock.day_of(now)
	d["sent"] = day
	d.erase("old")
	if Lenient.int_or(d.get("day"), day) != day:
		d.erase("n")
		d.erase("day")
	_store()
