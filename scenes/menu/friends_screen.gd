class_name FriendsScreen
extends SubScreen
## «دوستان»: افزودن با نام بازی، پذیرفتن درخواست، دیدن اینکه چه کسی آنلاین است و دعوت به نبرد با یک دکمه.

const PATH: String = "res://scenes/menu/friends_screen.tscn"
const ACCOUNT_SCENE: String = "res://scenes/menu/account_screen.tscn"
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const REFRESH_SECONDS: float = 20.0
const NOTICE_MSEC: int = 8000
const STATES: Dictionary = {
	"online": ["FRIENDS_ONLINE", Color(0.42, 0.95, 0.55)],
	"playing": ["FRIENDS_PLAYING", Color(1.0, 0.78, 0.3)],
	"offline": ["FRIENDS_OFFLINE", Color(0.6, 0.62, 0.72)],
}
const ERRORS: Dictionary = {
	"no_player": "FRIENDS_ERR_NONE", "friends_full": "FRIENDS_ERR_FULL", "rate_limited": "FRIENDS_ERR_LIMIT", "need_name": "FRIENDS_NEED_NAME",
	"bad_version": "MM_ERR_VERSION",
}
const ADDED: Dictionary = {"sent": "FRIENDS_SENT_FMT", "accepted": "FRIENDS_ACCEPTED_FMT", "already": "FRIENDS_ALREADY_FMT"}
const NOTE_BG: Color = Color(0.09, 0.1, 0.27, 0.92)
const ASK_EDGE: Color = Color(1.0, 0.78, 0.35)
const ROW_EDGE: Color = Color(0.45, 0.88, 0.86, 0.45)
const SOFT: Color = Color(0.75, 0.77, 0.86)

## تست‌ها کلاینت با انتقال جعلی می‌دهند و به‌جای رفتن به صحنه، مسیر را اینجا می‌گیرند.
var client: OnlineClient
var on_open: Callable = Callable()
var name_edit: LineEdit
var add_button: Button
var name_button: Button
var retry_button: Button

## پیامِ نتیجه‌ی کار بازیکن تا این لحظه می‌ماند؛ بعد جایش را به حالت فهرست می‌دهد.
var _notice_until: int = 0
var _shown: Dictionary = {}
var _add_row: HBoxContainer
var _ask: AskCard

@onready var _status: Label = %StatusLabel
@onready var _list: VBoxContainer = %List
@onready var _back_button: Button = %BackButton


