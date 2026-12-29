class_name SkyLook
extends RefCounted
## رنگ‌های هر آسمان برای شیدر battle_background؛ همه تیره می‌مانند تا متن و کارت‌ها خوانا باشند.

const SHADER: Shader = preload("res://assets/shaders/battle_background.gdshader")
const COLORS: Dictionary = {
	"night": [Color(0.03, 0.03, 0.12), Color(0.13, 0.08, 0.32), Color(0.95, 0.45, 0.32), Color(0.12, 0.2, 0.62), Color(0.98, 0.8, 0.42)],
	"dawn": [Color(0.05, 0.09, 0.25), Color(0.24, 0.2, 0.45), Color(1.0, 0.68, 0.5), Color(0.2, 0.4, 0.75), Color(1.0, 0.86, 0.6)],
	"desert": [Color(0.12, 0.04, 0.1), Color(0.38, 0.12, 0.16), Color(1.0, 0.55, 0.2), Color(0.55, 0.16, 0.2), Color(1.0, 0.74, 0.32)],
	"yalda": [Color(0.09, 0.01, 0.05), Color(0.3, 0.03, 0.13), Color(0.85, 0.16, 0.24), Color(0.5, 0.04, 0.2), Color(1.0, 0.7, 0.45)],
	"gulf": [Color(0.01, 0.06, 0.12), Color(0.02, 0.2, 0.3), Color(0.2, 0.8, 0.72), Color(0.02, 0.35, 0.5), Color(0.7, 1.0, 0.88)],
	"golden": [Color(0.05, 0.035, 0.02), Color(0.2, 0.13, 0.06), Color(1.0, 0.72, 0.25), Color(0.4, 0.26, 0.08), Color(1.0, 0.85, 0.45)],
}
const PARAMS: Array[String] = ["sky_top", "sky_mid", "horizon", "lapis", "gold"]

## آسمان کنونی در حافظه، تا هر صفحه فایل ذخیره را نخواند؛ "" = هنوز خوانده نشده.
static var _current: String = ""
## مناسبت امروز (خانه می‌گذارد)؛ آسمان پیش‌فرض رنگ همان روز را می‌گیرد. آسمانی که بازیکن خودش برداشته دست نمی‌خورد.
static var feast: String = ""


static func current() -> String:
	if _current == "":
		var save: SaveData = PlayerData.load()
		_current = Skies.current(save.player, save.story_khan)
	return _current


static func set_current(id: String) -> void:
	_current = id


## ماده بین صفحه‌ها مشترک است، پس همیشه همه‌ی رنگ‌ها نوشته می‌شوند.
static func apply(mat: ShaderMaterial, id: String = "") -> void:
	var colors: Array = COLORS.get(id if id != "" else current(), COLORS[Skies.DEFAULT])
	if id == "" and feast != "" and current() == Skies.DEFAULT:
		colors = OccasionLook.colors(feast)
	for i: int in PARAMS.size():
		mat.set_shader_parameter(PARAMS[i], colors[i])


## زمینه‌ی همین صفحه پس از انتخاب تازه (ماده درون BakedShader است).
static func refresh(background: Node) -> void:
	if background != null and background.has_meta("baked_viewport"):
		apply(BakedShader.material_of(background as CanvasItem))
		BakedShader.redraw(background as CanvasItem)


static func preview(id: String, size: Vector2) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.custom_minimum_size = size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("detail", 0.0)
	mat.set_shader_parameter("aspect", size.x / size.y)
	mat.set_shader_parameter("moon_pos", Vector2(size.x / size.y * 0.72, 0.24))
	apply(mat, id)
	rect.material = mat
	return rect
