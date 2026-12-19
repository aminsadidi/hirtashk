class_name FarrOrb
extends Control
## گوی فرّ پایین صفحه: عدد فرّ مانده وسط کره‌ی طلایی و حلقه‌ای که با خرج شدن فرّ کم می‌شود.

const SHADER: Shader = preload("res://assets/shaders/farr_orb.gdshader")
const BLEED: float = 18.0
const REFILL_SECONDS: float = 0.7
const SPEND_SECONDS: float = 0.25

var _art: ColorRect
var _fill: float = 1.0
var _tween: Tween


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


## حلقه‌ی بخش‌بخش (یک بخش برای هر فرّ نوبت) و مایع درون گوی. پر شدن (نوبت تازه) آرام بالا می‌رود
## و بخش‌ها یکی‌یکی روشن می‌شوند؛ خرج شدن تند پایین می‌آید. هر تغییر یک ضربان و پرش کوچک دارد.
func show_farr(current: int, maximum: int) -> void:
	var mat: ShaderMaterial = _art.material as ShaderMaterial
	var fill: float = float(current) / float(maximum) if maximum > 0 else 0.0
	mat.set_shader_parameter("segments", maximum)
	if not is_equal_approx(_fill, fill):
		var rising: bool = fill > _fill
		if _tween != null:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_set_fill, _fill, fill, REFILL_SECONDS if rising else SPEND_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter("pulse", v), 1.0, 0.0, 0.45)
		pivot_offset = size / 2.0
		scale = Vector2.ONE * (1.12 if rising else 0.92)
		_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fill = fill


func _set_fill(v: float) -> void:
	(_art.material as ShaderMaterial).set_shader_parameter("fill", v)
