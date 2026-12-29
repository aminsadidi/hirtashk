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
## پروفایل تازه از welcome یا recovered (همان account.profile).
signal profile_updated
## پاسخ get_recovery؛ code = XXXX-XXXX-XXXX.
signal recovery_received(code: String)
## recover موفق بود؛ اعتبارنامه‌ها عوض و ذخیره شدند.
signal recovered
## backup ذخیره شد؛ at = ثانیه‌ی یونیکس.
signal backup_saved(at: int)
## نام تازه پذیرفته شد (همان account.profile).
signal name_changed
## پاسخ restore؛ blob = null یعنی پشتیبانی نیست.
signal restore_received(blob: Variant, at: int)
## حساب با نام و رمز ساخته شد یا رمزش عوض شد؛ code کد تازه‌ی «عکس کلید» است.
signal account_ready(code: String)
## گزارش خطا یا نظر بازیکن به سرور رسید.
signal report_sent
signal feedback_sent
## فهرست دوستان و درخواست‌ها (پیام friends سرور).
signal friends_received(msg: Dictionary)
## فهرست کهنه شد: درخواست تازه، پذیرش، حذف یا دعوت به نبرد.
signal friends_changed
## نتیجه‌ی درخواست دوستی: sent، accepted یا already.
signal friend_added(result: String, name: String)
## دعوت رسید؛ online یعنی دوست همین حالا وصل است.
signal friend_called(online: bool)
## نشانی صفحه‌ی گوگل که باید در مرورگر باز شود.
signal google_url_received(url: String)
## حساب گوگل به این حساب وصل یا از آن جدا شد (account.profile["google"]).
signal google_changed
## این حساب گوگل از قبل حساب دیگری در بازی دارد؛ google_switch به آن می‌رود.
signal google_account_found(player: String, rating: int)
signal leaderboard_received(msg: Dictionary)
## پاسخ verify_purchase (docs/online-protocol.md).
signal purchase_verified(msg: Dictionary)
## نبرد امتیازی تمام شد و پروفایل تازه رسید.
signal rated(profile: Dictionary)
## حریف قطع شد (connected=false) یا برگشت؛ فقط وسط مسابقه.
signal opponent_status(connected: bool, grace_ms: int)
## حریف یک جمله‌ی آماده فرستاد (EmoteBar).
signal emote_received(id: int)
## سرور اعتبارنامه‌ی ذخیره‌شده را نشناخت و پروفایل تازه ساخت (پروفایل قبلی در account.prev_pid می‌ماند).
signal profile_replaced
## سرور حساب را پاک کرد؛ حساب روی این گوشی هم خالی شده و اتصال بسته است.
signal account_deleted

enum Phase { IDLE, CONNECTING, ONLINE, RECONNECTING }

const PROTOCOL_VERSION: int = 1
## فقط در سکوت: هر پیام فرستاده‌شده شمارنده را از نو شروع می‌کند (سرور پس از ۶۰ ثانیه سکوت می‌بندد).
const PING_SECONDS: float = 25.0
const CONNECT_SECONDS: float = 10.0
const RECONNECT_SECONDS: float = 30.0
const RETRY_SECONDS: float = 2.0
## پس از پینگ، اگر این‌قدر هیچ پیامی از سرور نیامد اتصال مرده است (مثلاً تعویض Wi-Fi/داده) و دوباره وصل می‌شویم.
const PONG_GRACE_SECONDS: float = 8.0
## در صف حریف بازیکن فقط منتظر است؛ اتصال مرده باید زود معلوم شود، نه بعد از ۳۳ ثانیه.
const WAITING_PING_SECONDS: float = 5.0
const WAITING_GRACE_SECONDS: float = 5.0
const DEVICE_PATH: String = "user://device_id"
const MAX_PER_FRAME: int = 64
## سقف حجم پیام report (سرور بعد از welcome تا ۲۵۶ کیلوبایت می‌پذیرد).
const MAX_REPORT_BYTES: int = 200 * 1024

var transport: OnlineTransport = WsTransport.new()
var url: String = server_url()
var device_path: String = DEVICE_PATH
var account_path: String = AccountStore.DEFAULT_PATH
## گزارش ناشناس خطا: فقط اگر بازیکن در تنظیمات اجازه داده باشد، یک بار در هر اتصال فرستاده می‌شود.
var settings_path: String = SettingsStore.DEFAULT_PATH
var report_path: String = ErrorReportQueue.DEFAULT_PATH
var _report_sent: Array = []
var _report_done: bool = false
## حساب ذخیره‌شده؛ با load_account() و هر connect_to_server() از دیسک خوانده می‌شود.
var account: AccountStore = AccountStore.new()
var phase: Phase = Phase.IDLE
## در صف حریف: پینگ تندتر و صبر کمتر.
var waiting: bool = false:
	set(v):
		waiting = v
		_ping_in = _ping_every()
