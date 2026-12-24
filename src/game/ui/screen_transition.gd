class_name ScreenTransition
extends Node
## جابه‌جایی صفحه‌ها، هر کدام با حرکتِ معنی‌دار خودش:
## PUSH صفحه‌ی تازه از چپ روی صفحه‌ی قبل می‌لغزد (رفتن به عمق، در چیدمان راست‌به‌چپ)،
## POP صفحه‌ی کنونی کنار می‌رود و صفحه‌ی قبلی از زیرش بالا می‌آید (بازگشت)،
## CLASH نوارهای مورب از صفحه می‌گذرند، هیرتاشک با نام بازی می‌رسد و با موج بعد می‌رود (ورود و خروج نبرد)،
## FADE محو سینمایی به تاریکی (مقدمه‌ی داستان).
## در PUSH و POP عکس صفحه‌ی قبل جای خودش را می‌گیرد؛ پس مکثِ ساخته شدن صفحه‌ی تازه دیده نمی‌شود.
## در «جلوه‌های سبک» صحنه بی‌درنگ عوض می‌شود. درخواست دوم در میانه‌ی گذار گم نمی‌شود و به مقصد تازه می‌رود.

enum Style { PUSH, POP, CLASH, FADE }

const SWEEP: Shader = preload("res://assets/shaders/sweep_transition.gdshader")
## هیرتاشک آماده‌ی نبرد، و هیرتاشکی که از میدان برمی‌گردد.
const HERO_ENTER: Texture2D = preload("res://assets/brand/clash_enter.webp")
const HERO_LEAVE: Texture2D = preload("res://assets/brand/clash_leave.webp")
const LOGO: Texture2D = preload("res://assets/brand/logo.webp")
const MENU: String = "res://scenes/menu/main_menu.tscn"
const PUSH_SECONDS: float = 0.36
const POP_SECONDS: float = 0.32
const CLOSE_SECONDS: float = 0.36
const HOLD_SECONDS: float = 0.5
const OPEN_SECONDS: float = 0.44
const FADE_SECONDS: float = 0.35
const OVER_LAYER: int = 120
const UNDER_LAYER: int = -100
## صفحه‌ی زیری کمی کوچک‌تر، تیره‌تر و جابه‌جاست تا عمق حس شود.
const UNDER_ZOOM: float = 0.93
const UNDER_SHIFT: float = 0.16
const UNDER_DIM: float = 0.55
const SHADOW_WIDTH: float = 90.0
const LOGO_WIDTH: float = 0.8
const HERO_HEIGHT: float = 0.76
## مسیر حرکت نوارها و قهرمان.
const HEADING: Vector2 = Vector2(0.62, -1.0)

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
var _hero: TextureRect
var _hero_at: Vector2
var _logo_at: Vector2
## صحنه‌هایی که در پس‌زمینه خواستیم؛ هر کدام باید یک بار تحویل گرفته شود.
var _asked: Array[String] = []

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
	if not _asked.is_empty():
		ArtWarmup._collect_later(get_tree(), _asked) # گذاری که وسط راه رها شد
	get_tree().root.canvas_transform = Transform2D.IDENTITY


func _swap() -> void:
	swapped = true
	var ready_scene: PackedScene = null
	for path: String in _asked:
		var got: Resource = ResourceLoader.load_threaded_get(path)
		if path == target:
			ready_scene = got as PackedScene
	_asked.clear()
	if ready_scene != null:
		get_tree().change_scene_to_packed(ready_scene)
	else:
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


# ───────────────────────── نوارها ─────────────────────────

