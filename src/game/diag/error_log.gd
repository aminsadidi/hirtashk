class_name ErrorLog
extends Logger
## خطاهای موتور و اسکریپت را (بدون هیچ داده‌ی شخصی) در حافظه جمع می‌کند. Godot این تابع‌ها را از هر رشته‌ای صدا می‌زند،
## پس همه‌چیز پشت Mutex است و اینجا هیچ فایل یا شبکه‌ای لمس نمی‌شود؛ ErrorReporter در رشته‌ی اصلی take() می‌کند.

const MAX_ITEMS: int = 20
const MAX_TEXT: int = 300
## Logger.ErrorType: ERROR=0، WARNING=1، SCRIPT=2، SHADER=3. هشدارها گزارش نمی‌شوند.
const _WARNING: int = 1

var _mutex: Mutex = Mutex.new()
var _items: Dictionary = {} # key -> {msg, where, count}


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == _WARNING:
		return
	var msg: String = (code + (" — " + rationale if not rationale.is_empty() else "")).strip_edges()
	var where: String = "%s:%d %s" % [file, line, function] if file.begins_with("res://") else function
	add(msg, where)


func _log_message(_message: String, _error: bool) -> void:
	pass # print و printerr گزارش نمی‌شوند؛ فقط خطاهای واقعی موتور و اسکریپت


## یک خطا (تکراری‌ها فقط شمرده می‌شوند). بیش از MAX_ITEMS مورد متفاوت نگه داشته نمی‌شود.
func add(msg: String, where: String) -> void:
	var m: String = msg.left(MAX_TEXT)
	var w: String = where.left(MAX_TEXT)
	var key: String = w + "|" + m
	_mutex.lock()
	if _items.has(key):
		_items[key]["count"] = mini(int(_items[key]["count"]) + 1, 9999)
	elif _items.size() < MAX_ITEMS:
		_items[key] = {"msg": m, "where": w, "count": 1}
	_mutex.unlock()


## همه‌ی موارد جمع‌شده را برمی‌گرداند و خالی می‌کند.
func take() -> Array:
	_mutex.lock()
	var out: Array = _items.values().duplicate(true)
	_items.clear()
	_mutex.unlock()
	return out
