class_name SettingsIcon
extends Control
## نماد کوچک طلایی کنار هر ردیف تنظیمات (نت موسیقی، بلندگو، لرزش، درخشش، گزارش، آمار)، کشیده با کد.

const SIDE: float = 44.0
const GOLD: Color = Color(1.0, 0.82, 0.4)
const DISC: Color = Color(0.1, 0.13, 0.32)
const KINDS: Array[String] = ["music", "sfx", "haptics", "light", "report", "counts"]

var kind: String = "music"


func _init(new_kind: String = "music") -> void:
	kind = new_kind
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	draw_circle(c, r, DISC)
	draw_arc(c, r - 1.5, 0.0, TAU, 32, Color(GOLD, 0.6), 2.0, true)
	var s: float = r * 0.6
	match kind:
		"music": _note(c, s)
		"sfx": _speaker(c, s)
		"haptics": _phone(c, s)
		"light": _sparkle(c, s)
		"counts": _bars(c, s)
		_: _alert(c, s)


func _note(c: Vector2, s: float) -> void:
	var head: Vector2 = c + Vector2(-s * 0.35, s * 0.6)
	draw_circle(head, s * 0.38, GOLD)
	var top: Vector2 = Vector2(head.x + s * 0.32, c.y - s * 0.95)
	draw_line(Vector2(top.x, head.y), top, GOLD, s * 0.18)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(s * 0.7, s * 0.35), top + Vector2(s * 0.7, s * 0.7), top + Vector2(0, s * 0.4)]), GOLD)


func _speaker(c: Vector2, s: float) -> void:
	var x: float = c.x - s * 0.55
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - s * 0.4, c.y - s * 0.3), Vector2(x, c.y - s * 0.3), Vector2(x + s * 0.5, c.y - s * 0.8),
		Vector2(x + s * 0.5, c.y + s * 0.8), Vector2(x, c.y + s * 0.3), Vector2(x - s * 0.4, c.y + s * 0.3)]), GOLD)
	for i: int in 2:
		draw_arc(Vector2(x + s * 0.5, c.y), s * (0.5 + i * 0.4), -0.8, 0.8, 10, GOLD, s * 0.14, true)


func _phone(c: Vector2, s: float) -> void:
	var body: Rect2 = Rect2(c - Vector2(s * 0.38, s * 0.7), Vector2(s * 0.76, s * 1.4))
	draw_rect(body, GOLD, false, s * 0.16)
	draw_circle(Vector2(c.x, body.end.y - s * 0.25), s * 0.08, GOLD)
	for side: float in [-1.0, 1.0]:
		var x: float = c.x + side * s * 0.75
		draw_polyline(PackedVector2Array([Vector2(x, c.y - s * 0.45), Vector2(x + side * s * 0.15, c.y - s * 0.15),
			Vector2(x, c.y + s * 0.15), Vector2(x + side * s * 0.15, c.y + s * 0.45)]), GOLD, s * 0.12, true)


## ستاره‌ی چهارپر درخشش.
func _sparkle(c: Vector2, s: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 8:
		var a: float = i * PI / 4.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.3))
	draw_colored_polygon(pts, GOLD)


func _alert(c: Vector2, s: float) -> void:
	draw_line(c - Vector2(0, s * 0.75), c + Vector2(0, s * 0.25), GOLD, s * 0.26)
	draw_circle(c + Vector2(0, s * 0.68), s * 0.15, GOLD)


## سه ستون آمار.
func _bars(c: Vector2, s: float) -> void:
	for i: int in 3:
		var tall: float = s * (0.6 + i * 0.45)
		draw_rect(Rect2(c.x - s * 0.8 + i * s * 0.6, c.y + s * 0.75 - tall, s * 0.4, tall), GOLD)
