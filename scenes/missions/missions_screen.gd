extends SubScreen
## «مأموریت‌های روزانه»: سه مأموریت با نوار پیشرفت، دکمه‌ی گرفتن سکه و شمارش معکوس تا تازه شدن.

const DONE_COLOR: Color = Color(0.6, 1.0, 0.8)
const COIN_COLOR: Color = Color(1, 0.85, 0.35)
## رنگ متن دکمه‌ی غیرفعال باید مات باشد؛ رنگ نیمه‌شفاف روی اتصال حروف فارسی خط روشن می‌اندازد.
const DISABLED_TEXT: Color = Color(0.6, 0.62, 0.7)
const TRACK_COLOR: Color = Color(0.06, 0.07, 0.18, 0.95)
const FILL_COLOR: Color = Color(0.25, 0.8, 0.7)
const READY_BORDER: Color = Color(1.0, 0.78, 0.3)
const CLAIMED_TINT: Color = Color(0.55, 0.55, 0.62) # تیره، نه شفاف (اتصال حروف)

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر مأموریت: {"panel", "text", "bar", "count", "button"}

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
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 14)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		var text: Label = Label.new()
		text.add_theme_font_size_override("font_size", 34)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var bar: ProgressBar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 30)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", _bar_style(TRACK_COLOR, Color(1, 0.8, 0.4, 0.35)))
		var count: Label = Label.new()
		count.add_theme_font_size_override("font_size", 30)
		# ستون جایزه: سکه‌ی طلایی و دکمه‌ی گرفتن زیرش
		var reward: VBoxContainer = VBoxContainer.new()
		reward.add_theme_constant_override("separation", 6)
		reward.alignment = BoxContainer.ALIGNMENT_CENTER
		var coin: Control = RewardTile.coin()
		coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(200, 72)
		button.add_theme_font_size_override("font_size", 28)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_claim.bind(i))
		UiMotion.add_press_bounce(button)
		line.add_child(bar)
		line.add_child(count)
		box.add_child(text)
		box.add_child(line)
		reward.add_child(coin)
		reward.add_child(button)
		row.add_child(box)
		row.add_child(reward)
		panel.add_child(row)
		_list.add_child(panel)
		rows.append({"panel": panel, "text": text, "bar": bar, "count": count, "button": button})


func _bar_style(color: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(15)
	if border.a > 0.0:
		s.set_border_width_all(2)
		s.border_color = border
	return s


## قاب مأموریتِ آماده‌ی گرفتن: حاشیه‌ی طلایی با هاله.
func _ready_style(panel: PanelContainer) -> StyleBox:
	var s: StyleBoxFlat = (panel.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	s.border_color = READY_BORDER
	s.set_border_width_all(4)
	s.shadow_color = Color(READY_BORDER, 0.45)
	s.shadow_size = 14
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
	(row["bar"] as ProgressBar).add_theme_stylebox_override("fill", _bar_style(COIN_COLOR if done else FILL_COLOR))
	var panel: PanelContainer = row["panel"]
	if done and not m["claimed"]:
		panel.add_theme_stylebox_override("panel", _ready_style(panel))
	else:
		panel.remove_theme_stylebox_override("panel")
	panel.modulate = CLAIMED_TINT if m["claimed"] else Color.WHITE
	(row["count"] as Label).text = "%s/%s" % [Fa.digits(mini(int(m["progress"]), int(def["goal"]))), Fa.digits(def["goal"])]
	(row["count"] as Label).add_theme_color_override("font_color", DONE_COLOR if done else Color.WHITE)
	button.text = tr("MISSIONS_CLAIMED") if m["claimed"] else tr("MISSIONS_CLAIM_FMT") % Fa.digits(def["reward"])
	UiMotion.nudge(button, done and not m["claimed"])
	button.disabled = not done or m["claimed"]
	button.theme_type_variation = &"PrimaryButton" if done and not m["claimed"] else &""
	button.add_theme_color_override("font_disabled_color", COIN_COLOR if m["claimed"] else DISABLED_TEXT)


func _on_claim(i: int) -> void:
	if Missions.claim(save.missions, i, save.player.collection) > 0:
		PlayerData.save(save, save_path)
	_refresh()
