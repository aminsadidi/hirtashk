class_name Juice
extends RefCounted
## جلوه‌های کوتاه: لرزش صفحه، عدد شناور، حلقه‌ی برق، فوران جرقه و نور صفحه.

const SHAKE_SECONDS: float = 0.2
const SHAKE_PIXELS: float = 6.0
const POP_SECONDS: float = 0.8
const POP_RISE: float = 70.0
const UP_COLOR: Color = Color(0.45, 1.0, 0.5)
const DOWN_COLOR: Color = Color(1.0, 0.4, 0.4)
const FLASH_SECONDS: float = 0.55
const FLASH_COLOR: Color = Color(1.0, 0.85, 0.45)
## جرقه‌ی دوم رو شدن کارت‌های رده‌ی بالا.
const GOLD_COLOR: Color = Color(1.0, 0.68, 0.2)
const BURST_AMOUNT: int = 36
const BANNER_COLOR: Color = Color(1.0, 0.8, 0.38)
const BANNER_HOLD: float = 0.7

const NUMBER_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const NUMBER_SIZE: int = 62
const TOAST_Y: float = 0.345 # روی ردیف سنگرها، تا کارت‌هایی که رو می‌شوند پنهان نشوند
const TOAST_HOLD: float = 0.35

static var _spark: Texture2D


## متن عدد شناور: «+۲» یا «−۳» (علامت منفی واقعی).
static func delta_text(delta: int) -> String:
	return ("+" if delta > 0 else "−") + Fa.digits(absi(delta))


## host چند بار به‌سرعت جابه‌جا می‌شود و سر جایش برمی‌گردد (با «جلوه‌های سبک» خاموش است).
static func shake(host: Control) -> void:
	if SettingsStore.light():
		return
	var home: Vector2 = host.get_meta("shake_home", host.position)
	host.set_meta("shake_home", home) # لرزش‌های هم‌پوشان به همان جا برمی‌گردند
	var tween: Tween = host.create_tween()
	var steps: int = 4
	for i: int in steps:
		var fade: float = 1.0 - float(i) / steps
		var offset: Vector2 = Vector2(SHAKE_PIXELS * fade * (1 if i % 2 == 0 else -1), SHAKE_PIXELS * 0.5 * fade)
		tween.tween_property(host, "position", home + offset, SHAKE_SECONDS / (steps + 1))
	tween.tween_property(host, "position", home, SHAKE_SECONDS / (steps + 1))


## بالای کارت عدد تغییر قدرت می‌آید، بالا می‌رود و محو می‌شود. delta = ۰ کاری نمی‌کند.
static func float_number(host: Control, card: Control, delta: int) -> Label:
	if delta == 0:
		return null
	var label: Label = Label.new()
	label.text = delta_text(delta)
	label.z_index = 60
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", NUMBER_FONT)
	label.add_theme_font_size_override("font_size", NUMBER_SIZE)
	label.add_theme_color_override("font_color", UP_COLOR if delta > 0 else DOWN_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 10)
	host.add_child(label)
	label.global_position = card.global_position + Vector2(card.size.x * card.scale.x * 0.5 - 24.0, -10.0)
	label.pivot_offset = Vector2(24, 40)
	label.scale = Vector2(1.8, 1.8)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - POP_RISE, POP_SECONDS).set_ease(Tween.EASE_OUT)
	# پیدا بماند تا خوانده شود، بعد تند محو شود تا روی نوار نوبت بعد نماند (کل ۰٫۸ ثانیه)
	tween.tween_property(label, "modulate:a", 0.0, POP_SECONDS * 0.4).set_delay(POP_SECONDS * 0.6)
	tween.chain().tween_callback(label.queue_free)
	return label


## حلقه‌ی برق طلایی دور کارت که بزرگ و محو می‌شود (لحظه‌ی رو شدن).
static func flash_ring(host: Control, card: Control) -> void:
	var ring: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(5)
	style.border_color = FLASH_COLOR
	style.set_corner_radius_all(60)
	style.shadow_color = Color(FLASH_COLOR, 0.8)
	style.shadow_size = 18
	ring.add_theme_stylebox_override("panel", style)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 55
	host.add_child(ring)
	ring.size = card.size * card.scale
	ring.global_position = card.global_position
	ring.pivot_offset = ring.size / 2.0
	var tween: Tween = ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector2(1.7, 1.7), FLASH_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, FLASH_SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


