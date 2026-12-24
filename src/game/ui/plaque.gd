class_name Plaque
extends ColorRect
## لوح کتیبه‌ای پشت دکمه‌ها و قاب‌ها (plaque.gdshader). یک خانواده برای همه‌جا، تا رابط بازی یکدست باشد:
## GOLD = کار اصلی صفحه (فقط یکی)، TURQUOISE = انتخاب‌شده، LAPIS = دکمه‌ی عادی، TRAY = قاب فرورفته، READY = جایزه‌ی آماده.

enum Kind { GOLD, TURQUOISE, LAPIS, TRAY, READY }

const SHADER: Shader = preload("res://assets/shaders/plaque.gdshader")
const PAD: float = 14.0
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]
const DEFAULTS: Dictionary = {
	"scoop": 13.0, "tip": 0.0, "depth": 7.0, "rim": 4.0, "inner_line": 1.0, "motif": 0.16, "motif_size": 38.0, "gloss": 1.0,
	"sunken": 0.0, "niche": 0.0, "shine": 0.0, "glow": 0.0,
	"rim_light": Color(1.0, 0.89, 0.58), "rim_dark": Color(0.56, 0.34, 0.1), "motif_color": Color(0.7, 0.8, 1.0),
}
const LOOKS: Dictionary = {
	Kind.GOLD: {
		"face_top": Color(1.0, 0.82, 0.36), "face_bottom": Color(0.88, 0.47, 0.07), "side": Color(0.42, 0.18, 0.03),
		"rim_light": Color(1.0, 0.97, 0.8), "rim_dark": Color(0.72, 0.38, 0.06), "motif_color": Color(0.55, 0.24, 0.02), "motif": 0.34, "rim": 5.0,
	},
	Kind.TURQUOISE: {
		"face_top": Color(0.16, 0.7, 0.66), "face_bottom": Color(0.03, 0.32, 0.38), "side": Color(0.01, 0.13, 0.17),
		"motif_color": Color(0.75, 1.0, 0.95),
	},
	Kind.LAPIS: {"face_top": Color(0.2, 0.31, 0.78), "face_bottom": Color(0.07, 0.1, 0.36), "side": Color(0.03, 0.04, 0.16)},
	Kind.TRAY: {
		"face_top": Color(0.05, 0.06, 0.19), "face_bottom": Color(0.09, 0.12, 0.32), "side": Color(0.03, 0.04, 0.16),
		"depth": 0.0, "rim": 2.5, "sunken": 1.0, "inner_line": 0.0, "motif": 0.07, "gloss": 0.0,
		"rim_light": Color(0.86, 0.7, 0.42), "rim_dark": Color(0.4, 0.27, 0.12),
	},
	Kind.READY: {
		"face_top": Color(0.62, 0.4, 0.1), "face_bottom": Color(0.24, 0.12, 0.04), "side": Color(0.16, 0.07, 0.02),
		"motif_color": Color(1.0, 0.85, 0.45), "glow": 1.0,
	},
}

var kind: Kind = Kind.LAPIS
var _painted: bool = false

var _extra: Dictionary = {}


## لوح را پشت host می‌گذارد و پس‌زمینه‌ی خود host را برمی‌دارد. extra پارامترهای شیدر را عوض می‌کند.
static func attach(host: Control, look: Kind, extra: Dictionary = {}) -> Plaque:
	var plaque: Plaque = make(look, extra)
	plaque.show_behind_parent = true
	host.add_child(plaque, false, Node.INTERNAL_MODE_FRONT)
	plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -int(PAD))
	if host is Button:
		for state: String in STATES:
			host.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return plaque


static func make(look: Kind, extra: Dictionary = {}) -> Plaque:
	var plaque: Plaque = Plaque.new()
	plaque.name = "Plaque"
	plaque.layout_direction = Control.LAYOUT_DIRECTION_LTR
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	plaque.material = mat
	plaque._extra = extra
	plaque.resized.connect(func() -> void: mat.set_shader_parameter("box", plaque.size))
	plaque.set_kind(look)
	return plaque


func set_kind(look: Kind) -> void:
	if _painted and look == kind: # خانه هر ثانیه تازه می‌شود؛ رنگ همان است
		return
	_painted = true
	kind = look
	var values: Dictionary = DEFAULTS.duplicate()
	values.merge(LOOKS[look], true)
	values.merge(_extra, true)
	values["pad"] = PAD
	if SettingsStore.light():
		values["shine"] = 0.0
	for key: String in values:
		(material as ShaderMaterial).set_shader_parameter(key, values[key])


func set_param(key: String, value: Variant) -> void:
	_extra[key] = value
	(material as ShaderMaterial).set_shader_parameter(key, value)
