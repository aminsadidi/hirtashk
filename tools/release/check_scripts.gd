extends Node
## در موتور نسخه‌ی انتشار اجرا می‌شود (tools/release_check.sh): همه‌ی اسکریپت‌ها و صحنه‌های بازی را بار می‌کند.
## موتور آزمایشی بعضی خطاها را نمی‌بیند (مثلاً free() مستقیم) و همان اسکریپت روی گوشی بی‌صدا از کار می‌افتد.

const ROOTS: Array[String] = ["res://src", "res://scenes"]

var _bad: Array[String] = []
var _count: int = 0


func _ready() -> void:
	for root: String in ROOTS:
		_walk(root)
	for path: String in _bad:
		print("RELEASE_BAD ", path)
	print("RELEASE_CHECK debug=%s files=%d bad=%d" % [OS.is_debug_build(), _count, _bad.size()])
	get_tree().quit(1 if not _bad.is_empty() or _count < 100 or OS.is_debug_build() else 0)


func _walk(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_walk(dir + "/" + sub)
	for file: String in DirAccess.get_files_at(dir):
		var path: String = dir + "/" + file.trim_suffix(".remap")
		if path.ends_with(".gdc"):
			path = path.trim_suffix("c")
		if not (path.ends_with(".gd") or path.ends_with(".tscn")):
			continue
		_count += 1
		var res: Resource = load(path)
		var script: GDScript = res as GDScript
		if res == null or (script != null and not script.can_instantiate() and not script.is_abstract()):
			_bad.append(path)
