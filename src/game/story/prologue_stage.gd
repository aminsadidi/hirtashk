class_name PrologueStage
extends Control
## یازده نمای مقدمه‌ی داستان، از زبان سیمرغ. هر نما فقط تابعی از زمان خودش است (show_at)، پس می‌شود به هر لحظه پرید و موسیقی را هم‌زمان نگه داشت.

enum Shot { WAKE, SIMORGH, HEROES, CAVE, THIEF, GRIEF, FORGOTTEN, TAKEN, FEATHER, BORN, TITLE }

## آغاز هر نما روی خط زمان داستان (ثانیه)؛ جای موسیقی هر خط در prologue.gd است.
const STARTS: Array[float] = [0.0, 10.0, 16.0, 22.0, 32.0, 52.0, 72.0, 80.0, 88.0, 100.0, 112.0]
const ENDS: float = 122.0
const CUTS: Array[String] = ["rostam", "arash", "kourosh"]
const CUT_SECONDS: float = 2.0
const PAGES: Array[String] = ["rostam", "arash", "kourosh", "amir_kabir", "sohrab", "mirza_kuchak_khan", "tahmineh", "bibi_maryam"]
## جای ورق‌ها در هوا بالای کتاب: مرکز و پهنا به کسر صفحه، و عمق.
const PAGE_SPOTS: Array[Vector4] = [Vector4(0.5, 0.2, 0.3, 0.9), Vector4(0.2, 0.31, 0.23, 0.7), Vector4(0.81, 0.29, 0.24, 0.75), Vector4(0.17, 0.1, 0.17, 0.4), Vector4(0.83, 0.09, 0.17, 0.4), Vector4(0.07, 0.47, 0.17, 0.55), Vector4(0.93, 0.47, 0.17, 0.55), Vector4(0.5, 0.045, 0.13, 0.3)]
## نقش پایانی: همه‌ی پهلوانان گرد هم (نام، مرکز، پهنا، عمق) از دور به نزدیک.
const GROUP: Array[Array] = [["tahmineh", Vector2(0.17, 0.42), 0.62, 0.3], ["mirza_kuchak_khan", Vector2(0.86, 0.43), 0.6, 0.3], ["amir_kabir", Vector2(0.13, 0.53), 0.66, 0.5], ["kourosh", Vector2(0.88, 0.54), 0.68, 0.5], ["arash", Vector2(0.27, 0.6), 0.72, 0.7], ["sohrab", Vector2(0.76, 0.61), 0.7, 0.7], ["rostam", Vector2(0.52, 0.47), 0.9, 0.6], ["hirtashk", Vector2(0.5, 0.63), 0.84, 0.95]]
## چند لایه‌ی اول هر نما پشت پرتوهای نورند.
const BACK_LAYERS: Array[int] = [1, 1, 3, 1, 2, 1, 1, 1, 1, 2, 2]
## کسانی که غمشان را به دزد می‌دهند: یادشان مثل سایه‌ای طلایی از شهر برمی‌خیزد و به دست او می‌رسد.
const MOURNERS: Array[String] = ["tahmineh", "chapar", "bibi_maryam", "javidan", "ayyar", "persepolis_architect"]
## سهم کمی از نور که از روی پیکره‌ها هم رد می‌شود.
const FRONT_LIGHT: float = 0.16
const NAME_SIZE: int = 150
const ART: String = "res://assets/art/"
const AIR: Shader = preload("res://assets/shaders/cinema_air.gdshader")
const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const GOLD: Color = Color(1.0, 0.84, 0.48)
const INK: Color = Color(0.035, 0.03, 0.09)

var shot: int = -1
## جلوه‌های سبک: بی مه، پرتو و ذره.
var light: bool = false
var _layers: Dictionary = {}
var _order: Array[CinemaLayer] = []
var _air_mat: ShaderMaterial
var _rays_mat: ShaderMaterial
var _names: Label
var _dust: CPUParticles2D
var _dot: GradientTexture2D


func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


static func shot_at(time: float) -> int:
	for i: int in range(STARTS.size() - 1, -1, -1):
		if time >= STARTS[i]:
			return i
	return 0


## نمای لحظه‌ی story (ثانیه از آغاز مقدمه). ambient ساعت جنبش‌های محیطی است و وقتی داستان منتظر لمس است هم جلو می‌رود.
func show_at(story: float, ambient: float = -1.0) -> void:
	var time: float = ambient if ambient >= 0.0 else story
	var next: int = shot_at(story)
	if next != shot:
		_build(next)
	var t: float = story - STARTS[shot]
	_air_mat.set_shader_parameter("clock", time)
	_rays_mat.set_shader_parameter("clock", time)
	_air_mat.set_shader_parameter("flash", Color(0, 0, 0, 0))
	match shot:
		Shot.WAKE: _wake(t, time)
		Shot.SIMORGH: _simorgh(t, time)
		Shot.HEROES: _heroes(t, time)
		Shot.CAVE: _cave(t, time)
		Shot.THIEF: _thief(t, time)
		Shot.GRIEF: _grief(t, time)
		Shot.FORGOTTEN: _forgotten(t, time)
		Shot.TAKEN: _taken(t, time)
		Shot.FEATHER: _feather(t, time)
		Shot.BORN: _born(t, time)
		Shot.TITLE: _title(t, time)


# ───────────────────────── ساخت ─────────────────────────

