class_name CinemaLayer
extends TextureRect
## یک لایه از صحنه‌ی چندلایه‌ی داستان. depth می‌گوید دوربین چقدر جابه‌جایش می‌کند (۰ دور، ۱ نزدیک).

const SHADER: Shader = preload("res://assets/shaders/cinema_layer.gdshader")
const SMOKE: Texture2D = preload("res://assets/art/prologue/smoke.png")

var depth: float = 0.5
## مرکز لایه به کسر صفحه.
var at: Vector2 = Vector2(0.5, 0.5)
var zoom: float = 1.0
var spin: float = 0.0
var mat: ShaderMaterial


## width: پهنای لایه به کسر پهنای صفحه؛ ۰ یعنی همه‌ی صفحه را (با حاشیه‌ی حرکت دوربین) بپوشاند.
static func make(host: Control, art: Texture2D, layer_depth: float, center: Vector2 = Vector2(0.5, 0.5), width: float = 0.0, shader: Shader = SHADER) -> CinemaLayer:
	var l: CinemaLayer = CinemaLayer.new()
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.stretch_mode = TextureRect.STRETCH_SCALE
	l.texture = art
	l.depth = layer_depth
	l.at = center
	l.mat = ShaderMaterial.new()
	l.mat.shader = shader
	l.mat.set_shader_parameter("smoke", SMOKE)
	l.material = l.mat
	host.add_child(l)
	var area: Vector2 = host.size
	var art_size: Vector2 = art.get_size()
	var k: float = area.x * width / art_size.x if width > 0.0 else maxf(area.x / art_size.x, area.y / art_size.y) * COVER_MARGIN
	l.size = art_size * k
	l.pivot_offset = l.size * 0.5
	return l


## حاشیه‌ی لایه‌ی تمام‌صفحه تا لبه‌اش با حرکت دوربین پیدا نشود.
const COVER_MARGIN: float = 1.14


## لایه را برای دوربین (جابه‌جایی به کسر صفحه و بزرگ‌نمایی) می‌چیند.
func frame(area: Vector2, camera: Vector2, camera_zoom: float, clock: float) -> void:
	var z: float = 1.0 + (camera_zoom - 1.0) * depth
	var center: Vector2 = (at - Vector2(0.5, 0.5) - camera * depth) * area * z + area * 0.5
	position = center - pivot_offset
	scale = Vector2(cos(spin), 1.0) * zoom * z
	mat.set_shader_parameter("clock", clock)


func fx(key: String, value: Variant) -> void:
	mat.set_shader_parameter(key, value)
