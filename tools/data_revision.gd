extends SceneTree
## شماره‌ی داده‌ی بازی (data/revision.json). پس از هر تغییر در data/ یک بار اجرا شود؛ شماره را یکی بالا می‌برد:
##   godot --headless --path . -s res://tools/data_revision.gd
## سرور همین شماره را اعلام می‌کند و بازی‌های قدیمی‌تر داده‌ی تازه را دانلود می‌کنند (docs/content.md).


func _initialize() -> void:
	var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentFiles.REVISION_PATH)) if FileAccess.file_exists(ContentFiles.REVISION_PATH) else {"rev": 0, "sha": ""}
	var sha: String = data_sha()
	if now["sha"] != sha:
		now = {"rev": int(now["rev"]) + 1, "sha": sha}
		var file: FileAccess = FileAccess.open(ContentFiles.REVISION_PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(now, "", false) + "\n")
	print("data revision %d" % int(now["rev"]))
	quit()


static func data_sha() -> String:
	var lines: String = ""
	for path: String in _files("res://data"):
		if path != ContentFiles.REVISION_PATH:
			lines += path + " " + FileAccess.get_sha256(path) + "\n"
	return lines.sha256_text()


static func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	out.sort()
	return out
