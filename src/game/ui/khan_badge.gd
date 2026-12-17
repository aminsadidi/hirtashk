class_name KhanBadge
extends Control
## نشان شماره‌ی خوان روی نقشه: ستاره‌ی هشت‌پر با رقم فارسی.
## state: "done" فیروزه‌ای با تیک، "current" طلایی، "locked" خاکستری.

const COLORS: Dictionary = {
	"done": [Color(0.2, 0.75, 0.68), Color(0.06, 0.3, 0.28)],
	"current": [Color(1.0, 0.8, 0.32), Color(0.5, 0.26, 0.02)],
	"locked": [Color(0.45, 0.47, 0.6), Color(0.16, 0.17, 0.27)],
}
const LOCK_METAL: Color = Color(0.86, 0.84, 0.92)
const LOCK_EDGE: Color = Color(0.1, 0.1, 0.18)
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")

var number: int = 1
var state: String = "locked"


func _init(n: int = 1, s: String = "locked", side: float = 64.0) -> void:
	number = n
	state = s
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var colors: Array = COLORS[state]
	_star(c, r, colors[1])
	_star(c, r * 0.86, colors[0])
	var text: String = "✓" if state == "done" else Fa.digits(number)
	var font_size: int = int(r * 1.05)
	var w: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(FONT, Vector2(c.x - w * 0.5, c.y + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, colors[1])
	draw_string(FONT, Vector2(c.x - w * 0.5, c.y + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.98, 0.9))
	if state == "locked":
		_padlock(c + Vector2(r * 0.55, r * 0.55), r * 0.42)


## قفل کوچک گوشه‌ی نشان خوان قفل: بدنه‌ی گرد با حلقه‌ی بالایی و سوراخ کلید.
func _padlock(at: Vector2, s: float) -> void:
	var body: Rect2 = Rect2(at - Vector2(s * 0.5, s * 0.15), Vector2(s, s * 0.75))
	draw_arc(at - Vector2(0, s * 0.15), s * 0.3, PI, TAU, 12, LOCK_EDGE, s * 0.28, true)
	draw_arc(at - Vector2(0, s * 0.15), s * 0.3, PI, TAU, 12, LOCK_METAL, s * 0.14, true)
	draw_rect(body.grow(s * 0.08), LOCK_EDGE)
	draw_rect(body, LOCK_METAL)
	draw_circle(body.get_center() - Vector2(0, s * 0.05), s * 0.1, LOCK_EDGE)


## ستاره‌ی هشت‌پر = دو مربع چرخیده روی هم.
func _star(c: Vector2, r: float, color: Color) -> void:
	for turn: float in [0.0, PI / 4.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in 4:
			var a: float = turn + PI / 4.0 + i * PI / 2.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, color)
