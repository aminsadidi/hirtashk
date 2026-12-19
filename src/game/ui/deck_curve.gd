class_name DeckCurve
extends Control
## منحنی فرّ دسته: شش ستون برای هزینه‌ی ۱ تا ۶+ (بلندی = شمار کارت‌ها)، رقم هزینه زیر هر ستون.
## با هر تغییر دسته ستون‌ها نرم بالا و پایین می‌روند.

const COLUMNS: int = 6
const BAR: Color = Color(0.25, 0.8, 0.72)
const BAR_TOP: Color = Color(0.7, 1.0, 0.92)
const TRACK: Color = Color(0.06, 0.08, 0.2, 0.85)
const DIGIT: Color = Color(1.0, 0.86, 0.5)
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const DIGIT_SIZE: int = 20
const GROW_SECONDS: float = 0.3

## شمار کارت‌ها در هر ستون (اندیس ۰ = هزینه‌ی ۱).
var counts: Array[int] = [0, 0, 0, 0, 0, 0]
var _shown: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _peak: int = 1


func _init() -> void:
	custom_minimum_size = Vector2(216, 72)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## شمار کارت‌ها برای هر هزینه؛ هزینه‌ی ۰ در ستون ۱ و بیش از ۶ در ستون ۶+ می‌نشیند.
static func bucket(costs: Array[int]) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	for cost: int in costs:
		out[clampi(cost, 1, COLUMNS) - 1] += 1
	return out


func set_costs(costs: Array[int]) -> void:
	var next: Array[int] = bucket(costs)
	if next == counts:
		return
	counts = next
	_peak = maxi(3, counts.max())
	var tween: Tween = create_tween().set_parallel()
	for i: int in COLUMNS:
		tween.tween_method(_set_shown.bind(i), _shown[i], float(counts[i]), GROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_shown(value: float, i: int) -> void:
	_shown[i] = value
	queue_redraw()


func _draw() -> void:
	var slot: float = size.x / COLUMNS
	var bar_w: float = slot * 0.62
	var bottom: float = size.y - DIGIT_SIZE - 2.0
	for i: int in COLUMNS:
		# ستون ۱ در راست (چیدمان راست‌به‌چپ)
		var x: float = size.x - (i + 0.5) * slot - bar_w * 0.5
		draw_rect(Rect2(x, 0.0, bar_w, bottom), TRACK)
		var h: float = clampf(_shown[i] / _peak, 0.0, 1.05) * bottom
		if h > 0.5:
			draw_rect(Rect2(x, bottom - h, bar_w, h), BAR)
			draw_rect(Rect2(x, bottom - h, bar_w, minf(3.0, h)), BAR_TOP)
		var label: String = ("+" if i == COLUMNS - 1 else "") + Fa.digits(i + 1) # «+» پیش از رقم تا پس از شکل‌دهی راست‌به‌چپ «۶+» دیده شود
		var w: float = FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, DIGIT_SIZE).x
		draw_string(FONT, Vector2(x + bar_w * 0.5 - w * 0.5, size.y - 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, DIGIT_SIZE, DIGIT)
