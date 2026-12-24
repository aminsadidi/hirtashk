class_name LaunchScreen
extends CanvasLayer
## پرده‌ی آغاز بازی: نقاشی هیرتاشک و قهرمان‌ها، نام بازی، نوار بارگذاری و یک نکته.
## چیدمانش همان boot.png است (tools/brand/make_launch.cjs)، پس از تصویر آغاز موتور به این‌جا پرشی دیده نمی‌شود.
## reveal() صبر می‌کند تا نوار پر شود و صفحه‌ی تازه بنشیند، بعد کنار می‌رود.

const PICTURE: Texture2D = preload("res://assets/brand/launch.webp")
const LOGO: Texture2D = preload("res://assets/brand/logo.webp")
const OPENING: Shader = preload("res://assets/shaders/launch_picture.gdshader")
const LAYER: int = 118
const OPEN_SECONDS: float = 0.6
## خانه در شروع اول به مقدمه می‌رود؛ بیش از این برایش نمی‌مانیم.
const MAX_WAIT_SECONDS: float = 3.0
## صبر برای صفحه‌های کناری خانه؛ اگر نرسیدند پشت سر ساخته می‌شوند.
const WARM_SECONDS: float = 1.5
const FILL_SPEED: float = 1.6
const TIPS: Array[String] = ["RESULT_TIP_ERA", "RESULT_TIP_RETREAT", "RESULT_TIP_REVEAL", "RESULT_TIP_FARMAN", "RESULT_TIP_HIDDEN", "RESULT_TIP_FARR"]
## جای نام بازی در نقاشی.
const LOGO_RECT: Rect2 = Rect2(170, 268, 740, 384.8)
const BAR_SIZE: Vector2 = Vector2(560, 38)
const BAR_BOTTOM: float = 96.0

## پرده روی صفحه است؛ خانه کارهای سنگینش را همین حالا می‌کند.
static var covering: bool = false

## مقداری که نوار آرام به آن می‌رسد.
var goal: float = 0.0
var shown: float = 0.0
var _opening: bool = false
var _time: float = 0.0
var _picture: TextureRect
var _mat: ShaderMaterial
var _front: Control
var _logo: TextureRect
var _fill: Panel
var _shine: Panel
var _percent: Label


func _ready() -> void:
	covering = true
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s: Vector2 = get_tree().root.get_visible_rect().size
	_picture = TextureRect.new()
	_picture.texture = PICTURE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_mat = ShaderMaterial.new()
	_mat.shader = OPENING
	_mat.set_shader_parameter("screen_px", s)
	_picture.material = _mat
	_place(self, _picture, Rect2(Vector2.ZERO, s))
	_picture.mouse_filter = Control.MOUSE_FILTER_STOP # خانه‌ی نیمه‌آماده زیر پرده لمس نمی‌شود
	_front = Control.new()
	_place(self, _front, Rect2(Vector2.ZERO, s))
	if not SettingsStore.light():
		_front.add_child(_dust(s))
	_logo = TextureRect.new()
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(_front, _logo, logo_rect(s))
	_logo.pivot_offset = _logo.size * 0.5
	_build_bar(s)


## جای نام بازی، وقتی نقاشی همه‌ی صفحه را می‌پوشاند.
static func logo_rect(s: Vector2) -> Rect2:
	var art: Vector2 = PICTURE.get_size()
	var k: float = maxf(s.x / art.x, s.y / art.y)
	return Rect2(s * 0.5 + (LOGO_RECT.position - art * 0.5) * k, LOGO_RECT.size * k)


func _place(parent: Node, c: Control, r: Rect2) -> void:
	c.layout_direction = Control.LAYOUT_DIRECTION_LTR # وگرنه چیدمان راست‌به‌چپ جایش را آینه می‌کند
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.position = r.position
	c.size = r.size