func _build(next: int) -> void:
	shot = next
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_layers.clear()
	_order.clear()
	_dust = null
	var ground: ColorRect = ColorRect.new()
	ground.color = INK
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match shot:
		Shot.WAKE:
			_add("bg", _card("simorgh", "_bg.jpg"), 0.25)
			_add("child", _prologue("hirtashk_fg.webp"), 0.9, Vector2(0.52, 0.5), 1.3).fx("sway", 0.012)
			(_layers["child"] as CinemaLayer).fx("fade_bottom", 1.0)
			_add("feather", _prologue("feather.webp"), 1.0, Vector2(0.5, 0.4), 0.5)
			_particles(Color(1.0, 0.58, 0.18), 70, Vector2(0.1, -1), 190.0, Vector2(0.5, 0.66))
		Shot.SIMORGH:
			_add("bg", _card("simorgh", "_bg.jpg"), 0.25)
			_add("fg", _card("simorgh", "_fg.webp"), 0.9, Vector2(0.5, 0.45), 1.24).fx("sway", 0.012)
			(_layers["fg"] as CinemaLayer).fx("fade_bottom", 1.0)
			_particles(GOLD, 46, Vector2(-1, -0.4), 110.0, Vector2(0.5, 0.5))
		Shot.CAVE:
			_add("cave", _location("white_div_cave", ".jpg"), 0.3, Vector2(0.5, 0.57))
			for i: int in range(PAGES.size() - 1, -1, -1):
				_add("page%d" % i, _page(PAGES[i]), PAGE_SPOTS[i].w, Vector2(0.5, 0.62), PAGE_SPOTS[i].z)
			_add("near", _location("white_div_cave", "_near.webp"), 0.5, Vector2(0.5, 0.72), 2.4)
			_add("book", _prologue("book.webp"), 0.8, Vector2(0.5, 0.63), 0.98)
			_particles(GOLD, 46, Vector2(0, -1), 60.0, Vector2(0.5, 0.62))
		Shot.HEROES:
			for i: int in CUTS.size():
				_add("bg%d" % i, _card(CUTS[i], "_bg.jpg"), 0.25)
			for i: int in CUTS.size():
				_add("fg%d" % i, _card(CUTS[i], "_fg.webp"), 1.0, Vector2(0.5, 0.5), 1.5).fx("sway", 0.004)
			_particles(Color(1.0, 0.7, 0.35), 40, Vector2(1, -0.5), 260.0, Vector2(0.5, 0.6))
		Shot.THIEF:
			_add("hall", _prologue("farr_thief_bg.jpg"), 0.2).fx("grade", Color(0.62, 0.55, 0.8))
			_add("city", _card("sattar_khan", "_bg.jpg"), 0.2)
			_add("white_div", _prologue("white_div_fg.webp"), 0.35, Vector2(0.13, 0.27), 1.15).fx("fade_bottom", 1.0)
			_add("zahhak", _prologue("zahhak_fg.webp"), 0.35, Vector2(0.88, 0.25), 1.05).fx("fade_bottom", 1.0)
			_add("thief", _prologue("farr_thief_fg.webp"), 0.7, Vector2(0.5, 0.45), 1.3).fx("sway", 0.008)
			(_layers["thief"] as CinemaLayer).fx("fade_bottom", 1.0)
			for i: int in MOURNERS.size():
				_memory(_add("soul%d" % i, _card(MOURNERS[i], "_fg.webp"), 1.0, Vector2(0.5, 0.9), 0.5))
			_add("near", _location("white_div_cave", "_near.webp"), 1.0, Vector2(0.5, 0.66), 2.4).fx("grade", Color(0.2, 0.16, 0.36))
			_particles(Color(0.62, 0.42, 1.0), 40, Vector2(-1, -0.4), 220.0, Vector2(0.5, 0.6))
		Shot.GRIEF:
			_add("bg", _card("rostam", "_bg.jpg"), 0.2)
			_add("thief", _prologue("farr_thief_fg.webp"), 0.55, Vector2(0.78, 0.3), 1.0).fx("sway", 0.008)
			_add("rostam", _card("rostam", "_fg.webp"), 0.8, Vector2(0.36, 0.52), 1.2).fx("sway", 0.003)
			for key: String in ["thief", "rostam"]:
				(_layers[key] as CinemaLayer).fx("fade_bottom", 1.0)
			_add("memory", load(ART + "story/c3_khan_7.jpg") as Texture2D, 0.6).fx("halo", 1.0)
			_particles(Color(0.7, 0.62, 1.0), 40, Vector2(-1, -0.4), 90.0, Vector2(0.5, 0.5))
		Shot.FORGOTTEN:
			_add("bg", _card("rostam", "_bg.jpg"), 0.25)
			_add("fg", _card("rostam", "_fg.webp"), 0.9, Vector2(0.5, 0.52), 1.4).fx("ember", Color(0.42, 0.48, 0.68))
			_particles(Color(0.72, 0.76, 0.88), 70, Vector2(1, -0.35), 240.0, Vector2(0.5, 0.45))
		Shot.TAKEN:
			_add("cave", _location("white_div_cave", ".jpg"), 0.3, Vector2(0.5, 0.57))
			_add("thief", _prologue("farr_thief_fg.webp"), 0.6, Vector2(0.5, 0.4), 1.25).fx("sway", 0.008)
			(_layers["thief"] as CinemaLayer).fx("fade_bottom", 1.0)
			_add("near", _location("white_div_cave", "_near.webp"), 0.5, Vector2(0.5, 0.74), 2.4)
			_add("book", _prologue("book.webp"), 0.8, Vector2(0.5, 0.63), 0.98)
			_particles(GOLD, 40, Vector2(0, -1), 60.0, Vector2(0.5, 0.6))
		Shot.FEATHER:
			_add("bg", _card("simorgh", "_bg.jpg"), 0.25)
			_add("fg", _card("simorgh", "_fg.webp"), 0.7, Vector2(0.5, 0.42), 1.24).fx("sway", 0.012)
			(_layers["fg"] as CinemaLayer).fx("fade_bottom", 1.0)
			for i: int in MOURNERS.size():
				_memory(_add("soul%d" % i, _card((["rostam", "arash", "kourosh", "tahmineh", "sohrab", "amir_kabir"] as Array[String])[i], "_fg.webp"), 1.0, Vector2(0.5, 0.5), 0.42))
			_add("feather", _prologue("feather.webp"), 1.0, Vector2(0.5, 0.5), 0.5)
			_particles(Color(1.0, 0.58, 0.18), 90, Vector2(0.1, -1), 330.0, Vector2(0.5, 0.62))
		Shot.BORN:
			_add("sky", _location("damavand", ".jpg"), 0.2)
			_ghost(_add("wings", _card("simorgh", "_fg.webp"), 0.35, Vector2(0.5, 0.34), 1.2))
			_add("rostam", _card("rostam", "_fg.webp"), 0.4, Vector2(0.5, 0.31), 1.0).fx("fade_bottom", 1.0)
			_add("near", _location("damavand", "_near.webp"), 0.8, Vector2(0.5, 0.66), 2.5).fx("grade", Color(0.3, 0.24, 0.42))
			_add("child", _prologue("hirtashk_fg.webp"), 0.9, Vector2(0.52, 0.5), 1.22).fx("sway", 0.012)
			(_layers["child"] as CinemaLayer).fx("fade_bottom", 1.0)
			_particles(Color(1.0, 0.78, 0.4), 60, Vector2(0, -1), 170.0, Vector2(0.5, 0.6))
		Shot.TITLE:
			_add("sky", _location("damavand", ".jpg"), 0.15, Vector2(0.5, 0.42))
			_ghost(_add("wings", _card("simorgh", "_fg.webp"), 0.25, Vector2(0.5, 0.24), 1.25))
			for g: Array in GROUP:
				_add(g[0], _prologue("hirtashk_fg.webp") if g[0] == "hirtashk" else _card(g[0], "_fg.webp"), g[3], g[1], g[2]).fx("fade_bottom", 1.0)
			_particles(GOLD, 50, Vector2(0, -1), 110.0, Vector2(0.5, 0.6))
	_air_mat = _air_sheet()
	_rays_mat = _air_sheet()
	_rays_mat.set_shader_parameter("vignette", 0.0)
	_rays_mat.set_shader_parameter("ground", 0.0)
	move_child(get_child(get_child_count() - 1), BACK_LAYERS[shot] + 1) # نور پشت پیکره‌ها، روی پس‌زمینه
	_names = null
	if shot == Shot.HEROES or shot == Shot.THIEF:
		_names = Label.new()
		_names.add_theme_font_override("font", TITLE_FONT)
		_names.add_theme_font_size_override("font_size", NAME_SIZE)
		_names.add_theme_color_override("font_color", GOLD)
		_names.add_theme_color_override("font_outline_color", INK)
		_names.add_theme_constant_override("outline_size", 26)
		_names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_names)


