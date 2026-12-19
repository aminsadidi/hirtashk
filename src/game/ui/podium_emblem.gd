class_name PodiumEmblem
extends Control
## سکوی سه‌پله‌ی کم‌رنگ با ستاره‌های طلا، نقره و مس بالایش؛ جای خالی جدول (بی‌اینترنت یا بی‌بازیکن).

const STEP_COLOR: Color = Color(0.16, 0.18, 0.42, 0.9)
const EDGE: Color = Color(1.0, 0.8, 0.36, 0.55)
const MEDALS: Array[Color] = [Color(1.0, 0.8, 0.32), Color(0.82, 0.86, 0.95), Color(0.85, 0.55, 0.35)]
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(360, 240)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _process(_delta: float) -> void:
	queue_redraw() # ستاره‌ها آرام شناورند


func _draw() -> void:
	var w: float = size.x / 3.0
	var base: float = size.y
	var heights: Array[float] = [130.0, 95.0, 70.0] # رتبه‌ی ۱ وسط، ۲ راست، ۳ چپ (راست‌به‌چپ)
	var xs: Array[float] = [w, w * 2.0, 0.0]
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in 3:
		var rect: Rect2 = Rect2(xs[i] + 6.0, base - heights[i], w - 12.0, heights[i])
		draw_rect(rect, STEP_COLOR)
		draw_rect(rect, EDGE, false, 2.0)
		var digit: String = Fa.digits(i + 1)
		var fs: int = 44
		var tw: float = FONT.get_string_size(digit, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(FONT, Vector2(rect.get_center().x - tw / 2.0, rect.position.y + 52.0), digit, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.35))
		var c: Vector2 = Vector2(rect.get_center().x, rect.position.y - 34.0 + sin(t * 1.6 + i) * 4.0)
		draw_colored_polygon(_star(c, 26.0), Color(0.05, 0.04, 0.1, 0.8))
		draw_colored_polygon(_star(c, 22.0), Color(MEDALS[i], 0.85))


static func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = PI / 8.0 * i - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.72))
	return pts
