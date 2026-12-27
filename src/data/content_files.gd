class_name ContentFiles
extends RefCounted
## فایل‌های داده‌ی بازی: یا همان‌ها که با بازی نصب شده‌اند (res://data) یا بسته‌ی تازه‌تری که از سرور رسیده است.
## بسته فقط داده است (JSON و تصویر)، هیچ‌وقت کد؛ تا هش و محتوایش درست نباشد نصب نمی‌شود و بسته‌ی خراب کنار می‌رود.
## شکل بسته: {"format": 1, "rev": عدد, "files": {"data/cards/x.json": متن}, "art": {"assets/art/cards/x_fg.webp": base64}}

enum Result { OK, BROKEN, NEEDS_APP }

const FORMAT: int = 1
const REVISION_PATH: String = "res://data/revision.json"
const ROOT: String = "res://"
const ART_EXTENSIONS: Array[String] = ["webp", "jpg", "png"]

## تست‌ها مسیر خودشان را می‌دهند.
static var store_path: String = "user://content_pack.txt"
static var _loaded: bool = false
static var _rev: int = 0
static var _files: Dictionary = {}
static var _art: Dictionary = {}
static var _textures: Dictionary = {}


## شماره‌ی داده‌ای که با خود بازی نصب شده است.
static func builtin_rev() -> int:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REVISION_PATH))
	return int(Lenient.int_or((parsed as Dictionary).get("rev"), 0)) if parsed is Dictionary else 0


## شماره‌ی داده‌ای که همین حالا به کار می‌رود.
static func rev() -> int:
	_ensure()
	return maxi(_rev, builtin_rev())


static func exists(path: String) -> bool:
	_ensure()
	return _files.has(_key(path)) or FileAccess.file_exists(path)


static func read(path: String) -> String:
	_ensure()
	return _files[_key(path)] if _files.has(_key(path)) else FileAccess.get_file_as_string(path)


## نام فایل‌های یک پوشه، مرتب. اگر بسته این پوشه را دارد فقط فایل‌های بسته (کارت حذف‌شده برنمی‌گردد).
static func list(dir_path: String) -> Array[String]:
	_ensure()
	var out: Array[String] = []
	var prefix: String = _key(dir_path).trim_suffix("/") + "/"
	for key: String in _files:
		if key.begins_with(prefix) and not key.trim_prefix(prefix).contains("/"):
			out.append(key.trim_prefix(prefix))
	if out.is_empty() and DirAccess.dir_exists_absolute(dir_path):
		out.assign(DirAccess.get_files_at(dir_path))
	out.sort()
	return out


static func has_art(path: String) -> bool:
	_ensure()
	return _art.has(_key(path)) or ResourceLoader.exists(path)


## این تصویر از بسته‌ی دانلودی است، نه از خود بازی؟
static func has_own(path: String) -> bool:
	_ensure()
	return _art.has(_key(path))


static func texture(path: String) -> Texture2D:
	_ensure()
	var key: String = _key(path)
	if not _art.has(key):
		return load(path) as Texture2D
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(_image(key, _art[key]))
	return _textures[key]


## بسته‌ی رسیده را می‌سنجد و اگر سالم و تازه‌تر بود همان لحظه به کار می‌گیرد و نگه می‌دارد.
static func install(text: String, sha256: String) -> Result:
	_ensure()
	if text.sha256_text() != sha256:
		return Result.BROKEN
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return Result.BROKEN
	var pack: Dictionary = parsed
	if Lenient.int_or(pack.get("format"), 0) != FORMAT:
		return Result.NEEDS_APP
	if not _well_formed(pack):
		return Result.BROKEN
	var before: Array = [_rev, _files, _art]
	_use(pack)
	if not _playable(): # قانونی دارد که این نسخه‌ی بازی نمی‌شناسد
		_rev = before[0]
		_files = before[1]
		_art = before[2]
		_forget_cached()
		return Result.NEEDS_APP
	var file: FileAccess = FileAccess.open(store_path, FileAccess.WRITE)
	if file != null:
		file.store_string(sha256 + "\n" + text)
	return Result.OK


## به داده‌ی خود بازی برمی‌گردد.
static func reset() -> void:
	_loaded = false
	_rev = 0
	_files = {}
	_art = {}
	_forget_cached()


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(store_path):
		return
	var raw: String = FileAccess.get_file_as_string(store_path)
	var cut: int = raw.find("\n")
	var text: String = raw.substr(cut + 1)
	var parsed: Variant = JSON.parse_string(text) if cut > 0 and text.sha256_text() == raw.left(cut) else null
	if parsed is Dictionary and _well_formed(parsed) and Lenient.int_or((parsed as Dictionary).get("format"), 0) == FORMAT \
			and int((parsed as Dictionary)["rev"]) > builtin_rev():
		_use(parsed)
	else: # خراب، یا بازی به‌روز شده و داده‌ی خودش تازه‌تر است
		DirAccess.remove_absolute(store_path)


static func _use(pack: Dictionary) -> void:
	_rev = int(pack["rev"])
	_files = pack["files"]
	_art = pack.get("art", {})
	_forget_cached()


static func _forget_cached() -> void:
	_textures = {}
	ContentDb.forget_shared()


static func _well_formed(pack: Dictionary) -> bool:
	if not pack.get("files") is Dictionary or not pack.get("art", {}) is Dictionary or Lenient.int_or(pack.get("rev"), 0) <= 0:
		return false
	for key: Variant in pack["files"]:
		var text: Variant = pack["files"][key]
		if not key is String or not (key as String).begins_with("data/") or not (key as String).ends_with(".json") \
				or not text is String or JSON.parse_string(text) == null:
			return false
	for key: Variant in pack.get("art", {}):
		if not key is String or not (key as String).begins_with("assets/art/") or not (key as String).get_extension() in ART_EXTENSIONS \
				or not pack["art"][key] is String or _image(key, pack["art"][key]) == null:
			return false
	return true


## همه‌ی کارت‌ها، سنگرها، فرمان‌ها و ربات‌ها با قانون‌های همین نسخه خوانده شوند.
static func _playable() -> bool:
	var db: ContentDb = ContentDb.new()
	return db.load_all().is_empty()


static func _image(key: String, base64: String) -> Image:
	var bytes: PackedByteArray = Marshalls.base64_to_raw(base64)
	var image: Image = Image.new()
	var failed: Error = ERR_INVALID_DATA
	match key.get_extension():
		"webp":
			failed = image.load_webp_from_buffer(bytes)
		"jpg":
			failed = image.load_jpg_from_buffer(bytes)
		"png":
			failed = image.load_png_from_buffer(bytes)
	if failed != OK:
		return null
	image.generate_mipmaps()
	return image


static func _key(path: String) -> String:
	return path.trim_prefix(ROOT)
