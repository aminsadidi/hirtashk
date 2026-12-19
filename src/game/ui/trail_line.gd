class_name TrailLine
extends Control
## مسیر نقطه‌چین طلایی که مرکز دکمه‌های یک ظرف را به هم وصل می‌کند (نقشه‌ی خوان‌ها).
## بخشِ پیموده‌شده روشن و بقیه کم‌رنگ است؛ نقطه‌ها آرام به جلو می‌خزند.

const DOT_GAP: float = 22.0
const DOT_RADIUS: float = 5.0
const DONE_COLOR: Color = Color(1.0, 0.82, 0.4)
const TODO_COLOR: Color = Color(1.0, 1.0, 1.0, 0.25)
const CRAWL_SPEED: float = 18.0

## ظرفی که دکمه‌هایش (از پایین به بالا: آخرین فرزند اول) وصل می‌شوند.
var source: Container
## چند گره‌ی اول (از پایین) پیموده شده‌اند.
var done_count: int = 0
var _phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if source != null:
		source.sort_children.connect(queue_redraw)


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * CRAWL_SPEED, DOT_GAP)
	queue_redraw()


func _draw() -> void:
	if source == null:
		return
	var points: PackedVector2Array = []
	var kids: Array[Node] = source.get_children()
	kids.reverse()
	for child: Node in kids:
		var c: Control = child as Control
		if c != null and c.visible:
			points.append(c.global_position + c.size / 2.0 - global_position)
	for i: int in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var color: Color = DONE_COLOR if i + 1 < done_count else TODO_COLOR
		var length: float = a.distance_to(b)
		var d: float = _phase
		while d < length:
			var t: float = d / length
			# کمی خمیدگی تا مسیر مارپیچ دیده شود
			var bend: Vector2 = (b - a).orthogonal().normalized() * sin(t * PI) * 26.0
			draw_circle(a.lerp(b, t) + bend, DOT_RADIUS, color)
			d += DOT_GAP
