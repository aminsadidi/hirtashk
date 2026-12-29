class_name GameNews
extends Node
## خبرهای صاحب بازی: نسخه‌ی تازه‌ی مایکت، پیام، و بخش‌هایی که از دور خاموش شده‌اند. روزی یک بار از https://<سرور>/news می‌آید و روی گوشی
## می‌ماند. همان درخواست، اگر بازیکن بازش گذاشته باشد، شمارش‌های بی‌نام دیروز (DayStats) را هم می‌برد.
## سرور قدیمی یا بی‌اینترنت: هیچ چیز عوض نمی‌شود و بازی مثل همیشه کار می‌کند.

const DEFAULT_PATH: String = "user://news.json"
const TIMEOUT: float = 12.0
const MAX_BYTES: int = 16 * 1024
## شش ساعت؛ برای بازیکنی که آمار را بسته و فقط می‌خواند.
const EVERY_SECONDS: int = 6 * 3600
const PACKAGE: String = "ir.hirtashk.game"
const MAX_GIFTS: int = 10
const MAX_GIFT_COINS: int = 20000
const MAX_GIFT_GEMS: int = 1000

## تست‌ها مسیر خودشان را می‌دهند.
static var path: String = DEFAULT_PATH
static var _cache: Dictionary = {}
static var _cached_path: String = ""

signal arrived


## تکه‌های نگه‌داشته: {"latest","min","note":{id,title,text},"off":[],"at","seen_note","seen_version","gifts":[],"got":[]}
static func data() -> Dictionary:
	if _cached_path != path:
		_cached_path = path
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_cache = raw if raw is Dictionary else {}
	return _cache


static func forget() -> void:
	_cached_path = ""


static func store() -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data()))


static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", ""))


## ۱- قدیمی‌تر، ۰ برابر، ۱ تازه‌تر؛ متن خراب = برابر (هیچ‌کس به خاطر خبر خراب از بازی نمی‌ماند).
static func compare(a: String, b: String) -> int:
	if not is_version(a) or not is_version(b):
		return 0
	var x: PackedStringArray = a.split(".")
	var y: PackedStringArray = b.split(".")
	for i: int in 3:
		if int(x[i]) != int(y[i]):
			return -1 if int(x[i]) < int(y[i]) else 1
	return 0


static func is_version(text: String) -> bool:
	var parts: PackedStringArray = text.split(".")
	return parts.size() == 3 and Array(parts).all(func(p: String) -> bool: return p.is_valid_int() and p.length() <= 3 and not p.begins_with("-"))


static func update_ready() -> bool:
	return compare(version(), str(data().get("latest", ""))) < 0


## نسخه برای بازی آنلاین قدیمی است (داستان و بقیه‌ی بازی همیشه باز می‌ماند).
static func too_old_online() -> bool:
	return update_ready() and compare(version(), str(data().get("min", ""))) < 0


## بخش id از دور خاموش شده؟ (online، shop، event، cloud، codes)
static func is_off(id: String) -> bool:
	var off: Variant = data().get("off")
	return off is Array and (off as Array).has(id)


## کلید پیامی که جلوی بازی آنلاین را می‌گیرد؛ "" = باز است.
static func online_block() -> String:
	if is_off("online"):
		return "NEWS_ONLINE_CLOSED"
	return "MM_ERR_VERSION" if too_old_online() else ""


## پیام ندیده: {id, title, text}؛ خالی = چیزی نیست.
static func fresh_note() -> Dictionary:
	var note: Variant = data().get("note")
	if not note is Dictionary or str(note.get("id", "")) == str(data().get("seen_note", "")):
		return {}
	return note


## هر نسخه‌ی تازه یک بار گفته می‌شود.
static func fresh_update() -> bool:
	return update_ready() and str(data().get("seen_version", "")) != str(data()["latest"])


static func mark(key: String, value: String) -> void:
	data()[key] = value
	store()


static func open_store_page() -> void:
	OS.shell_open("myket://details?id=" + PACKAGE)


static func open_store_comments() -> void:
	OS.shell_open("myket://comment?id=" + PACKAGE)


# --- هدیه‌ی پشتیبانی ----------------------------------------------------------

## هدیه‌هایی که سرور فرستاده نگه داشته می‌شوند تا خانه با کارت خودش بدهد؛ شناسه‌های رسیده برمی‌گردد (برای gift_got).
static func keep_gifts(list: Variant) -> Array[String]:
	var ids: Array[String] = []
	if not list is Array:
		return ids
	var waiting: Array = _array("gifts")
	var got: Array = _array("got")
	for g: Variant in (list as Array).slice(0, MAX_GIFTS):
		if not g is Dictionary or str(g.get("id", "")).is_empty():
			continue
		var id: String = str(g["id"]).left(24)
		ids.append(id)
		if got.has(id):
			continue
		got.append(id)
		waiting.append({"id": id, "coins": clampi(Lenient.int_or(g.get("coins"), 0), 0, MAX_GIFT_COINS),
			"gems": clampi(Lenient.int_or(g.get("gems"), 0), 0, MAX_GIFT_GEMS), "note": str(g.get("note", "")).left(120)})
	data()["gifts"] = waiting
	data()["got"] = got.slice(-50)
	store()
	return ids


