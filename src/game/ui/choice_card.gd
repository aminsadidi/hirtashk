class_name ChoiceCard
extends Button
## ردیف انتخاب فرمانده یا نامه: نقاشی بزرگ در آغاز ردیف که در زمینه محو می‌شود، نام، توضیح و وضعیت.

const BACK: Color = Color(0.035, 0.055, 0.2)
const EDGE: Color = Color(1.0, 0.8, 0.45, 0.45)
const GOLD: Color = Color(1.0, 0.84, 0.45)
const TEAL: Color = Color(0.45, 0.9, 0.84)
const TEXT: Color = Color(0.94, 0.94, 0.98)
const ART_DIM: Color = Color(0.42, 0.42, 0.55)
const ART_HEIGHT: float = 236.0
const PLAIN_HEIGHT: float = 150.0
const INSET: float = 6.0
const PAD: float = 22.0
const LOCK: float = 64.0

var title: Label
var tag: Label
var desc: Label


static func make(name_text: String, desc_text: String, tag_text: String, equipped: bool, locked: bool, art: Texture2D = null) -> ChoiceCard:
	var c: ChoiceCard = ChoiceCard.new()
	c._build(name_text, desc_text, tag_text, equipped, locked, art)
	return c


## همه‌ی متن ردیف (تست‌ها و صفحه‌خوان).
func summary() -> String:
	return "\n".join([title.text, tag.text, desc.text])


func _build(name_text: String, desc_text: String, tag_text: String, equipped: bool, locked: bool, art: Texture2D) -> void:
	disabled = locked
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, _box(equipped, state == "pressed" or state == "hover_pressed"))
	var side: float = 0.0
	if art != null:
		side = ART_HEIGHT - INSET * 2.0
		_add_art(art, side, locked)
	var room: Control = Control.new() # چپ‌به‌راست، تا فاصله‌ها آینه نشوند؛ خود متن‌ها راست‌به‌چپ‌اند
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.offset_left = PAD
	room.offset_right = -(side + 14.0 if art != null else PAD)
	room.offset_top = 10.0
	room.offset_bottom = -10.0
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	room.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title = _label(column, name_text, 38, GOLD)
	desc = _label(column, desc_text, 25, TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_constant_override("line_spacing", -2)
	tag = _label(column, tag_text, 27, GOLD if equipped else TEAL)
	tag.visible = tag_text != ""
	var fit: Callable = func() -> void:
		custom_minimum_size.y = maxf(ART_HEIGHT if art != null else PLAIN_HEIGHT, column.get_combined_minimum_size().y + 20.0)
	column.minimum_size_changed.connect(fit)
	fit.call()


func _add_art(art: Texture2D, side: float, locked: bool) -> void:
	var frame: Control = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	frame.offset_left = -side - INSET
	frame.offset_right = -INSET
	frame.offset_top = INSET
	frame.offset_bottom = -INSET
	var picture: TextureRect = TextureRect.new()
	picture.texture = art
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.modulate = ART_DIM if locked else Color.WHITE
	frame.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade: TextureRect = TextureRect.new() # لبه‌ی نقاشی در زمینه‌ی ردیف محو می‌شود
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, BACK)
	ramp.set_color(1, Color(BACK, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 64
	tex.height = 4
	fade.texture = tex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	fade.offset_right = side * 0.4
	if locked:
		var lock: PadlockIcon = PadlockIcon.new(LOCK)
		frame.add_child(lock)
		frame.resized.connect(func() -> void: lock.position = (frame.size - Vector2.ONE * LOCK) / 2.0)


func _box(equipped: bool, pressed_look: bool) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = BACK.lightened(0.08) if pressed_look else BACK
	b.border_color = GOLD if equipped else EDGE
	b.set_border_width_all(5 if equipped else 2)
	b.set_corner_radius_all(16)
	if equipped:
		b.shadow_color = Color(GOLD, 0.35)
		b.shadow_size = 10
	return b


func _label(parent: Node, text_value: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text_value
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l
