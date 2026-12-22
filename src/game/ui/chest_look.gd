class_name ChestLook
extends RefCounted
## صندوق گنج شیدری (chest.gdshader) با رنگ هر نوع؛ در صفحه‌ی صندوق‌ها و صفحه‌ی نتیجه.

const SHADER: Shader = preload("res://assets/shaders/chest.gdshader")
## [روشن بدنه، تیره‌ی بدنه، نوار فلزی]؛ طلایی = لاجورد با نوار زر.
const LOOKS: Dictionary = {
	"wood": [Color(0.62, 0.36, 0.18), Color(0.32, 0.16, 0.07), Color(0.86, 0.6, 0.34)],
	"silver": [Color(0.56, 0.62, 0.78), Color(0.22, 0.25, 0.38), Color(0.92, 0.95, 1.0)],
	"gold": [Color(0.22, 0.32, 0.82), Color(0.06, 0.09, 0.32), Color(1.0, 0.8, 0.36)],
}


## ColorRect تازه با ماده‌ی صندوق به اندازه‌ی size.
static func make(size: Vector2) -> ColorRect:
	var art: ColorRect = ColorRect.new()
	# پیش از اندازه دادن: جهت در اولین محاسبه‌ی جا ذخیره می‌شود و بیرون از درخت دیگر عوض نمی‌شود
	art.layout_direction = Control.LAYOUT_DIRECTION_LTR
	art.custom_minimum_size = size
	art.size = size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("aspect", size.x / size.y)
	art.material = mat
	return art


## status: empty / locked / unlocking / ready (مثل ChestSlots.status).
static func style(art: ColorRect, type: String, status: String) -> void:
	var mat: ShaderMaterial = art.material as ShaderMaterial
	mat.set_shader_parameter("empty", 1.0 if status == "empty" else 0.0)
	mat.set_shader_parameter("ready", 1.0 if status == "ready" else 0.0)
	mat.set_shader_parameter("unlocking", 1.0 if status == "unlocking" else 0.0)
	if LOOKS.has(type):
		var look: Array = LOOKS[type]
		mat.set_shader_parameter("body_light", look[0])
		mat.set_shader_parameter("body_dark", look[1])
		mat.set_shader_parameter("band_color", look[2])
