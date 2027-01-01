class_name Matchmaking
extends SubScreen
## صفحه‌ی پیدا کردن حریف آنلاین و بازی با دوست (کد اتاق). سرور تا ۱۳ ثانیه حریف یا ربات می‌رساند.
## بی‌اینترنت نبرد آنلاین نیست: پس از OFFLINE_SECONDS روشن گفته می‌شود که وصل نیستی. انتظار هیچ‌وقت بی‌پایان نیست.
## «انصراف» همیشه همان‌جا می‌ماند و همیشه بیرون می‌رود؛ «تلاش دوباره» دکمه‌ی جداست.

enum State { CONNECTING, SEARCHING, FOUND, ERROR, FRIEND, CREATING, ROOM, JOIN, UPDATING }

const ERROR_TEXT: Color = Color(1.0, 0.62, 0.5)
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const SEEKER_SHADER: Shader = preload("res://assets/shaders/seeker.gdshader")
const SEEKER_SIZE: Vector2 = Vector2(260, 260)
const ERROR_BACK_HEIGHT: float = 84.0
const CODE_LENGTH: int = 6
const ERROR_KEYS: Dictionary = {
	"bad_version": "MM_ERR_VERSION", "server_full": "MM_ERR_FULL", "bad_deck": "MM_ERR_DECK",
	"queue_full": "MM_ERR_QUEUE_FULL", "too_many_connections": "MM_ERR_LIMIT", "rate_limited": "MM_ERR_LIMIT",
}
## این‌قدر بی‌اتصال ماند: «به اینترنت وصل نیستی».
const OFFLINE_SECONDS: float = 9.0
## وصل است ولی سرور کسی را نرساند.
const SEARCH_SECONDS: float = 25.0
## پس از هر قطعی این‌قدر بعد بی‌صدا دوباره وصل می‌شود.
const RETRY_SECONDS: float = 1.5
## اگر این‌قدر پس از «انصراف»، «برگشت» یا رفتن به نبرد صفحه هنوز همین‌جا بود، صحنه بی‌جلوه و اجباری عوض می‌شود.
const LEAVE_SECONDS: float = 2.5
## لمس دوم زودتر از این فقط بی‌حوصلگی وسط گذار سالم است.
const IMPATIENT_SECONDS: float = 0.8
## سقف زمان واقعی یک فریم؛ بازی‌ای که از پس‌زمینه برگشته نباید یکباره همه‌ی انتظار را طی کند.
const MAX_FRAME_SECONDS: float = 2.0
const PROBE_SECONDS: float = 8.0
const ROOM_ERROR_KEYS: Dictionary = {
	"room_not_found": "MM_ERR_ROOM_NOT_FOUND", "room_full": "MM_ERR_ROOM_FULL", "room_expired": "MM_ERR_ROOM_EXPIRED",
	"bad_deck": "MM_ERR_DECK", "bad_message": "MM_ERR_BAD_MESSAGE", "rate_limited": "MM_ERR_LIMIT",
	"no_player": "FRIENDS_ERR_NONE",
}
const PERSIAN_DIGITS: String = "۰۱۲۳۴۵۶۷۸۹"
const ARABIC_DIGITS: String = "٠١٢٣٤٥٦٧٨٩"

const FRIENDS_SCENE: String = "res://scenes/menu/friends_screen.tscn"

## صفحه‌ی دوستان پیش از باز کردن این‌ها را پر می‌کند: دوستی که باید دعوت شود {id, name}، یا کد اتاق دوستی که تو را خوانده.
static var call_friend: Dictionary = {}
static var answer_code: String = ""
## «دوباره» پس از نبرد با دوست: صفحه با اتاق دوستانه باز می‌شود، نه جست‌وجوی غریبه.
static var friendly_next: bool = false

@onready var _status: Label = %StatusLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _hint: Label = %HintLabel
@onready var _main_button: Button = %MainButton
@onready var _friend_button: Button = %FriendButton
@onready var _create_button: Button = %CreateButton
@onready var _join_choice_button: Button = %JoinChoiceButton
@onready var _code_edit: LineEdit = %CodeEdit
@onready var _copy_button: Button = %CopyButton
@onready var _join_edit: LineEdit = %JoinEdit
@onready var _join_button: Button = %JoinButton