func _air_sheet() -> ShaderMaterial:
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = AIR
	m.set_shader_parameter("smoke", CinemaLayer.SMOKE)
	m.set_shader_parameter("aspect", size.y / maxf(size.x, 1.0))
	rect.material = m
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return m


func _add(key: String, art: Texture2D, depth: float, center: Vector2 = Vector2(0.5, 0.5), width: float = 0.0, shader: Shader = CinemaLayer.SHADER) -> CinemaLayer:
	var l: CinemaLayer = CinemaLayer.make(self, art, depth, center, width, shader)
	_layers[key] = l
	_order.append(l)
	return l


## سیمرغِ نوری پشت صحنه: همان نقاشی، طلایی و نیمه‌پیدا.
func _ghost(l: CinemaLayer) -> void:
	l.fx("grey", 1.0)
	l.fx("grade", Color(1.0, 0.72, 0.3))
	l.fx("lift", Color(0.5, 0.3, 0.08))
	l.fx("sway", 0.014)
	l.fx("fade_bottom", 1.0)


## یاد: همان نقاشی، طلایی و نیمه‌پیدا با لبه‌ی محو.
func _memory(l: CinemaLayer) -> void:
	l.fx("grey", 1.0)
	l.fx("grade", Color(1.0, 0.8, 0.42))
	l.fx("lift", Color(0.34, 0.2, 0.05))
	l.fx("halo", 1.0)


func _particles(color: Color, amount: int, direction: Vector2, speed: float, from: Vector2) -> void:
	if light:
		return
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 32
		_dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.gradient = Gradient.new()
		_dot.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		_dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_dust = CPUParticles2D.new()
	_dust.texture = _dot
	_dust.amount = amount
	_dust.lifetime = 2.6
	_dust.preprocess = 1.2
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(size.x * 0.55, size.y * 0.22)
	_dust.position = from * size
	_dust.direction = direction
	_dust.spread = 28.0
	_dust.gravity = Vector2(0, -20)
	_dust.initial_velocity_min = speed * 0.4
	_dust.initial_velocity_max = speed
	_dust.scale_amount_min = 0.12
	_dust.scale_amount_max = 0.55
	_dust.color = color
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	_dust.color_ramp = ramp
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dust.material = add
	add_child(_dust)


