class_name EventAnimator
extends RefCounted
## پخش کوتاه رویدادهای موتور روی کارت‌های تخته، به ترتیب (فقط نمایش؛ state را عوض نمی‌کند).

const STEP: float = 0.25
const REVEAL_SECONDS: float = 0.42
const BUZZ_DESTROY_MS: int = 40
const BUZZ_REVEAL_MS: int = 15
const BUZZ_RAJAZ_MS: int = 60
const TOAST_WAIT: float = 0.5
const ME_COLOR: Color = Color(0.3, 0.85, 0.78)
const OPP_COLOR: Color = Color(1.0, 0.42, 0.35)


## cards: uid -> BoardCard. تا پایان همه‌ی رویدادها منتظر می‌ماند. host باید Control باشد (لرزش و عدد شناور).
## db (اختیاری): برای نام فرمانده در بنر فرمان.
static func play(host: Control, cards: Dictionary, events: Array[GameEvent], db: ContentDb = null) -> void:
	for e: GameEvent in events:
		if db != null and (e.type == "farman" or e.type == "farman_fizzled"):
			Sfx.play("rajaz") # جایگزین تا افکت اختصاصی بیاید
			FarmanBanner.show(host, FarmanBanner.text_for(e, db))
			await host.get_tree().create_timer(STEP).timeout
			continue
		if e.type == "reveal_order":
			var me_first: bool = int(e.data.get("first", 0)) == 0
			Juice.toast(host, TranslationServer.translate("BOARD_REVEAL_FIRST_ME" if me_first else "BOARD_REVEAL_FIRST_OPP"), ME_COLOR if me_first else OPP_COLOR)
			# نوار پیش از اولین رو شدن محو می‌شود تا روی کارت‌های حریف نماند.
			await host.get_tree().create_timer(TOAST_WAIT).timeout
			continue
		if e.type == "rajaz":
			Sfx.play("rajaz")
			Haptics.buzz(BUZZ_RAJAZ_MS)
			continue
		var card: BoardCard = cards.get(int(e.data.get("uid", -1))) as BoardCard
		if card == null or not is_instance_valid(card):
			continue
		var tween: Tween = null
		match e.type:
			"card_revealed":
				Sfx.play("card_reveal")
				tween = _reveal(host, card)
			"power_changed":
				tween = _change_power(host, card, int(e.data["power"]))
			"card_destroyed":
				Sfx.play("destroy")
				Haptics.buzz(BUZZ_DESTROY_MS)
				Juice.shake(host)
				Juice.burst(host, card, Juice.DOWN_COLOR)
				tween = host.create_tween()
				tween.tween_property(card, "modulate:a", 0.0, STEP)
		if tween != null:
			await tween.finished


static func _change_power(host: Control, card: BoardCard, power: int) -> Tween:
	var delta: int = power - int(card.card_info.get("power", power))
	card.set_power(power)
	if delta != 0:
		Sfx.play("power_up" if delta > 0 else "power_down")
		Juice.float_number(host, card, delta)
	return _pulse(host, card)


## کارت پنهان بزرگ و چرخان وارد می‌شود (مثل برگرداندن کارت روی میز)، با حلقه‌ی برق و لرزش کوتاه؛
## کارت دیده‌شده فقط ضربان می‌زند.
static func _reveal(host: Control, card: BoardCard) -> Tween:
	if card.modulate.a >= 1.0:
		return _pulse(host, card)
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.05, 1.35)
	card.rotation = -0.12
	var tween: Tween = host.create_tween().set_parallel()
	tween.tween_property(card, "modulate:a", 1.0, STEP * 0.6)
	tween.tween_property(card, "scale", Vector2.ONE, REVEAL_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation", 0.0, REVEAL_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func() -> void:
		Juice.flash_ring(host, card)
		Juice.burst(host, card)
		Juice.flash_screen(host)
		Haptics.buzz(BUZZ_REVEAL_MS)
		Juice.shake(host))
	return tween


static func _pulse(host: Node, card: BoardCard) -> Tween:
	card.pivot_offset = card.size / 2.0
	var tween: Tween = host.create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), STEP / 2.0)
	tween.tween_property(card, "scale", Vector2.ONE, STEP / 2.0)
	return tween
