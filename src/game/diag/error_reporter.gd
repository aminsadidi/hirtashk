extends Node
## بارگذاری خودکار «ErrorReporter»: ErrorLog را به موتور وصل می‌کند و هر چند ثانیه خطاهای تازه را در صف روی گوشی می‌نویسد.
## فرستادن با OnlineClient است و فقط وقتی بازیکن اجازه داده باشد (SettingsStore.error_reports).

const FLUSH_SECONDS: float = 5.0

var error_log: ErrorLog = ErrorLog.new()
var queue_path: String = ErrorReportQueue.DEFAULT_PATH
var _since: float = 0.0


func _ready() -> void:
	OS.add_logger(error_log)


func _exit_tree() -> void:
	flush()
	OS.remove_logger(error_log)


func _process(delta: float) -> void:
	_since += delta
	if _since >= FLUSH_SECONDS:
		_since = 0.0
		flush()


## خطاهای جمع‌شده را به فایل صف اضافه می‌کند (رشته‌ی اصلی).
func flush() -> void:
	var fresh: Array = error_log.take()
	if fresh.is_empty():
		return
	var q: ErrorReportQueue = ErrorReportQueue.load_from(queue_path)
	q.merge(fresh)
	q.save_to(queue_path)
