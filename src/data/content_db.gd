class_name ContentDb
extends RefCounted
## بارگذاری و اعتبارسنجی داده‌ی بازی (کارت، سنگر، فرمانده) از JSON.
## خطاها به‌صورت پیام خوانا در errors جمع می‌شوند؛ هیچ‌وقت کرش نمی‌کند.

const CARDS_DIR: String = "res://data/cards"
const LOCATIONS_DIR: String = "res://data/locations"
const COMMANDERS_DIR: String = "res://data/commanders"
const LETTERS_DIR: String = "res://data/letters"
const TRIGGERS: Array[String] = ["on_reveal", "ongoing", "bond"]
const LOCATION_TRIGGERS: Array[String] = ["ongoing", "on_reveal", "end_of_turn"]
const ID_PATTERN: String = "^[a-z][a-z0-9_]*$"

var cards: Dictionary = {}       # id -> CardDef
var locations: Dictionary = {}   # id -> LocationDef
var commanders: Dictionary = {}  # id -> CommanderDef
var letters: Dictionary = {}     # id -> LetterDef
var errors: Array[String] = []


static var _shared: ContentDb


## یک نسخه‌ی خوانده‌شده برای همه‌ی بازی؛ با رسیدن داده‌ی تازه از نو خوانده می‌شود.
static func shared() -> ContentDb:
	if _shared == null:
		var db: ContentDb = ContentDb.new()
		db.load_all() # نخستین خواندن شاید بسته‌ی داده را هم فعال کند، پس تا پایانش جایی ثبت نمی‌شود
		_shared = db
	return _shared


static func forget_shared() -> void:
	_shared = null


## همه‌ی داده را بارگذاری می‌کند و فهرست خطاها را برمی‌گرداند (خالی = سالم).
func load_all(cards_dir: String = CARDS_DIR, locations_dir: String = LOCATIONS_DIR, commanders_dir: String = COMMANDERS_DIR, letters_dir: String = LETTERS_DIR) -> Array[String]:
	cards.clear()
	locations.clear()
	commanders.clear()
	letters.clear()
	errors.clear()
	for entry: Dictionary in _read_dir(cards_dir):
		_add_card(entry)
	for entry: Dictionary in _read_dir(locations_dir):
		_add_location(entry)
	for entry: Dictionary in _read_dir(commanders_dir):
		_add_commander(entry)
	for entry: Dictionary in _read_dir(letters_dir):
		_add_letter(entry)
	return errors


