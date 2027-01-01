extends SceneTree
## تکه‌های دانلودی نقاشی را می‌سازد: godot --headless --path . -s tools/art_packs/build.gd -- OUT_DIR
## روی نسخه‌ای از پروژه که tools/compress_textures.sh و import دیده است (tools/art_packs/build.sh).
## نام هر تکه از محتوایش می‌آید، پس فایل‌های قدیمی روی سرور برای نسخه‌های قدیمی بازی می‌مانند.

const LIST: String = "res://tools/art_packs/packs.json"


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var all: Array[String] = _sources("res://assets/art")
	var taken: Dictionary = {}
	var parts: Array[Dictionary] = []
	var packed: Dictionary = {} # مسیر ← اثر انگشت نقاشی اصلی؛ تست با آن می‌فهمد تکه‌ها کهنه شده‌اند
	for group: Dictionary in plan["groups"]:
		var bundles: Dictionary = {} # پس‌زمینه و پهلوانِ یک کارت همیشه با هم می‌آیند
		for path: String in all:
			var short: String = path.trim_prefix("res://")
			if taken.has(path) or plan["keep"].has(short) or not group["files"].any(func(p: String) -> bool: return short.match(p)):
				continue
			taken[path] = true
			packed[short] = FileAccess.get_md5(path)
			var stem: String = path.get_basename().trim_suffix("_bg").trim_suffix("_fg").trim_suffix("_back").trim_suffix("_front")
			bundles.get_or_add(stem, []).append(path)
		var now: Array[String] = []
		var size: int = 0
		for stem: String in bundles:
			for path: String in bundles[stem]:
				now.append(path)
				size += FileAccess.open(_texture_of(path), FileAccess.READ).get_length()
			if size >= int(plan["part_bytes"]):
				parts.append(_write(out, group["name"], parts.size(), now))
				now = []
				size = 0
		if not now.is_empty():
			parts.append(_write(out, group["name"], parts.size(), now))
	var file: FileAccess = FileAccess.open(out.path_join("art_packs.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"parts": parts, "files": packed}, "\t") + "\n")
	file.close()
	var sum: int = 0
	for part: Dictionary in parts:
		sum += int(part["bytes"])
	print("art_packs: %d files, %d parts, %d bytes" % [packed.size(), parts.size(), sum])
	quit()


func _write(out: String, group: String, index: int, files: Array[String]) -> Dictionary:
	var temp: String = out.path_join("new.pck")
	var packer: PCKPacker = PCKPacker.new()
	packer.pck_start(temp)
	for path: String in files:
		packer.add_file(path + ".import", path + ".import")
		packer.add_file(_texture_of(path), _texture_of(path))
	packer.flush()
	var sha: String = FileAccess.get_sha256(temp)
	var name: String = "%02d-%s-%s.pck" % [index + 1, group, sha.left(12)]
	DirAccess.rename_absolute(temp, out.path_join(name))
	return {"file": name, "bytes": FileAccess.open(out.path_join(name), FileAccess.READ).get_length(), "sha": sha, "probe": files[0]}


func _texture_of(path: String) -> String:
	var remap: ConfigFile = ConfigFile.new()
	remap.load(path + ".import")
	return remap.get_value("remap", "path")


func _sources(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in ["webp", "jpg", "png"]:
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_sources(dir.path_join(sub)))
	out.sort()
	return out