func _clash() -> void:
	if not _asked.has(target) and ResourceLoader.load_threaded_request(target) == OK:
		_asked.append(target) # تا نوارها می‌رسند، صحنه‌ی تازه آماده می‌شود
	var s: Vector2 = _screen()
	var sheet: ColorRect = _sheet(Color.WHITE)
	_mat = ShaderMaterial.new()
	_mat.shader = SWEEP
	_mat.set_shader_parameter("screen_px", s)
	sheet.material = _mat
	_over.add_child(sheet)
	var enter: bool = Music.BATTLE_SCENES.any(func(part: String) -> bool: return target.contains(part))
	_hero = _picture_box(HERO_ENTER if enter else HERO_LEAVE, 0.0, s.y * HERO_HEIGHT)
	_hero_at = Vector2((s.x - _hero.size.x) * 0.5, s.y * 1.06 - _hero.size.y) # پایین قاب بیرون می‌ماند تا لبه‌ی بریده دیده نشود
	_logo = _picture_box(LOGO, s.x * LOGO_WIDTH, 0.0)
	_logo_at = Vector2((s.x - _logo.size.x) * 0.5, s.y * 0.77 - _logo.size.y * 0.5)
	_logo.position = _logo_at
	_set_cover(0.0)
	_tween = create_tween()
	_tween.tween_method(_set_cover, 0.0, 1.0, CLOSE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_impact)
	_tween.tween_method(_set_stamp, 0.0, 1.0, HOLD_SECONDS)
	_tween.tween_callback(_swap)
	_tween.tween_interval(0.05)
	_tween.tween_method(_set_open, 0.0, 1.0, OPEN_SECONDS)
	_tween.tween_callback(_finish)


## عکسی با پهنا یا بلندی داده‌شده و نسبت خودش.
func _picture_box(texture: Texture2D, width: float, height: float) -> TextureRect:
	var ratio: float = float(texture.get_width()) / texture.get_height()
	var r: TextureRect = TextureRect.new()
	r.layout_direction = Control.LAYOUT_DIRECTION_LTR # وگرنه چیدمان راست‌به‌چپ جایش را آینه می‌کند
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(width, width / ratio) if width > 0.0 else Vector2(height * ratio, height)
	r.pivot_offset = r.size * 0.5
	r.modulate.a = 0.0
	_over.add_child(r)
	return r


func _impact() -> void:
	Sfx.play("card_slam")
	Haptics.buzz(30)


## نوارها می‌رسند و قهرمان پشت سرشان از گوشه بالا می‌پرد.
func _set_cover(v: float) -> void:
	_mat.set_shader_parameter("t", v)
	_mat.set_shader_parameter("drift", v * 0.4)
	_mat.set_shader_parameter("flash", 0.0)
	var k: float = clampf((v - 0.62) / 0.38, 0.0, 1.0)
	_place_hero(-0.55 * pow(1.0 - k, 2.0))
	_hero.modulate.a = clampf(k * 4.0, 0.0, 1.0)


func _place_hero(along: float) -> void:
	_hero.position = _hero_at + HEADING * _screen().y * 0.6 * along


## نام بازی می‌کوبد، نور پشت قهرمان خاموش می‌شود و دوربین کمی می‌لرزد؛ قهرمان آهسته جلو می‌آید تا قاب یخ نزند.
func _set_stamp(v: float) -> void:
	_mat.set_shader_parameter("flash", 0.75 * pow(1.0 - v, 4.0))
	_mat.set_shader_parameter("drift", 0.4 + v * 0.55)
	var pop: float = 1.0 - pow(1.0 - clampf(v / 0.4, 0.0, 1.0), 3.0)
	_logo.scale = Vector2.ONE * lerpf(1.9, 1.0, pop)
	_logo.modulate.a = clampf(v * 7.0, 0.0, 1.0)
	_hero.modulate.a = 1.0
	_hero.scale = Vector2.ONE * (1.0 + 0.05 * v)
	_place_hero(0.02 * v)
	_over.offset = Vector2(sin(v * 60.0), cos(v * 47.0)) * 10.0 * pow(1.0 - v, 4.0)


## موج دوم همه را با خود می‌برد.
func _set_open(v: float) -> void:
	_mat.set_shader_parameter("flash", 0.0)
	_mat.set_shader_parameter("t", 1.0 + v)
	_mat.set_shader_parameter("drift", 0.95 + v * 0.5)
	var k: float = clampf(v / 0.5, 0.0, 1.0)
	_place_hero(0.02 + 0.9 * k * k)
	_hero.modulate.a = 1.0 - k * k
	_logo.position = _logo_at + HEADING * _screen().y * 0.5 * k * k
	_logo.modulate.a = 1.0 - k * k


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