## توکن resume مسابقه‌ی جاری؛ خالی = بیرون از مسابقه.
var token: String = ""
## سرور «ورود با گوگل» دارد (در welcome می‌گوید).
var google_login: bool = false
## سرور چهره‌ی بازیکن را می‌شناسد (در welcome می‌گوید).
var avatars: bool = false
## داده‌ی بازی روی سرور: {rev, sha, size}؛ خالی یعنی سرور قدیمی است (ContentUpdate).
var content: Dictionary = {}

var _backup_hash: String = "" # پشتیبانی که فرستاده شده و منتظر تأیید است
var _elapsed: float = 0.0 # از شروع اتصال یا قطعی
var _attempt: float = 0.0 # از آخرین open
var _ping_in: float = PING_SECONDS
var _retry_in: float = 0.0
var _pong_wait: float = 0.0 # >0: پینگ فرستاده شده و منتظر هر پیامی از سرور هستیم
var _hello_sent: bool = false
var _welcomed: bool = false
var _welcome_wait: float = 0.0 # ثانیه‌های گذشته از ارسال hello تا welcome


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


## حساب را از دیسک می‌خواند (برای نمایش آفلاین پیش از اتصال).
func load_account() -> void:
	account = AccountStore.load_from(account_path)


func connect_to_server() -> void:
	load_account()
	phase = Phase.CONNECTING
	_elapsed = 0.0
	_retry_in = 0.0
	_open_attempt()


## آیا الان می‌شود پیام فرستاد؟ (بعد از welcome و تا وقتی سوکت باز است؛ هنگام ازسرگیری false)
func can_send() -> bool:
	return _welcomed and transport.status() == WebSocketPeer.STATE_OPEN


## false اگر ارسال نشد (پیام بی‌صدا دور ریخته می‌شود)؛ فراخواننده‌ی مهم باید نتیجه را بسنجد.
func send(msg: Dictionary) -> bool:
	if not can_send():
		return false
	transport.send_text(JSON.stringify(msg))
	_ping_in = _ping_every()  # هر پیام برای سرور نشانه‌ی زنده‌بودن است؛ پینگ اضافه لازم نیست
	return true


## از سرور جدا می‌شود و مسابقه را فراموش می‌کند.
func disconnect_from_server() -> void:
	transport.close()
	phase = Phase.IDLE
	token = ""
	_welcomed = false
	_retry_in = 0.0
	_report_sent = []


## پیشرفت را به ابر می‌فرستد؛ پاسخ backup_saved است.
func back_up(blob: String) -> bool:
	_backup_hash = blob.md5_text()
	return send({"t": "backup", "blob": blob})


func _open_attempt() -> void:
	_attempt = 0.0
	_ping_in = _ping_every()
	_pong_wait = 0.0
	_hello_sent = false
	_welcomed = false
	_welcome_wait = 0.0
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
			_read_last()
			if phase != Phase.IDLE:
				_dropped()
		_:
			if _attempt > CONNECT_SECONDS:
				_dropped()


## سرور گاهی علت را می‌گوید و همان‌جا قطع می‌کند (مثلاً signed_out)؛ آن پیام هنوز در صف است.
func _read_last() -> void:
	for _i: int in MAX_PER_FRAME:
		var text: Variant = transport.next_text()
		if text == null or phase == Phase.IDLE:
			return
		handle_text(String(text))


func _on_open(delta: float) -> void:
	if not _hello_sent:
		_hello_sent = true
		var hello: Dictionary = {"t": "hello", "v": PROTOCOL_VERSION, "device": device_id(device_path)}
		if account.has_credentials():
			hello["pid"] = account.pid
			hello["secret"] = account.secret
		transport.send_text(JSON.stringify(hello))
	if not _welcomed:
		_welcome_wait += delta
		if _welcome_wait > CONNECT_SECONDS:
			_dropped() # سوکت باز است ولی welcome نیامد
			return
	for _i: int in MAX_PER_FRAME:
		var text: Variant = transport.next_text()
		if text == null:
			break
		_pong_wait = 0.0 # هر پیام یعنی اتصال زنده است
		handle_text(String(text))
		if phase == Phase.IDLE:
			return # حین پردازش پیام قطع شد (مثلاً bad_version)
	if _pong_wait > 0.0:
		_pong_wait -= delta
		if _pong_wait <= 0.0:
			_dropped() # نیمه‌باز: سوکت باز است ولی سرور جواب نمی‌دهد
			return
	_ping_in -= delta
	if _ping_in <= 0.0:
		_probe()