## تست‌ها قبل از add_child یک کلاینت با انتقال جعلی می‌دهند.
var client: OnlineClient
var state: State = State.CONNECTING
## ثانیه‌های انتظار از آغاز، در اتصال و جست‌وجو و تلاش‌های دوباره روی هم.
var waited: float = 0.0
var _seeker: ColorRect
var _retry_button: Button
var _retry_in: float = 0.0
var _cut_for: float = 0.0
var _server_seen: bool = false
var _update: ContentUpdate
var _diagnosed: bool = false
var _leaving: bool = false
var _exit_to: String = MAIN_MENU_SCENE
var _left_for: float = 0.0
var _last_msec: int = -1
var _friend: Dictionary = {}
var _code: String = ""
var _from_friends: bool = false
## بازیکن دنبال دوستش است؛ نه صف غریبه‌ها و نه ربات، حتی پس از قطع و وصل.
var _friendly: bool = false


func _ready() -> void:
	_friend = call_friend
	_code = answer_code
	_from_friends = not _friend.is_empty() or not _code.is_empty()
	_friendly = _from_friends or friendly_next
	call_friend = {}
	answer_code = ""
	friendly_next = false
	_main_button.pressed.connect(_on_main_pressed)
	_friend_button.pressed.connect(_show_friend)
	_create_button.pressed.connect(_create_room)
	_join_choice_button.pressed.connect(_show_join)
	_copy_button.pressed.connect(_copy_code)
	_join_button.pressed.connect(_join_room)
	_join_edit.text_changed.connect(_upper_join_text)
	for button: Button in [_main_button, _friend_button, _create_button, _join_choice_button, _copy_button, _join_button]:
		UiMotion.add_press_bounce(button)
	_add_seeker()
	_retry_button = _add_button("RetryButton", "MM_RETRY", _retry)
	_retry_button.theme_type_variation = &"PrimaryButton"
	_main_button.get_parent().move_child(_retry_button, _main_button.get_index()) # بالای «انصراف» که ته صفحه ثابت است
	if client == null:
		client = OnlineClient.new()
		add_child(client)
	client.welcomed.connect(_on_welcomed)
	client.match_started.connect(_on_match)
	client.room_created.connect(_on_room_created)
	client.friend_called.connect(_on_friend_called)
	client.connection_failed.connect(_on_lost.bind("MM_ERR_UNREACHABLE"))
	client.connection_lost.connect(_on_lost)
	client.error_received.connect(_on_error)
	_connect()


## ساعت موتور روی گوشی کند از ساعت واقعی عقب می‌ماند (پانزده ثانیه شاید یک دقیقه شود)؛ پس زمان واقعی شمرده می‌شود.
func _real(delta: float) -> float:
	var now: int = Time.get_ticks_msec()
	var wall: float = (now - _last_msec) / 1000.0 if _last_msec >= 0 else 0.0
	_last_msec = now
	return maxf(delta, minf(wall, MAX_FRAME_SECONDS))


func _process(engine_delta: float) -> void:
	var delta: float = _real(engine_delta)
	if _leaving:
		_left_for += delta
		if _left_for >= LEAVE_SECONDS:
			_force_out()
		return
	if state != State.CONNECTING and state != State.SEARCHING:
		return
	waited += delta
	_timer_label.text = tr("MM_WAITED_FMT") % Fa.digits(int(waited))
	_cut_for = _cut_for + delta if state == State.CONNECTING else 0.0
	if _cut_for >= OFFLINE_SECONDS:
		_fail(_offline_key())
		return
	if waited >= SEARCH_SECONDS and state == State.SEARCHING:
		_fail("MM_ERR_NOBODY")
		return
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			client.connect_to_server()


func _connect() -> void:
	if not GameNews.online_block().is_empty():
		_fail(GameNews.online_block())
		return
	if ServerRest.active(GameClock.now()):
		_fail(ServerRest.KEY)
		return
	waited = 0.0
	_retry_in = 0.0
	_cut_for = 0.0
	_diagnosed = false
	_server_seen = false
	_show(State.CONNECTING, "MM_CONNECTING", "MM_CANCEL")
	client.connect_to_server()


func _retry() -> void:
	client.disconnect_from_server()
	_connect()


## سرور به درخواست ساده جواب داده ولی اتصال بازی برقرار نشد؟ پس اینترنت هست و گیر جای دیگری است.
func _offline_key() -> String:
	return "MM_ERR_UNREACHABLE" if _server_seen else "MM_ERR_OFFLINE"


## همان دسته، فرمان و نامه‌ی ذخیره‌شده برای صف و اتاق.
func _loadout(t: String) -> Dictionary:
	var save: SaveData = SaveStore.load_from(StoryRun.save_path)
	return {"t": t, "deck": PlayerData.player_deck(), "commander": Unlocks.effective_commander(save), "letter": Unlocks.effective_letter(save)}


