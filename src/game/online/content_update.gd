class_name ContentUpdate
extends Node
## پیش از نبرد آنلاین: اگر داده‌ی سرور تازه‌تر است، بسته‌اش را می‌گیرد و جای داده‌ی بازی می‌گذارد؛ بدون به‌روزرسانی خود بازی.
## سرور در welcome می‌گوید: "content": {"rev", "sha", "size"}؛ خود بسته در https://<سرور>/content است.

signal progressed(ratio: float)
## key خالی یعنی آماده شد؛ وگرنه کلید پیام خطا.
signal finished(error_key: String)

const TIMEOUT: float = 40.0
const MAX_BYTES: int = 12 * 1024 * 1024

var _http: HTTPRequest
var _sha: String = ""
var _size: int = 0


## سرور داده‌ی تازه‌تری از این بازی دارد؟
static func needed(offer: Dictionary) -> bool:
	return Lenient.int_or(offer.get("rev"), 0) > ContentFiles.rev() and offer.get("sha") is String


static func address(server_url: String, revision: int) -> String:
	var base: String = server_url.trim_suffix("/").trim_suffix("/ws")
	return base.replace("wss://", "https://").replace("ws://", "http://") + "/content?rev=%d" % revision


func start(server_url: String, offer: Dictionary) -> void:
	_sha = offer["sha"]
	_size = Lenient.int_or(offer.get("size"), 0)
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT
	_http.body_size_limit = MAX_BYTES
	add_child(_http)
	_http.request_completed.connect(_on_done)
	if _http.request(address(server_url, Lenient.int_or(offer.get("rev"), 0))) != OK:
		finished.emit("MM_ERR_CONTENT")


func _process(_delta: float) -> void:
	if _http != null and _size > 0:
		progressed.emit(clampf(_http.get_downloaded_bytes() / float(_size), 0.0, 1.0))


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		finished.emit("MM_ERR_CONTENT")
		return
	finished.emit(take(body.get_string_from_utf8()))


func take(text: String) -> String:
	match ContentFiles.install(text, _sha):
		ContentFiles.Result.OK:
			forget_caches()
			return ""
		ContentFiles.Result.NEEDS_APP:
			return "MM_ERR_VERSION"
	return "MM_ERR_CONTENT"


## چیزهایی که بخش‌های بازی از داده‌ی قبلی در یاد دارند.
static func forget_caches() -> void:
	ContentDb.forget_shared()
	TaleBook.forget()
	PuzzleRun.forget()
	LocationLook.forget()
