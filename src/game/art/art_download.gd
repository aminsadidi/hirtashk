class_name ArtDownload
extends Node
## دانلود آرام تکه‌های نقاشی (autoload با نام ArtDownloader)، یکی‌یکی و پشت بازی. فقط پس از خواست بازیکن (ArtOffer یا تنظیمات)
## شروع می‌شود و در اجراهای بعدی خودش ادامه می‌دهد. فایل‌ها فایل ثابت‌اند: <سرور>/art/<نام>؛ برنامه‌ی سرور بیدار نمی‌شود.

signal changed
signal completed

const PARTIAL: String = "part.tmp"
const TIMEOUT: float = 300.0
## فاصله‌ی تلاش‌های دوباره؛ پس از آخری تا اجرای بعدی یا خواست بازیکن می‌ایستد.
const WAITS: Array[float] = [3.0, 10.0, 30.0, 90.0]

var settings_path: String = SettingsStore.DEFAULT_PATH
var server: String = OnlineClient.server_url()
var running: bool = false
var failed: bool = false
var _http: HTTPRequest
var _todo: Array[Dictionary] = []
var _whole: int = 0
var _came: int = 0
var _tries: int = 0


func _init() -> void:
	ArtPacks.mount_all() # پیش از خوانده شدن هر صفحه


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if SettingsStore.load_from(settings_path).art_wanted:
		start()


static func instance() -> ArtDownload:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("ArtDownloader") as ArtDownload if tree != null else null


static func address(server_url: String, file: String) -> String:
	var base: String = server_url.trim_suffix("/").trim_suffix("/ws")
	return base.replace("wss://", "https://").replace("ws://", "http://") + "/art/" + file.uri_encode()


## چیزی برای دانلود هست؟
func wanted() -> bool:
	return server != "" and not ArtPacks.missing().is_empty()


func start() -> void:
	if running or not wanted():
		return
	_todo = ArtPacks.missing()
	_whole = ArtPacks.bytes_of(ArtPacks.parts())
	_came = _whole - ArtPacks.bytes_of(_todo)
	_tries = 0
	running = true
	failed = false
	DirAccess.make_dir_recursive_absolute(ArtPacks.dir)
	set_process(true)
	_next()


## ۰ تا ۱، از همه‌ی نقاشی‌ها.
func ratio() -> float:
	var now: int = _came + (_http.get_downloaded_bytes() if _http != null else 0)
	return clampf(float(now) / _whole, 0.0, 1.0) if _whole > 0 else 0.0


func _process(_delta: float) -> void:
	changed.emit()


func _next() -> void:
	if _todo.is_empty():
		_stop()
		completed.emit()
		return
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.accept_gzip = false
	_http.timeout = TIMEOUT
	_http.body_size_limit = int(_todo[0]["bytes"])
	_http.download_file = ArtPacks.dir + PARTIAL
	_http.request_completed.connect(_on_done)
	add_child(_http)
	if _http.request(address(server, _todo[0]["file"])) != OK:
		_on_done(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_http.queue_free()
	_http = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and ArtPacks.take(_todo[0], ArtPacks.dir + PARTIAL):
		_came += int(_todo[0]["bytes"])
		_todo.remove_at(0)
		_tries = 0
		_next()
	elif _tries < WAITS.size():
		_tries += 1
		get_tree().create_timer(WAITS[_tries - 1]).timeout.connect(_next)
	else:
		failed = true
		_stop()


func _stop() -> void:
	running = false
	set_process(false)
	changed.emit()
