class_name EventAnimator
extends RefCounted
## پخش کوتاه رویدادهای موتور روی کارت‌های تخته، به ترتیب (فقط نمایش؛ state را عوض نمی‌کند).

const STEP: float = 0.25
const REVEAL_SECONDS: float = 0.42
## کارت در لحظه‌ی رو شدن بالا می‌رود، کمی می‌ماند و می‌کوبد.
const LIFT_SCALE: float = 1.45
const LIFT_Z: int = 40
const HANG_SECONDS: float = 0.12
const SLAM_SECONDS: float = 0.09
const SETTLE_SECONDS: float = 0.22
const SQUASH: Vector2 = Vector2(1.12, 0.88)
const SHAKE_AGAIN: float = 0.12
const BUZZ_DESTROY_MS: int = 40
## رویدادهای جابه‌جایی کارت که فقط صدا دارند.
const CARD_MOVE_SFX: Dictionary = {"card_moved": "card_move", "card_returned": "card_return", "card_hidden": "card_hide"}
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
			Sfx.play("invalid" if e.type == "farman_fizzled" else "farman")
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
		if CARD_MOVE_SFX.has(e.type):
			Sfx.play(CARD_MOVE_SFX[e.type])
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


## کارت پنهان می‌چرخد و رو می‌شود، لحظه‌ای بالا در هوا می‌ماند، بعد روی سنگر می‌کوبد (کمی پهن می‌شود و برمی‌گردد).
## شدت ضربه با رده‌ی کارت بالا می‌رود: رده‌ی ۳ نور طلایی و جرقه‌ی دوبل، رده‌ی ۴ موج ضربه و لرزش بیشتر.
## کارت دیده‌شده فقط ضربان می‌زند.
static func _reveal(host: Control, card: BoardCard) -> Tween:
	if card.modulate.a >= 1.0:
		return _pulse(host, card)
	var tier: int = CardLook.art_tier(int(card.card_info.get("level", 1)))
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.05, LIFT_SCALE)
	card.rotation = -0.12
	card.z_index += LIFT_Z
	var tween: Tween = host.create_tween()
	tween.set_parallel()
	tween.tween_property(card, "modulate:a", 1.0, STEP * 0.6)
	tween.tween_property(card, "scale", Vector2(LIFT_SCALE, LIFT_SCALE), REVEAL_SECONDS * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation", 0.0, REVEAL_SECONDS * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_interval(HANG_SECONDS)
	tween.tween_property(card, "scale", SQUASH, SLAM_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_impact.bind(host, card, tier))
	tween.tween_property(card, "scale", Vector2.ONE, SETTLE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


static func _impact(host: Control, card: BoardCard, tier: int) -> void:
	card.z_index -= LIFT_Z
	Juice.flash_ring(host, card)
	Juice.burst(host, card)
	Juice.flash_screen(host, Juice.FLASH_COLOR, 0.1 + 0.03 * tier)
	Haptics.buzz(BUZZ_REVEAL_MS * tier)
	Juice.shake(host)
	if tier >= 3:
		Juice.burst(host, card, Juice.GOLD_COLOR)
	if tier >= 4:
		Juice.flash_ring(host, card)
		host.get_tree().create_timer(SHAKE_AGAIN).timeout.connect(Juice.shake.bind(host))


static func _pulse(host: Node, card: BoardCard) -> Tween:
	card.pivot_offset = card.size / 2.0
	var tween: Tween = host.create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), STEP / 2.0)
	tween.tween_property(card, "scale", Vector2.ONE, STEP / 2.0)
	return tween