func _box(color: Color, radius: float, border: int = 0, rim: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(int(radius))
	b.set_border_width_all(border)
	b.border_color = rim
	return b


func _build_bar(s: Vector2) -> void:
	var at: Vector2 = Vector2((s.x - BAR_SIZE.x) * 0.5, s.y - BAR_BOTTOM - BAR_SIZE.y)
	var track: Panel = Panel.new()
	var box: StyleBoxFlat = _box(Color(0.05, 0.03, 0.17, 0.9), BAR_SIZE.y * 0.5, 3, Color(1.0, 0.78, 0.3))
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 8
	track.add_theme_stylebox_override("panel", box)
	_place(_front, track, Rect2(at, BAR_SIZE))
	_fill = Panel.new()
	_fill.add_theme_stylebox_override("panel", _box(Color(0.15, 0.78, 0.86), BAR_SIZE.y * 0.5 - 5.0))
	_fill.clip_contents = true
	_place(track, _fill, Rect2(5, 5, 0, BAR_SIZE.y - 10.0))
	_shine = Panel.new()
	_shine.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.38), 4))
	_place(_fill, _shine, Rect2(10, 4, 0, 6))
	_percent = Label.new()
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_percent.add_theme_font_size_override("font_size", 23)
	_outline(_percent)
	_place(track, _percent, Rect2(Vector2.ZERO, BAR_SIZE))
	var tip: Label = Label.new()
	tip.text = tr(TIPS.pick_random())
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP # پیش از دانستن پهنا، بلندی برچسبِ شکسته بیش از اندازه است و متنِ ته‌چین گم می‌شود
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.text_direction = Control.TEXT_DIRECTION_RTL
	tip.add_theme_font_size_override("font_size", 25)
	tip.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_outline(tip)
	_place(_front, tip, Rect2(60, at.y - 96, s.x - 120, 84))


func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.17))
	l.add_theme_constant_override("outline_size", 8)


## غبار طلایی نور خورشید.
func _dust(s: Vector2) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = Vector2(s.x * 0.5, s.y * 0.6)
	p.amount = 34
	p.lifetime = 5.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(s.x * 0.5, s.y * 0.32)
	p.direction = Vector2(0.3, -1.0)
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 46.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.9
	p.color = Color(1.0, 0.9, 0.55, 0.75)
	p.texture = _mote()
	var fade: Curve = Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.4, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = fade
	return p



func _mote() -> GradientTexture2D:
	var g: GradientTexture2D = GradientTexture2D.new()
	g.width = 16
	g.height = 16
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return g


func _process(delta: float) -> void:
	_time += delta
	shown = move_toward(shown, goal, delta * FILL_SPEED * maxf(goal - shown, 0.25))
	_fill.size.x = maxf((BAR_SIZE.x - 10.0) * shown, BAR_SIZE.y - 10.0)
	_shine.size.x = _fill.size.x - 20.0
	_percent.text = Fa.digits("%d٪" % roundi(shown * 100.0))
	if not SettingsStore.light():
		_mat.set_shader_parameter("time", _time)
		_logo.scale = Vector2.ONE * (1.0 + 0.018 * sin(_time * 2.2))


## پرده وقتی کنار می‌رود که نوار پر و صفحه‌ی تازه آماده باشد.
func reveal() -> void:
	if _opening:
		return
	_opening = true
	goal = 1.0
	var waited: float = 0.0
	var settled: int = 0
	while waited < MAX_WAIT_SECONDS and (settled < 4 or shown < 0.995):
		await get_tree().process_frame
		waited += get_process_delta_time()
		var moving: bool = is_instance_valid(ScreenTransition._live) and not ScreenTransition._live.is_queued_for_deletion()
		settled = 0 if get_tree().current_scene == null or moving or _still_building(waited) else settled + 1
	covering = false
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Tween = create_tween()
	t.tween_property(_front, "modulate:a", 0.0, OPEN_SECONDS * 0.4)
	t.parallel().tween_property(_logo, "position:y", _logo.position.y - 60.0, OPEN_SECONDS * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_method(func(v: float) -> void: _mat.set_shader_parameter("open", v), 0.0, 1.0, OPEN_SECONDS) \
		.set_delay(OPEN_SECONDS * 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(queue_free)


func _still_building(waited: float) -> bool:
	var home: HomeMenu = get_tree().current_scene as HomeMenu
	return home != null and waited < WARM_SECONDS and not home.is_warm()


func _exit_tree() -> void:
	covering = false
