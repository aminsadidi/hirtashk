class_name ScreenTransition
extends Node
## جابه‌جایی صفحه‌ها، هر کدام با حرکتِ معنی‌دار خودش:
## PUSH صفحه‌ی تازه از چپ روی صفحه‌ی قبل می‌لغزد (رفتن به عمق، در چیدمان راست‌به‌چپ)،
## POP صفحه‌ی کنونی کنار می‌رود و صفحه‌ی قبلی از زیرش بالا می‌آید (بازگشت)،
## CLASH دو تیغه‌ی مورب بسته می‌شوند، نشان بازی می‌کوبد و باز می‌شوند (ورود و خروج نبرد)،
## FADE محو سینمایی به تاریکی (مقدمه‌ی داستان).
## در PUSH و POP عکس صفحه‌ی قبل جای خودش را می‌گیرد؛ پس مکثِ ساخته شدن صفحه‌ی تازه دیده نمی‌شود.
## در «جلوه‌های سبک» صحنه بی‌درنگ عوض می‌شود. درخواست دوم در میانه‌ی گذار گم نمی‌شود و به مقصد تازه می‌رود.

enum Style { PUSH, POP, CLASH, FADE }

const SLASH: Shader = preload("res://assets/shaders/slash_transition.gdshader")
const LOGO: Texture2D = preload("res://assets/brand/logo.webp")
const MENU: String = "res://scenes/menu/main_menu.tscn"
const PUSH_SECONDS: float = 0.36
const POP_SECONDS: float = 0.32
const CLOSE_SECONDS: float = 0.24
const HOLD_SECONDS: float = 0.34
const OPEN_SECONDS: float = 0.42
const FADE_SECONDS: float = 0.35
const OVER_LAYER: int = 120
const UNDER_LAYER: int = -100
## صفحه‌ی زیری کمی کوچک‌تر، تیره‌تر و جابه‌جاست تا عمق حس شود.
const UNDER_ZOOM: float = 0.93
const UNDER_SHIFT: float = 0.16
const UNDER_DIM: float = 0.55
const SHADOW_WIDTH: float = 90.0
const LOGO_WIDTH: float = 0.74

var target: String = ""
var style: Style = Style.PUSH
## صحنه عوض شده و صفحه‌ی تازه دارد پیدا می‌شود؛ از این‌جا مقصد تازه یک گذار دیگر می‌خواهد.
var swapped: bool = false
var _tween: Tween
var _over: CanvasLayer
var _under: CanvasLayer
var _shot: TextureRect
var _dim: ColorRect
var _shadow: TextureRect
var _mat: ShaderMaterial
var _logo: TextureRect

## گذاری که هنوز به درخت نرسیده یا دارد اجرا می‌شود.
static var _live: ScreenTransition = null
## گذاری که از این بیشتر طول بکشد گیر کرده است و نباید درخواست تازه را ببلعد.
const STUCK_MSEC: int = 5000
var _born: int = Time.get_ticks_msec()
## صفحه‌هایی که پشت صفحه‌ی کنونی‌اند؛ اگر مقصد یکی از آن‌ها باشد، بازگشت است.
static var _trail: Array[String] = []


## صحنه‌ی path را با گذار باز می‌کند.
## دکمه‌ی بازگشت گوشی با propagate_notification می‌رسد و ریشه در آن لحظه فرزند نمی‌پذیرد؛ پس اضافه شدن همیشه به آخر فریم می‌افتد.
static func go(tree: SceneTree, path: String) -> void:
	if is_instance_valid(_live) and not _live.is_queued_for_deletion():
		if Time.get_ticks_msec() - _live._born < STUCK_MSEC:
			_live._retarget(path)
			return
		force(tree, path)
		return
	if SettingsStore.light():
		tree.change_scene_to_file.call_deferred(path) # در میانه‌ی اعلان «بازگشت» گوشی، ریشه بی‌درنگ صحنه را رها نمی‌کند و موتور خطا می‌دهد
		return
	_live = ScreenTransition.new()
	_live.target = path
	_live.ready.connect(_live._run, CONNECT_ONE_SHOT)
	Sfx.join_later(tree, _live)


## راه اضطراری: هر گذار نیمه‌کاره دور ریخته می‌شود و صحنه بی‌جلوه عوض می‌شود.
static func force(tree: SceneTree, path: String) -> void:
	if is_instance_valid(_live) and not _live.is_queued_for_deletion():
		_live._clear()
		_live.queue_free()
	_live = null
	tree.change_scene_to_file.call_deferred(path)


