class_name LeaderboardScreen
extends SubScreen
## «جدول هفته»: ۵۰ نفر اول رتبه‌بندی هفتگی و ردیف خود بازیکن، از سرور. بدون اینترنت پیام آفلاین می‌دهد.

const ME_COLOR: Color = Color(1, 0.84, 0.45)
const COLUMN_WIDTHS: Array[int] = [90, 0, 120, 90]
const RETRY_SIZE: Vector2 = Vector2(280, 84)

## تست‌ها قبل از add_child یک کلاینت با انتقال جعلی می‌دهند.
var client: OnlineClient
## صفحه‌ای که دکمه‌ی برگشت به آن می‌رود؛ «حساب من» پیش از باز کردن عوضش می‌کند.
static var back_scene: String = SubScreen.MAIN_MENU_SCENE
var save_path: String = ""
var card: LeagueCard

@onready var _week: Label = %WeekLabel
@onready var _status: Label = %StatusLabel
@onready var _header: HBoxContainer = %HeaderRow
var _podium: PodiumEmblem
var _retry: Button
@onready var _list: VBoxContainer = %List
@onready var _me_panel: PanelContainer = %MePanel
@onready var _me_label: Label = %MeLabel
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	_podium = PodiumEmblem.new()
	# با Scroll فضای خالی را نصف می‌کند تا پیام جدول خالی وسط صفحه بنشیند، نه چسبیده به بالا.
	_podium.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_status.add_sibling(_podium)
	_podium.get_parent().move_child(_podium, _status.get_index())
	_add_retry()
	_fill_row(_header, [tr("LB_HEADER_RANK"), tr("LB_HEADER_NAME"), tr("LB_HEADER_RATING"), tr("LB_HEADER_WINS")], true)
	if client == null:
		client = OnlineClient.new()
		add_child(client)
	card = LeagueCard.new()
	($Column/Ornament as Control).add_sibling(card)
	card.claim_button.pressed.connect(claim)
	client.load_account()
	_refresh_card()
	client.profile_updated.connect(_refresh_card)
	client.welcomed.connect(_on_welcomed)
	client.leaderboard_received.connect(show_board)
	client.connection_failed.connect(_offline)
	client.connection_lost.connect(_offline)
	client.error_received.connect(_on_error)
	if client.url.is_empty():
		_offline()
	else:
		client.connect_to_server()
	UiMotion.play_intro([%Title, _back_button])


func _refresh_card() -> void:
	card.show_profile(client.account.profile, PlayerData.load(save_path).missions, GameClock.now())


## جایزه‌ی فصل گذشته، یک بار برای هر فصل.
func claim() -> void:
	var data: SaveData = PlayerData.load(save_path)
	var prize: Dictionary = League.pay(client.account.profile, data.missions, data.player)
	if prize.is_empty() or PlayerData.save(data, save_path) != OK:
		return
	Sfx.play("gem" if int(prize["rank"]["gems"]) > 0 else "coin")
	Juice.burst(self, card.medal, LeagueCard.GOLD)
	Juice.toast(self, LeagueCard.prize_text(prize["rank"]), LeagueCard.GOLD, 0.0)
	_refresh_card()


func _offline() -> void:
	_status.text = tr("LB_OFFLINE")
	_status.show()
	_set_empty(true)
	_retry.show()


## «تلاش دوباره» زیر پیام آفلاین/خطا، تا بازیکن برای امتحان دوباره مجبور به خروج از صفحه نباشد.
func _add_retry() -> void:
	_retry = Button.new()
	_retry.name = "RetryButton"
	_retry.text = "LB_RETRY"
	_retry.theme_type_variation = &"PrimaryButton"
	_retry.custom_minimum_size = RETRY_SIZE
	_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry.add_theme_font_size_override("font_size", 32)
	_retry.hide()
	_retry.pressed.connect(retry)
	UiMotion.add_press_bounce(_retry)
	_status.add_sibling(_retry)


func retry() -> void:
	_retry.hide()
	_status.text = tr("LB_LOADING")
	if client.url.is_empty():
		_offline()
		return
	client.disconnect_from_server()
	client.connect_to_server()


## جدول خالی: سکوی کم‌رنگ به جای سرستون‌های بی‌معنی.
func _set_empty(empty: bool) -> void:
	_podium.visible = empty
	_header.visible = not empty


## بدون این، خطای سرور (نسخه‌ی قدیمی، محدودیت) صفحه را بی‌پیام و خالی می‌گذاشت.
func _on_error(code: String, _text: String) -> void:
	_status.text = tr("LB_ERR_VERSION" if code == "bad_version" else "LB_ERR_GENERIC")
	_status.show()
	_set_empty(true)
	# نسخه‌ی قدیمی با تلاش دوباره درست نمی‌شود.
	_retry.visible = code != "bad_version"


func _on_welcomed() -> void:
	client.send({"t": "leaderboard"})


## «هفته‌ی ۵۱ سال ۲۰۲۶» از «2026-W51»؛ قالب ناشناخته همان‌طور با رقم فارسی نشان داده می‌شود.
func week_text(week: String) -> String:
	var parts: PackedStringArray = week.split("-W")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return tr("LB_WEEK_FMT") % [Fa.digits(int(parts[1])), Fa.digits(int(parts[0]))]
	return Fa.digits(week)


## پیام leaderboard سرور را نشان می‌دهد.
func show_board(msg: Dictionary) -> void:
	_week.text = week_text(str(msg.get("week", "")))
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var me: Variant = msg.get("me")
	var my_rank: int = int((me as Dictionary).get("rank", -1)) if me is Dictionary else -1
	var top: Array = msg.get("top", []) if msg.get("top") is Array else []
	for entry: Variant in top:
		if entry is Dictionary:
			var e: Dictionary = entry
			var cells: Array[String] = [Fa.digits(int(e.get("rank", 0))), str(e.get("name", "")), Fa.digits(int(e.get("rating", 0))), Fa.digits(int(e.get("wins", 0)))]
			var row: HBoxContainer = HBoxContainer.new()
			_fill_row(row, cells, int(e.get("rank", 0)) == my_rank)
			_list.add_child(row)
	_status.text = tr("LB_EMPTY")
	_status.visible = _list.get_child_count() == 0
	_set_empty(_status.visible)
	_retry.hide()
	_me_panel.show()
	if me is Dictionary:
		var m: Dictionary = me
		_me_label.text = tr("LB_ME_FMT") % [Fa.digits(int(m.get("rank", 0))), Fa.digits(int(m.get("rating", 0))), Fa.digits(int(m.get("wins", 0)))]
	else:
		_me_label.text = tr("LB_ME_NONE")


func _fill_row(row: HBoxContainer, cells: Array, highlight: bool) -> void:
	row.add_theme_constant_override("separation", 10)
	for i: int in cells.size():
		var label: Label = Label.new()
		label.text = str(cells[i])
		label.clip_text = true
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 28)
		if COLUMN_WIDTHS[i] > 0:
			label.custom_minimum_size = Vector2(COLUMN_WIDTHS[i], 0)
		else:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if highlight:
			label.add_theme_color_override("font_color", ME_COLOR)
		row.add_child(label)


func go_back() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()
	Sfx.play("back")
	var target: String = back_scene
	back_scene = MAIN_MENU_SCENE
	ScreenTransition.go(get_tree(), target)