## فوران جرقه‌های طلایی از کارت (لحظه‌ی رو شدن). با «جلوه‌های سبک» خاموش است.
static func burst(host: Control, card: Control, color: Color = FLASH_COLOR) -> void:
	if SettingsStore.light():
		return
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = BURST_AMOUNT
	sparks.lifetime = 0.75
	sparks.explosiveness = 1.0
	sparks.texture = spark_texture()
	var extent: Vector2 = card.size * card.scale * 0.5
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = extent
	sparks.direction = Vector2.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 140.0
	sparks.initial_velocity_max = 340.0
	sparks.gravity = Vector2(0, 380)
	sparks.damping_min = 80.0
	sparks.damping_max = 140.0
	sparks.scale_amount_min = 0.25
	sparks.scale_amount_max = 0.8
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 0.92))
	ramp.add_point(0.35, color)
	ramp.set_color(ramp.get_point_count() - 1, Color(color, 0.0))
	sparks.color_ramp = ramp
	sparks.z_index = 58
	host.add_child(sparks)
	sparks.global_position = card.global_position + extent
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## روشن شدن کوتاه کل صفحه (ضربه‌ی نور).
static func flash_screen(host: Control, color: Color = FLASH_COLOR, strength: float = 0.14) -> void:
	if SettingsStore.light():
		return
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(color, strength)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 50
	host.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween: Tween = veil.create_tween()
	tween.tween_property(veil, "color:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_callback(veil.queue_free)


## نقطه‌ی نرم نورانی برای جرقه‌ها و کاغذرنگی (یک بار ساخته می‌شود).
static func spark_texture() -> Texture2D:
	if _spark == null:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		var tex: GradientTexture2D = GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 32
		tex.height = 32
		_spark = tex
	return _spark


## نوار اریب تمام‌عرض که از راست وارد می‌شود، کمی می‌ماند و به چپ می‌رود (مثل «نوبت ۵»).
static func sweep_banner(host: Control, text: String, color: Color = BANNER_COLOR) -> void:
	var strip: PanelContainer = PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.z_index = 62
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.03, 0.12, 0.9)
	style.border_width_top = 4
	style.border_width_bottom = 4
	style.border_color = color
	style.skew = Vector2(0.25, 0)
	style.content_margin_top = 10
	style.content_margin_bottom = 14
	style.shadow_color = Color(color, 0.35)
	style.shadow_size = 18
	strip.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = &"TurnLabel"
	label.add_theme_font_size_override("font_size", 62)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(label)
	host.add_child(strip)
	strip.custom_minimum_size = Vector2(host.size.x * 1.1, 0)
	strip.reset_size()
	var y: float = host.size.y * 0.42 - strip.size.y / 2.0
	var home: float = (host.size.x - strip.size.x) / 2.0
	strip.position = Vector2(host.size.x, y)
	var tween: Tween = strip.create_tween()
	tween.tween_property(strip, "position:x", home, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(strip, "position:x", home - 24.0, BANNER_HOLD).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(strip, "position:x", -strip.size.x, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.tween_callback(strip.queue_free)


## نوار کوچک بالای صفحه که پایین می‌آید، کمی می‌ماند و محو می‌شود (پیام کوتاه نبرد).
## y_frac: جای عمودی نسبت به ارتفاع میزبان.
static func toast(host: Control, text: String, color: Color = BANNER_COLOR, y_frac: float = TOAST_Y) -> void:
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.z_index = 62
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.03, 0.12, 0.92)
	style.border_color = color
	style.set_border_width_all(3)
	style.set_corner_radius_all(28)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 6
	style.content_margin_bottom = 10
	style.shadow_color = Color(color, 0.4)
	style.shadow_size = 14
	pill.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", NUMBER_FONT)
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_color_override("font_color", color.lightened(0.3))
	pill.add_child(label)
	host.add_child(pill)
	pill.reset_size()
	var x: float = (host.size.x - pill.size.x) / 2.0
	pill.position = Vector2(x, host.size.y * y_frac - 60.0)
	pill.modulate.a = 0.0
	var tween: Tween = pill.create_tween()
	tween.tween_property(pill, "position:y", host.size.y * y_frac, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(pill, "modulate:a", 1.0, 0.2)
	tween.tween_interval(TOAST_HOLD)
	tween.tween_property(pill, "modulate:a", 0.0, 0.3)
	tween.tween_callback(pill.queue_free)
