class_name CommanderMedallion
extends ColorRect
## مدال گرد فرمانده (شیدر commander_medallion): تصویر assets/art/commanders/<id>.webp اگر باشد،
## وگرنه نیم‌تنه‌ی تاج‌دار؛ ready برق چرخان، used خاکستری.

const SHADER: Shader = preload("res://assets/shaders/commander_medallion.gdshader")
const PORTRAIT_DIR: String = "res://assets/art/commanders/"

var _commander_id: String = ""


static func make(side: float) -> CommanderMedallion:
	var m: CommanderMedallion = CommanderMedallion.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.custom_minimum_size = Vector2(side, side)
	m.size = m.custom_minimum_size
	m.material = ShaderMaterial.new()
	(m.material as ShaderMaterial).shader = SHADER
	return m


func set_commander(id: String) -> void:
	if id == _commander_id:
		return
	_commander_id = id
	var mat: ShaderMaterial = material as ShaderMaterial
	var path: String = PORTRAIT_DIR + id + ".webp"
	var has: bool = ResourceLoader.exists(path)
	mat.set_shader_parameter("has_portrait", has)
	if has:
		mat.set_shader_parameter("portrait", load(path))


func set_state(ready: bool, used: bool) -> void:
	var mat: ShaderMaterial = material as ShaderMaterial
	mat.set_shader_parameter("ready", 1.0 if ready else 0.0)
	mat.set_shader_parameter("used", 1.0 if used else 0.0)


## تصویر دلخواه به‌جای فرمانده (مثل سیمرغِ راهنما در آموزش).
func set_portrait(art: Texture2D) -> void:
	_commander_id = ""
	var mat: ShaderMaterial = material as ShaderMaterial
	mat.set_shader_parameter("has_portrait", true)
	mat.set_shader_parameter("portrait", art)