## وصل نشد یا قطع شد. هنگام انتظار برای حریف بی‌صدا دوباره تلاش می‌کند (زمان انتظار از نو شروع نمی‌شود)؛ جای دیگر خطا نشان می‌دهد.
func _on_lost(key: String = "MM_ERR_LOST") -> void:
	if state == State.FOUND or state == State.UPDATING: # بسته‌ی داده راه خودش را دارد؛ پس از آن دوباره وصل می‌شود
		return
	if state != State.CONNECTING and state != State.SEARCHING:
		_fail(key)
		return
	client.disconnect_from_server()
	_show(State.CONNECTING, "MM_CONNECTING", "MM_CANCEL")
	_retry_in = RETRY_SECONDS
	if key == "MM_ERR_UNREACHABLE" and not _diagnosed:
		_diagnosed = true
		_diagnose()


func _on_welcomed() -> void:
	if state == State.UPDATING:
		return
	if ContentUpdate.needed(client.content):
		_fetch_content()
		return
	_enter()


## داده‌ی سرور تازه‌تر است: چند لحظه صبر، دریافت، و بعد همان راه قبلی.
func _fetch_content() -> void:
	_show(State.UPDATING, "MM_UPDATING", "MM_CANCEL")
	_hint.text = tr("MM_UPDATING_HINT")
	_update = ContentUpdate.new()
	add_child(_update)
	_update.progressed.connect(func(ratio: float) -> void:
		_timer_label.text = Fa.digits(int(ratio * 100.0)) + "٪")
	_update.finished.connect(_on_content)
	_update.start(client.url, client.content)


func _on_content(error_key: String) -> void:
	_drop_update()
	if state != State.UPDATING or _leaving:
		return
	if not error_key.is_empty():
		_fail(error_key)
	elif client.can_send():
		_enter()
	else:
		_connect()


func _drop_update() -> void:
	if _update != null:
		_update.queue_free()
		_update = null


func _enter() -> void:
	if not _friend.is_empty():
		_create_room()
		return
	if not _code.is_empty():
		_show(State.JOIN, "MM_ROOM_JOINING", "MM_CANCEL")
		_join_edit.text = _code
		_join_room()
		return
	if _friendly:
		_show_friend()
		return
	var q: Dictionary = _loadout("queue")
	q["bots"] = true
	client.send(q)
	_show(State.SEARCHING, "MM_SEARCHING", "MM_CANCEL")


func _show_friend(note_key: String = "") -> void:
	if state == State.SEARCHING:
		client.send({"t": "cancel_queue"})
	_friendly = true
	_show(State.FRIEND, note_key if not note_key.is_empty() else "MM_FRIEND", "MM_CANCEL")


func _create_room() -> void:
	client.send(_loadout("create_room"))
	_show(State.CREATING, "MM_ROOM_CREATING", "MM_ROOM_CANCEL")


func _on_room_created(code: String) -> void:
	if state != State.CREATING:
		return
	_show(State.ROOM, "MM_ROOM_CODE_HINT", "MM_ROOM_CANCEL")
	_code_edit.text = code
	if not _friend.is_empty():
		_status.text = tr("FRIENDS_WAIT_FMT") % String(_friend["name"])
		client.send({"t": "friend_invite", "id": _friend["id"]})


## دوستِ آفلاین تا ده دقیقه دعوت را هنگام باز کردن بازی می‌بیند؛ کد هم برای فرستادن هست.
func _on_friend_called(online: bool) -> void:
	if state == State.ROOM:
		_hint.text = tr("FRIENDS_CALLED" if online else "FRIENDS_CALLED_OFFLINE")


func _copy_code() -> void:
	DisplayServer.clipboard_set(_code_edit.text)
	_hint.text = tr("MM_ROOM_COPIED")
	_hint.visible = true


func _show_join(note_key: String = "") -> void:
	_show(State.JOIN, note_key if not note_key.is_empty() else "MM_ROOM_JOIN_HINT", "MM_CANCEL")
	_join_edit.text = ""
	_join_edit.grab_focus()


func _upper_join_text(text: String) -> void:
	var caret: int = _join_edit.caret_column
	_join_edit.text = text.to_upper()
	_join_edit.caret_column = caret