## گذار درست میان دو صفحه؛ trail همان‌جا به‌روز می‌شود.
static func style_for(from: String, to: String, trail: Array[String]) -> Style:
	var back: int = trail.find(to)
	if back >= 0:
		trail.resize(back)
	elif to == MENU:
		trail.clear()
	elif from != "":
		trail.append(from)
	for part: String in Music.BATTLE_SCENES:
		if from.contains(part) or to.contains(part):
			return Style.CLASH
	if from.contains("/prologue/") or to.contains("/prologue/"):
		return Style.FADE
	return Style.POP if back >= 0 or to == MENU else Style.PUSH


## پیش از عوض شدن صحنه فقط مقصد عوض می‌شود؛ بعد از آن گذار کنونی تمام می‌شود و گذار تازه از همان‌جا راه می‌افتد،
## وگرنه لمس کسی که زود «انصراف» می‌زند گم می‌شد.
func _retarget(path: String) -> void:
	target = path
	_born = Time.get_ticks_msec()
	if swapped:
		_clear()
		_run()


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	swapped = false
	var scene: Node = get_tree().current_scene
	style = style_for(scene.scene_file_path if scene != null else "", target, _trail)
	_over = _add_layer(OVER_LAYER)
	match style:
		Style.PUSH, Style.POP: _slide()
		Style.CLASH: _clash()
		Style.FADE: _fade()


func _add_layer(at: int) -> CanvasLayer:
	var l: CanvasLayer = CanvasLayer.new()
	l.layer = at
	add_child(l)
	return l


## همه‌ی چیزهایی که گذار روی صفحه گذاشته جمع می‌شود.
func _clear() -> void:
	if _tween != null:
		_tween.kill()
	if is_inside_tree():
		get_tree().root.canvas_transform = Transform2D.IDENTITY
	if is_instance_valid(_over):
		_over.queue_free()
	if is_instance_valid(_under):
		_under.queue_free()
	_over = null # گذار بعدی همین گره شاید لایه‌ی زیرین نسازد
	_under = null


func _exit_tree() -> void:
	get_tree().root.canvas_transform = Transform2D.IDENTITY


func _swap() -> void:
	swapped = true
	get_tree().change_scene_to_file(target)


func _screen() -> Vector2:
	return get_tree().root.get_visible_rect().size


# ───────────────────────── لغزیدن ─────────────────────────

func _slide() -> void:
	var picture: Texture2D = _picture()
	var push: bool = style == Style.PUSH
	_under = _add_layer(UNDER_LAYER)
	_under.add_child(_sheet(Color(0.02, 0.01, 0.08))) # پشت صفحه‌ی کوچک‌شده
	_shot = TextureRect.new()
	_shot.layout_direction = Control.LAYOUT_DIRECTION_LTR # وگرنه چیدمان راست‌به‌چپ جایش را آینه می‌کند
	_shot.texture = picture
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = _sheet(Color(0.02, 0.01, 0.08, 0.0))
	_shadow = _edge_shadow()
	_under.add_child(_dim)
	_under.add_child(_shadow)
	_over.add_child(_shot) # تا صحنه‌ی تازه آماده شود، عکس همه‌جا را می‌پوشاند
	_shot.size = _screen()
	_tween = create_tween()
	_tween.tween_callback(_swap)
	_tween.tween_interval(0.034) # دو فریم برای ساخته شدن صحنه‌ی تازه
	_tween.tween_callback(_arrange.bind(push))
	_tween.tween_method(_set_push if push else _set_pop, 0.0, 1.0, PUSH_SECONDS if push else POP_SECONDS) \
		.set_trans(Tween.TRANS_QUINT if push else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_finish)


## عکس صفحه‌ی کنونی؛ در حالت بی‌نمایشگر (تست) خالی است.
func _picture() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	return ImageTexture.create_from_image(get_tree().root.get_texture().get_image())


func _arrange(push: bool) -> void:
	if push:
		_shot.reparent(_under, false)
		_under.move_child(_shot, 1) # زیر پرده‌ی تیره و سایه
		_set_push(0.0)
	else:
		_dim.reparent(_over, false)
		_over.move_child(_dim, 0)
		_shadow.reparent(_over, false)
		_set_pop(0.0)


func _set_push(v: float) -> void:
	var s: Vector2 = _screen()
	get_tree().root.canvas_transform = Transform2D(0.0, Vector2(-s.x * (1.0 - v), 0.0))
	_place_under_shot(v, s)
	_dim.color.a = UNDER_DIM * v
	_shadow.position = Vector2(s.x * v, 0.0)
	_shadow.modulate.a = 1.0 - v * 0.6


func _place_under_shot(v: float, s: Vector2) -> void:
	var zoom: float = lerpf(1.0, UNDER_ZOOM, v)
	_shot.size = s * zoom
	_shot.position = (s - _shot.size) * 0.5 + Vector2(s.x * UNDER_SHIFT * v, 0.0)