## فقط سطرهای سالم؛ پیام خراب سرور صفحه را نمی‌شکند.
static func entries(msg: Dictionary, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if msg.get(key) is Array:
		for e: Variant in msg[key]:
			if e is Dictionary and (e as Dictionary).get("id") is String and (e as Dictionary).get("name") is String:
				out.append(e)
	return out


func _ready() -> void:
	TapScroll.pass_through(get_node("Column/Scroll") as ScrollContainer)
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	_build_top()
	if client == null:
		client = OnlineClient.new()
	if client.get_parent() == null:
		add_child(client)
	client.welcomed.connect(_on_welcomed)
	client.friends_received.connect(show_friends)
	client.friends_changed.connect(refresh)
	client.friend_added.connect(_on_added)
	client.connection_failed.connect(_offline)
	client.connection_lost.connect(_offline)
	client.error_received.connect(_on_error)
	var timer: Timer = Timer.new()
	timer.wait_time = REFRESH_SECONDS
	timer.autostart = true
	timer.timeout.connect(refresh)
	add_child(timer)
	_start()
	UiMotion.play_intro([%Title, _back_button])


func _build_top() -> void:
	_add_row = HBoxContainer.new()
	_add_row.add_theme_constant_override("separation", 12)
	name_edit = LineEdit.new()
	name_edit.name = "FriendNameEdit"
	name_edit.placeholder_text = tr("FRIENDS_NAME_HINT")
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(0, 84)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.add_theme_font_size_override("font_size", 30)
	name_edit.text_submitted.connect(func(_text: String) -> void: add_friend())
	_add_row.add_child(name_edit)
	add_button = _button("FriendAdd", "FRIENDS_ADD", add_friend, _add_row)
	add_button.theme_type_variation = &"PrimaryButton"
	add_button.custom_minimum_size.x = 210
	_status.add_sibling(_add_row)
	_add_row.get_parent().move_child(_add_row, _status.get_index())
	name_button = _button("FriendNeedName", "FRIENDS_NAME_BUTTON", _go.bind(ACCOUNT_SCENE), $Column)
	retry_button = _button("RetryButton", "LB_RETRY", _start, $Column)
	for b: Button in [name_button, retry_button]:
		b.theme_type_variation = &"PrimaryButton"
		b.hide()
		$Column.move_child(b, _status.get_index() + 1)
	_add_row.hide()


func _start() -> void:
	retry_button.hide()
	_status.text = tr("FRIENDS_LOADING")
	_status.show()
	if client.url.is_empty():
		_offline()
		return
	client.disconnect_from_server()
	client.connect_to_server()


func _on_welcomed() -> void:
	var named: bool = client.account.profile.get("named", false)
	_add_row.visible = named
	name_button.visible = not named
	if named:
		refresh()
	else:
		_status.text = tr("FRIENDS_NEED_NAME")


func refresh() -> void:
	if client.can_send() and client.account.profile.get("named", false):
		client.send({"t": "friends"})


func _offline() -> void:
	_shown = {}
	_notice_until = 0
	if is_instance_valid(_ask) and not _ask.is_queued_for_deletion():
		_ask.close()
	_clear()
	_add_row.hide()
	name_button.hide()
	_status.text = tr("FRIENDS_NO_NET")
	_status.show()
	retry_button.show()


func _on_error(code: String, _text: String) -> void:
	Sfx.play("error")
	if code == "bad_version": # کلاینت همان‌جا قطع شده است
		_offline()
	_notice(tr(ERRORS.get(code, "LB_ERR_GENERIC")))


func add_friend() -> void:
	var who: String = name_edit.text.strip_edges()
	if who.is_empty():
		return
	Sfx.play("select")
	client.send({"t": "friend_add", "name": who})


func _on_added(result: String, who: String) -> void:
	name_edit.text = ""
	_notice(tr(ADDED.get(result, "FRIENDS_SENT_FMT")) % who)


func _notice(text: String) -> void:
	_notice_until = Time.get_ticks_msec() + NOTICE_MSEC
	_status.text = text
	_status.show()


func _clear() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()


## درخواست‌ها بالا، بعد کسی که تو را خوانده، بعد آنلاین‌ها.
func show_friends(msg: Dictionary) -> void:
	if msg != _shown: # بی‌تغییر، دکمه‌ها زیر انگشت بازیکن از نو ساخته نمی‌شوند
		_shown = msg
		_rebuild(msg)
	if Time.get_ticks_msec() >= _notice_until:
		_status.text = tr("FRIENDS_EMPTY")
		_status.visible = _list.get_child_count() == 0


func _rebuild(msg: Dictionary) -> void:
	_clear()
	for a: Dictionary in entries(msg, "asks"):
		_add_ask(a)
	var friends: Array[Dictionary] = entries(msg, "list")
	friends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	for f: Dictionary in friends:
		_add_friend_row(f)


static func _order(f: Dictionary) -> int:
	if f.get("code") is String:
		return 0
	return {"online": 1, "playing": 2}.get(f.get("state"), 3)


func _add_ask(a: Dictionary) -> void:
	var row: HBoxContainer = _row(ASK_EDGE)
	_texts(row, String(a["name"]), tr("FRIENDS_ASKS"), ASK_EDGE)
	var yes: Button = _button("AskYes", "FRIENDS_ACCEPT", _reply.bind(a["id"], true), row)
	yes.theme_type_variation = &"PrimaryButton"
	_button("AskNo", "COMMON_NO", _reply.bind(a["id"], false), row)


func _reply(id: String, yes: bool) -> void:
	Sfx.play("select" if yes else "back")
	client.send({"t": "friend_answer", "id": id, "yes": yes})


func _add_friend_row(f: Dictionary) -> void:
	var called: bool = f.get("code") is String
	var look: Array = STATES.get(f.get("state"), STATES["offline"])
	var row: HBoxContainer = _row(ASK_EDGE if called else ROW_EDGE)
	var note: String = tr("FRIENDS_CALLS_YOU") if called else tr("FRIENDS_ROW_FMT") % [tr(look[0]), Fa.digits(Lenient.int_or(f.get("rating"), 0))]
	_texts(row, String(f["name"]), note, ASK_EDGE if called else look[1])
	var fight: Button = _button("FriendFight", "FRIENDS_JOIN" if called else "FRIENDS_INVITE", _fight.bind(f), row)
	if called or f.get("state") == "online":
		fight.theme_type_variation = &"PrimaryButton"
	fight.disabled = f.get("state") == "playing" and not called
	var drop: Button = _button("FriendRemove", "FRIENDS_REMOVE", _ask_remove.bind(f), row)
	drop.theme_type_variation = &"GhostButton"


func _fight(f: Dictionary) -> void:
	Sfx.play("select")
	if f.get("code") is String:
		Matchmaking.answer_code = f["code"]
	else:
		Matchmaking.call_friend = {"id": f["id"], "name": f["name"]}
	_go(MATCHMAKING_SCENE)


func _ask_remove(f: Dictionary) -> void:
	if is_instance_valid(_ask):
		return
	_ask = AskCard.make("FRIENDS_REMOVE_TITLE", tr("FRIENDS_REMOVE_FMT") % String(f["name"]), "FRIENDS_REMOVE", "COMMON_BACK", func(yes: bool) -> void:
		if yes:
			client.send({"t": "friend_remove", "id": f["id"]}))
	add_child(_ask)


func _row(edge: Color) -> HBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = NOTE_BG
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	return row


func _texts(row: HBoxContainer, title: String, note: String, color: Color) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	row.add_child(box)
	for i: int in 2:
		var l: Label = Label.new()
		l.text = title if i == 0 else note
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.clip_text = true
		l.add_theme_font_size_override("font_size", 32 if i == 0 else 23)
		l.add_theme_color_override("font_color", Color.WHITE if i == 0 else color)
		box.add_child(l)


func _button(id: String, key: String, pressed_call: Callable, parent: Control) -> Button:
	var b: Button = Button.new()
	b.name = id
	b.text = key
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(pressed_call)
	UiMotion.add_press_bounce(b)
	parent.add_child(b)
	return b


func _go(path: String) -> void:
	client.disconnect_from_server()
	if on_open.is_valid():
		on_open.call(path)
	else:
		ScreenTransition.go(get_tree(), path)


func go_back() -> void:
	if is_instance_valid(_ask) and not _ask.is_queued_for_deletion():
		_ask.close()
		return
	client.disconnect_from_server()
	super.go_back()
