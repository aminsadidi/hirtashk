class_name RunMark
extends RefCounted
## «بازی ناگهان بسته شد» را پیدا می‌کند: تا بازی جلوی چشم بازیکن است یک فایل کوچک با نام صفحه روی گوشی هست و با رفتن به
## پس‌زمینه یا بستن معمولی پاک می‌شود. اگر هنگام باز شدن بازی هنوز آنجا باشد، دفعه‌ی قبل درست بسته نشده است؛
## مگر نشانه از نسخه‌ی دیگری باشد: گوشی هنگام به‌روزرسانی بازی باز را خودش می‌بندد.

const DEFAULT_PATH: String = "user://running"
const CLOSED: String = "closed unexpectedly"

var path: String = DEFAULT_PATH
var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
var _scene: String = ""


## مورد گزارش برای اجرای قبلی؛ خالی یعنی درست بسته شده بود.
func take_crash() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	clear()
	if lines.size() < 2 or lines[1] != version:
		return {}
	var scene: String = lines[0].left(ErrorLog.MAX_TEXT)
	return {"msg": CLOSED, "where": scene if scene.begins_with("res://") else "res://", "count": 1}


## فقط با عوض شدن صفحه روی گوشی می‌نویسد.
func at(scene: String) -> void:
	if scene.is_empty() or scene == _scene:
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(scene + "\n" + version)
		_scene = scene


func clear() -> void:
	_scene = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
