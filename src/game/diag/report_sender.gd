class_name ReportSender
extends Node
## گزارش‌های مانده در صف را می‌فرستد، حتی اگر بازیکن هیچ‌وقت آنلاین بازی نکند. فقط با اجازه‌ی بازیکن (SettingsStore.error_reports).
## خود فرستادن در OnlineClient است و با welcome انجام می‌شود.

## کمی صبر، تا اگر CloudSave همان وقت وصل شد گزارش با همان برود و دو بار فرستاده نشود.
const WAIT_SECONDS: float = 10.0
const EVERY_MSEC: int = 5 * 60 * 1000
const GIVE_UP_SECONDS: float = 15.0

static var _last_try: int = -EVERY_MSEC

var client: OnlineClient


static func due(settings: SettingsStore, queue: ErrorReportQueue) -> bool:
	return settings.error_reports and not queue.items.is_empty()


## تا وقتی host (خانه) باز است.
static func watch(host: Node, settings_path: String) -> void:
	var timer: Timer = Timer.new()
	timer.name = "ReportTimer"
	timer.wait_time = WAIT_SECONDS
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var now: int = Time.get_ticks_msec()
		if OnlineClient.server_url().is_empty() or now - _last_try < EVERY_MSEC:
			return
		if due(SettingsStore.load_from(settings_path), ErrorReportQueue.load_from()):
			_last_try = now
			host.add_child(ReportSender.new()))
	host.add_child(timer)


func _ready() -> void:
	if client == null:
		client = OnlineClient.new()
	if client.get_parent() == null:
		add_child(client)
	client.report_sent.connect(queue_free)
	client.error_received.connect(func(_code: String, _text: String) -> void: queue_free())
	client.connection_failed.connect(queue_free)
	client.connection_lost.connect(queue_free)
	get_tree().create_timer(GIVE_UP_SECONDS).timeout.connect(queue_free)
	client.connect_to_server()


func _exit_tree() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()
