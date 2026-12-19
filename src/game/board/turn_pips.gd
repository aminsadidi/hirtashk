class_name TurnPips
extends Control
## ردیف لوزی‌های نوبت زیر «نوبت x از ۶»: گذشته‌ها طلایی پر، نوبت جاری درخشان و تپنده، آینده‌ها خط کم‌رنگ.
## لوزی نوبت آخر لبه‌ی شنگرفی دارد (گرو دو برابر). رسیدن به نوبت تازه لوزی را با پرش روشن می‌کند.

const PIP: float = 9.0
const STEP: float = 24.0
const GOLD: Color = Color(1.0, 0.8, 0.32)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.28)
const FINAL_EDGE: Color = Color(0.95, 0.32, 0.2)
const POP_SECONDS: float = 0.45

var count: int = 6
var turn: int = 0
var _pop: float = 0.0 # ۱ = تازه روشن شده، تا ۰ فروکش می‌کند


func _init(turns: int = 6) -> void:
	count = turns
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STEP * turns, PIP * 2.0 + 8.0)


func set_turn(t: int) -> void:
	if t > turn and turn > 0:
		var tween: Tween = create_tween()
		tween.tween_method(func(v: float) -> void: _pop = v, 1.0, 0.0, POP_SECONDS).set_ease(Tween.EASE_OUT)
	turn = t
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw() # تپش لوزی جاری


func _draw() -> void:
	var x0: float = (size.x - STEP * (count - 1)) / 2.0
	var y: float = size.y / 2.0
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	for i: int in count:
		# راست به چپ: نوبت ۱ سمت راست
		var c: Vector2 = Vector2(size.x - x0 - STEP * i, y)
		var n: int = i + 1
		var r: float = PIP
		if n == turn:
			r *= 1.15 + 0.1 * beat + 0.5 * _pop
			draw_colored_polygon(_diamond(c, r * 1.9), Color(GOLD, 0.18 + 0.12 * beat + 0.4 * _pop))
		var pts: PackedVector2Array = _diamond(c, r)
		if n <= turn:
			draw_colored_polygon(pts, GOLD.lightened(0.35 * beat) if n == turn else GOLD.darkened(0.15))
		var edge: Color = FINAL_EDGE if n == count else (GOLD if n <= turn else DIM)
		var loop: PackedVector2Array = pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, edge, 2.0, true)


static func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0)])
