extends Node
## بارگذاری خودکار «ErrorReporter»: ErrorLog را به موتور وصل می‌کند و هر چند ثانیه خطاهای تازه را در صف روی گوشی می‌نویسد.
## فرستادن با OnlineClient است و فقط وقتی بازیکن اجازه داده باشد (SettingsStore.error_reports).

const FLUSH_SECONDS: float = 5.0

var error_log: ErrorLog = ErrorLog.new()
var queue_path: String = ErrorReportQueue.DEFAULT_PATH
var _since: float = 0.0
var _away: bool = false # بازی در پس‌زمینه است
var run_mark: RunMark = RunMark.new()
## تست‌ها و ابزارهای بی‌صفحه نشانه نمی‌گذارند.
var marking: bool = DisplayServer.get_name() != "headless"


func _ready() -> void:
	OS.add_logger(error_log)
	if marking:
		var crash: Dictionary = run_mark.take_crash()
		if not crash.is_empty():
			error_log.add(crash["msg"], crash["where"])
			flush()


func _notification(what: int) -> void:
	if not marking:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			_away = true
			run_mark.clear() # گوشی بازی پس‌زمینه را بی‌خبر می‌بندد؛ این خطا نیست
		NOTIFICATION_APPLICATION_RESUMED:
			_away = false
			_mark()


func _mark() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null:
		run_mark.at(scene.scene_file_path)


func _exit_tree() -> void:
	WsTransport.shutdown() # این گره فقط هنگام بسته شدن بازی می‌رود
	if marking:
		run_mark.clear()
	flush()
	OS.remove_logger(error_log)


func _process(delta: float) -> void:
	_since += delta
	if _since >= FLUSH_SECONDS:
		_since = 0.0
		flush()
		if marking and not _away:
			_mark()


## خطاهای جمع‌شده را به فایل صف اضافه می‌کند (رشته‌ی اصلی).
func flush() -> void:
	var fresh: Array = error_log.take()
	if fresh.is_empty():
		return
	var q: ErrorReportQueue = ErrorReportQueue.load_from(queue_path)
	q.merge(fresh)
	q.save_to(queue_path)
