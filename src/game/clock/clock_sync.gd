extends Node
## بارگذاری خودکار «ClockSync»: ساعت واقعی را از سرصفحه‌ی Date یک درخواست کوچک می‌گیرد و به GameClock می‌دهد.
## آدرس اول را خود شبکه‌ی کلادفلر جواب می‌دهد و به کد سرور بازی نمی‌رسد (سهمیه و هزینه‌ی سرور صفر)؛ گوگل پشتیبان است.
## هیچ شناسه‌ای فرستاده نمی‌شود. معمولاً یک بار در هر باز شدن بازی.

signal synced

const URLS: Array[String] = ["https://play.botikamin.ir/cdn-cgi/trace", "https://www.google.com/generate_204"]
const TIMEOUT: float = 8.0
const RETRY_MIN: float = 15.0
const RETRY_MAX: float = 600.0
## در برگشت به بازی فقط اگر از آخرین بار این‌قدر گذشته باشد دوباره می‌پرسد.
const FRESH_SECONDS: int = 21600
const SAVE_SECONDS: float = 300.0
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var _http: HTTPRequest
var _retry: Timer
var _url: int = 0
var _delay: float = RETRY_MIN
var _busy: bool = false
var _synced_at: int = -1


func _ready() -> void:
	if DisplayServer.get_name() == "headless": # تست و ابزارها نه شبکه می‌خواهند و نه فایل ساعت
		return
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT
	_http.request_completed.connect(_on_done)
	add_child(_http)
	_retry = Timer.new()
	_retry.one_shot = true
	_retry.timeout.connect(sync)
	add_child(_retry)
	var keep: Timer = Timer.new()
	keep.wait_time = SAVE_SECONDS
	keep.autostart = true
	keep.timeout.connect(GameClock.save)
	add_child(keep)
	GameClock.save()
	sync()


func _notification(what: int) -> void:
	if _http == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameClock.save()
	elif what == NOTIFICATION_APPLICATION_RESUMED and (_synced_at < 0 or GameClock.uptime() - _synced_at > FRESH_SECONDS):
		_delay = RETRY_MIN
		sync()


func sync() -> void:
	if _busy:
		return
	_busy = _http.request(URLS[_url]) == OK
	if not _busy:
		_again()


func _on_done(result: int, code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	var unix: int = time_from(headers) if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300 else 0
	if unix < GameClock.EARLIEST:
		_again()
		return
	_synced_at = GameClock.uptime()
	_delay = RETRY_MIN
	GameClock.set_true_time(unix)
	PlayerData.fix_future_days(GameClock.now())
	synced.emit()


## آدرس بعدی؛ وقتی همه جواب ندادند کمی صبر و هر بار بیشتر، تا بی‌اینترنتی باتری نخورد.
func _again() -> void:
	_url = (_url + 1) % URLS.size()
	if _url != 0:
		sync.call_deferred()
		return
	_retry.start(_delay)
	_delay = minf(_delay * 2.0, RETRY_MAX)


## «Date: Tue, 22 Dec 2026 08:27:37 GMT» به ثانیه‌ی یونیکس؛ ۰ = نبود یا خراب.
static func time_from(headers: PackedStringArray) -> int:
	for line: String in headers:
		if not line.to_lower().begins_with("date:"):
			continue
		var parts: PackedStringArray = line.substr(5).strip_edges().split(" ", false)
		if parts.size() < 5:
			return 0
		var clock: PackedStringArray = parts[4].split(":")
		var month: int = MONTHS.find(parts[2]) + 1
		if month == 0 or clock.size() != 3:
			return 0
		return int(Time.get_unix_time_from_datetime_dict({"year": int(parts[3]), "month": month, "day": int(parts[1]),
			"hour": int(clock[0]), "minute": int(clock[1]), "second": int(clock[2])}))
	return 0
