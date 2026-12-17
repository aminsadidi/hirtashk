class_name CoachPointer
extends Control
## اشاره‌گر مربی در آموزش: حلقه‌ی طلایی تپنده که مسیر کشیدن کارت را نشان می‌دهد
## یا بالای یک دکمه بالا و پایین می‌رود.

const COLOR: Color = Color(1.0, 0.82, 0.35)
const RADIUS: float = 30.0
const DRAG_SECONDS: float = 1.1
const BOB: float = 22.0

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	hide()


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS * 1.6, Color(COLOR, 0.18))
	draw_circle(Vector2.ZERO, RADIUS, Color(COLOR, 0.35))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 48, COLOR, 5.0, true)
	draw_circle(Vector2.ZERO, RADIUS * 0.35, Color(1, 1, 0.9))


## حلقه از from تا to می‌لغزد، محو می‌شود و دوباره تکرار می‌کند (نشان دادن کشیدن).
func show_drag(from: Vector2, to: Vector2) -> void:
	_restart()
	var tween: Tween = _tween
	tween.tween_property(self, "global_position", from, 0.0)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(self, "scale", Vector2(0.8, 0.8), 0.15)
	tween.tween_property(self, "global_position", to, DRAG_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.15)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_interval(0.3)


## حلقه بالای نقطه بالا و پایین می‌رود (اشاره به دکمه).
func show_tap(at: Vector2) -> void:
	_restart()
	global_position = at
	modulate.a = 1.0
	var tween: Tween = _tween
	tween.tween_property(self, "global_position", at + Vector2(0, -BOB), 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2(0.85, 0.85), 0.12)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)
	tween.tween_property(self, "global_position", at, 0.4).set_trans(Tween.TRANS_SINE)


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
