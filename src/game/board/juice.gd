class_name Juice
extends RefCounted
## جلوه‌های کوتاه و ظریف: لرزش صفحه و عدد شناور روی کارت.

const SHAKE_SECONDS: float = 0.2
const SHAKE_PIXELS: float = 6.0
const POP_SECONDS: float = 0.8
const POP_RISE: float = 70.0
const UP_COLOR: Color = Color(0.45, 1.0, 0.5)
const DOWN_COLOR: Color = Color(1.0, 0.4, 0.4)


## متن عدد شناور: «+۲» یا «−۳» (علامت منفی واقعی).
static func delta_text(delta: int) -> String:
	return ("+" if delta > 0 else "−") + Fa.digits(absi(delta))


## host چند بار به‌سرعت جابه‌جا می‌شود و سر جایش برمی‌گردد.
static func shake(host: Control) -> void:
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
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", UP_COLOR if delta > 0 else DOWN_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 10)
	host.add_child(label)
	label.global_position = card.global_position + Vector2(card.size.x * 0.5 - 20.0, 10.0)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - POP_RISE, POP_SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, POP_SECONDS).set_delay(POP_SECONDS * 0.4)
	tween.chain().tween_callback(label.queue_free)
	return label
