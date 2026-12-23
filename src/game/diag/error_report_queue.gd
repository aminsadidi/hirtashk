class_name ErrorReportQueue
extends RefCounted
## صف گزارش خطا روی گوشی (user://error_report.json): حداکثر ۲۰ مورد یکتا با شمارش تکرار. فقط وقتی بازیکن در تنظیمات
## «ارسال گزارش خطا» را روشن کرده باشد، OnlineClient آن را هنگام اتصال به سرور می‌فرستد.

const DEFAULT_PATH: String = "user://error_report.json"

var items: Array = []


static func load_from(path: String = DEFAULT_PATH) -> ErrorReportQueue:
	var q: ErrorReportQueue = ErrorReportQueue.new()
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Array:
			for it: Variant in data:
				if it is Dictionary and (it as Dictionary).get("msg") is String and (it as Dictionary).get("where") is String:
					q.merge([it])
	return q


## موارد تازه را اضافه می‌کند (همان msg و where فقط count را بالا می‌برد).
func merge(more: Array) -> void:
	for it: Variant in more:
		if not it is Dictionary:
			continue
		var d: Dictionary = it
		var msg: String = str(d.get("msg", "")).left(ErrorLog.MAX_TEXT)
		var where: String = str(d.get("where", "")).left(ErrorLog.MAX_TEXT)
		var count: int = clampi(int(d.get("count", 1)) if (d.get("count") is int or d.get("count") is float) else 1, 1, 9999)
		var found: bool = false
		for e: Dictionary in items:
			if e["msg"] == msg and e["where"] == where:
				e["count"] = mini(int(e["count"]) + count, 9999)
				found = true
				break
		if not found and items.size() < ErrorLog.MAX_ITEMS:
			items.append({"msg": msg, "where": where, "count": count})


func save_to(path: String = DEFAULT_PATH) -> Error:
	if items.is_empty():
		return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(items))
	return OK


## پیام report پروتکل (docs/online-protocol.md).
func to_message() -> Dictionary:
	var msg: Dictionary = {"t": "report", "items": items.duplicate(true)}
	msg.merge(phone())
	return msg


## نسخه‌ی بازی و مدل گوشی؛ هیچ شناسه‌ای نیست.
static func phone() -> Dictionary:
	return {"version": str(ProjectSettings.get_setting("application/config/version", "")), "os": ("%s %s" % [OS.get_name(), OS.get_version()]).left(32), "model": OS.get_model_name().left(48)}


## خطای کد خود بازی یا بسته شدن ناگهانی (نه هشدارهای ریز موتور) که ارزش پرسیدن از بازیکن را دارد.
func serious() -> bool:
	return items.any(func(it: Dictionary) -> bool: return String(it["where"]).begins_with("res://"))
