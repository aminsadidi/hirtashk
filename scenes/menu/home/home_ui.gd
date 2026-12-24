class_name HomeUi
extends RefCounted
## رنگ‌ها، فونت و سازنده‌های کوچک مشترک بخش‌های خانه (برچسب، نماد، نقطه‌ی اعلان، نوشته‌ی لوحی).
## رنگ‌ها: طلایی = کنش اصلی و جایزه، سبز = کنش دوم (انتخاب)، قرمز = فقط هشدار و نشان.

const TITLE_FONT: FontFile = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const NAV_ICON_DIR: String = "res://assets/ui/icons/"
const RENDER_ICON_DIR: String = "res://assets/ui/nav/"
const CREAM: Color = Color(1.0, 0.97, 0.88)
const GOLD: Color = Color(1.0, 0.78, 0.3)
const GREEN: Color = Color(0.3, 0.78, 0.5)
const RED: Color = Color(0.92, 0.22, 0.2)
const CALM: Color = Color(0.07, 0.09, 0.24, 0.92)
const CALM_EDGE: Color = Color(0.45, 0.88, 0.86, 0.45)
const GREY: Color = Color(0.6, 0.62, 0.7)
const TEAL: Color = Color(0.45, 0.88, 0.86)
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "focus"]


static func box(bg: Color, edge: Color, radius: int, border: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func label(text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## عنوان وسط‌چین پنجره‌ها.
static func heading(text: String) -> Label:
	var l: Label = label(text, 48, GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", TITLE_FONT)
	return l


## نماد رندرشده‌ی سه‌بعدی (tools/icons3d).
static func render_icon(icon_name: String, side: int) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load(RENDER_ICON_DIR + icon_name + ".webp")
	t.custom_minimum_size = Vector2(side, side)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## محتوای ظاهری دکمه: گره‌هایی که روی کل دکمه کشیده می‌شوند و لمس را به دکمه می‌سپارند.
static func button_content(button: Button, nodes: Array) -> void:
	for n: Control in nodes:
		button.add_child(n)
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.offset_left = 8
		n.offset_right = -8
		n.offset_top = 4
		n.offset_bottom = -4
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(n)


static func _ignore_mouse(node: Node) -> void:
	for c: Node in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)


## نقطه‌ی قرمز اعلان گوشه‌ی بالای دکمه (فقط برای نشان و هشدار).
static func dot(parent: Control) -> Control:
	var mark: Panel = Panel.new()
	mark.name = "Dot"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_theme_stylebox_override("panel", box(RED, Color(1, 1, 1, 0.9), 12, 3))
	parent.add_child(mark)
	mark.anchor_left = 1.0
	mark.anchor_right = 1.0
	mark.offset_left = -32
	mark.offset_right = -8
	mark.offset_top = 8
	mark.offset_bottom = 32
	mark.visible = false
	return mark


## دکمه بدون قاب پیش‌فرض؛ ظاهرش را لوح یا نقاشی زیرش می‌دهد.
static func make_bare(button: Button) -> void:
	for state: String in STATES:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())


## نوشته‌ی دکمه‌ی لوحی: کرم با دورخط تیره و سایه، در همه‌ی حالت‌ها یک رنگ.
static func carve(button: Button, font_size: int, outline: int) -> void:
	button.add_theme_font_override("font", TITLE_FONT)
	button.add_theme_font_size_override("font_size", font_size)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, CREAM)
	button.add_theme_color_override("font_outline_color", Color(0.22, 0.08, 0.02) if font_size > 40 else Color(0.02, 0.04, 0.14))
	button.add_theme_constant_override("outline_size", outline)
