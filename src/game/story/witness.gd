class_name Witness
extends RefCounted
## «رمز شاهد»: رمزهای چهارنشانه‌ای که در ویدیوهای بازی پنهان‌اند. هر رمز یک شاهد و قصه‌ی کوتاهش را به دفتر می‌آورد
## و با همه‌ی شاهدها یک پشت کارت ویژه می‌رسد؛ فقط یادگاری است، نه سکه و کارت و نه برتری.
## در بازی فقط درهم‌شده‌ی رمزها هست (data/story/witness.json)؛ شاهدهای تازه با همان فایل از راه داده می‌آیند.
## حالت: missions["witness"] = {"found": [شناسه]}.

const PATH: String = "res://data/story/witness.json"
const KEY: String = "witness"
const LENGTH: int = 4
const MARKS: int = 8
## پس از این تعداد رمز نادرستِ پشت سر هم، کمی صبر؛ هر بار دو برابر تا سقف.
const FREE_TRIES: int = 5
const WAIT_MSEC: int = 20000
const WAIT_MAX: int = 300000

static var _book: Dictionary = {}
static var _wrong: int = 0
static var _open_at: int = 0


static func forget() -> void:
	_book = {}
	_wrong = 0
	_open_at = 0


static func book() -> Dictionary:
	if _book.is_empty():
		var parsed: Variant = JSON.parse_string(ContentFiles.read(PATH))
		_book = parsed if parsed is Dictionary else {}
	return _book


## [{"id", "title", "art", "hash", "pages"}]
static func all() -> Array:
	return book().get("witnesses", [])


static func found(missions: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	var s: Variant = missions.get(KEY)
	if s is Dictionary and s.get("found") is Array:
		for w: Dictionary in all():
			if (s["found"] as Array).has(w["id"]):
				ids.append(w["id"])
	return ids


static func digest(marks: Array[int]) -> String:
	return (String(book().get("salt", "")) + ":" + "".join(marks.map(func(m: int) -> String: return str(m)))).sha256_text()


## میلی‌ثانیه‌ی مانده تا امتحان بعدی؛ ۰ = آزاد. با زمان کارکرد گوشی، نه ساعتش.
static func wait_left(now_msec: int) -> int:
	return maxi(0, _open_at - now_msec)


## {"id"} شاهد تازه، {"id", "again": true} تکراری، {} نادرست یا هنوز وقت صبر.
static func try_code(data: SaveData, marks: Array[int], now_msec: int) -> Dictionary:
	if marks.size() != LENGTH or wait_left(now_msec) > 0:
		return {}
	var hash_now: String = digest(marks)
	for w: Dictionary in all():
		if w["hash"] == hash_now:
			_wrong = 0
			var ids: Array[String] = found(data.missions)
			if ids.has(w["id"]):
				return {"id": w["id"], "again": true}
			ids.append(w["id"])
			data.missions[KEY] = {"found": ids}
			if ids.size() >= all().size():
				Looks.give(data.player, String(book().get("look", "")))
			return {"id": w["id"]}
	_wrong += 1
	if _wrong >= FREE_TRIES:
		_open_at = now_msec + mini(WAIT_MSEC << mini(_wrong - FREE_TRIES, 8), WAIT_MAX)
	return {}


static func index_of(id: String) -> int:
	for i: int in all().size():
		if all()[i]["id"] == id:
			return i
	return -1