## کد اتاق را از ورودی کاربر می‌سازد: حروف بزرگ و رقم‌های فارسی/عربی (کیبورد فارسی) ASCII می‌شوند و فاصله حذف می‌شود.
static func normalize_room_code(text: String) -> String:
	var out: String = ""
	for ch: String in text.to_upper():
		var i: int = PERSIAN_DIGITS.find(ch)
		if i < 0:
			i = ARABIC_DIGITS.find(ch)
		if i >= 0:
			out += str(i)
		elif ch.strip_edges() != "" and ch != "\u200c":
			out += ch
	return out


func _join_room() -> void:
	var code: String = normalize_room_code(_join_edit.text)
	if code.is_empty():
		return
	if code.length() != CODE_LENGTH:
		_status.text = tr("MM_ERR_ROOM_NOT_FOUND")
		return
	var msg: Dictionary = _loadout("join_room")
	msg["code"] = code
	client.send(msg)
	_status.text = tr("MM_ROOM_JOINING")


func _on_match(msg: Dictionary) -> void:
	if _leaving:
		return
	var session: OnlineSession = OnlineSession.from_start(client, msg)
	if session == null:
		_fail("MM_ERR_GENERIC")
		return
	session.friendly = _friendly
	session.from_friends = _from_friends
	_show(State.FOUND, "MM_FOUND", "")
	StoryRun.reset()
	client.reparent(get_tree().root) # با تخته زنده می‌ماند؛ session.close() آزادش می‌کند
	var board: Board = (load(BOARD_SCENE) as PackedScene).instantiate() as Board
	board.session = session
	var tree: SceneTree = get_tree()
	tree.root.add_child(board)
	tree.current_scene = board
	tree.root.remove_child(self)
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(board) or not board.is_inside_tree(): # همان لحظه برگشت؛ نبرد را رها می‌کنیم تا حریف منتظر نماند
		session.close()
		queue_free()
		return
	board.attach(session)
	var them: String = session.opponent_name if session.opponent_name != "" else tr("BOARD_OPPONENT")
	VersusSplash.play(board, tr("RESULT_YOU"), them, board.medallion_for(0), board.medallion_for(1))
	queue_free() # نه free(): موتور نسخه‌ی انتشار صدا زدن مستقیمش را نمی‌شناسد و کل فایل بار نمی‌شود


func _on_error(code: String, _text: String) -> void:
	if code == ServerRest.SERVER_MARK:
		_rest()
		return
	Sfx.play("error")
	match state:
		State.CONNECTING, State.SEARCHING:
			_fail(ERROR_KEYS.get(code, "MM_ERR_GENERIC"))
		State.CREATING, State.ROOM, State.FRIEND:
			if state == State.ROOM and code != "room_expired":
				client.send({"t": "cancel_room"}) # اتاق باز بماند، اتاق بعدی ساخته نمی‌شود
			_friend = {}
			_show_friend(ROOM_ERROR_KEYS.get(code, "MM_ERR_GENERIC"))
		State.JOIN:
			_code = ""
			_status.text = tr(ROOM_ERROR_KEYS.get(code, "MM_ERR_GENERIC"))


func _fail(key: String) -> void:
	client.disconnect_from_server()
	_show(State.ERROR, key, "MM_CANCEL")


