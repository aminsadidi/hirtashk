class_name LocationLook
extends RefCounted
## ظاهر کاشی سنگر: منظره و رنگ آسمان هر سنگر برای location_tile.gdshader.
## سنگری که اینجا نیست منظره‌ی کوه می‌گیرد؛ سنگر پنهان مه آبی.

const TILE_SHADER: Shader = preload("res://assets/shaders/location_tile.gdshader")
const HIDDEN: int = 6
const ART_DIR: String = "res://assets/art/locations/"
const TILE_SIZE: Vector2 = Vector2(208.0, 132.0)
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
	"ivan_madain": [1, Color(0.16, 0.14, 0.42), Color(1.0, 0.72, 0.38), Color(0.16, 0.1, 0.14)],
	"tabriz": [0, Color(0.24, 0.08, 0.16), Color(1.0, 0.68, 0.34), Color(0.26, 0.12, 0.08)],
	"zurkhaneh": [5, Color(0.05, 0.12, 0.24), Color(0.85, 0.55, 0.3), Color(0.22, 0.08, 0.06)],
	"chahkooh": [0, Color(0.16, 0.24, 0.42), Color(1.0, 0.74, 0.42), Color(0.34, 0.17, 0.1)],
	"lavan": [3, Color(0.13, 0.13, 0.38), Color(1.0, 0.62, 0.46), Color(0.06, 0.08, 0.2)],
	"gahar": [0, Color(0.16, 0.26, 0.42), Color(1.0, 0.8, 0.5), Color(0.08, 0.2, 0.24)],
	"sahand": [0, Color(0.08, 0.2, 0.42), Color(1.0, 0.82, 0.55), Color(0.26, 0.16, 0.08)],
	"shushtar_mills": [1, Color(0.12, 0.26, 0.48), Color(0.96, 0.84, 0.6), Color(0.3, 0.18, 0.09)],
	"narin_castle": [4, Color(0.12, 0.18, 0.46), Color(1.0, 0.6, 0.32), Color(0.36, 0.18, 0.09)],
	"white_div_cave": [5, Color(0.12, 0.14, 0.3), Color(0.55, 0.65, 0.85), Color(0.06, 0.06, 0.14)],
}


static var _rules: Dictionary = {}


static func forget() -> void:
	_rules = {}


## متن کامل قانون سنگر (text_fa در data/locations/<id>.json)؛ نبود فایل یا متن = "".
static func rule_text(location_id: String) -> String:
	return _rule(location_id)[0]


## همان قانون، کوتاه (tile_fa) تا روی کاشی باریک درشت و خوانا باشد؛ متن کامل با لمس کاشی می‌آید.
static func tile_text(location_id: String) -> String:
	return _rule(location_id)[1].replace(" +", "\u00a0+").replace(" −", "\u00a0−") # عدد تنها در خط دوم نماند


static func _rule(location_id: String) -> PackedStringArray:
	if location_id.is_empty():
		return ["", ""]
	if not _rules.has(location_id):
		var text: String = ""
		var short: String = ""
		var path: String = "res://data/locations/%s.json" % location_id
		if ContentFiles.exists(path):
			var data: Variant = JSON.parse_string(ContentFiles.read(path))
			if data is Dictionary:
				text = String((data as Dictionary).get("text_fa", ""))
				short = String((data as Dictionary).get("tile_fa", text))
		_rules[location_id] = PackedStringArray([text, short])
	return _rules[location_id]


## ماده‌ی تازه‌ی کاشی؛ location_id خالی یعنی سنگر هنوز پنهان است.
static func tile_material(location_id: String, tile: Vector2 = TILE_SIZE) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = TILE_SHADER
	mat.set_shader_parameter("tile_size", tile)
	mat.set_shader_parameter("calm", SettingsStore.light())
	if location_id.is_empty():
		mat.set_shader_parameter("scenery", HIDDEN)
		return mat
	var look: Array = LOOKS.get(location_id, LOOKS["damavand"])
	mat.set_shader_parameter("scenery", look[0])
	mat.set_shader_parameter("sky_top", look[1])
	mat.set_shader_parameter("sky_bottom", look[2])
	mat.set_shader_parameter("ground_color", look[3])
	var art: Texture2D = art_for(location_id, "")
	mat.set_shader_parameter("has_art", art != null)
	if art != null:
		mat.set_shader_parameter("art_texture", art)
		mat.set_shader_parameter("art_rect", CardLook.cover_rect(art.get_size(), tile))
		var near: Texture2D = art_for(location_id, "_near")
		mat.set_shader_parameter("has_near", near != null)
		if near != null:
			mat.set_shader_parameter("near_texture", near)
	return mat


## تصویر سنگر از assets/art/locations/: <id>.jpg منظره، <id>_near.webp لایه‌ی جلو با شفافیت. نبود: null.
static func art_for(location_id: String, layer: String) -> Texture2D:
	for ext: String in CardLook.ART_EXTENSIONS:
		var path: String = ART_DIR + location_id + layer + ext
		if ContentFiles.has_art(path):
			return ContentFiles.texture(path)
	return null
