class_name HomeModeBar
extends Control
## انتخاب حالت بازی: سه خانه در یک سینی فرورفته؛ لوح فیروزه‌ای روی انتخاب می‌لغزد.

signal mode_pressed(key: String)

const HEIGHT: float = 76.0
const SLIDE_SECONDS: float = 0.22
const KEYS: Dictionary = {"story": "HOME_MODE_STORY", "offline": "HOME_MODE_OFFLINE", "online": "HOME_MODE_ONLINE"}

var _mode: String = ""
var _mark: Plaque
var _slide: Tween
var _buttons: Dictionary = {}


func _init() -> void:
	name = "ModeTray"
	custom_minimum_size = Vector2(0, HEIGHT)
	Plaque.attach(self, Plaque.Kind.TRAY, {"scoop": 12.0})
	_mark = Plaque.make(Plaque.Kind.TURQUOISE, {"scoop": 9.0, "depth": 5.0, "rim": 3.0, "inner_line": 0.0, "motif_size": 30.0})
	add_child(_mark)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Modes"
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var group: ButtonGroup = ButtonGroup.new()
	for key: String in SettingsStore.MODES:
		var button: Button = Button.new()
		button.name = "Mode" + key.capitalize()
		button.toggle_mode = true
		button.button_group = group
		button.text = KEYS[key]
		button.custom_minimum_size = Vector2(0, HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HomeUi.make_bare(button)
		HomeUi.carve(button, 32, 8)
		button.pressed.connect(mode_pressed.emit.bind(key))
		UiMotion.add_press_bounce(button)
		row.add_child(button)
		_buttons[key] = button
	row.sort_children.connect(_place_mark.bind(false), CONNECT_DEFERRED)


func show_mode(mode: String, online_ready: bool) -> void:
	_mode = mode
	for key: String in _buttons:
		var button: Button = _buttons[key]
		var selected: bool = key == mode
		button.set_pressed_no_signal(selected)
		if key == "online" and not online_ready:
			button.modulate = Color(1, 1, 1, 0.45)
		else:
			button.modulate = Color.WHITE if selected else Color(0.74, 0.77, 0.9)
	_place_mark(true)


func _place_mark(animate: bool) -> void:
	var button: Button = _buttons.get(_mode)
	if button == null or button.size.x <= 0.0:
		return
	var grow: float = Plaque.PAD - 7.0
	var at: Vector2 = Vector2(button.position.x - grow, -grow)
	_mark.size = button.size + Vector2(grow, grow) * 2.0
	if _slide != null and _slide.is_valid():
		_slide.kill()
	if animate and not SettingsStore.light():
		_slide = _mark.create_tween()
		_slide.tween_property(_mark, "position", at, SLIDE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_mark.position = at