## وصل نشد: همان سرور با یک درخواست ساده امتحان می‌شود. جواب داد (کد ۰) یعنی اینترنت هست و فقط WebSocket بسته است؛
## جواب نداد یعنی بازیکن به اینترنت وصل نیست.
func _diagnose() -> void:
	if not client.url.begins_with("wss://"):
		return
	var probe: HTTPRequest = HTTPRequest.new()
	probe.timeout = PROBE_SECONDS
	add_child(probe)
	probe.request_completed.connect(func(result: int, status_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		probe.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and ServerRest.says(status_code, body.get_string_from_utf8()):
			_rest()
		else:
			_show_code(result))
	if probe.request("https://" + client.url.trim_prefix("wss://").trim_suffix("/") + "/health") != OK:
		probe.queue_free()


## ظرفیت امروز پر است؛ تلاش‌های بی‌صدا هم می‌ایستند.
func _rest() -> void:
	ServerRest.remember(GameClock.now())
	if state != State.FOUND and not _leaving:
		_fail(ServerRest.KEY)


func _show_code(result: int) -> void:
	_server_seen = result == HTTPRequest.RESULT_SUCCESS
	if state == State.ERROR and _status.text in [tr("MM_ERR_OFFLINE"), tr("MM_ERR_UNREACHABLE")]:
		_status.text = tr(_offline_key())
	if state != State.ERROR or not _server_seen: # بی‌اینترنتی کد لازم ندارد
		return
	_hint.text = tr("MM_ERR_CODE_FMT") % Fa.digits(result)
	_hint.visible = true


func _show(new_state: State, status_key: String, button_key: String) -> void:
	state = new_state
	client.waiting = new_state in [State.SEARCHING, State.CREATING, State.ROOM]
	_status.text = tr(status_key)
	_main_button.visible = not button_key.is_empty()
	_main_button.text = tr(button_key) if not button_key.is_empty() else ""
	_timer_label.visible = new_state in [State.SEARCHING, State.CONNECTING, State.UPDATING]
	_timer_label.text = ""
	_friend_button.visible = new_state == State.SEARCHING
	_create_button.visible = new_state == State.FRIEND
	_join_choice_button.visible = new_state == State.FRIEND
	_code_edit.visible = new_state == State.ROOM
	_copy_button.visible = new_state == State.ROOM
	_join_edit.visible = new_state == State.JOIN
	_join_button.visible = new_state == State.JOIN
	_hint.visible = new_state in [State.FRIEND, State.ROOM, State.JOIN, State.UPDATING]
	_hint.text = tr("MM_FRIEND_UNRATED")  # بازی دوستانه امتیازی ندارد
	# خطا: پیام به رنگ گرم هشدار، «تلاش دوباره»ی طلایی
	var failed: bool = new_state == State.ERROR
	if failed:
		_status.add_theme_color_override("font_color", ERROR_TEXT)
	else:
		_status.remove_theme_color_override("font_color")
	_retry_button.visible = failed
	if status_key == ServerRest.KEY:
		_status.remove_theme_color_override("font_color") # خبر آرام، نه خطا؛ تلاش دوباره هم کمکی نمی‌کند
		_retry_button.visible = false
		_hint.text = tr("MM_REST_HINT")
		_hint.visible = true
	_style_seeker()


## دکمه‌های پایین صفحه که فقط هنگام خطا دیده می‌شوند، تا صفحه هیچ‌وقت بن‌بست نباشد.
func _add_button(node_name: String, key: String, on_press: Callable) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = key
	button.custom_minimum_size = Vector2(0, ERROR_BACK_HEIGHT)
	button.visible = false
	button.pressed.connect(on_press)
	UiMotion.add_press_bounce(button)
	_main_button.get_parent().add_child(button)
	return button


## نشان رادار بالای پیام وضعیت؛ هنگام اتصال و جست‌وجو می‌چرخد.
func _add_seeker() -> void:
	_seeker = ColorRect.new()
	_seeker.custom_minimum_size = SEEKER_SIZE
	_seeker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_seeker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seeker.material = ShaderMaterial.new()
	(_seeker.material as ShaderMaterial).shader = SEEKER_SHADER
	_status.get_parent().add_child(_seeker)
	_status.get_parent().move_child(_seeker, 0)


func _style_seeker() -> void:
	var busy: bool = state in [State.CONNECTING, State.SEARCHING, State.FOUND, State.CREATING, State.UPDATING]
	_seeker.visible = busy or state == State.ERROR
	var mat: ShaderMaterial = _seeker.material as ShaderMaterial
	mat.set_shader_parameter("active", 1.0 if busy else 0.0)
	mat.set_shader_parameter("found", 1.0 if state == State.FOUND else 0.0)
	mat.set_shader_parameter("failed", 1.0 if state == State.ERROR else 0.0)


func _on_main_pressed() -> void:
	if _from_friends:
		go_back() # یک‌راست به فهرست دوستان
		return
	match state:
		State.CREATING, State.ROOM:
			client.send({"t": "cancel_room"})
			_show_friend()
		State.JOIN:
			_show_friend()
		_:
			go_back()


func _force_out() -> void:
	_left_for = 0.0
	if get_tree().current_scene == self:
		ScreenTransition.force(get_tree(), _exit_to)


func _leave_queue() -> void:
	_drop_update()
	if is_instance_valid(client):
		if state == State.SEARCHING:
			client.send({"t": "cancel_queue"})
		elif state == State.CREATING or state == State.ROOM:
			client.send({"t": "cancel_room"})
		client.disconnect_from_server()


func go_back() -> void:
	if _leaving: # لمس دوم: بازیکن هنوز این‌جاست، پس گذار جواب نداده
		if _left_for >= IMPATIENT_SECONDS:
			_force_out()
		return
	_leaving = true
	_leave_queue()
	if _from_friends:
		_exit_to = FRIENDS_SCENE
		Sfx.play("back")
		ScreenTransition.go(get_tree(), FRIENDS_SCENE)
		return
	super.go_back()