## همه‌ی نقاشی‌های مقدمه؛ پیش از آمدن هر نما در پس‌زمینه بار می‌شوند تا لمس مکث نیندازد.
static func art_paths() -> Array[String]:
	var out: Array[String] = []
	for id: String in ["simorgh", "rostam", "arash", "kourosh"]:
		out.append_array([ART + "cards/" + id + "_bg.jpg", ART + "cards/" + id + "_fg.webp"])
	for g: Array in GROUP:
		if g[0] != "hirtashk" and not out.has(ART + "cards/" + g[0] + "_fg.webp"):
			out.append(ART + "cards/" + g[0] + "_fg.webp")
	for id: String in MOURNERS:
		if not out.has(ART + "cards/" + id + "_fg.webp"):
			out.append(ART + "cards/" + id + "_fg.webp")
	out.append_array([ART + "cards/sattar_khan_bg.jpg", ART + "story/c3_khan_7.jpg"])
	for id: String in ["white_div_cave", "damavand"]:
		out.append_array([ART + "locations/" + id + ".jpg", ART + "locations/" + id + "_near.webp"])
	for file: String in ["book.webp", "feather.webp", "farr_thief_bg.jpg", "farr_thief_fg.webp", "white_div_fg.webp", "zahhak_fg.webp", "hirtashk_fg.webp"]:
		out.append(ART + "prologue/" + file)
	for id: String in PAGES:
		out.append(ART + "prologue/page_%s.webp" % id)
	return out


static func _card(id: String, part: String) -> Texture2D:
	return load(ART + "cards/" + id + part) as Texture2D


static func _location(id: String, part: String) -> Texture2D:
	return load(ART + "locations/" + id + part) as Texture2D


static func _prologue(file: String) -> Texture2D:
	return load(ART + "prologue/" + file) as Texture2D


static func _page(id: String) -> Texture2D:
	return _prologue("page_%s.webp" % id)


# ───────────────────────── نماها ─────────────────────────

## سیاهی، اخگر، و پری که تهِ سوختنش است؛ از گرمای آن هیرتاشک چشم باز می‌کند. دوربین از چهره‌اش عقب می‌رود.
func _wake(t: float, time: float) -> void:
	var warm: float = _soft((t - 0.6) / 2.6)
	var wide: float = _soft((t - 5.0) / 3.0)
	(_layers["bg"] as CinemaLayer).fx("grade", Color(0.03, 0.02, 0.06).lerp(Color(0.5, 0.36, 0.42), warm * 0.5 + wide * 0.5))
	var child: CinemaLayer = _layers["child"]
	child.at = Vector2(0.52, lerpf(0.68, 0.5, wide) + sin(time * 1.1) * 0.003)
	child.zoom = lerpf(1.75, 1.0, wide)
	child.fx("grade", Color(0.02, 0.015, 0.04).lerp(Color(1.05, 0.72, 0.5), warm).lerp(Color(1.06, 0.98, 0.92), wide))
	child.fx("lift", Color(0.16, 0.06, 0.0) * warm * (0.8 + 0.2 * sin(time * 4.0)) * (1.0 - wide))
	var feather: CinemaLayer = _layers["feather"]
	var gone: float = _soft(t / 4.4)
	feather.at = Vector2(0.5 + sin(t * 1.3) * 0.05, lerpf(0.2, 0.4, gone))
	feather.rotation = sin(t * 1.1) * 0.25
	feather.modulate.a = clampf(t / 0.6, 0.0, 1.0)
	feather.fx("lift", Color(0.5, 0.2, 0.03) * (0.8 + 0.2 * sin(time * 6.0)))
	feather.fx("burn", lerpf(0.35, 1.0, gone))
	feather.visible = gone < 0.99
	_camera(Vector2.ZERO, 1.0 + (1.0 - _soft(t / 8.0)) * 0.06, time)
	_air_set(Vector2(0.5, 0.66), Color(1.0, 0.55, 0.2), 0.25 + 0.55 * warm, Color(1.0, 0.45, 0.2), 0.2 + 0.2 * warm, 0.85)
	_flash(INK, 1.0 - t / 1.2)


## گوینده پیدا می‌شود: سیمرغ، زنده و سالم، بال می‌گشاید.
func _simorgh(t: float, time: float) -> void:
	var open: float = _out(t / 1.6)
	var fg: CinemaLayer = _layers["fg"]
	fg.at = Vector2(0.5, lerpf(0.6, 0.43, open) + sin(time * 1.8) * 0.008)
	fg.zoom = lerpf(0.8, 1.0, open) + sin(time * 1.4) * 0.008
	fg.fx("lift", Color(0.5, 0.36, 0.14) * (1.0 - open))
	_camera(Vector2.ZERO, lerpf(1.12, 1.0, _soft(t / 4.0)), time)
	_air_set(Vector2(0.5, 0.36), Color(1.0, 0.82, 0.5), 0.8 + 0.6 * (1.0 - open), Color(0.6, 0.65, 1.0), 0.3, 0.65)
	_flash(Color(1.0, 0.92, 0.7), 0.9 - t / 0.6)


