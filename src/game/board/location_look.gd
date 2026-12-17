class_name LocationLook
extends RefCounted
## ظاهر کاشی سنگر: منظره و رنگ آسمان هر سنگر برای location_tile.gdshader.
## سنگری که اینجا نیست منظره‌ی کوه می‌گیرد؛ سنگر پنهان مه آبی.

const TILE_SHADER: Shader = preload("res://assets/shaders/location_tile.gdshader")
const HIDDEN: int = 6
## شناسه -> [منظره، آسمان بالا، آسمان پایین، زمین]؛ منظره: ۰ کوه، ۱ ستون، ۲ جنگل، ۳ دریا، ۴ کویر، ۵ غار.
const LOOKS: Dictionary = {
	"damavand": [0, Color(0.18, 0.1, 0.4), Color(1.0, 0.62, 0.36), Color(0.17, 0.08, 0.25)],
	"bisotun": [0, Color(0.24, 0.12, 0.3), Color(0.95, 0.6, 0.45), Color(0.3, 0.14, 0.18)],
	"tange_pars": [0, Color(0.32, 0.1, 0.12), Color(1.0, 0.55, 0.3), Color(0.22, 0.07, 0.07)],
	"takht_jamshid": [1, Color(0.42, 0.14, 0.06), Color(0.97, 0.78, 0.45), Color(0.24, 0.09, 0.04)],
	"gilan_forest": [2, Color(0.04, 0.21, 0.25), Color(0.7, 0.88, 0.6), Color(0.04, 0.16, 0.15)],
	"persian_gulf": [3, Color(0.1, 0.2, 0.5), Color(1.0, 0.7, 0.45), Color(0.05, 0.07, 0.18)],
	"kavir_lut": [4, Color(0.55, 0.2, 0.1), Color(1.0, 0.78, 0.45), Color(0.35, 0.14, 0.06)],
	"arg_bam": [4, Color(0.3, 0.12, 0.25), Color(1.0, 0.66, 0.4), Color(0.4, 0.16, 0.08)],
	"white_div_cave": [5, Color(0.12, 0.14, 0.3), Color(0.55, 0.65, 0.85), Color(0.06, 0.06, 0.14)],
}


## ماده‌ی تازه‌ی کاشی؛ location_id خالی یعنی سنگر هنوز پنهان است.
static func tile_material(location_id: String) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = TILE_SHADER
	if location_id.is_empty():
		mat.set_shader_parameter("scenery", HIDDEN)
		return mat
	var look: Array = LOOKS.get(location_id, LOOKS["damavand"])
	mat.set_shader_parameter("scenery", look[0])
	mat.set_shader_parameter("sky_top", look[1])
	mat.set_shader_parameter("sky_bottom", look[2])
	mat.set_shader_parameter("ground_color", look[3])
	return mat
