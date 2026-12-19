class_name CoachPointer
extends Control
## اشاره‌گر مربی در آموزش: دستی با انگشت اشاره (نوک انگشت = مبدأ نود) که مسیر کشیدن کارت را نشان می‌دهد
## یا روی یک دکمه ضربه می‌زند؛ زیر نوک انگشت موج طلایی لمس پخش می‌شود.

const COLOR: Color = Color(1.0, 0.82, 0.35)
const RADIUS: float = 30.0
const DRAG_SECONDS: float = 1.1
const BOB: float = 22.0
const SKIN: Color = Color(1.0, 0.9, 0.74)
const SKIN_SHADE: Color = Color(0.93, 0.74, 0.55)
const OUTLINE: Color = Color(0.12, 0.07, 0.16)
const SLEEVE: Color = Color(0.12, 0.2, 0.55)
const TILT: float = -0.38

var _tween: Tween
## ۰ تا ۱: موج لمس زیر نوک انگشت.
var ripple: float = 1.0:
	set(v):
		ripple = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	hide()


func _draw() -> void:
	if ripple < 1.0:
		draw_circle(Vector2.ZERO, RADIUS * (0.4 + ripple), Color(COLOR, 0.3 * (1.0 - ripple)))
		draw_arc(Vector2.ZERO, RADIUS * (0.4 + ripple), 0.0, TAU, 48, Color(COLOR, 1.0 - ripple), 4.0, true)
	draw_circle(Vector2.ZERO, 7.0, Color(COLOR, 0.8))
	draw_set_transform(Vector2.ZERO, TILT)
	_hand(OUTLINE, 3.5, Color(0, 0, 0, 0))
	_hand(SKIN, 0.0, SKIN_SHADE)
	draw_set_transform(Vector2.ZERO)


## دست: انگشت اشاره رو به بالا، سه انگشت تاشده، شست و سرآستین. grow برای خط دور.
func _hand(color: Color, grow: float, shade: Color) -> void:
	_capsule(Vector2(0, 8), Vector2(0, 62), 10.0 + grow, color) # انگشت اشاره
	for i: int in 3:
		_capsule(Vector2(18 + i * 13, 52 + i * 2), Vector2(18 + i * 13, 70), 9.0 + grow, color)
	_capsule(Vector2(-6, 92), Vector2(-24, 66), 9.0 + grow, color) # شست
	draw_rect(Rect2(Vector2(-12 - grow, 58 - grow), Vector2(58 + grow * 2, 50 + grow * 2)), color)
	_capsule(Vector2(-2, 104), Vector2(40, 104), 10.0 + grow, color)
	if shade.a > 0.0:
		for i: int in 3: # خط بین انگشتان تاشده
			draw_line(Vector2(25 + i * 13, 52), Vector2(25 + i * 13, 66), shade, 2.0, true)
		draw_circle(Vector2(0, 6), 4.0, Color(1, 1, 1, 0.6)) # برق ناخن
	draw_rect(Rect2(Vector2(-16 - grow, 108 - grow), Vector2(66 + grow * 2, 26 + grow * 2)), SLEEVE if shade.a > 0.0 else color)
	if shade.a > 0.0:
		draw_line(Vector2(-16, 112), Vector2(50, 112), COLOR, 3.0)


func _capsule(a: Vector2, b: Vector2, r: float, color: Color) -> void:
	draw_circle(a, r, color)
	draw_circle(b, r, color)
	var n: Vector2 = (b - a).normalized().orthogonal() * r
	draw_colored_polygon(PackedVector2Array([a + n, b + n, b - n, a - n]), color)


## حلقه از from تا to می‌لغزد، محو می‌شود و دوباره تکرار می‌کند (نشان دادن کشیدن).
func show_drag(from: Vector2, to: Vector2) -> void:
	_restart()
	var tween: Tween = _tween
	tween.tween_property(self, "global_position", from, 0.0)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(self, "scale", Vector2(0.88, 0.88), 0.15)
	tween.parallel().tween_property(self, "ripple", 1.0, 0.4).from(0.0)
	tween.tween_property(self, "global_position", to, DRAG_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.15)
	tween.parallel().tween_property(self, "ripple", 1.0, 0.4).from(0.0)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_interval(0.3)


## دست بالای نقطه می‌ماند، پایین می‌آید و ضربه می‌زند (موج لمس) و دوباره بالا می‌رود (اشاره به دکمه).
func show_tap(at: Vector2) -> void:
	_restart()
	global_position = at + Vector2(0, -BOB)
	modulate.a = 1.0
	var tween: Tween = _tween
	tween.tween_property(self, "global_position", at, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector2(0.85, 0.85), 0.1)
	tween.parallel().tween_property(self, "ripple", 1.0, 0.5).from(0.0)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)
	tween.tween_property(self, "global_position", at + Vector2(0, -BOB), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.2)


func stop() -> void:
	if _tween != null:
		_tween.kill()
	hide()


func _restart() -> void:
	if _tween != null:
		_tween.kill()
	show()
	scale = Vector2.ONE
	modulate.a = 0.0
	_tween = create_tween().set_loops()