## غارِ تاریک؛ اول فقط دفتر در نور پیدا می‌شود، بعد (از ۳٫۶) برگ‌ها از آن برمی‌خیزند.
func _cave(t: float, time: float) -> void:
	var glow: float = smoothstep(0.5, 2.6, t)
	var rise: float = t - 3.6
	_camera(Vector2(0, lerpf(0.05, -0.01, _soft(t / 5.0))), lerpf(1.35, 1.0, _soft(t / 5.0)), time)
	(_layers["cave"] as CinemaLayer).fx("grade", Color(0.25, 0.25, 0.4).lerp(Color(0.8, 0.8, 1.0), glow))
	(_layers["near"] as CinemaLayer).fx("grade", Color(0.1, 0.1, 0.2).lerp(Color(0.5, 0.45, 0.6), glow))
	(_layers["book"] as CinemaLayer).fx("grade", Color(0.12, 0.12, 0.25).lerp(Color.WHITE, glow))
	for i: int in PAGES.size():
		var l: CinemaLayer = _layers["page%d" % i]
		var spot: Vector4 = PAGE_SPOTS[i]
		var k: float = _out((rise - i * 0.24) / 2.2)
		var swing: float = (1.0 - k) * 5.0
		l.at = Vector2(0.5, 0.6).lerp(Vector2(spot.x, spot.y + 0.05), k) + Vector2(sin(swing) * 0.16 * (1.0 - k), sin(time * 0.9 + i) * 0.006)
		l.zoom = lerpf(0.15, 1.0, k)
		l.spin = (1.0 - k) * 9.0 + sin(time * 0.7 + i * 1.9) * 0.35
		l.rotation = sin(time * 0.6 + i * 2.1) * 0.07
		l.modulate.a = clampf(k * 4.0, 0.0, 1.0)
	_air_set(Vector2(0.5, 0.58), GOLD, glow * 0.6 + 0.55 * _soft(rise / 1.5), Color(0.3, 0.36, 0.8), 0.45, 0.75)
	_flash(INK, 1.0 - t / 0.9)


func _heroes(t: float, time: float) -> void:
	var cut: int = clampi(int(t / CUT_SECONDS), 0, CUTS.size() - 1)
	var u: float = t - cut * CUT_SECONDS
	var side: float = 1.0 if cut % 2 == 0 else -1.0
	var slam: float = 1.0 - _out(u / 0.45)
	for i: int in CUTS.size():
		(_layers["bg%d" % i] as CanvasItem).visible = i == cut
		(_layers["fg%d" % i] as CanvasItem).visible = i == cut
	var fg: CinemaLayer = _layers["fg%d" % cut]
	fg.at = Vector2(0.5 + side * slam * 0.5, 0.47)
	_camera(Vector2(side * lerpf(-0.035, 0.035, u / CUT_SECONDS), 0.0) + _shake(u, 0.4, 0.012), 1.0 + slam * 0.35 + u * 0.035, time)
	_show_name((PlayerData.content().cards[CUTS[cut]] as CardDef).name_fa, u, side)
	_air_set(Vector2(0.5 - side * 0.35, 0.16), Color(1.0, 0.8, 0.5), 0.6, Color(1.0, 0.72, 0.45), 0.25, 0.6)
	_flash(Color(1.0, 0.95, 0.82), 0.85 - u / 0.22)


func _thief(t: float, time: float) -> void:
	var hit: float = t - 1.5
	var rise: float = _soft(t / 1.7)
	var lit: float = 0.0 if hit < 0.0 else _out(hit / 0.6)
	var thief: CinemaLayer = _layers["thief"]
	thief.at = Vector2(0.5, lerpf(0.62, 0.44, rise) + sin(time * 1.3) * 0.005)
	var apart: float = _soft((t - 10.2) / 1.2) # جا برای یارانش باز می‌شود
	thief.zoom = lerpf(0.82, 1.0, rise) * lerpf(1.0, 0.8, apart)
	thief.at.y += apart * 0.09
	thief.modulate.a = clampf(t / 0.7, 0.0, 1.0)
	thief.fx("grade", Color(0.05, 0.04, 0.12).lerp(Color(1.05, 1.0, 1.1), lit)) # تا ضربه فقط سایه است
	# یارانش یکی‌یکی از تاریکی پیدا می‌شوند
	for helper: Array in [["white_div", 10.4, -1.0], ["zahhak", 11.6, 1.0]]:
		var l: CinemaLayer = _layers[helper[0]]
		var k: float = _soft((t - float(helper[1])) / 0.9)
		l.modulate.a = k
		l.zoom = lerpf(0.88, 1.0, k)
		l.fx("grade", Color(0.72, 0.6, 1.0))
	# شهری که آسوده می‌خوابد: چراغ‌هایش کم می‌شود و یادِ مردم، یکی پس از دیگری، به دست دزد می‌رسد (با ساعت محیطی)
	var town: float = _soft((t - 5.6) / 1.2)
	var asleep: float = _soft((t - 7.0) / 4.0)
	var city: CinemaLayer = _layers["city"]
	city.modulate.a = town
	city.fx("grade", Color(0.85, 0.7, 0.85).lerp(Color(0.3, 0.32, 0.6), asleep))
	city.fx("grey", asleep * 0.6)
	thief.at.y -= town * (1.0 - apart) * 0.17
	thief.zoom *= lerpf(1.0, 0.62, town * (1.0 - apart))
	(_layers["near"] as CanvasItem).modulate.a = 1.0 - town
	var stream: float = _soft((t - 6.0) / 0.8) * (1.0 - _soft((t - 10.0) / 0.8))
	for i: int in MOURNERS.size():
		var l: CinemaLayer = _layers["soul%d" % i]
		var k: float = fposmod(time / 5.4 + float(i) / MOURNERS.size(), 1.0)
		var way: float = -1.0 if i % 2 == 0 else 1.0
		l.at = Vector2(0.5 + way * (0.3 + (i % 3) * 0.04), 0.82).lerp(Vector2(0.42, 0.33), k * k) + Vector2(sin(k * 5.0 + i) * 0.03, 0)
		l.zoom = lerpf(1.0, 0.12, k * k)
		l.modulate.a = stream * minf(1.0, minf(k, 1.0 - k) * 6.0) * 0.85
		l.visible = l.modulate.a > 0.01
	_camera(_shake(hit, 0.7, 0.022) + Vector2(sin(time * 0.5) * 0.012, 0), 1.0 + minf(maxf(0.0, hit) * 0.018, 0.12) + 0.42 * _soft((t - 4.0) / 1.4) * (1.0 - _soft((t - 5.6) / 0.8)), time)
	_air_set(Vector2(0.31, 0.27), Color(1.0, 0.72, 0.3), 0.75 * lit, Color(0.3, 0.2, 0.62), 0.75, 0.8)
	if hit > 0.0:
		_show_name(tr("PROLOGUE_THIEF"), hit, 0.0)
		_names.modulate.a *= 1.0 - _soft((hit - 1.9) / 0.4)
		_flash(Color(0.86, 0.74, 1.0), 0.8 - hit / 0.3)
	else:
		_names.modulate.a = 0.0
		_flash(INK, 1.0 - t / 0.5)