func _ping_every() -> float:
	return WAITING_PING_SECONDS if waiting else PING_SECONDS


## پینگ و شروع انتظار برای پاسخ.
func _probe() -> void:
	_ping_in = _ping_every()
	if send({"t": "ping"}) and _pong_wait <= 0.0:
		_pong_wait = WAITING_GRACE_SECONDS if waiting else PONG_GRACE_SECONDS


## بعد از برگشت اپ از پس‌زمینه سوکت شاید مرده باشد؛ همان لحظه می‌سنجیم، نه ۲۵ ثانیه بعد.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		WsTransport.away = what == NOTIFICATION_APPLICATION_PAUSED
	if what == NOTIFICATION_APPLICATION_RESUMED and can_send():
		_probe()


func _dropped() -> void:
	transport.close()
	_report_sent = []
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
	_report_sent = []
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
			_on_welcome(msg)
		"profile":
			_store_profile(msg)
			rated.emit(account.profile)
		"recovery":
			recovery_received.emit(str(msg.get("code", "")))
		"recovered":
			_on_recovered(msg)
		"backup_ok":
			account.backup_at = int(msg.get("at", 0))
			account.auto_backup = true
			account.restore_pending = false
			account.backup_hash = _backup_hash
			account.save()
			backup_saved.emit(account.backup_at)
		"restore_data":
			restore_received.emit(msg.get("blob") if msg.get("blob") is String else null, int(msg.get("at", 0)))
		"name_ok":
			_store_profile(msg)
			name_changed.emit()
		"avatar_ok":
			account.avatar_pending = str(msg.get("avatar", "")) != account.avatar
			account.save()
		"account_ok":
			_store_profile(msg) # با رمز تازه، secret تازه هم می‌آید
			account.auto_backup = true
			account.save()
			account_ready.emit(str(msg.get("code", "")))
		"account_deleted":
			disconnect_from_server()
			account.clear()
			profile_updated.emit()
			account_deleted.emit()
		"google_url":
			google_url_received.emit(str(msg.get("url", "")))
		"google_ok":
			_store_profile(msg)
			google_changed.emit()
		"google_account":
			google_account_found.emit(str(msg.get("name", "")).substr(0, 40), Lenient.int_or(msg.get("rating"), 0))
		"gifts":
			var got: Array[String] = GameNews.keep_gifts(msg.get("gifts"))
			if not got.is_empty():
				send({"t": "gift_got", "ids": got})
		"guesses":
			GameNews.keep_guesses(msg)
		"leaderboard":
			leaderboard_received.emit(msg)
		"purchase_verified":
			purchase_verified.emit(msg)
		"report_ok":
			_on_report_ok()
			report_sent.emit()
		"friends":
			var has: bool = msg.get("list") is Array and not (msg["list"] as Array).is_empty()
			if has != account.has_friends:
				account.has_friends = has
				account.save()
			friends_received.emit(msg)
		"friends_changed", "friend_invited":
			friends_changed.emit()
		"friend_added":
			friend_added.emit(str(msg.get("result", "")), str(msg.get("name", "")).left(40))
		"friend_invite_ok":
			friend_called.emit(msg.get("online") == true)
		"feedback_ok":
			feedback_sent.emit()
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
		"opponent_status":
			if msg.get("connected") is bool:
				opponent_status.emit(msg["connected"], int(msg.get("grace_ms", 0)) if msg.get("grace_ms") is float or msg.get("grace_ms") is int else 0)
		"emote":
			if msg.get("id") is float or msg.get("id") is int:
				emote_received.emit(int(msg["id"]))
		"rajaz":
			rajaz_received.emit(msg)
		"turn":
			turn_received.emit(msg)
		"match_end":
			token = ""
			match_ended.emit(msg)
		"error":
			_on_error(str(msg.get("code", "")), str(msg.get("msg", "")))


func _on_welcome(msg: Dictionary) -> void:
	content = msg["content"] if msg.get("content") is Dictionary else {}
	google_login = msg.get("google_login") is bool and msg["google_login"]
	avatars = msg.get("avatars") is bool and msg["avatars"]
	_store_profile(msg)
	_welcomed = true
	_send_avatar(msg.get("profile"))
	if msg.get("recoverable") is bool and msg["recoverable"] and not account.auto_backup:
		account.auto_backup = true # کد یا گوگل دارد (مثلاً از نسخه‌ی قدیمی بازی)، پس دارایی‌هایش هم باید در ابر باشد
		account.save()
	if phase == Phase.RECONNECTING and not token.is_empty():
		phase = Phase.ONLINE
		send({"t": "resume", "token": token})
		resumed.emit()
	else:
		phase = Phase.ONLINE
		welcomed.emit()
	_send_report()


