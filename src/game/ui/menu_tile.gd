class_name MenuTile
extends Button
## کاشی نقاشی‌دار منو: نقاشی مقصد، نام روی نوار تیره‌ی پایین، خط وضعیت و نقطه‌ی «چیز تازه».
## نقاشی را show_art می‌دهد (پس از خواندن در پس‌زمینه)، پس باز شدن منو منتظر آن نمی‌ماند.

const FONT: FontFile = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const BACK: Color = Color(0.05, 0.07, 0.24)
const EDGE: Color = Color(1.0, 0.8, 0.45, 0.75)
const EDGE_READY: Color = Color(1.0, 0.86, 0.45)
const CREAM: Color = Color(1.0, 0.95, 0.82)
const TEAL: Color = Color(0.55, 0.95, 0.88)
const SHADE: Color = Color(0.02, 0.03, 0.13)
const INSET: float = 4.0
## مرکز برش نقاشی ایستاده؛ جای چهره‌ها، نه آسمان.
const FOCUS: float = 0.36

var art_path: String
var status: Label
var _art: TextureRect
var _figure: TextureRect


func _init(path: String, title_key: String, height: float, figure: Texture2D = null) -> void:
	art_path = path
	custom_minimum_size = Vector2(0, height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_ready(false)
	var frame: Control = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(INSET))
	_art = _picture(TextureRect.STRETCH_SCALE)
	frame.add_child(_art)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.resized.connect(_crop)
	var shade: TextureRect = _picture(TextureRect.STRETCH_SCALE)
	shade.texture = _shade()
	frame.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.3
	if figure != null:
		_figure = _picture(TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		_figure.texture = figure
		frame.add_child(_figure)
		_figure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_figure.offset_top = 6.0
		_figure.offset_bottom = -height * 0.4
	var texts: VBoxContainer = VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_END
	texts.add_theme_constant_override("separation", -8)
	frame.add_child(texts)
	texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var title: Label = _label(34, CREAM)
	title.text = title_key
	texts.add_child(title)
	status = _label(22, TEAL)
	texts.add_child(status)
	set_status("")


## نقاشی کاشی‌ها را در پس‌زمینه می‌خواند؛ آنچه در حافظه هست همان لحظه می‌نشیند.
static func warm(parent: Node, tiles: Array) -> ArtWarmup:
	var keeper: ArtWarmup = ArtWarmup.new()
	parent.add_child(keeper)
	keeper.loaded.connect(func(path: String, art: Texture2D) -> void:
		for tile: MenuTile in tiles:
			if is_instance_valid(tile) and tile.art_path == path:
				tile.show_art(art))
	var paths: Array[String] = []
	for tile: MenuTile in tiles:
		paths.append(tile.art_path)
	keeper.start(paths)
	return keeper


func set_status(text_value: String) -> void:
	status.text = text_value
	status.visible = text_value != ""


## قاب درخشان برای کاشی‌ای که جایزه یا قصه‌ی تازه دارد.
func set_ready(on: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var b: StyleBoxFlat = StyleBoxFlat.new()
		b.bg_color = BACK
		b.border_color = EDGE_READY if on else EDGE
		b.set_border_width_all(4 if on else 2)
		b.set_corner_radius_all(10)
		b.shadow_color = Color(EDGE_READY, 0.4) if on else Color(0, 0, 0, 0.35)
		b.shadow_size = 10 if on else 4
		add_theme_stylebox_override(state, b)


func set_figure(figure: Texture2D) -> void:
	if _figure != null:
		_figure.texture = figure


func show_art(art: Texture2D) -> void:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = art
	_art.texture = atlas
	_crop()
	if SettingsStore.light() or not is_visible_in_tree():
		return
	_art.modulate = Color(0.3, 0.3, 0.45)
	_art.create_tween().tween_property(_art, "modulate", Color.WHITE, 0.25)


func _crop() -> void:
	var atlas: AtlasTexture = _art.texture as AtlasTexture
	if atlas == null or _art.size.x <= 0.0 or _art.size.y <= 0.0:
		return
	var whole: Vector2 = atlas.atlas.get_size()
	var r: Vector4 = CardLook.cover_rect(whole, _art.size)
	if whole.y > whole.x:
		r.y = clampf(FOCUS - r.w * 0.5, 0.0, 1.0 - r.w)
	atlas.region = Rect2(Vector2(r.x, r.y) * whole, Vector2(r.z, r.w) * whole)


static func _shade() -> GradientTexture2D:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(SHADE, 0.0))
	ramp.set_color(1, Color(SHADE, 0.92))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 4
	tex.height = 64
	tex.fill_from = Vector2.ZERO
	tex.fill_to = Vector2(0, 1)
	return tex


static func _picture(stretch: TextureRect.StretchMode) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = stretch
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func _label(font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", SHADE)
	l.add_theme_constant_override("outline_size", 8)
	return l
