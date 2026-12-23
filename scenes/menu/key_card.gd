class_name KeyCard
extends Control
## «عکس کلید حساب»: بعد از ساخت حساب نشان داده می‌شود تا بازیکن در گالری نگه دارد. روی آن نام و کد بازیابی است، نه رمز عبور؛
## اگر رمز را فراموش کند با همین کد وارد می‌شود. همان تصویری که می‌بیند ذخیره می‌شود.

signal closed

const CARD: Vector2i = Vector2i(900, 1200)
const SHOWN: Vector2 = Vector2(585, 780)
const ART: String = "res://assets/art/prologue/simorgh_face.webp"
const GOLD: Color = Color(1.0, 0.84, 0.45)

var save_button: Button
var close_button: Button
var status: Label
## تست‌ها پوشه‌ی دیگری می‌دهند.
var folder: String = ""

var _view: SubViewport


static func make(player: String, code: String) -> KeyCard:
	var card: KeyCard = KeyCard.new()
	card.name = "KeyCard"
	card._build(player, code)
	return card


func _build(player: String, code: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.94)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.size = CARD
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.disable_3d = true
	add_child(_view)
	_paint(player, code)
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var picture: TextureRect = TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = SHOWN
	box.add_child(picture)
	status = _label("KEYCARD_HINT", 28, box, Color(1, 0.97, 0.88))
	status.custom_minimum_size = Vector2(SHOWN.x, 0)
	save_button = _button("KEYCARD_SAVE", box)
	save_button.name = "KeyCardSave"
	save_button.theme_type_variation = &"PrimaryButton"
	save_button.pressed.connect(store_picture)
	close_button = _button("KEYCARD_LATER", box)
	close_button.name = "KeyCardClose"
	close_button.pressed.connect(close)


func _paint(player: String, code: String) -> void:
	var root: Control = Control.new()
	_view.add_child(root)
	_fit(root, 0, 0, 0) # همه‌چیز قرینه است تا راست‌به‌چپ جابه‌جایش نکند
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.06, 0.05, 0.16)
	root.add_child(back)
	_fit(back, 0, 0, 0)
	var art: TextureRect = TextureRect.new()
	art.texture = load(ART)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(art)
	_fit(art, 0, 0, CARD.y - 720)
	var fade: TextureRect = TextureRect.new()
	var gradient: GradientTexture2D = GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color(back.color, 0.0), back.color])
	gradient.fill_to = Vector2(0, 1)
	fade.texture = gradient
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(fade)
	_fit(fade, 0, 380, CARD.y - 722)
	var frame: Panel = Panel.new()
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = GOLD
	line.set_border_width_all(6)
	line.set_corner_radius_all(30)
	frame.add_theme_stylebox_override("panel", line)
	root.add_child(frame)
	_fit(frame, 20, 20, 20)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	_fit(box, 60, 640, 60)
	_label("KEYCARD_TITLE", 52, box, GOLD).theme_type_variation = &"HeadingLabel"
	_label(player, 64, box, Color.WHITE).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label("KEYCARD_CODE", 34, box, Color(0.75, 0.9, 0.92))
	var digits: Label = _label(code, 72, box, GOLD)
	digits.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	digits.text_direction = Control.TEXT_DIRECTION_LTR
	digits.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label("KEYCARD_WARNING", 32, box, Color(1.0, 0.72, 0.6))


static func _fit(node: Control, side: float, top: float, bottom: float) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = side
	node.offset_right = -side
	node.offset_top = top
	node.offset_bottom = -bottom


## در پوشه‌ی عکس‌های گوشی؛ اگر گوشی اجازه نداد، بازیکن از همین صفحه عکس می‌گیرد.
func store_picture() -> void:
	var dir: String = folder if not folder.is_empty() else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var path: String = "%s/hirtashk-%d.png" % [dir, int(Time.get_unix_time_from_system())]
	var image: Image = _view.get_texture().get_image()
	var saved: bool = image != null and not dir.is_empty() and image.save_png(path) == OK and FileAccess.file_exists(path)
	status.text = "KEYCARD_SAVED" if saved else "KEYCARD_SHOT"
	save_button.visible = false
	close_button.text = "KEYCARD_DONE"
	Sfx.play("select" if saved else "back")


func close() -> void:
	closed.emit()
	queue_free()


func _label(text: String, font_size: int, box: VBoxContainer, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func _button(key: String, box: VBoxContainer) -> Button:
	var b: Button = Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(0, 84)
	b.add_theme_font_size_override("font_size", 32)
	UiMotion.add_press_bounce(b)
	box.add_child(b)
	return b