## دزد با رستم نمی‌جنگد. زیر گوشش می‌ایستد، سنگین‌ترین یادش را پیدا می‌کند (سهراب)، و رستم خودش آن را می‌دهد.
## ۰ رسیدن دزد، ۴ یادِ سهراب همه‌ی صحنه را می‌گیرد، ۹ میان آن دو کوچک می‌شود، ۱۳ به دست دزد می‌رود.
func _grief(t: float, time: float) -> void:
	var near: float = _soft(t / 3.0)
	var seen: float = _soft((t - 4.0) / 1.4)
	var offer: float = _soft((t - 9.0) / 1.6)
	var given: float = _soft((t - 13.4) / 2.4)
	(_layers["bg"] as CinemaLayer).fx("grade", Color(0.46, 0.42, 0.72))
	var rostam: CinemaLayer = _layers["rostam"]
	rostam.at = Vector2(0.36, 0.52 + given * 0.02 + sin(time * 0.9) * 0.002)
	rostam.fx("grade", Color(0.82, 0.8, 0.98).lerp(Color(0.62, 0.62, 0.85), given))
	rostam.fx("grey", 0.3 * near + 0.35 * given)
	var thief: CinemaLayer = _layers["thief"]
	thief.at = Vector2(lerpf(1.1, 0.78, near), 0.29 + sin(time * 1.3) * 0.004)
	thief.modulate.a = near
	thief.fx("grade", Color(0.1, 0.08, 0.2).lerp(Color(0.8, 0.72, 1.0), near * 0.6 + offer * 0.4))
	var memory: CinemaLayer = _layers["memory"]
	memory.modulate.a = seen * (1.0 - _soft((given - 0.55) / 0.45))
	memory.visible = memory.modulate.a > 0.01
	memory.zoom = lerpf(lerpf(1.08, 0.98, seen), 0.42, offer) * lerpf(1.0, 0.3, given)
	memory.at = Vector2(0.5, 0.45).lerp(Vector2(0.62, 0.58), offer).lerp(Vector2(0.72, 0.36), given) + Vector2(0, sin(time * 1.1) * 0.004)
	memory.fx("lift", Color(0.35, 0.22, 0.08) * (offer * 0.35 + given))
	_camera(Vector2.ZERO, 1.0 + minf(t, 16.0) * 0.006, time)
	_air_set(Vector2(0.44, 0.4), Color(0.72, 0.56, 1.0).lerp(Color(1.0, 0.7, 0.4), offer * (1.0 - given)), 0.3 + offer * 0.3, Color(0.4, 0.34, 0.75), 0.5, 0.8)
	_flash(INK, 1.0 - t / 0.7)


func _forgotten(t: float, time: float) -> void:
	var grey: float = _soft(t / 2.0)
	(_layers["bg"] as CinemaLayer).fx("grey", grey)
	(_layers["bg"] as CinemaLayer).fx("grade", Color.WHITE.lerp(Color(0.5, 0.54, 0.72), grey))
	var fg: CinemaLayer = _layers["fg"]
	fg.fx("grey", grey)
	fg.fx("grade", Color.WHITE.lerp(Color(0.8, 0.84, 1.0), grey))
	_camera(Vector2(lerpf(0.0, 0.04, _soft(t / 7.0)), 0.0), 1.0 + minf(t, 8.0) * 0.02, time)
	if _dust != null:
		_dust.modulate.a = _soft((t - 1.2) / 0.8)
	_air_set(Vector2(0.75, 0.2), Color(0.6, 0.68, 0.95), 0.22, Color(0.5, 0.55, 0.72), 0.55 * grey, 0.8)
	_flash(INK, 1.0 - t / 0.5)


## سوختن تا اندازه‌ی amount که همان‌جا نفس می‌کشد، نه اینکه لبه‌ی آتش یخ بزند.
static func _smoulder(amount: float, time: float) -> float:
	return clampf(amount + sin(time * 1.4) * 0.018 * minf(amount * 6.0, 1.0), 0.0, 1.0)


