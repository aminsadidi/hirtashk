class_name UiMotion
extends RefCounted
## حرکت‌های کوچک رابط کاربری: فشردن دکمه، ورود نرم صفحه و نفس‌کشیدن عنوان.
## همه‌ی Tweenها به خود گره وصل‌اند، پس با بسته شدن صفحه خودشان پاک می‌شوند.

const PRESS_SCALE: Vector2 = Vector2(0.94, 0.94)
const INTRO_STEP: float = 0.07
const PRESS_BUZZ_MS: int = 8


## وقتی دکمه فشرده شود کمی کوچک می‌شود، صدا و لرزش ریزی می‌دهد و با فنر برمی‌گردد.
static func add_press_bounce(button: Button) -> void:
	_keep_pivot_centered(button)
	button.button_down.connect(func() -> void:
		Sfx.play("button")
		Haptics.buzz(PRESS_BUZZ_MS)
		button.create_tween().tween_property(button, "scale", PRESS_SCALE, 0.06))
	button.button_up.connect(func() -> void:
		button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## گره‌ها یکی‌یکی با محو شدن و کمی بزرگ شدن وارد صفحه می‌شوند.
static func play_intro(items: Array[Control]) -> void:
	for i: int in items.size():
		var item: Control = items[i]
		_keep_pivot_centered(item)
		item.modulate.a = 0.0
		item.scale = Vector2(0.85, 0.85)
		var tween: Tween = item.create_tween().set_parallel()
		tween.tween_property(item, "modulate:a", 1.0, 0.3).set_delay(i * INTRO_STEP)
		tween.tween_property(item, "scale", Vector2.ONE, 0.45).set_delay(i * INTRO_STEP) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## عنوان آرام بزرگ و کوچک می‌شود، انگار نفس می‌کشد.
static func breathe(item: Control) -> void:
	_keep_pivot_centered(item)
	var tween: Tween = item.create_tween().set_loops()
	tween.tween_property(item, "scale", Vector2(1.04, 1.04), 1.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(item, "scale", Vector2.ONE, 1.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _keep_pivot_centered(item: Control) -> void:
	item.pivot_offset = item.size / 2.0
	item.resized.connect(func() -> void: item.pivot_offset = item.size / 2.0)


## تا وقتی active باشد دکمه آرام می‌تپد و روشن‌تر می‌شود (مثل «حالا نوبت را تمام کن»)؛ false آن را آرام می‌کند.
static func nudge(button: Control, active: bool) -> void:
	var old: Tween = button.get_meta("nudge_tween") as Tween if button.has_meta("nudge_tween") else null
	if old != null and old.is_valid():
		if active:
			return
		old.kill()
	if button.has_meta("nudge_tween"):
		button.remove_meta("nudge_tween")
	if not active:
		button.scale = Vector2.ONE
		button.modulate = Color.WHITE
		return
	_keep_pivot_centered(button)
	var tween: Tween = button.create_tween().set_loops()
	tween.tween_property(button, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(button, "modulate", Color(1.25, 1.2, 1.0), 0.45)
	tween.tween_property(button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(button, "modulate", Color.WHITE, 0.45)
	button.set_meta("nudge_tween", tween)
