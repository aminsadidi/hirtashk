class_name PadlockIcon
extends Control
## قفل کوچک (کشیده با کد، مثل قفل ستاره‌ی خوان) برای کارت‌های به‌دست‌نیامده.

const METAL: Color = Color(0.92, 0.9, 0.97)
const EDGE: Color = Color(0.08, 0.08, 0.16)
const DISC: Color = Color(0.1, 0.1, 0.22, 0.85)


func _init(side: float = 48.0) -> void:
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size / 2.0
	draw_circle(c, s * 0.5, DISC)
	var body: Rect2 = Rect2(c + Vector2(-s * 0.2, -s * 0.02), Vector2(s * 0.4, s * 0.3))
	draw_arc(c + Vector2(0, -s * 0.04), s * 0.13, PI, TAU, 12, EDGE, s * 0.1, true)
	draw_arc(c + Vector2(0, -s * 0.04), s * 0.13, PI, TAU, 12, METAL, s * 0.05, true)
	draw_rect(body.grow(s * 0.03), EDGE)
	draw_rect(body, METAL)
	draw_circle(body.get_center(), s * 0.04, EDGE)
