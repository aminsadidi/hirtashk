class_name SpeedButton
extends Button
## «سرعت ×۲» در نبرد آفلاین: فقط رو شدن کارت‌ها تندتر می‌شود، نه زمان فکر کردن. انتخاب بازیکن یادش می‌ماند.

const SIZE: Vector2 = Vector2(96, 64)
const FAST: float = 2.0
const GOLD: Color = Color(1.0, 0.8, 0.4)
const DARK: Color = Color(0.05, 0.06, 0.18, 0.97)
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")

var settings_path: String = SettingsStore.DEFAULT_PATH
var fast: bool = false
var _before: float = 0.0  # سرعت پیش از تند کردن؛ ۰ = الان تند نیست


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	flat = true
	focus_mode = Control.FOCUS_NONE
	size = SIZE
	fast = SettingsStore.load_from(settings_path).fast_battle
	pressed.connect(_toggle)
	UiMotion.add_press_bounce(self)


func _toggle() -> void:
	fast = not fast
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.fast_battle = fast
	store.save_to(settings_path)
	Sfx.play("tab")
	queue_redraw()


## دور رو شدن کارت‌ها: begin پیش از پخش، finish پس از آن (و با رفتن از صحنه).
func begin() -> void:
	if fast and _before == 0.0:
		_before = Engine.time_scale
		Engine.time_scale = _before * FAST


func finish() -> void:
	if _before > 0.0:
		Engine.time_scale = _before
		_before = 0.0


func _exit_tree() -> void:
	finish()


func _draw() -> void:
	var tint: Color = GOLD if fast else Color(GOLD, 0.55)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = Color(0.45, 0.28, 0.05, 0.97) if fast else DARK
	body.border_color = tint
	body.set_border_width_all(3)
	body.set_corner_radius_all(16)
	draw_style_box(body, Rect2(4, 8, 88, 46))
	for i: int in 2:
		var x: float = 14.0 + i * 13.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 21), Vector2(x + 13, 31), Vector2(x, 41)]), tint)
	draw_string(FONT, Vector2(48, 40), "×" + Fa.digits(2 if fast else 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, tint)
