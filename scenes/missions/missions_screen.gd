extends SubScreen
## «مأموریت‌های روزانه»: سه مأموریت با نوار پیشرفت، دکمه‌ی گرفتن سکه و شمارش معکوس تا تازه شدن.

const DONE_COLOR: Color = Color(0.6, 1.0, 0.8)
const COIN_COLOR: Color = Color(1, 0.85, 0.35)

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر مأموریت: {"text", "bar", "count", "button"}

@onready var _list: VBoxContainer = %List
@onready var _timer_label: Label = %RefreshLabel
@onready var _back: Button = %BackButton


func _ready() -> void:
	if save == null:
		save = PlayerData.load(save_path)
	_ensure_today()
	_build_rows()
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)
	_refresh()
	UiMotion.play_intro([%Title, _list, _timer_label, _back])


func _now() -> int:
	return now if now >= 0 else int(Time.get_unix_time_from_system())


func _ensure_today() -> void:
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	PlayerData.save(save, save_path)


## مثل «۰۵:۱۲:۳۰» با رقم فارسی.
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


func _build_rows() -> void:
	for i: int in Missions.COUNT:
		var panel: PanelContainer = PanelContainer.new()
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		var text: Label = Label.new()
		text.add_theme_font_size_override("font_size", 36)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var bar: ProgressBar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 34)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", _bar_style(Color(0.1, 0.12, 0.25, 0.9)))
		bar.add_theme_stylebox_override("fill", _bar_style(Color(0.25, 0.8, 0.7)))
		var count: Label = Label.new()
		count.add_theme_font_size_override("font_size", 30)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(260, 84)
		button.add_theme_font_size_override("font_size", 32)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_claim.bind(i))
		UiMotion.add_press_bounce(button)
		line.add_child(bar)
		line.add_child(count)
		box.add_child(text)
		box.add_child(line)
		box.add_child(button)
		panel.add_child(box)
		_list.add_child(panel)
		rows.append({"text": text, "bar": bar, "count": count, "button": button})


func _bar_style(color: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(17)
	return s


func _refresh() -> void:
	var t: int = _now()
	if int(save.missions.get("day", -1)) != Missions.day_of(t):  # نیمه‌شب گذشته
		_ensure_today()
	_timer_label.text = tr("MISSIONS_REFRESH_FMT") % format_time(Missions.seconds_left(t))
	for i: int in Missions.COUNT:
		_refresh_row(i)


func _refresh_row(i: int) -> void:
	var m: Dictionary = save.missions["list"][i]
	var def: Dictionary = Missions.def_of(m["id"])
	var row: Dictionary = rows[i]
	var button: Button = row["button"]
	var done: bool = Missions.is_complete(m)
	(row["text"] as Label).text = def["text"]
	(row["bar"] as ProgressBar).max_value = def["goal"]
	(row["bar"] as ProgressBar).value = m["progress"]
	(row["count"] as Label).text = "%s/%s" % [Fa.digits(m["progress"]), Fa.digits(def["goal"])]
	(row["count"] as Label).add_theme_color_override("font_color", DONE_COLOR if done else Color.WHITE)
	button.text = tr("MISSIONS_CLAIMED") if m["claimed"] else tr("MISSIONS_CLAIM_FMT") % Fa.digits(def["reward"])
	button.disabled = not done or m["claimed"]
	button.theme_type_variation = &"PrimaryButton" if done and not m["claimed"] else &""
	button.add_theme_color_override("font_disabled_color", COIN_COLOR if m["claimed"] else Color(1, 1, 1, 0.45))


func _on_claim(i: int) -> void:
	if Missions.claim(save.missions, i, save.player.collection) > 0:
		PlayerData.save(save, save_path)
	_refresh()
