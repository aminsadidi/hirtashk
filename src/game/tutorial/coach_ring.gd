class_name CoachRing
extends Control
## قاب نور آموزش: صفحه کمی تیره می‌شود و چیزی که مربی از آن حرف می‌زند، با لبه‌ی طلایی تپنده روشن می‌ماند.

const DIM: Color = Color(0.01, 0.01, 0.06, 0.62)
const EDGE: Color = Color(1.0, 0.82, 0.35)
const GROW: float = 10.0
const BEAT: float = 0.75

var target: Rect2 = Rect2()
var _pulse: float = 0.0:
	set(v):
		_pulse = v
		queue_redraw()
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func show_around(area: Rect2) -> void:
	target = area.grow(GROW).intersection(get_viewport_rect())
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "_pulse", 1.0, BEAT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "_pulse", 0.0, BEAT).set_trans(Tween.TRANS_SINE)
	show()


func stop() -> void:
	if _tween != null:
		_tween.kill()
	hide()


func _draw() -> void:
	var end: Vector2 = target.end
	for part: Rect2 in [Rect2(0, 0, size.x, target.position.y), Rect2(0, end.y, size.x, size.y - end.y),
			Rect2(0, target.position.y, target.position.x, target.size.y), Rect2(end.x, target.position.y, size.x - end.x, target.size.y)]:
		draw_rect(part, DIM)
	draw_rect(target.grow(2.0 + 5.0 * _pulse), Color(EDGE, 0.35 - 0.25 * _pulse), false, 8.0)
	draw_rect(target, EDGE, false, 4.0)
