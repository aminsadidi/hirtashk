class_name RunMark
extends RefCounted
## «بازی ناگهان بسته شد» را پیدا می‌کند: تا بازی جلوی چشم بازیکن است یک فایل کوچک با نام صفحه روی گوشی هست و با رفتن به
## پس‌زمینه یا بستن معمولی پاک می‌شود. اگر هنگام باز شدن بازی هنوز آنجا باشد، دفعه‌ی قبل درست بسته نشده است.

const DEFAULT_PATH: String = "user://running"
const CLOSED: String = "closed unexpectedly"

var path: String = DEFAULT_PATH
var _scene: String = ""


## مورد گزارش برای اجرای قبلی؛ خالی یعنی درست بسته شده بود.
func take_crash() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var scene: String = FileAccess.get_file_as_string(path).left(ErrorLog.MAX_TEXT)
	clear()
	return {"msg": CLOSED, "where": scene if scene.begins_with("res://") else "res://", "count": 1}


## فقط با عوض شدن صفحه روی گوشی می‌نویسد.
func at(scene: String) -> void:
	if scene.is_empty() or scene == _scene:
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(scene)
		_scene = scene


func clear() -> void:
	_scene = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
