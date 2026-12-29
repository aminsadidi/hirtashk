class_name LegendMoment
extends CanvasLayer
## لحظه‌ی «پیروزی ماندگار»: میدان آهسته به سوی کارتی که برد را ساخت خم می‌شود، بعد نقاشی همان پهلوان صفحه را می‌گیرد.
## لمس پس از نخستین لحظه آن را می‌بندد؛ بی لمس هم خودش تمام می‌شود.

signal finished

const SPOT: Shader = preload("res://assets/shaders/legend_spot.gdshader")
const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const GOLD: Color = Color(1.0, 0.84, 0.45)
const LEAN_SECONDS: float = 1.5
const LEAN_ZOOM: float = 1.55
const SHOW_SECONDS: float = 5.5
const SKIP_AFTER: float = 0.7
const EMBERS: int = 46

var entry: Dictionary = {}
var _board: Control
var _cover: Control
var _bg: CinemaLayer
var _fg: CinemaLayer
var _clock: float = 0.0
var _painting: bool = false
var _closing: bool = false
var _lean: Tween


## board: میدان؛ card: کارت روی زمین (یا null). tier: ردیف نقاشی کارت بازیکن.
static func play(board: Control, card: Control, what: Dictionary, tier: int) -> LegendMoment:
	var m: LegendMoment = LegendMoment.new()
	m.name = "LegendMoment"
	m.layer = 60
	m.entry = what
	m._board = board
	board.add_child(m)
	m._start(card, tier)
	return m


func _start(card: Control, tier: int) -> void:
	_cover = Control.new()
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.gui_input.connect(_on_input)
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.theme = load("res://assets/theme/game_theme.tres")
	Sfx.play("climax")
	Haptics.buzz(60)
	if card == null or not is_instance_valid(card) or SettingsStore.light():
		_paint(tier)
		return
	var centre: Vector2 = card.get_global_rect().get_center()
	var spot: ColorRect = ColorRect.new()
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SPOT
	mat.set_shader_parameter("centre", centre / _board.size)
	mat.set_shader_parameter("area", _board.size)
	spot.material = mat
	_cover.add_child(spot)
	spot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.pivot_offset = centre
	_lean = create_tween().set_parallel()
	_lean.tween_property(_board, "scale", Vector2.ONE * LEAN_ZOOM, LEAN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_lean.tween_property(_board, "rotation", 0.035, LEAN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lean.tween_method(func(v: float) -> void: mat.set_shader_parameter("strength", v), 0.0, 0.92, LEAN_SECONDS * 0.7)
	_lean.chain().tween_callback(_paint.bind(tier))


func _paint(tier: int) -> void:
	if _painting:
		return
	_painting = true
	_settle_board()
	for c: Node in _cover.get_children():
		c.queue_free()
	Sfx.play("legendary")
	Haptics.buzz(40)
	var night: ColorRect = ColorRect.new()
	night.color = Color(0.03, 0.02, 0.1)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(night)
	night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var area: Vector2 = _cover.size
	var back: Texture2D = CardLook.tier_art(entry["hero"], tier, "bg")
	var front: Texture2D = CardLook.tier_art(entry["hero"], tier, "fg")
	if back != null:
		_bg = CinemaLayer.make(_cover, back, 0.5)
		_bg.fx("grade", Color(0.8, 0.76, 0.86))
	if front != null:
		var tall: float = area.x * 1.16 * front.get_height() / front.get_width()
		_fg = CinemaLayer.make(_cover, front, 1.0, Vector2(0.5, clampf((area.y * 0.7 - tall * 0.5) / area.y, 0.34, 0.46)), 1.16)
		_fg.fx("fade_bottom", 1.0)
	_add_embers(area)
	_add_texts(area)
	var flash: ColorRect = ColorRect.new()
	flash.color = Color(1.0, 0.9, 0.62)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t: Tween = create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.7).set_ease(Tween.EASE_OUT)
	t.tween_callback(flash.queue_free)
	t.tween_interval(SHOW_SECONDS)
	t.tween_callback(close)
	_clock = 0.0
	_frame()


func _add_texts(area: Vector2) -> void:
	var shade: TextureRect = TextureRect.new()
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.01, 0.08, 0.0), Color(0.02, 0.01, 0.08, 0.96)])
	g.offsets = PackedFloat32Array([0.0, 0.55])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(0, 1)
	shade.texture = tex
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.5
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 0)
	_cover.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 40
	box.offset_right = -40
	box.offset_bottom = -area.y * 0.09
	var def: CardDef = ContentDb.shared().cards.get(entry["hero"])
	var lines: Array[Label] = [
		_line(tr("LEGEND_TITLE"), 34, Color(0.6, 0.95, 0.9), box),
		_line(tr("LEGEND_WHY_" + String(entry["why"]).to_upper()), 78, GOLD, box),
		_line(tr("RESULT_HERO_FMT") % [def.name_fa if def != null else "", Fa.digits(entry["power"])], 36, Color.WHITE, box),
		_line(tr("LEGEND_KEPT"), 28, Color(0.8, 0.8, 0.9), box)]
	lines[1].add_theme_font_override("font", TITLE_FONT)
	lines[1].name = "Why"
	for i: int in lines.size():
		lines[i].modulate.a = 0.0
		lines[i].create_tween().tween_property(lines[i], "modulate:a", 1.0, 0.45).set_delay(0.45 + 0.3 * i)


func _line(text: String, font_size: int, color: Color, box: Container) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.08, 0.95))
	l.add_theme_constant_override("outline_size", 12)
	box.add_child(l)
	return l


## جرقه‌های طلایی که آهسته بالا می‌روند.
func _add_embers(area: Vector2) -> void:
	if SettingsStore.light():
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.amount = EMBERS
	p.lifetime = 5.0
	p.preprocess = 3.0
	p.texture = Juice.spark_texture()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(area.x * 0.55, 30.0)
	p.position = Vector2(area.x * 0.5, area.y)
	p.direction = Vector2.UP
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 330.0
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.55
	p.color = Color(1.0, 0.8, 0.4, 0.9)
	_cover.add_child(p)


func _process(delta: float) -> void:
	_clock += delta
	if _painting and not _closing:
		_frame()


## دوربین آرام عقب می‌آید و پهلوان جلوتر از پس‌زمینه حرکت می‌کند.
func _frame() -> void:
	var k: float = 1.0 if SettingsStore.light() else 1.0 - exp(-_clock * 0.75)
	var camera: Vector2 = Vector2(lerpf(0.03, -0.01, k), lerpf(0.025, 0.0, k))
	for l: CinemaLayer in [_bg, _fg]:
		if l != null:
			l.frame(_cover.size, camera, lerpf(1.22, 1.0, k), _clock)


func _on_input(event: InputEvent) -> void:
	var tap: InputEventMouseButton = event as InputEventMouseButton
	if tap == null or not tap.pressed or _clock < SKIP_AFTER:
		return
	close()


## میدان به جای خودش برمی‌گردد (زیر نقاشی، پس دیده نمی‌شود).
func _settle_board() -> void:
	if _lean != null:
		_lean.kill()
	_board.scale = Vector2.ONE
	_board.rotation = 0.0
	_board.pivot_offset = Vector2.ZERO


func close() -> void:
	if _closing:
		return
	_closing = true
	_settle_board()
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
	var t: Tween = _cover.create_tween()
	t.tween_property(_cover, "modulate:a", 0.0, 0.35)
	t.tween_callback(queue_free)
