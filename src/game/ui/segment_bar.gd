class_name SegmentBar
extends Control
## نوار انتخاب یکدست: چند خانه در یک سینی فرورفته؛ لوح فیروزه‌ای روی خانه‌ی انتخاب‌شده می‌لغزد.

signal picked(key: String)

const SLIDE_SECONDS: float = 0.22
const FADED: Color = Color(0.74, 0.77, 0.9)

var buttons: Dictionary = {} # کلید -> Button
var selected: String = ""
var _mark: Plaque
var _slide: Tween


## items: هر عضو [کلید، نوشته، نام گره].
func _init(items: Array, height: float = 76.0, font_size: int = 32) -> void:
	custom_minimum_size = Vector2(0, height)
	Plaque.attach(self, Plaque.Kind.TRAY, {"scoop": 12.0})
	_mark = Plaque.make(Plaque.Kind.TURQUOISE, {"scoop": 9.0, "depth": 5.0, "rim": 3.0, "inner_line": 0.0, "motif_size": 30.0})
	add_child(_mark)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Modes"
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var group: ButtonGroup = ButtonGroup.new()
	for item: Array in items:
		var button: Button = Button.new()
		button.name = item[2]
		button.toggle_mode = true
		button.button_group = group
		button.text = item[1]
		button.custom_minimum_size = Vector2(0, height)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HomeUi.make_bare(button)
		HomeUi.carve(button, font_size, 8)
		button.pressed.connect(picked.emit.bind(item[0]))
		UiMotion.add_press_bounce(button)
		row.add_child(button)
		buttons[item[0]] = button
	row.sort_children.connect(_place_mark.bind(false), CONNECT_DEFERRED)


func select(key: String) -> void:
	selected = key
	for k: String in buttons:
		var button: Button = buttons[k]
		button.set_pressed_no_signal(k == key)
		button.modulate = Color.WHITE if k == key else FADED
	_place_mark(true)


func _place_mark(animate: bool) -> void:
	var button: Button = buttons.get(selected)
	if button == null or button.size.x <= 0.0:
		return
	var grow: float = Plaque.PAD - 7.0
	var at: Vector2 = Vector2(button.position.x - grow, -grow)
	_mark.size = button.size + Vector2(grow, grow) * 2.0
	if _slide != null and _slide.is_valid():
		_slide.kill()
	if animate and is_inside_tree() and not SettingsStore.light():
		_slide = _mark.create_tween()
		_slide.tween_property(_mark, "position", at, SLIDE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_mark.position = at
