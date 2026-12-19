class_name RewardTile
extends RefCounted
## کاشی جایزه (مثل روزهای جایزه‌ی روزانه): عنوان، نماد (سکه‌ی طلایی یا صندوق) و مقدار.
## state: «claimed» گرفته‌شده (فیروزه‌ای و تیک)، «today» امروز (قاب طلایی تپنده و درخشان)، «later» بعداً (کم‌رنگ).

const COIN_SHADER: Shader = preload("res://assets/shaders/farr_orb.gdshader")
const ICON_SIZE: Vector2 = Vector2(64, 64)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.4, 0.9, 0.8)
const LATER_TEXT: Color = Color(0.66, 0.66, 0.72)
const LATER_DIM: Color = Color(0.62, 0.62, 0.68)


static func make(title: String, amount: String, chest_type: String, state: String) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(140, 160)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(state))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(_label(title + (" ✓" if state == "claimed" else ""), 22, TEAL if state == "claimed" else Color(1, 0.96, 0.86)))
	var icon: Control = ChestLook.make(ICON_SIZE * Vector2(1.3, 1.0)) if chest_type != "" else coin()
	if chest_type != "":
		ChestLook.style(icon as ColorRect, chest_type, "ready" if state == "today" else "locked")
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(_label(amount, 24, GOLD if state != "later" else LATER_TEXT))
	if state == "later":
		panel.modulate = LATER_DIM # تیره‌تر، نه نیمه‌شفاف: متن فارسی شفاف روی اتصال حروف خط می‌اندازد
	elif state == "today":
		panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
		var pulse: Tween = panel.create_tween().set_loops()
		pulse.tween_property(panel, "scale", Vector2(1.05, 1.05), 0.6).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(panel, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	return panel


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


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
