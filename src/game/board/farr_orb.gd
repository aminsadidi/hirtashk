class_name FarrOrb
extends Control
## گوی فرّ پایین صفحه: عدد فرّ مانده وسط کره‌ی طلایی و حلقه‌ای که با خرج شدن فرّ کم می‌شود.

const SHADER: Shader = preload("res://assets/shaders/farr_orb.gdshader")
const BLEED: float = 18.0

var _art: ColorRect
var _fill: float = 1.0


func _ready() -> void:
	_art = ColorRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.show_behind_parent = true
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	_art.material = mat
	add_child(_art)
	move_child(_art, 0)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.offset_left = -BLEED
	_art.offset_top = -BLEED
	_art.offset_right = BLEED
	_art.offset_bottom = BLEED


## حلقه و روشنی گوی؛ اگر عدد عوض شده باشد یک ضربان کوتاه می‌زند.
func show_farr(current: int, maximum: int) -> void:
	var mat: ShaderMaterial = _art.material as ShaderMaterial
	var fill: float = float(current) / float(maximum) if maximum > 0 else 0.0
	if not is_equal_approx(_fill, fill):
		var tween: Tween = create_tween()
		tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("pulse", v), 1.0, 0.0, 0.45)
	_fill = fill
	mat.set_shader_parameter("fill", fill)