func _set_pop(v: float) -> void:
	var s: Vector2 = _screen()
	var zoom: float = lerpf(UNDER_ZOOM, 1.0, v)
	var shift: Vector2 = (s - s * zoom) * 0.5 + Vector2(s.x * UNDER_SHIFT * (1.0 - v), 0.0)
	get_tree().root.canvas_transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, shift)
	_dim.color.a = UNDER_DIM * (1.0 - v)
	_shot.position = Vector2(-s.x * v, 0.0)
	_shadow.position = Vector2(s.x * (1.0 - v), 0.0)
	_shadow.modulate.a = 1.0 - v * 0.6


func _sheet(color: Color) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.layout_direction = Control.LAYOUT_DIRECTION_LTR
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = _screen()
	return r


## سایه‌ی نرم لبه‌ی راستِ صفحه‌ی رویی.
func _edge_shadow() -> TextureRect:
	var g: GradientTexture2D = GradientTexture2D.new()
	g.width = 64
	g.height = 4
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0.03, 0.6), Color(0, 0, 0.03, 0.22), Color(0, 0, 0.03, 0.0)])
	var r: TextureRect = TextureRect.new()
	r.layout_direction = Control.LAYOUT_DIRECTION_LTR
	r.texture = g
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(SHADOW_WIDTH, _screen().y)
	return r


# ───────────────────────── تیغه‌ها ─────────────────────────

func _clash() -> void:
	var s: Vector2 = _screen()
	var sheet: ColorRect = _sheet(Color.WHITE)
	_mat = ShaderMaterial.new()
	_mat.shader = SLASH
	_mat.set_shader_parameter("screen_px", s)
	sheet.material = _mat
	_over.add_child(sheet)
	_logo = TextureRect.new()
	_logo.layout_direction = Control.LAYOUT_DIRECTION_LTR # وگرنه چیدمان راست‌به‌چپ جایش را آینه می‌کند
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.size = Vector2(s.x * LOGO_WIDTH, s.x * LOGO_WIDTH * LOGO.get_height() / LOGO.get_width())
	_logo.position = (s - _logo.size) * 0.5
	_logo.pivot_offset = _logo.size * 0.5
	_logo.modulate.a = 0.0
	_over.add_child(_logo)
	_set_gap(1.0)
	_tween = create_tween()
	_tween.tween_method(_set_gap, 1.0, 0.0, CLOSE_SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_impact)
	_tween.tween_method(_set_stamp, 0.0, 1.0, HOLD_SECONDS * 0.6)
	_tween.tween_callback(_swap)
	_tween.tween_interval(HOLD_SECONDS * 0.4 + 0.05)
	_tween.tween_method(_set_open, 0.0, 1.0, OPEN_SECONDS)
	_tween.tween_callback(_finish)


func _impact() -> void:
	Sfx.play("card_slam")
	Haptics.buzz(30)


func _set_gap(v: float) -> void:
	_mat.set_shader_parameter("gap", v)
	_mat.set_shader_parameter("flash", 0.0)


## نشان بازی می‌کوبد، برقِ شکاف خاموش می‌شود و دوربین کمی می‌لرزد.
func _set_stamp(v: float) -> void:
	_mat.set_shader_parameter("flash", pow(1.0 - v, 2.0))
	var pop: float = 1.0 - pow(1.0 - clampf(v / 0.55, 0.0, 1.0), 3.0)
	_logo.scale = Vector2.ONE * lerpf(1.7, 1.0, pop)
	_logo.modulate.a = clampf(v * 5.0, 0.0, 1.0)
	_over.offset = Vector2(sin(v * 40.0), cos(v * 33.0)) * 9.0 * pow(1.0 - v, 2.0)


func _set_open(v: float) -> void:
	var e: float = 1.0 - pow(1.0 - v, 3.0)
	_mat.set_shader_parameter("gap", e)
	_mat.set_shader_parameter("flash", maxf(0.0, 0.7 - v * 3.0))
	_logo.scale = Vector2.ONE * (1.0 + e * 0.5)
	_logo.modulate.a = clampf(1.0 - v * 3.2, 0.0, 1.0)


# ───────────────────────── محو ─────────────────────────

func _fade() -> void:
	_dim = _sheet(Color(0.02, 0.015, 0.06, 0.0))
	_over.add_child(_dim)
	_tween = create_tween()
	_tween.tween_property(_dim, "color:a", 1.0, FADE_SECONDS)
	_tween.tween_callback(_swap)
	_tween.tween_interval(0.05)
	_tween.tween_property(_dim, "color:a", 0.0, FADE_SECONDS * 1.3)
	_tween.tween_callback(_finish)


func _finish() -> void:
	_clear()
	queue_free()