## سیمرغ می‌رسد؛ آتش از ۳ درمی‌گیرد.
## دزد بالای دفتر می‌رسد؛ نور دفتر اول چهره‌اش را روشن می‌کند و بعد با او می‌رود و غار خاموش می‌شود.
func _taken(t: float, time: float) -> void:
	var lift: float = _soft((t - 1.4) / 1.6)
	var away: float = _soft((t - 3.2) / 2.0)
	var dark: Color = Color(0.12, 0.12, 0.26)
	(_layers["cave"] as CinemaLayer).fx("grade", Color(0.8, 0.78, 1.0).lerp(dark, away))
	(_layers["near"] as CinemaLayer).fx("grade", Color(0.45, 0.4, 0.58).lerp(dark * 0.6, away))
	var thief: CinemaLayer = _layers["thief"]
	thief.modulate.a = clampf(t / 0.8, 0.0, 1.0)
	thief.at = Vector2(0.5, 0.4 + sin(time * 1.2) * 0.004)
	thief.fx("grade", Color(0.2, 0.16, 0.34).lerp(Color(1.05, 0.96, 0.95), lift).lerp(Color(0.5, 0.42, 0.78), away))
	var book: CinemaLayer = _layers["book"]
	book.at = Vector2(0.5, lerpf(0.64, 0.52, lift))
	book.zoom = lerpf(1.0, 0.7, lift)
	book.fx("grade", Color.WHITE.lerp(Color(0.62, 0.55, 0.8), away))
	_camera(Vector2.ZERO, 1.0 + minf(t, 7.0) * 0.012, time)
	_air_set(Vector2(0.5, 0.52), GOLD.lerp(Color(0.6, 0.42, 1.0), away), 0.8 - 0.45 * away, Color(0.3, 0.26, 0.7), 0.5, 0.8)
	if _dust != null:
		_dust.modulate.a = 1.0 - away
	_flash(INK, 1.0 - t / 0.6)


## سیمرغ یک پر از بالش می‌کَند (۰)، یادِ پهلوانان در آن جمع می‌شود (۲) و فقط همان پر می‌سوزد (۵٫۵). خودش سالم تماشا می‌کند.
func _feather(t: float, time: float) -> void:
	var pluck: float = _soft(t / 1.8)
	var fire: float = t - 5.5
	var hot: float = _soft(fire / 1.0)
	var fg: CinemaLayer = _layers["fg"]
	fg.at = Vector2(0.5, 0.4 + sin(time * 1.8) * 0.006)
	fg.fx("grade", Color.WHITE.lerp(Color(1.0, 0.72, 0.5), hot * 0.6))
	(_layers["bg"] as CinemaLayer).fx("grade", Color(0.6, 0.64, 0.85).lerp(Color(0.8, 0.5, 0.4), hot))
	for i: int in MOURNERS.size():
		var l: CinemaLayer = _layers["soul%d" % i]
		var k: float = clampf((t - 1.8 - i * 0.35) / 1.9, 0.0, 1.0)
		var turn: float = TAU * i / MOURNERS.size() + k * 1.6
		l.at = Vector2(0.5, 0.57) + Vector2(cos(turn) * 0.4, sin(turn) * 0.24) * (1.0 - k * k)
		l.zoom = lerpf(1.0, 0.15, k * k)
		l.modulate.a = minf(1.0, minf(k * 5.0, (1.0 - k) * 4.0))
		l.visible = l.modulate.a > 0.01
	var feather: CinemaLayer = _layers["feather"]
	feather.at = Vector2(lerpf(0.2, 0.5, pluck), lerpf(0.3, 0.59, pluck) + sin(time * 1.5) * 0.006)
	feather.zoom = lerpf(0.35, 1.0, pluck)
	feather.rotation = lerpf(-0.9, 0.0, pluck) + sin(time * 0.9) * 0.05
	feather.modulate.a = clampf(t / 0.4, 0.0, 1.0)
	var full: float = _soft((t - 2.6) / 2.4)
	feather.fx("lift", Color(0.4, 0.26, 0.06) * full * (0.75 + 0.25 * sin(time * 3.0)) + Color(0.3, 0.1, 0.0) * hot)
	feather.fx("burn", _smoulder(_soft((fire - 0.3) / 3.4) * 0.62, time))
	_camera(_shake(fire, 0.5, 0.008), 1.0 + minf(maxf(0.0, fire), 5.0) * 0.012, time)
	if _dust != null:
		_dust.modulate.a = hot
	_air_set(Vector2(0.5, 0.54), GOLD.lerp(Color(1.0, 0.5, 0.16), hot), 0.35 + full * 0.35 + hot * 0.5, Color(1.0, 0.55, 0.25), 0.2 + 0.25 * hot, 0.75)
	_flash(INK, 1.0 - t / 0.5)
	if fire > 0.0 and fire < 0.4:
		_flash(Color(1.0, 0.75, 0.4), 0.55 - fire / 0.4)


func _born(t: float, time: float) -> void:
	var burst: float = t - 2.0
	var day: float = _out(burst / 1.4) if burst > 0.0 else 0.0
	(_layers["sky"] as CinemaLayer).fx("grade", Color(0.05, 0.05, 0.14).lerp(Color(1.05, 0.95, 0.9), day))
	var wings: CinemaLayer = _layers["wings"]
	wings.modulate.a = day * 0.5 * (1.0 - far_off(t))
	wings.zoom = lerpf(0.6, 1.0, day) + sin(time * 1.6) * 0.01
	(_layers["near"] as CinemaLayer).fx("grade", Color(0.03, 0.03, 0.09).lerp(Color(0.34, 0.26, 0.42), day))
	var child: CinemaLayer = _layers["child"]
	child.modulate.a = clampf(burst / 0.25, 0.0, 1.0)
	var call_out: float = _out((t - 5.2) / 0.5) * (1.0 - _soft((t - 5.7) / 0.8))
	var far: float = _soft((t - 7.0) / 1.6) # آن سرِ ایران، رستم در آسمان پیدا می‌شود
	child.at = Vector2(0.52, lerpf(0.6, 0.5, day) + far * 0.17)
	child.zoom = lerpf(1.0, 0.8, far) + call_out * 0.07
	var rostam: CinemaLayer = _layers["rostam"]
	rostam.modulate.a = far
	rostam.fx("grey", 1.0 - 0.75 * _soft((t - 8.6) / 2.0))
	rostam.at.y = lerpf(0.36, 0.31, far)
	child.fx("lift", Color(1.0, 0.8, 0.45) * (1.0 - day))
	_camera(_shake(burst, 0.6, 0.014), lerpf(1.3, 1.0, day) + minf(maxf(0.0, burst), 8.0) * 0.012, time)
	# پیش از انفجار فقط یک اخگر پایین می‌آید و جمع می‌شود
	var spark: Vector2 = Vector2(0.5 + sin(t * 2.2) * 0.05 * (1.0 - t / 2.0), lerpf(0.2, 0.5, _soft(t / 1.9))) if burst < 0.0 else Vector2(0.5, 0.47)
	_air_set(spark, Color(1.0, 0.76, 0.36), (0.55 + 0.25 * sin(time * 11.0) * 0.4) if burst < 0.0 else 1.2 + 0.8 * exp(-burst * 2.0), Color(1.0, 0.72, 0.45), 0.3 * day, 0.75)
	if _dust != null:
		_dust.modulate.a = 0.35 + 0.65 * day
	if burst > 0.0:
		_flash(Color(1.0, 0.96, 0.84), 1.0 - burst / 0.7)
	if t > 5.2 and t < 5.6:
		_flash(Color(1.0, 0.9, 0.65), 0.45 - (t - 5.2) / 0.5) # نام را که گفت


