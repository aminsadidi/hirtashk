extends SubScreen
## «مأموریت‌های روزانه»: سه مأموریت با نوار پیشرفت، دکمه‌ی گرفتن سکه و شمارش معکوس تا تازه شدن.

const TIMER_BG: Color = Color(0.05, 0.12, 0.2, 0.92)
const TIMER_EDGE: Color = Color(0.4, 0.9, 0.8)
const DONE_COLOR: Color = Color(0.6, 1.0, 0.8)
const COIN_COLOR: Color = Color(1, 0.85, 0.35)
## رنگ متن دکمه‌ی غیرفعال باید مات باشد؛ رنگ نیمه‌شفاف روی اتصال حروف فارسی خط روشن می‌اندازد.
const DISABLED_TEXT: Color = Color(0.6, 0.62, 0.7)
const TRACK_COLOR: Color = Color(0.06, 0.07, 0.18, 0.95)
const FILL_COLOR: Color = Color(0.25, 0.8, 0.7)
const COIN_SIZE: Vector2 = Vector2(44, 44)
const CLAIMED_TINT: Color = Color(0.55, 0.55, 0.62) # تیره، نه شفاف (اتصال حروف)

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
## false = تست‌ها ذخیره را خودشان داده‌اند.
var _from_file: bool = false
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر مأموریت: {"panel", "emblem", "text", "bar", "count", "button"}

var _tales: MenuTile
var _path: MenuTile

@onready var _list: VBoxContainer = %List
@onready var _timer_label: Label = %RefreshLabel
@onready var _back: Button = %BackButton


func _ready() -> void:
	_from_file = save == null
	if _from_file:
		save = PlayerData.load(save_path)
	_ensure_today()
	_build_tales()
	_build_rows()
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)
	_refresh()
	var timer_pill: Control = Pill.wrap(_timer_label, TIMER_BG, TIMER_EDGE)
	UiMotion.play_intro([%Title, _list, timer_pill, _back])


func _now() -> int:
	return now if now >= 0 else GameClock.now()


func _ensure_today() -> void:
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	PlayerData.save(save, save_path)


## مثل «۰۵:۱۲:۳۰» با رقم فارسی.
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


## نوار «قصه‌های شب» بالای فهرست: چند مأموریت تا شب بعد مانده، یا شبی که آماده‌ی خواندن است.
func _build_tales() -> void:
	var pair: HBoxContainer = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	_list.add_child(pair)
	_path = _door("PathButton", "PATH_TITLE", "story/c1_khan_2.jpg", PathScreen.PATH)
	_tales = _door("TalesButton", "TALES_TITLE", "locations/tange_pars.jpg", TalesScreen.PATH)
	pair.add_child(_path)
	pair.add_child(_tales)
	MenuTile.warm(self, [_path, _tales])


func _door(id: String, title: String, art: String, target: String) -> MenuTile:
	var b: MenuTile = MenuTile.new(TaleReader.ART_DIR + art, title, 128.0)
	b.name = id
	b.pressed.connect(func() -> void: ScreenTransition.go(get_tree(), target))
	UiMotion.add_press_bounce(b)
	return b


func _refresh_tales() -> void:
	var unread: bool = Tales.has_unread(save.missions, TaleBook.total())
	_tales.set_ready(unread)
	_tales.set_status(tr("TALES_READY_SHORT") if unread else TalesScreen.unlock_text(save.missions))
	UiMotion.nudge(_tales, unread)
	var walk: Dictionary = MonthPath.state(save.missions, save.player, _now())
	var ready_now: bool = MonthPath.ready_count(walk) > 0
	_path.set_ready(ready_now)
	_path.set_status(PathScreen.subtitle(walk))
	UiMotion.nudge(_path, ready_now)


func _build_rows() -> void:
	for i: int in Missions.COUNT:
		var panel: PanelContainer = PanelContainer.new()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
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
		var emblem: MissionEmblem = MissionEmblem.new()
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(186, 72)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.layout_direction = Control.LAYOUT_DIRECTION_LTR # تا سکه همیشه لبه‌ی بیرونی (چپ) بنشیند
		button.add_theme_font_size_override("font_size", 28)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_claim.bind(i))
		UiMotion.add_press_bounce(button)
		line.add_child(bar)
		line.add_child(count)
		line.add_child(button) # دکمه زیر عنوان، تا عنوان تمام عرض را داشته باشد و نشکند
		box.add_child(text)
		box.add_child(line)
		button.add_child(_button_coin())
		row.add_child(emblem)
		row.add_child(box)
		panel.add_child(row)
		_list.add_child(panel)
		rows.append({"panel": panel, "emblem": emblem, "text": text, "bar": bar, "count": count, "button": button})


## سکه‌ی جایزه روی لبه‌ی دکمه‌ی گرفتن، نیمه بیرون از آن، نه شناور جدا بالای دکمه.
func _button_coin() -> Control:
	var coin: Control = RewardTile.coin()
	coin.custom_minimum_size = COIN_SIZE
	coin.anchor_top = 0.5
	coin.anchor_bottom = 0.5
	coin.offset_left = -COIN_SIZE.x * 0.62 # لبه‌ی چپ دکمه (دکمه LTR چیده می‌شود، پایین را ببین)
	coin.offset_right = coin.offset_left + COIN_SIZE.x
	coin.offset_top = -COIN_SIZE.y * 0.5
	coin.offset_bottom = COIN_SIZE.y * 0.5
	return coin


func _bar_style(color: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(15)
	if border.a > 0.0:
		s.set_border_width_all(2)
		s.border_color = border
	return s


## قاب مأموریتِ آماده‌ی گرفتن: حاشیه‌ی طلایی با هاله.
func _refresh() -> void:
	var t: int = _now()
	if int(save.missions.get("day", -1)) < Missions.day_of(t):  # نیمه‌شب گذشته
		_ensure_today()
	_timer_label.text = tr("MISSIONS_REFRESH_FMT") % format_time(Missions.seconds_left(t))
	_refresh_tales()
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
	(row["emblem"] as MissionEmblem).set_mission(m["id"], "claimed" if m["claimed"] else ("ready" if done else "idle"))
	ReadyFrame.apply(panel, done and not m["claimed"])
	panel.modulate = CLAIMED_TINT if m["claimed"] else Color.WHITE
	(row["count"] as Label).text = "%s/%s" % [Fa.digits(mini(int(m["progress"]), int(def["goal"]))), Fa.digits(def["goal"])]
	(row["count"] as Label).add_theme_color_override("font_color", DONE_COLOR if done else Color.WHITE)
	button.text = tr("MISSIONS_CLAIMED") if m["claimed"] else tr("MISSIONS_CLAIM_FMT") % Fa.digits(def["reward"])
	UiMotion.nudge(button, done and not m["claimed"])
	button.disabled = not done or m["claimed"]
	button.theme_type_variation = &"PrimaryButton" if done and not m["claimed"] else &""
	button.add_theme_color_override("font_disabled_color", COIN_COLOR if m["claimed"] else DISABLED_TEXT)


func _on_claim(i: int) -> void:
	if _from_file: # شاید هنگام باز بودن صفحه خریدی بازیابی شده باشد
		save = PlayerData.load(save_path)
		Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	if Missions.claim(save.missions, i, save.player.collection) > 0:
		Sfx.play("mission")
		PlayerData.save(save, save_path)
	_refresh()
