class_name NowruzTable
extends TextureRect
## سفره‌ی نوروز: هر برد جشن یک چیز را روی سفره می‌گذارد و همان‌جای نقاشی رنگ می‌گیرد. چیز هفتم آینه است و همه‌ی سفره را بیدار می‌کند.
## لمس هر چیزِ روشن، سخنش را می‌گوید.

## سخن تازه‌ای باید نشان داده شود (شماره‌ی چیز، از صفر).
signal spoke(index: int)

const SHADER: Shader = preload("res://assets/shaders/nowruz_table.gdshader")
## جای هر چیز در نقاشی ۸۰۰ در ۴۹۲: مرکز و شعاع.
const PAINTING: Vector2 = Vector2(800, 492)
const THINGS: Array[Dictionary] = [
	{"id": "SABZEH", "at": Vector2(321, 397), "r": Vector2(90, 80)},
	{"id": "SIB", "at": Vector2(535, 408), "r": Vector2(92, 72)},
	{"id": "SIR", "at": Vector2(131, 417), "r": Vector2(50, 42)},
	{"id": "SOMAGH", "at": Vector2(191, 451), "r": Vector2(42, 30)},
	{"id": "SERKEH", "at": Vector2(648, 465), "r": Vector2(40, 28)},
	{"id": "SONBOL", "at": Vector2(231, 252), "r": Vector2(74, 168)},
	{"id": "AYENEH", "at": Vector2(607, 275), "r": Vector2(76, 124)},
]
const LIGHT_SECONDS: float = 1.1

var count: int = 0
var _mat: ShaderMaterial


## wins: بردهای این نوروز. fresh = آخرین چیز همین حالا گذاشته شده و آرام روشن می‌شود.
static func make(wins: int, fresh: bool = true) -> NowruzTable:
	var t: NowruzTable = NowruzTable.new()
	t.name = "NowruzTable"
	t.count = clampi(wins, 0, THINGS.size())
	t.texture = load(FestivalRun.PICTURES["nowruz"])
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t._mat = ShaderMaterial.new()
	t._mat.shader = SHADER
	t.material = t._mat
	var spots: Array[Vector4] = []
	for thing: Dictionary in THINGS:
		var at: Vector2 = thing["at"] / PAINTING
		var r: Vector2 = thing["r"] / PAINTING
		spots.append(Vector4(at.x, at.y, r.x, r.y))
	t._mat.set_shader_parameter("spot", spots)
	t._light(0.0 if fresh and t.count > 0 else 1.0)
	return t


func _ready() -> void:
	if count > 0 and is_equal_approx(float(_mat.get_shader_parameter("lit")[count - 1]), 0.0):
		create_tween().tween_method(_light, 0.0, 1.0, LIGHT_SECONDS).set_delay(0.45).set_trans(Tween.TRANS_SINE)


## k: چیز آخر چقدر روشن شده.
func _light(k: float) -> void:
	var lit: PackedFloat32Array = []
	var glow: PackedFloat32Array = []
	for i: int in THINGS.size():
		lit.append(1.0 if i < count - 1 else (k if i == count - 1 else 0.0))
		glow.append(sin(k * PI) if i == count - 1 else 0.0)
	_mat.set_shader_parameter("lit", lit)
	_mat.set_shader_parameter("glow", glow)
	_mat.set_shader_parameter("awake", k if count == THINGS.size() else 0.0)


static func word(index: int) -> String:
	return TranslationServer.translate("NOWRUZ_" + String(THINGS[index]["id"]))


## نام کوتاه؛ سخن هر چیز با نامش شروع می‌شود و آینه جداست.
static func thing_name(index: int) -> String:
	return word(index).get_slice(":", 0) if index < THINGS.size() - 1 else String(TranslationServer.translate("NOWRUZ_MIRROR"))


func _gui_input(event: InputEvent) -> void:
	var tap: InputEventMouseButton = event as InputEventMouseButton
	if tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	var i: int = thing_at(tap.position)
	if i >= 0:
		accept_event()
		Sfx.play("select")
		spoke.emit(i)


## چیزِ روشنِ زیر انگشت؛ -۱ = هیچ.
func thing_at(point: Vector2) -> int:
	var best: int = -1
	var near: float = 1.25
	for i: int in count:
		var d: float = ((point / size * PAINTING - THINGS[i]["at"]) / THINGS[i]["r"]).length()
		if d < near:
			near = d
			best = i
	return best
