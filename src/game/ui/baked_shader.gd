class_name BakedShader
extends Node
## کارایی گوشی: شیدر تمام‌صفحه‌ی پس‌زمینه گران‌ترین کار هر فریم است. همان شیدر با همان ماده در یک SubViewport به اندازه‌ی
## طراحی (۷۲۰ پهن) رسم می‌شود، ولی هر بار فقط یک نوار از STRIPS نوار. پس هزینه‌ی همه‌ی فریم‌ها کم و یکسان است؛
## کشیدن کل صفحه در یک فریم از هر سه فریم، همان لگ ریز را می‌ساخت. ستاره و ابر آن‌قدر آهسته‌اند که درز نوارها دیده نمی‌شود.
## اخگرها (تنها چیز تند پس‌زمینه) جدا و در همه‌ی فریم‌ها کشیده می‌شوند.

const STRIPS: int = 8
## روی گوشی ۹۰ یا ۱۲۰ هرتز هم بیش از این تعداد نوار در ثانیه لازم نیست.
const STRIPS_PER_SECOND: float = 60.0
## سقف عرض بافت (واحد طراحی)؛ از عرض صفحه‌ی ۷۲۰ بیشتر لازم نیست.
const MAX_WIDTH: float = 720.0
const EMBERS: int = 18
const EMBER_SHADER: Shader = preload("res://assets/shaders/embers.gdshader")

var _rect: ColorRect
var _viewport: SubViewport
var _clip: Control
var _inner: ColorRect
var _embers: MeshInstance2D
var _strip: int = 0
var _due: float = 0.0
## تا این شماره فریم، کل صفحه رسم می‌شود نه نوار.
var _full_until: int = 0


## rect: ColorRect با ShaderMaterial. ماده به یک ColorRect درون SubViewport می‌رود و rect فقط تصویر آن را نشان می‌دهد
## (فرزندان rect، مثل ذرات، دست نمی‌خورند). برمی‌گرداند: SubViewport (یا null اگر کاری نشد).
static func apply(rect: ColorRect) -> SubViewport:
	var mat: ShaderMaterial = rect.material as ShaderMaterial
	if mat == null or rect.has_meta("baked_viewport"):
		return null
	var baker: BakedShader = BakedShader.new()
	baker.name = "Baker"
	baker._setup(rect, mat)
	return baker._viewport


## ماده‌ی پس‌زمینه پس از apply (برای عوض کردن رنگ آسمان).
static func material_of(rect: CanvasItem) -> ShaderMaterial:
	return (rect.get_meta("baked_inner") as CanvasItem).material as ShaderMaterial if rect.has_meta("baked_inner") else null


## رنگ‌ها عوض شد: کل صفحه یک‌جا از نو، نه نوار به نوار.
static func redraw(rect: CanvasItem) -> void:
	if rect.has_meta("baker"):
		(rect.get_meta("baker") as BakedShader)._draw_all()


func _setup(rect: ColorRect, mat: ShaderMaterial) -> void:
	_rect = rect
	_viewport = SubViewport.new()
	_viewport.name = "BakedViewport"
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_clip)
	_inner = ColorRect.new()
	_inner.material = mat
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_inner)
	var shown: TextureRect = TextureRect.new()
	shown.name = "BakedTexture"
	shown.texture = _viewport.get_texture()
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.material = null
	rect.color = Color(0, 0, 0, 0)
	rect.add_child(shown)
	rect.move_child(shown, 0)
	if mat.get_shader_parameter("detail") == null or float(mat.get_shader_parameter("detail")) > 0.5:
		_embers = _make_embers()
		shown.add_child(_embers)
	rect.add_child(_viewport)
	rect.set_meta("baked_viewport", _viewport)
	rect.set_meta("baked_inner", _inner)
	rect.set_meta("baker", self)
	rect.add_child(self)
	rect.resized.connect(_fit)
	_fit()


func _fit() -> void:
	var s: Vector2 = _rect.size
	var k: float = minf(1.0, MAX_WIDTH / maxf(s.x, 1.0))
	var px: Vector2i = Vector2i(maxi(int(s.x * k), 8), maxi(int(s.y * k), 8))
	if _viewport.size != px:
		_viewport.size = px
		_inner.size = Vector2(px)
	_draw_all()


## دو فریم پشت هم: در اولین فریم یک صفحه‌ی تازه (یا پس از برگشتن) هنوز چیزی برای کشیدن آماده نیست و بافت خالی می‌ماند؛
## اگر همان‌جا نوبت نوارها می‌شد، بقیه‌ی صفحه تا یک دور کامل خاکستری بود.
func _draw_all() -> void:
	_full_until = Engine.get_frames_drawn() + 2
	_draw_full()
	if _embers != null:
		var mat: ShaderMaterial = _embers.material as ShaderMaterial
		mat.set_shader_parameter("area", _rect.size)
		var gold: Variant = (_inner.material as ShaderMaterial).get_shader_parameter("gold")
		if gold != null:
			mat.set_shader_parameter("gold", gold)


func _draw_full() -> void:
	# یک بار پاک شود (بدون آن آلفای بافت صفر می‌ماند و چیزی دیده نمی‌شود)؛ موتور بعدش خودش NEVER می‌گذارد و نوارهای قبلی می‌مانند
	_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_show_strip(0.0, float(_viewport.size.y))
	_strip = 0
	_due = 0.0


## اندروید گاهی بافت‌ها را هنگام رفتن به پس‌زمینه دور می‌ریزد.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _viewport != null:
		_draw_all()


func _process(delta: float) -> void:
	if Engine.get_frames_drawn() < _full_until:
		_draw_full()
		return
	if not _rect.is_visible_in_tree():
		return
	_due += delta * STRIPS_PER_SECOND
	if _due < 1.0:
		return
	_due = minf(_due - 1.0, 1.0) # پس از یک فریم کند، عقب‌افتادگی جبران نمی‌شود
	var h: float = float(_viewport.size.y)
	var top: float = floorf(h * _strip / STRIPS)
	_show_strip(top, ceilf(h * (_strip + 1) / STRIPS) - top)
	_strip = (_strip + 1) % STRIPS


func _show_strip(top: float, height: float) -> void:
	_clip.position = Vector2(0.0, top)
	_clip.size = Vector2(_viewport.size.x, height)
	_inner.position = Vector2(0.0, -top)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _make_embers() -> MeshInstance2D:
	var spots: PackedVector3Array = []
	var corners: PackedVector2Array = []
	for i: int in EMBERS:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			spots.append(Vector3(i, 0.0, 0.0))
			corners.append(c)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_TEX_UV] = corners
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-200, -200, 0), Vector3(4400, 5400, 1)) # جا را شیدر می‌دهد؛ حذف نشود
	var node: MeshInstance2D = MeshInstance2D.new()
	node.name = "Embers"
	node.mesh = mesh
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = EMBER_SHADER
	mat.set_shader_parameter("count", float(EMBERS))
	node.material = mat
	return node
