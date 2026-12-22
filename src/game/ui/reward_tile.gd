class_name RewardTile
extends RefCounted
## کاشی جایزه (مثل روزهای جایزه‌ی روزانه): عنوان، نماد (سکه‌ی طلایی یا صندوق) و مقدار.
## state: «claimed» گرفته‌شده (فیروزه‌ای و تیک)، «today» امروز (قاب طلایی تپنده و درخشان)، «later» بعداً (کم‌رنگ).

const COIN_SHADER: Shader = preload("res://assets/shaders/farr_orb.gdshader")
const GEM: Texture2D = preload("res://assets/ui/nav/gem.webp")
const GEM_COLOR: Color = Color(0.45, 1.0, 0.65)
const ICON_SIZE: Vector2 = Vector2(64, 64)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.4, 0.9, 0.8)
const LATER_TEXT: Color = Color(0.66, 0.66, 0.72)
const LATER_DIM: Color = Color(0.62, 0.62, 0.68)
const CLAIMED_DIM: Color = Color(0.6, 0.6, 0.66)
const STAMP_RADIUS: float = 22.0


static func make(title: String, amount: String, chest_type: String, state: String, is_gem: bool = false) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(140, 160)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(state))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	# روز گرفته‌شده را مهر تیک‌دار نشان می‌دهد؛ تیک دوم در عنوان تکراری بود.
	box.add_child(_label(title, 22, TEAL if state == "claimed" else Color(1, 0.96, 0.86)))
	var icon: Control = RewardArt.make(ICON_SIZE * Vector2(1.3, 1.2)) if chest_type != "" else (gem() if is_gem else coin())
	if chest_type != "":
		(icon as RewardArt).show_reward(chest_type, "ready" if state == "today" else "unlocking")
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	if state == "claimed":
		icon.modulate = CLAIMED_DIM
		_add_stamp(icon)
	box.add_child(_label(amount, 24, GOLD if state != "later" else LATER_TEXT))
	if state == "later":
		panel.modulate = LATER_DIM # تیره‌تر، نه نیمه‌شفاف: متن فارسی شفاف روی اتصال حروف خط می‌اندازد
	elif state == "today":
		panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
		var pulse: Tween = panel.create_tween().set_loops()
		pulse.tween_property(panel, "scale", Vector2(1.05, 1.05), 0.6).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(panel, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	return panel


## مهر فیروزه‌ای گرد با تیک روی نماد جایزه‌ی گرفته‌شده (کمی کج، مثل مهر).
static func _add_stamp(icon: Control) -> void:
	var stamp: Control = Control.new()
	stamp.name = "Stamp"
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.size = Vector2.ONE * STAMP_RADIUS * 2.0
	stamp.pivot_offset = stamp.size / 2.0
	stamp.rotation = deg_to_rad(-12.0)
	stamp.modulate = Color(1, 1, 1) / CLAIMED_DIM # رنگ خود مهر کدر نشود
	stamp.draw.connect(func() -> void:
		var c: Vector2 = stamp.size / 2.0
		stamp.draw_circle(c, STAMP_RADIUS, Color(0.05, 0.25, 0.24, 0.85))
		stamp.draw_arc(c, STAMP_RADIUS - 2.0, 0.0, TAU, 40, TEAL, 3.0, true)
		stamp.draw_polyline(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(-3, 7), c + Vector2(10, -8)]), Color(0.85, 1.0, 0.96), 5.0, true))
	icon.layout_direction = Control.LAYOUT_DIRECTION_LTR # در چیدمان راست‌به‌چپ مهر به لبه می‌پرید
	icon.add_child(stamp)
	stamp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


static func _style(state: String) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.2, 0.95) if state != "today" else Color(0.14, 0.12, 0.3, 0.98)
	style.set_corner_radius_all(16)
	style.set_border_width_all(4 if state == "today" else 2)
	style.border_color = {"claimed": TEAL, "today": GOLD}.get(state, Color(1, 1, 1, 0.2))
	style.set_content_margin_all(8)
	if state == "today":
		style.shadow_color = Color(GOLD, 0.45)
		style.shadow_size = 14
	return style


## سکه‌ی طلایی درخشان (همان گوی فرّ) برای نماد جایزه و محصول.
static func coin() -> Control:
	var coin: ColorRect = ColorRect.new()
	coin.custom_minimum_size = ICON_SIZE
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = COIN_SHADER
	coin.material = mat
	return coin


static func gem() -> Control:
	var art: TextureRect = TextureRect.new()
	art.custom_minimum_size = ICON_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = GEM
	return art


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
