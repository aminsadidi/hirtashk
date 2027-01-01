class_name ArtPacks
extends RefCounted
## نقاشی‌هایی که با فایل نصب نمی‌آیند و بعداً دانلود می‌شوند: قصه‌ها، فصل‌های بعدی، جشن‌ها و نقاشی کارت‌های ارتقایافته.
## هر تکه یک فایل pck است (tools/art_packs) با همان مسیرهای res://، پس وقتی سوار شد load همان نقاشی را پیدا می‌کند.
## هش هر تکه درون خود بازی است: فایلی که با آن نخواند هیچ‌وقت سوار نمی‌شود، و تکه‌ها هرگز جای فایل‌های خود بازی را نمی‌گیرند.
## بی‌آن‌ها هم بازی کامل کار می‌کند و texture نقاشی ساده‌تری می‌دهد.

const DEFAULT_MANIFEST: String = "res://assets/art_packs.json"
const DEFAULT_DIR: String = "user://art/"
## منظره‌ی بی‌آدم به‌جای نقاشی قصه‌ای که هنوز نیامده.
const SCENERY: String = "res://assets/art/locations/damavand.jpg"
const MEGABYTE: float = 1000000.0

## تست‌ها مسیر خودشان را می‌دهند.
static var manifest: String = DEFAULT_MANIFEST
static var dir: String = DEFAULT_DIR
static var _parts: Array[Dictionary] = []
static var _read: bool = false


## همه‌ی تکه‌ها به ترتیب دانلود: [{"file", "bytes", "sha", "probe"}]؛ probe یکی از نقاشی‌های همان تکه است.
static func parts() -> Array[Dictionary]:
	if not _read:
		_read = true
		_parts = []
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest)) if FileAccess.file_exists(manifest) else null
		if parsed is Dictionary and (parsed as Dictionary).get("parts") is Array:
			for part: Variant in parsed["parts"]:
				if part is Dictionary:
					_parts.append(part)
	return _parts


static func forget() -> void:
	_read = false


static func has(part: Dictionary) -> bool:
	return ResourceLoader.exists(part["probe"])


static func missing() -> Array[Dictionary]:
	return parts().filter(func(p: Dictionary) -> bool: return not has(p))


static func bytes_of(list: Array[Dictionary]) -> int:
	var sum: int = 0
	for part: Dictionary in list:
		sum += int(part["bytes"])
	return sum


## اندازه به مگابایت، رو به بالا.
static func megabytes(bytes: int) -> int:
	return ceili(bytes / MEGABYTE)


## آغاز بازی: تکه‌های سالمِ روی گوشی سوار می‌شوند و فایل‌های نسخه‌های قبلی پاک.
static func mount_all() -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var known: Dictionary = {}
	for part: Dictionary in parts():
		known[part["file"]] = part
	for file: String in DirAccess.get_files_at(dir):
		if not known.has(file) or _size(dir + file) != int(known[file]["bytes"]):
			DirAccess.remove_absolute(dir + file)
		elif not has(known[file]):
			ProjectSettings.load_resource_pack(dir + file, false)


## فایل رسیده سنجیده، نگه‌داشته و سوار می‌شود. false = خراب بود و پاک شد.
static func take(part: Dictionary, file: String) -> bool:
	if _size(file) != int(part["bytes"]) or FileAccess.get_sha256(file) != part["sha"]:
		DirAccess.remove_absolute(file)
		return false
	var home: String = dir + String(part["file"])
	return DirAccess.rename_absolute(file, home) == OK and ProjectSettings.load_resource_pack(home, false) and has(part)


## نقاشی این مسیر، یا نزدیک‌ترین نقاشی‌ای که بازی دارد. null فقط برای لایه‌های پوستر مناسبت.
static func texture(path: String) -> Texture2D:
	var found: String = path if ResourceLoader.exists(path) else stand_in(path)
	return load(found) as Texture2D if found != "" else null


static func stand_in(path: String) -> String:
	if path.contains("/occasion/"):
		return ""
	if path.contains("/cards/"):
		for tier: int in [4, 3, 2]:
			var mark: String = "_t%d_" % tier
			if path.contains(mark):
				var lower: String = path.replace(mark, "_" if tier == 2 else "_t%d_" % (tier - 1))
				return lower if ResourceLoader.exists(lower) else stand_in(lower)
		return ""
	return SCENERY


static func _size(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