static func next_gift() -> Dictionary:
	var waiting: Array = _array("gifts")
	return waiting[0] if not waiting.is_empty() and waiting[0] is Dictionary else {}


## هدیه را به بازیکن می‌دهد؛ فقط وقتی ذخیره شد از صف برمی‌دارد.
static func pay_gift(save_path: String, gift: Dictionary) -> void:
	var save: SaveData = PlayerData.load(save_path)
	save.player.collection.coins += Lenient.int_or(gift.get("coins"), 0)
	save.player.gems += Lenient.int_or(gift.get("gems"), 0)
	if PlayerData.save(save, save_path) != OK:
		return
	data()["gifts"] = _array("gifts").filter(func(g: Variant) -> bool: return g is Dictionary and g["id"] != gift["id"])
	store()


# --- حدس رمز ------------------------------------------------------------------

## سرور می‌گوید در یک روز چند رمز غلط روی این حساب زده شده؛ at نام همان روز است تا هر بار فقط یک بار گفته شود.
static func keep_guesses(msg: Dictionary) -> void:
	var at: int = Lenient.int_or(msg.get("at"), 0)
	var n: int = Lenient.int_or(msg.get("n"), 0)
	if at > 0 and n > 0 and at != Lenient.int_or(data().get("guess_seen"), 0):
		data()["guess"] = {"n": mini(n, 999), "at": at}
		store()


## شمار رمزهای غلطی که هنوز به بازیکن گفته نشده؛ ۰ = هیچ.
static func fresh_guesses() -> int:
	var g: Variant = data().get("guess")
	return Lenient.int_or(g.get("n"), 0) if g is Dictionary else 0


static func guesses_told() -> void:
	var g: Variant = data().get("guess")
	if g is Dictionary:
		data()["guess_seen"] = g.get("at")
		data().erase("guess")
		store()


static func _array(key: String) -> Array:
	var v: Variant = data().get(key)
	return v if v is Array else []


# --- درخواست ----------------------------------------------------------------

static func address(server_url: String) -> String:
	var base: String = server_url.trim_suffix("/").trim_suffix("/ws")
	return base.replace("wss://", "https://").replace("ws://", "http://") + "/news"


static func due(now: int) -> bool:
	var at: int = Lenient.int_or(data().get("at"), 0)
	return now - at >= EVERY_SECONDS or now < at


## خانه صدا می‌زند؛ حداکثر چند بار در روز و بی‌صدا.
static func watch(host: Node, settings_path: String, now: int) -> GameNews:
	Occasion.closed = is_off("event")
	if OnlineClient.server_url().is_empty() or not (due(now) or DayStats.ready(now) and SettingsStore.load_from(settings_path).share_counts):
		return null
	var news: GameNews = GameNews.new()
	host.add_child(news)
	news._ask(SettingsStore.load_from(settings_path).share_counts, now)
	return news


func _ask(share: bool, now: int) -> void:
	var http: HTTPRequest = HTTPRequest.new()
	http.timeout = TIMEOUT
	http.body_size_limit = MAX_BYTES
	add_child(http)
	var body: Dictionary = DayStats.parcel(now) if share else {}
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray) -> void:
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and take(bytes.get_string_from_utf8(), now):
			if not body.is_empty():
				DayStats.sent(now)
			arrived.emit()
		queue_free())
	var url: String = address(OnlineClient.server_url())
	var error: Error = http.request(url) if body.is_empty() else http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if error != OK:
		queue_free()


## جواب سرور؛ false اگر شکلش درست نیست (چیزی عوض نمی‌شود).
static func take(text: String, now: int) -> bool:
	var raw: Variant = JSON.parse_string(text)
	if not raw is Dictionary or not (raw as Dictionary).has("latest") or not raw.get("off") is Array:
		return false
	var d: Dictionary = data()
	for key: String in ["latest", "min"]:
		d[key] = str(raw.get(key, "")) if is_version(str(raw.get(key, ""))) else ""
	d["off"] = (raw["off"] as Array).filter(func(x: Variant) -> bool: return x is String)
	var note: Variant = raw.get("note")
	d["note"] = {"id": str(note["id"]).left(24), "title": str(note.get("title", "")).left(60), "text": str(note.get("text", "")).left(400)} if note is Dictionary and note.has("id") else null
	d["at"] = now
	Occasion.closed = is_off("event")
	store()
	return true