static func far_off(t: float) -> float:
	return _soft((t - 7.0) / 1.0)


func _title(t: float, time: float) -> void:
	_camera(_shake(t - 0.35, 0.5, 0.014) + Vector2(sin(time * 0.35) * 0.014, 0), 1.0 + 0.12 * (1.0 - _out(t / 1.6)), time)
	(_layers["wings"] as CanvasItem).modulate.a = 0.5
	(_layers["wings"] as CinemaLayer).zoom = 1.0 + sin(time * 1.2) * 0.012
	for i: int in GROUP.size():
		var l: CinemaLayer = _layers[GROUP[i][0]]
		var k: float = _out((t - 0.05 * (GROUP.size() - i)) / 0.7)
		var home: Vector2 = GROUP[i][1]
		l.at = home + Vector2((home.x - 0.5) * (1.0 - k) * 0.9, (1.0 - k) * 0.12 + sin(time * 1.1 + i) * 0.0025)
		l.fx("grade", Color(0.62, 0.56, 0.72).lerp(Color.WHITE, float(GROUP[i][3])))
		l.fx("sway", 0.0025)
	_air_set(Vector2(0.5, 0.26), Color(1.0, 0.8, 0.45), 0.75, Color(1.0, 0.7, 0.45), 0.22, 0.6)
	_flash(Color(1.0, 0.96, 0.84), 1.0 - t / 0.6)


# ───────────────────────── کمک‌ها ─────────────────────────

## نام بزرگ شخصیت که روی صحنه می‌کوبد و آرام می‌لغزد.
func _show_name(text: String, since: float, side: float) -> void:
	if _names.text != text:
		_names.text = text
		_names.add_theme_font_size_override("font_size", NAME_SIZE)
		var wide: float = _names.get_minimum_size().x / (size.x * 0.86)
		if wide > 1.0:
			_names.add_theme_font_size_override("font_size", int(NAME_SIZE / wide))
		_names.reset_size()
		_names.pivot_offset = _names.size * 0.5
	var pop: float = _out((since - 0.12) / 0.3)
	_names.scale = Vector2.ONE * lerpf(1.9, 1.0, pop) * (1.0 + since * 0.02)
	_names.modulate.a = clampf(pop * 1.5, 0.0, 1.0) if since > 0.12 else 0.0
	_names.position = Vector2(size.x * 0.5 - side * since * 9.0, size.y * 0.665) - _names.size * 0.5


func _camera(at: Vector2, zoom: float, time: float) -> void:
	if not light: # نفس کشیدن دوربین، تا صحنه‌ی منتظرِ لمس یخ نزند
		at += Vector2(sin(time * 0.37), cos(time * 0.29) * 0.6) * 0.008
		zoom *= 1.006 + 0.006 * sin(time * 0.5)
	for l: CinemaLayer in _order:
		if l.visible:
			l.frame(size, at, zoom, time)


func _air_set(source: Vector2, ray: Color, rays: float, fog_color: Color, fog: float, vignette: float) -> void:
	_rays_mat.set_shader_parameter("source", source)
	_rays_mat.set_shader_parameter("ray_color", ray)
	_rays_mat.set_shader_parameter("rays", rays)
	_air_mat.set_shader_parameter("source", source)
	_air_mat.set_shader_parameter("ray_color", ray)
	_air_mat.set_shader_parameter("rays", rays * FRONT_LIGHT)
	_air_mat.set_shader_parameter("fog_color", fog_color)
	_air_mat.set_shader_parameter("fog", 0.0 if light else fog)
	_air_mat.set_shader_parameter("vignette", vignette)


func _flash(color: Color, amount: float) -> void:
	if amount > 0.0:
		_air_mat.set_shader_parameter("flash", Color(color, clampf(amount, 0.0, 1.0)))


## لرزش میراشونده‌ی دوربین؛ در «جلوه‌های سبک» خاموش.
func _shake(since: float, seconds: float, strength: float) -> Vector2:
	if light or since < 0.0 or since > seconds:
		return Vector2.ZERO
	var fall: float = pow(1.0 - since / seconds, 2.0) * strength
	return Vector2(sin(since * 71.0), sin(since * 53.0 + 1.0) * 0.6) * fall


static func _soft(x: float) -> float:
	return smoothstep(0.0, 1.0, x)


static func _out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 4.0)
