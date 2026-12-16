extends SubScreen
## «صندوق‌ها»: چهار جایگاه با شمارش معکوس، شروع باز کردن و نمایش جایزه.

const TYPE_NAMES: Dictionary = {"wood": "CHEST_WOOD", "silver": "CHEST_SILVER", "gold": "CHEST_GOLD"}
const TYPE_COLORS: Dictionary = {"wood": Color(0.85, 0.6, 0.35), "silver": Color(0.8, 0.86, 0.95), "gold": Color(1, 0.8, 0.3)}

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر جایگاه: {"type": Label, "state": Label, "button": Button}
var last_rewards: Dictionary = {}
var _db: ContentDb

@onready var _slots: VBoxContainer = %Slots
@onready var _back: Button = %BackButton
@onready var _overlay: Control = %Overlay
@onready var _panel: PanelContainer = %Panel
@onready var _lines: VBoxContainer = %Lines
@onready var _close: Button = %CloseButton


func _ready() -> void:
	_db = PlayerData.content()
	if save == null:
		save = PlayerData.load(save_path)
	_build_rows()
	_back.pressed.connect(go_back)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_back, _close]:
		UiMotion.add_press_bounce(b)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)
	_refresh()
	UiMotion.play_intro([%Title, _slots, _back])


func _now() -> int:
	return now if now >= 0 else int(Time.get_unix_time_from_system())


func _build_rows() -> void:
	for i: int in ChestSlots.SIZE:
		var panel: PanelContainer = PanelContainer.new()
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var type_label: Label = Label.new()
		type_label.add_theme_font_size_override("font_size", 44)
		var state_label: Label = Label.new()
		state_label.add_theme_font_size_override("font_size", 30)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(250, 96)
		button.add_theme_font_size_override("font_size", 34)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_slot.bind(i))
		UiMotion.add_press_bounce(button)
		info.add_child(type_label)
		info.add_child(state_label)
		line.add_child(info)
		line.add_child(button)
		panel.add_child(line)
		_slots.add_child(panel)
		rows.append({"type": type_label, "state": state_label, "button": button})


## مثل «۰۲:۳۴:۱۰» با رقم فارسی.
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


func _refresh() -> void:
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	var busy: bool = false
	for i: int in ChestSlots.SIZE:
		busy = busy or chests.status(i, t) == "unlocking"
	for i: int in ChestSlots.SIZE:
		_refresh_row(i, chests, t, busy)


func _refresh_row(i: int, chests: ChestSlots, t: int, busy: bool) -> void:
	var row: Dictionary = rows[i]
	var type_label: Label = row["type"]
	var state_label: Label = row["state"]
	var button: Button = row["button"]
	var status: String = chests.status(i, t)
	button.visible = status != "empty"
	if status == "empty":
		type_label.text = tr("CHESTS_EMPTY")
		type_label.remove_theme_color_override("font_color")
		state_label.text = tr("CHESTS_EMPTY_HINT")
		return
	var type: String = chests.slots[i]["type"]
	type_label.text = tr("CHESTS_NAME_FMT") % tr(TYPE_NAMES[type])
	type_label.add_theme_color_override("font_color", TYPE_COLORS[type])
	match status:
		"locked":
			state_label.text = tr("CHESTS_LOCKED")
			button.text = tr("CHESTS_START_OPEN")
			button.disabled = busy
		"unlocking":
			state_label.text = tr("CHESTS_OPENING_FMT") % format_time(chests.seconds_left(i, t))
			button.text = tr("CHESTS_OPEN")
			button.disabled = true
		_:
			state_label.text = tr("CHESTS_READY")
			button.text = tr("CHESTS_OPEN")
			button.disabled = false
	button.theme_type_variation = &"PrimaryButton" if status == "ready" else &""


func _on_slot(i: int) -> void:
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	match chests.status(i, t):
		"locked":
			chests.start_unlock(i, t)
		"ready":
			last_rewards = Profile.open_ready(save.player, i, t)
			_show_rewards()
	PlayerData.save(save, save_path)
	_refresh()


func _show_rewards() -> void:
	for child: Node in _lines.get_children():
		child.free()
	var items: Array[Control] = []
	items.append(_line(tr("CHESTS_COINS_FMT") % Fa.digits(last_rewards["coins"]), Color(1, 0.85, 0.35)))
	for c: Dictionary in last_rewards["cards"]:
		var text: String = "%s  ×%s" % [_db.cards[c["id"]].name_fa, Fa.digits(c["copies"])]
		if c["new"]:
			text += "   " + tr("CHESTS_NEW")
		items.append(_line(text, Color(0.6, 1.0, 0.8) if c["new"] else Color(1, 0.96, 0.86)))
	_overlay.show()
	UiMotion.play_intro([_panel])
	UiMotion.play_intro(items)


func _line(text: String, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 42)
	l.add_theme_color_override("font_color", color)
	_lines.add_child(l)
	return l


## وقتی جایزه‌ها باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _overlay.visible:
		_overlay.hide()
	else:
		super()
