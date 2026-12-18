class_name SaveStore
extends RefCounted
## Reads and writes SaveData as JSON in user://. Keeps a ".bak" of the previous save
## and falls back to it (then to defaults) when the main file is unusable.

const DEFAULT_PATH: String = "user://save.json"


## Atomic write: temp file, previous save moved to ".bak", temp renamed into place.
## Refuses (ERR_LOCKED, file untouched) when the file on disk was written by a NEWER game version,
## and rotates to ".bak" only a main file that is itself readable, so a good ".bak" is never replaced by junk.
static func save(data: SaveData, path: String = DEFAULT_PATH) -> Error:
	if is_newer_version(path):
		return ERR_LOCKED
	var tmp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data.to_dict()))
	var write_err: Error = file.get_error()
	file.close()
	if write_err != OK:
		return write_err
	if not migrate(_read_dict(path)).is_empty():
		var bak_err: Error = DirAccess.copy_absolute(path, path + ".bak")
		if bak_err != OK:
			return bak_err
	return DirAccess.rename_absolute(tmp, path)


## Never fails: main file, then ".bak", then defaults. A main file from a newer game version
## is left alone (unreadable here, so the ".bak" or defaults are used in memory; save() refuses to overwrite it).
static func load_from(path: String = DEFAULT_PATH) -> SaveData:
	for candidate: String in [path, path + ".bak"]:
		var data: SaveData = load_file(candidate)
		if data != null:
			return data
	return SaveData.new()


## One file only (no fallback); null when missing, unreadable or from a newer version.
static func load_file(path: String) -> SaveData:
	var d: Dictionary = migrate(_read_dict(path))
	return SaveData.from_dict(d) if not d.is_empty() else null


## True when the file parses and its version is above SaveData.VERSION.
static func is_newer_version(path: String) -> bool:
	var version: Variant = _read_dict(path).get("version", 0)
	if version is float and version == floorf(version):
		version = int(version)
	return version is int and version > SaveData.VERSION


## Upgrades an old save dictionary to SaveData.VERSION. Returns {} when unreadable
## (empty, or written by a newer game version).
## To add a step: bump SaveData.VERSION and add before the final check
## `if version == 1: <change d>; version = 2`.
static func migrate(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var version: Variant = d.get("version", 0)
	if version is float and version == floorf(version):
		version = int(version)
	if not version is int or version < 0 or version > SaveData.VERSION:
		return {}
	var out: Dictionary = d.duplicate()
	if version == 0:
		version = 1
	if version == 1:  # v2: profile و deck اضافه شد؛ نبودنشان در from_dict پیش‌فرض می‌گیرد
		version = 2
	if version == 2:  # v3: login_day و login_streak اضافه شد؛ نبودنشان در from_dict پیش‌فرض می‌گیرد
		version = 3
	out["version"] = version
	return out


static func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	if json.data is Dictionary:
		return json.data
	return {}
