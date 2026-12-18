class_name OnlineClient
extends Node
## کلاینت پروتکل آنلاین (docs/online-protocol.md): اتصال، hello، ping، ازسرگیری پس از قطعی و سیگنال برای هر پیام سرور.

signal welcomed
signal queued
## اتاق دوستانه باز شد؛ code = کد ۶ نویسه‌ای.
signal room_created(code: String)
signal match_started(msg: Dictionary)
signal opponent_locked(turn: int)
signal rajaz_received(msg: Dictionary)
signal turn_received(msg: Dictionary)
signal match_ended(msg: Dictionary)
signal error_received(code: String, text: String)
## اتصال اولیه برقرار نشد.
signal connection_failed
## بیرون از مسابقه قطع شد.
signal connection_lost
## قطعی وسط مسابقه؛ در حال تلاش برای resume.
signal reconnecting
## بعد از قطعی دوباره وصل شد و resume فرستاده شد.
signal resumed
## بعد از RECONNECT_SECONDS یا bad_token؛ مسابقه از دست رفت.
signal gave_up

enum Phase { IDLE, CONNECTING, ONLINE, RECONNECTING }

const PROTOCOL_VERSION: int = 1
const PING_SECONDS: float = 15.0
const CONNECT_SECONDS: float = 10.0
const RECONNECT_SECONDS: float = 30.0
const RETRY_SECONDS: float = 2.0
const DEVICE_PATH: String = "user://device_id"
const MAX_PER_FRAME: int = 64

var transport: OnlineTransport = WsTransport.new()
var url: String = server_url()
var device_path: String = DEVICE_PATH
var phase: Phase = Phase.IDLE
## توکن resume مسابقه‌ی جاری؛ خالی = بیرون از مسابقه.
var token: String = ""

var _elapsed: float = 0.0 # از شروع اتصال یا قطعی
var _attempt: float = 0.0 # از آخرین open
var _ping_in: float = PING_SECONDS
var _retry_in: float = 0.0
var _hello_sent: bool = false
var _welcomed: bool = false


static func server_url() -> String:
	return String(ProjectSettings.get_setting("hirtashk/server_url", ""))


## شناسه‌ی تصادفی دستگاه؛ بار اول ساخته و ذخیره می‌شود (بدون داده‌ی شخصی).
static func device_id(path: String = DEVICE_PATH) -> String:
	if FileAccess.file_exists(path):
		var existing: String = FileAccess.get_file_as_string(path).strip_edges()
		if not existing.is_empty():
			return existing
	var id: String = Crypto.new().generate_random_bytes(16).hex_encode()
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(id)
	return id


func connect_to_server() -> void:
	phase = Phase.CONNECTING
	_elapsed = 0.0
	_open_attempt()


## آیا الان می‌شود پیام فرستاد؟ (بعد از welcome و تا وقتی سوکت باز است؛ هنگام ازسرگیری false)
func can_send() -> bool:
	return _welcomed and transport.status() == WebSocketPeer.STATE_OPEN


## false اگر ارسال نشد (پیام بی‌صدا دور ریخته می‌شود)؛ فراخواننده‌ی مهم باید نتیجه را بسنجد.
func send(msg: Dictionary) -> bool:
	if not can_send():
		return false
	transport.send_text(JSON.stringify(msg))
	return true


## از سرور جدا می‌شود و مسابقه را فراموش می‌کند.
func disconnect_from_server() -> void:
	transport.close()
	phase = Phase.IDLE
	token = ""
	_welcomed = false


func _open_attempt() -> void:
	_attempt = 0.0
	_ping_in = PING_SECONDS
	_hello_sent = false
	_welcomed = false
	if transport.open(url) != OK:
		_dropped()


func _process(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	_elapsed += delta
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_open_attempt()
		return
	_attempt += delta
	transport.poll()
	match transport.status():
		WebSocketPeer.STATE_OPEN:
			_on_open(delta)
		WebSocketPeer.STATE_CLOSED:
			_dropped()
		_:
			if _attempt > CONNECT_SECONDS:
				_dropped()


func _on_open(delta: float) -> void:
	if not _hello_sent:
		_hello_sent = true
		transport.send_text(JSON.stringify({"t": "hello", "v": PROTOCOL_VERSION, "device": device_id(device_path)}))
	for _i: int in MAX_PER_FRAME:
		var text: Variant = transport.next_text()
		if text == null:
			break
		handle_text(String(text))
	_ping_in -= delta
	if _ping_in <= 0.0:
		_ping_in = PING_SECONDS
		send({"t": "ping"})


func _dropped() -> void:
	transport.close()
	var was_welcomed: bool = _welcomed
	_welcomed = false
	if token.is_empty():
		phase = Phase.IDLE
		if was_welcomed:
			connection_lost.emit()
		else:
			connection_failed.emit()
		return
	if phase != Phase.RECONNECTING:
		phase = Phase.RECONNECTING
		_elapsed = 0.0
		reconnecting.emit()
	if _elapsed >= RECONNECT_SECONDS:
		_give_up()
	else:
		_retry_in = RETRY_SECONDS


func _give_up() -> void:
	transport.close()
	phase = Phase.IDLE
	token = ""
	_welcomed = false
	gave_up.emit()


## یک پیام متنی سرور؛ JSON خراب یا ناشناس بی‌صدا نادیده گرفته می‌شود.
func handle_text(text: String) -> void:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	var msg: Dictionary = json.data
	if not msg.get("t") is String:
		return
	match String(msg["t"]):
		"welcome":
			_on_welcome()
		"queued":
			queued.emit()
		"room_created":
			room_created.emit(str(msg.get("code", "")))
		"match_start":
			if msg.get("view") is Dictionary:
				token = str(msg.get("token", ""))
				match_started.emit(msg)
		"opponent_locked":
			opponent_locked.emit(int(msg.get("turn", 0)))
		"rajaz":
			rajaz_received.emit(msg)
		"turn":
			turn_received.emit(msg)
		"match_end":
			token = ""
			match_ended.emit(msg)
		"error":
			_on_error(str(msg.get("code", "")), str(msg.get("msg", "")))


func _on_welcome() -> void:
	_welcomed = true
	if phase == Phase.RECONNECTING and not token.is_empty():
		phase = Phase.ONLINE
		send({"t": "resume", "token": token})
		resumed.emit()
	else:
		phase = Phase.ONLINE
		welcomed.emit()


func _on_error(code: String, text: String) -> void:
	error_received.emit(code, text)
	if code == "bad_token" and not token.is_empty():
		_give_up()