## صف خطاها را می‌فرستد اگر بازیکن «ارسال گزارش خطا» را روشن کرده باشد و چیزی در صف باشد.
func _send_report() -> void:
	if _report_done or not _report_sent.is_empty() or not SettingsStore.load_from(settings_path).error_reports:
		return
	var q: ErrorReportQueue = ErrorReportQueue.load_from(report_path)
	if q.items.is_empty():
		return
	var msg: Dictionary = q.to_message()
	while (msg["items"] as Array).size() > 1 and JSON.stringify(msg).to_utf8_buffer().size() > MAX_REPORT_BYTES:
		(msg["items"] as Array).pop_front() # قدیمی‌ترین‌ها اول حذف می‌شوند
	if send(msg):
		_report_sent = (msg["items"] as Array).duplicate(true)


## فقط همان مواردی که فرستاده شد از صف برداشته می‌شود (خطاهای تازه‌تر می‌مانند).
func _on_report_ok() -> void:
	if _report_sent.is_empty():
		return # report_ok بدون گزارش در انتظار (بعد از خطا یا قطعی) نادیده گرفته می‌شود
	var q: ErrorReportQueue = ErrorReportQueue.load_from(report_path)
	var keep: Array = []
	for it: Dictionary in q.items:
		var sent: bool = false
		for s: Dictionary in _report_sent:
			if s["msg"] == it["msg"] and s["where"] == it["where"]:
				sent = true
				break
		if not sent:
			keep.append(it)
	q.items = keep
	q.save_to(report_path)
	_report_sent = []
	_report_done = true # یک گزارش برای هر کلاینت (سرور هم در هر اتصال بیش از یکی نمی‌پذیرد)


func _on_error(code: String, text: String) -> void:
	_report_sent = [] # شاید پاسخ به report بود؛ welcome بعدی دوباره تلاش می‌کند
	error_received.emit(code, text)
	if code == "bad_token" and not token.is_empty():
		_give_up()
	elif code == "bad_version":
		disconnect_from_server() # سرور هم می‌بندد؛ بدون این، پیام «به‌روز کن» با «اتصال برقرار نشد» جایگزین می‌شد


## profile (و در صورت وجود secret، یعنی پروفایل تازه، اعتبارنامه) را در حساب نگه می‌دارد و می‌نویسد.
## بازیکن چهره‌ی تازه برداشت: همان لحظه روی گوشی می‌ماند و اگر وصل است به سرور هم می‌رود (وگرنه در اتصال بعدی).
func choose_avatar(id: String) -> void:
	if not Avatars.has(id) or id == account.avatar:
		return
	account.avatar = id
	account.avatar_pending = true
	account.save()
	if _welcomed:
		_send_avatar({})


## چهره‌ی این گوشی را می‌فرستد اگر سرور آن را هنوز ندارد.
func _send_avatar(profile: Variant) -> void:
	var known: bool = profile is Dictionary and (profile as Dictionary).get("avatar") is String
	if avatars and not account.avatar.is_empty() and (account.avatar_pending or not known):
		send({"t": "set_avatar", "avatar": account.avatar})


func _store_profile(msg: Dictionary) -> void:
	var profile: Dictionary = AccountStore.clean_profile(msg.get("profile"))
	var raw: Variant = msg.get("profile")
	var new_pid: String = str((raw as Dictionary).get("pid", "")) if raw is Dictionary else ""
	var new_secret: String = str(msg.get("secret", "")) if msg.get("secret") is String else ""
	if not new_secret.is_empty() and not new_pid.is_empty():
		var replaced: bool = account.has_credentials() and account.pid != new_pid
		account.set_credentials(new_pid, new_secret)
		if replaced:
			profile_replaced.emit()
	if profile.is_empty() and new_secret.is_empty():
		return
	if not profile.is_empty():
		account.profile = profile
		account.adopt_avatar(raw)
	account.save()
	profile_updated.emit()


func _on_recovered(msg: Dictionary) -> void:
	if not (msg.get("pid") is String and msg.get("secret") is String):
		return
	account.set_credentials(msg["pid"], msg["secret"])
	account.auto_backup = true
	account.restore_pending = true
	account.profile = AccountStore.clean_profile(msg.get("profile"))
	account.adopt_avatar(msg.get("profile"))
	account.save()
	profile_updated.emit()
	recovered.emit()