func _read_dir(dir_path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files: Array[String] = ContentFiles.list(dir_path)
	if files.is_empty():
		errors.append("%s: پوشه خالی است یا وجود ندارد" % dir_path)
		return out
	for f: String in files:
		if not f.ends_with(".json"):
			continue
		var path: String = dir_path.path_join(f)
		var text: String = ContentFiles.read(path)
		if text.is_empty():
			errors.append("%s: فایل خوانده نشد" % path)
			continue
		var json: JSON = JSON.new()
		if json.parse(text) != OK or not json.data is Dictionary:
			errors.append("%s: JSON نامعتبر یا غیر از شیء" % path)
			continue
		var d: Dictionary = normalize(json.data)
		d["_file"] = path
		out.append(d)
	return out


## JSON.parse همه‌ی اعداد را float می‌کند؛ اعداد صحیح را (تو در تو) به int برمی‌گرداند.
static func normalize(v: Variant) -> Variant:
	if v is float and float(v) == floorf(float(v)) and absf(float(v)) < 9.0e15:
		return int(v)
	if v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(normalize(x))
		return a
	if v is Dictionary:
		var d: Dictionary = {}
		for k: Variant in v:
			d[k] = normalize(v[k])
		return d
	return v


func _add_card(d: Dictionary) -> void:
	var errs: Array[String] = validate_card(d)
	if _check_dup(errs, d, cards):
		return
	if errs.is_empty():
		cards[d["id"]] = CardDef.from_dict(d)
	errors.append_array(_prefix(errs, d))


func _add_location(d: Dictionary) -> void:
	var errs: Array[String] = validate_location(d)
	if _check_dup(errs, d, locations):
		return
	if errs.is_empty():
		locations[d["id"]] = LocationDef.from_dict(d)
	errors.append_array(_prefix(errs, d))


func _add_commander(d: Dictionary) -> void:
	var errs: Array[String] = validate_commander(d)
	if _check_dup(errs, d, commanders):
		return
	if errs.is_empty():
		commanders[d["id"]] = CommanderDef.from_dict(d)
	errors.append_array(_prefix(errs, d))


func _add_letter(d: Dictionary) -> void:
	var errs: Array[String] = validate_commander(d)
	if _check_dup(errs, d, letters):
		return
	if errs.is_empty():
		letters[d["id"]] = LetterDef.from_dict(d)
	errors.append_array(_prefix(errs, d))


## اگر id تکراری باشد خطا را ثبت می‌کند و true برمی‌گرداند.
func _check_dup(errs: Array[String], d: Dictionary, table: Dictionary) -> bool:
	if errs.is_empty() and table.has(d["id"]):
		errors.append("%s: id تکراری «%s»" % [d.get("_file", "?"), d["id"]])
		return true
	return false


func _prefix(errs: Array[String], d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for e: String in errs:
		out.append("%s: %s" % [d.get("_file", "?"), e])
	return out


static func validate_card(d: Dictionary) -> Array[String]:
	var e: Array[String] = []
	_req_id(d, e)
	_req_str(d, "name_fa", e)
	_req_enum(d, "kind", CardDef.KINDS, e)
	_req_enum(d, "rarity", CardDef.RARITIES, e)
	_req_enum(d, "era", CardDef.ERAS, e)
	_req_int(d, "cost", 0, 6, e)
	_req_int(d, "power", 0, 99, e)
	if d.get("kind") == "hero" and d.get("rarity") in ["common", "rare"]:
		e.append("قهرمان باید rarity از نوع epic یا legendary باشد")
	if d.get("kind") == "soldier" and d.get("rarity") in ["epic", "legendary"]:
		e.append("سرباز باید rarity از نوع common یا rare باشد")
	if not d.has("abilities") or not d["abilities"] is Array:
		e.append("فیلد abilities (آرایه) لازم است")
	else:
		for a: Variant in d["abilities"]:
			if not a is Dictionary:
				e.append("هر ability باید شیء باشد")
				continue
			var ab: Dictionary = a
			_req_enum(ab, "trigger", TRIGGERS, e)
			_validate_effect(ab, e)
	return e


static func validate_location(d: Dictionary) -> Array[String]:
	var e: Array[String] = []
	_req_id(d, e)
	_req_str(d, "name_fa", e)
	_req_int(d, "slots", 1, 8, e)
	if d.has("story_only") and not d["story_only"] is bool:
		e.append("فیلد story_only باید بولی باشد")
	if not d.has("rule") or not d["rule"] is Dictionary:
		e.append("فیلد rule (شیء) لازم است")
	else:
		var rule: Dictionary = d["rule"]
		if rule.has("trigger"):
			_req_enum(rule, "trigger", LOCATION_TRIGGERS, e)
		_validate_effect(rule, e)
	return e


static func validate_commander(d: Dictionary) -> Array[String]:
	var e: Array[String] = []
	_req_id(d, e)
	_req_str(d, "name_fa", e)
	if not d.has("farman") or not d["farman"] is Dictionary:
		e.append("فیلد farman (شیء) لازم است")
	else:
		_validate_effect(d["farman"], e)
	return e


## effect غیرخالی؛ target (اگر هست) رشته؛ amount (اگر هست) عدد صحیح.
static func _validate_effect(ab: Dictionary, e: Array[String]) -> void:
	_req_str(ab, "effect", e)
	if ab.has("target") and not ab["target"] is String:
		e.append("فیلد target باید رشته باشد")
	if ab.has("amount") and not ab["amount"] is int:
		e.append("فیلد amount باید عدد صحیح باشد")


static func _req_id(d: Dictionary, e: Array[String]) -> void:
	if not d.has("id") or not d["id"] is String:
		e.append("فیلد id (رشته) لازم است")
		return
	var re: RegEx = RegEx.create_from_string(ID_PATTERN)
	if re.search(d["id"]) == null:
		e.append("id «%s» باید snake_case انگلیسی کوچک باشد" % d["id"])


static func _req_str(d: Dictionary, key: String, e: Array[String]) -> void:
	if not d.has(key) or not d[key] is String or (d[key] as String).is_empty():
		e.append("فیلد %s (رشته‌ی غیرخالی) لازم است" % key)


static func _req_enum(d: Dictionary, key: String, allowed: Array[String], e: Array[String]) -> void:
	if not d.has(key):
		e.append("فیلد %s لازم است" % key)
	elif not d[key] is String or not allowed.has(d[key]):
		e.append("مقدار %s نامعتبر است: «%s» (مجاز: %s)" % [key, d[key], ", ".join(allowed)])


static func _req_int(d: Dictionary, key: String, lo: int, hi: int, e: Array[String]) -> void:
	if not d.has(key):
		e.append("فیلد %s لازم است" % key)
		return
	var v: Variant = d[key]
	# JSON.parse_string همه‌ی اعداد را float برمی‌گرداند؛ فقط مقدار صحیح مجاز است.
	var is_whole: bool = v is int or (v is float and float(v) == floorf(float(v)))
	if not is_whole:
		e.append("فیلد %s باید عدد صحیح باشد" % key)
	elif int(v) < lo or int(v) > hi:
		e.append("فیلد %s باید بین %d و %d باشد (الان %d)" % [key, lo, hi, int(v)])
