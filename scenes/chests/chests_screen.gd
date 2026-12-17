extends SubScreen
## «صندوق‌ها»: چهار جایگاه با شمارش معکوس، شروع باز کردن و نمایش جایزه.

const TYPE_NAMES: Dictionary = {"wood": "CHEST_WOOD", "silver": "CHEST_SILVER", "gold": "CHEST_GOLD"}
const TYPE_COLORS: Dictionary = {"wood": Color(0.85, 0.6, 0.35), "silver": Color(0.8, 0.86, 0.95), "gold": Color(1, 0.8, 0.3)}
const CHEST_SHADER: Shader = preload("res://assets/shaders/chest.gdshader")
## رنگ صندوق هر نوع: [روشن بدنه، تیره‌ی بدنه، نوار فلزی]؛ طلایی = لاجورد با نوار زر.
const CHEST_LOOKS: Dictionary = {
	"wood": [Color(0.62, 0.36, 0.18), Color(0.32, 0.16, 0.07), Color(0.86, 0.6, 0.34)],
	"silver": [Color(0.56, 0.62, 0.78), Color(0.22, 0.25, 0.38), Color(0.92, 0.95, 1.0)],
	"gold": [Color(0.22, 0.32, 0.82), Color(0.06, 0.09, 0.32), Color(1.0, 0.8, 0.36)],
}
const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const REWARD_CARD_SCALE: float = 1.3
const OPEN_SECONDS: float = 0.6

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر جایگاه: {"type": Label, "state": Label, "button": Button, "art": ColorRect}
var last_rewards: Dictionary = {}
var _db: ContentDb
var _big_chest: ColorRect
var _opened_type: String = ""
var _reward_cards: HBoxContainer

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
		type_label.add_theme_font_size_override("font_size", 40)
		var state_label: Label = Label.new()
		state_label.add_theme_font_size_override("font_size", 26)
		state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(200, 92)
		button.add_theme_font_size_override("font_size", 30)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_slot.bind(i))
		UiMotion.add_press_bounce(button)
		var art: ColorRect = _chest_art(Vector2(132, 112))
		info.add_child(type_label)
		info.add_child(state_label)
		line.add_child(art)
		line.add_child(info)
		line.add_child(button)
		panel.add_child(line)
		_slots.add_child(panel)
		rows.append({"type": type_label, "state": state_label, "button": button, "art": art})


## صندوق شیدری (بدون تصویر) با اندازه‌ی داده‌شده.
func _chest_art(size: Vector2) -> ColorRect:
	var art: ColorRect = ColorRect.new()
	art.custom_minimum_size = size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = CHEST_SHADER
	mat.set_shader_parameter("aspect", size.x / size.y)
	art.material = mat
	return art


static func _style_chest(art: ColorRect, type: String, status: String) -> void:
	var mat: ShaderMaterial = art.material as ShaderMaterial
	mat.set_shader_parameter("empty", 1.0 if status == "empty" else 0.0)
	mat.set_shader_parameter("ready", 1.0 if status == "ready" else 0.0)
	mat.set_shader_parameter("unlocking", 1.0 if status == "unlocking" else 0.0)
	if CHEST_LOOKS.has(type):
		var look: Array = CHEST_LOOKS[type]
		mat.set_shader_parameter("body_light", look[0])
		mat.set_shader_parameter("body_dark", look[1])
		mat.set_shader_parameter("band_color", look[2])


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
	_style_chest(row["art"], chests.slots[i].get("type", "") if status != "empty" else "", status)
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
			_opened_type = chests.slots[i]["type"]
			last_rewards = Profile.open_ready(save.player, i, t)
			_show_rewards()
	PlayerData.save(save, save_path)
	_refresh()


func _show_rewards() -> void:
	_play_chest_open()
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
	_show_reward_cards()


## بالای پنجره‌ی جایزه صندوق بزرگ می‌لرزد و درش با نور و جرقه باز می‌شود.
func _play_chest_open() -> void:
	if _big_chest == null:
		_big_chest = _chest_art(Vector2(300, 230))
		_big_chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_lines.get_parent().add_child(_big_chest)
		_lines.get_parent().move_child(_big_chest, 1)
		_reward_cards = HBoxContainer.new()
		_reward_cards.alignment = BoxContainer.ALIGNMENT_CENTER
		_reward_cards.add_theme_constant_override("separation", 14)
		_reward_cards.custom_minimum_size = Vector2(0, 140.0 * REWARD_CARD_SCALE + 10.0)
		_reward_cards.layout_direction = Control.LAYOUT_DIRECTION_LTR
		_lines.get_parent().add_child(_reward_cards)
		_lines.get_parent().move_child(_reward_cards, 2)
	_style_chest(_big_chest, _opened_type, "ready")
	var mat: ShaderMaterial = _big_chest.material as ShaderMaterial
	mat.set_shader_parameter("opening", 0.0)
	var tween: Tween = create_tween()
	tween.tween_interval(0.35)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("opening", v), 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		Juice.burst(self, _big_chest)
		Juice.flash_screen(self)
		Haptics.buzz(30))


## کارت‌های جایزه پشت‌ورو می‌آیند و یکی‌یکی برمی‌گردند.
func _show_reward_cards() -> void:
	for child: Node in _reward_cards.get_children():
		child.queue_free()
	var delay: float = 0.35 + OPEN_SECONDS
	for c: Dictionary in last_rewards["cards"]:
		var def: CardDef = _db.cards[c["id"]]
		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(100, 140) * REWARD_CARD_SCALE
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reward_cards.add_child(holder)
		var card: BoardCard = BOARD_CARD.instantiate()
		card.theme = CARD_THEME
		holder.add_child(card)
		card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
		card.show_info()
		card.can_be_interacted_with = false
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.size = Vector2(100, 140)
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2.ONE * REWARD_CARD_SCALE
		card.show_front = false
		var flip: Tween = card.create_tween()
		flip.tween_interval(delay)
		flip.tween_property(card, "scale:x", 0.0, 0.12)
		flip.tween_callback(func() -> void: card.show_front = true)
		flip.tween_property(card, "scale:x", REWARD_CARD_SCALE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		delay += 0.25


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
