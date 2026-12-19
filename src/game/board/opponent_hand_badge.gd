class_name OpponentHandBadge
extends Control
## چند کارت در دست حریف است: بادبزن کوچک پشت کارت سرخ با رقم فارسی، گوشه‌ی مدال فرمانده‌ی حریف.

const CARD: Vector2 = Vector2(12, 17)
const BACK: Color = Color(0.45, 0.1, 0.09)
const EDGE: Color = Color(1.0, 0.78, 0.4)
const INK: Color = Color(0.03, 0.03, 0.1)
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const FONT_SIZE: int = 22

var count: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(52, 28)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_count(value: int) -> void:
	if value == count:
		return
	count = value
	queue_redraw()


func _draw() -> void:
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color(INK, 0.85)
	pill.border_color = Color(EDGE, 0.7)
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(int(size.y * 0.5))
	draw_style_box(pill, Rect2(Vector2.ZERO, size))
	var fan: int = clampi(count, 1, 3)
	var pivot: Vector2 = Vector2(15.0, size.y - 4.0)
	for i: int in fan:
		var angle: float = (i - (fan - 1) * 0.5) * 0.35
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(-0.5, -1.0), Vector2(0.5, -1.0), Vector2(0.5, 0.0), Vector2(-0.5, 0.0)]:
			pts.append(pivot + (corner * CARD).rotated(angle))
		draw_colored_polygon(pts, BACK if count > 0 else Color(BACK, 0.3))
		draw_polyline(pts + PackedVector2Array([pts[0]]), EDGE, 1.2, true)
	var text: String = Fa.digits(maxi(count, 0))
	draw_string(FONT, Vector2(30.0, size.y - 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, EDGE)
