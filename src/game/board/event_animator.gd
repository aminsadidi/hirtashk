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
## صدای رویدادهای جابه‌جایی کارت.
const CARD_MOVE_SFX: Dictionary = {"card_moved": "card_move", "card_returned": "card_return", "card_hidden": "card_hide"}
const BUZZ_REVEAL_MS: int = 15
const BUZZ_RAJAZ_MS: int = 60
const TOAST_WAIT: float = 0.5
## کارت افسانه‌ای با صدای ورود خودش می‌آید: صفحه تاریک می‌شود، کارت بالاتر می‌رود و ضربه درست روی اوج صدا می‌نشیند.
const HERO_LIFT: float = 2.3
const HERO_EDGE: float = 16.0
const HERO_HANG: float = 0.42
const HERO_HIT_AT: float = 0.45
const HERO_SHAKE: float = 2.4
const HERO_FREEZE: float = 0.07
const HERO_VEIL: float = 0.62
const HERO_COLORS: Dictionary = {
	"simorgh": Color(1.0, 0.45, 0.12), "rostam": Color(1.0, 0.3, 0.22), "arash": Color(0.45, 0.85, 1.0),
	"kourosh": Color(1.0, 0.82, 0.35), "dariush": Color(0.72, 0.5, 1.0), "nader_shah": Color(1.0, 0.55, 0.2),
	"amir_kabir": Color(0.35, 0.95, 0.8), "mirza_kuchak_khan": Color(0.45, 1.0, 0.5),
}
## اثری که انجام نشد: دلیلش روی کارت هدف دیده می‌شود.
const BLOCKED_TEXT: Dictionary = {
	"no_gain": "BLOCKED_NO_GAIN", "no_loss": "BLOCKED_NO_LOSS", "locked": "BLOCKED_LOCKED",
	"hand_full": "BLOCKED_HAND_FULL", "no_room": "BLOCKED_NO_ROOM",
}
const SKIPPED_DRAW: Dictionary = {"hand_full": "DRAW_HAND_FULL", "deck_empty": "DRAW_DECK_EMPTY"}
const BLOCKED_COLOR: Color = Color(1.0, 0.86, 0.45)
const BLOCKED_WAIT: float = 0.45
const TRAVEL_SECONDS: float = 0.35
const LEAVE_RISE: float = 180.0
const ME_COLOR: Color = Color(0.3, 0.85, 0.78)
const OPP_COLOR: Color = Color(1.0, 0.42, 0.35)


## cards: uid -> BoardCard. تا پایان همه‌ی رویدادها منتظر می‌ماند. host باید Control باشد (لرزش و عدد شناور).
## db (اختیاری): برای نام فرمانده در بنر فرمان. renderer (اختیاری): کارت‌های جابه‌جاشده را همان لحظه به جای تازه می‌برد.
static func play(host: Control, cards: Dictionary, events: Array[GameEvent], db: ContentDb = null, renderer: BoardRenderer = null) -> void:
	var leapt: bool = false # پرش پهلوان رده‌ی ۴ در هر دور رو شدن یک بار است تا نبرد کند نشود
	var ups: int = 0 # قوی شدن‌های پشت سر هم، هر بار یک پله زیرتر
	for e: GameEvent in events:
		if db != null and (e.type == "farman" or e.type == "farman_fizzled"):
			Sfx.play("farman_fizzled" if e.type == "farman_fizzled" else "farman")
			var note: String = FarmanBanner.note_for(e, db)
			FarmanBanner.show(host, FarmanBanner.text_for(e, db), note)
			await host.get_tree().create_timer(STEP if note == "" else Juice.NOTE_HOLD).timeout # بازیکن اول بخواند، بعد اثرش را ببیند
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
		if e.type == "draw_skipped" and int(e.data["player"]) == 0:
			Juice.toast(host, TranslationServer.translate(SKIPPED_DRAW.get(str(e.data.get("reason", "")), "DRAW_HAND_FULL")), OPP_COLOR)
			await host.get_tree().create_timer(TOAST_WAIT).timeout
			continue
		var card: BoardCard = cards.get(int(e.data.get("uid", -1))) as BoardCard
		if card == null or not is_instance_valid(card):
			continue
		var tween: Tween = null
		match e.type:
			"card_revealed":
				ups = 0
				var can_leap: bool = not leapt and card.modulate.a < 1.0 and TierEntrance.leap_seconds(str(card.card_info.get("id", "")), CardLook.art_tier(int(card.card_info.get("level", 1)))) > 0.0
				tween = _reveal(host, card, cards, can_leap)
				leapt = leapt or can_leap
			"power_changed":
				if int(e.data["power"]) > int(card.card_info.get("power", 0)):
					ups += 1
				tween = _change_power(host, card, int(e.data["power"]), ups - 1)
			"card_destroyed":
				Sfx.play("destroy")
				Haptics.buzz(BUZZ_DESTROY_MS)
				Juice.shake(host)
				Juice.burst(host, card, Juice.DOWN_COLOR)
				tween = host.create_tween()
				tween.tween_property(card, "modulate:a", 0.0, STEP)
			"card_revived":
				card.set_power(int(e.data["power"]))
				Juice.float_text(host, card, TranslationServer.translate("CARD_REVIVED"), ME_COLOR)
				tween = _pulse(host, card)
			"card_moved":
				Juice.float_text(host, card, TranslationServer.translate("CARD_MOVED"), ME_COLOR if int(e.data["player"]) == 0 else OPP_COLOR)
				tween = _travel(host, card, renderer.move_to.bind(int(e.data["uid"]), int(e.data["player"]), int(e.data["to"]))) if renderer != null else null
			"card_returned":
				if renderer != null and int(e.data["player"]) == 0:
					tween = _travel(host, card, renderer.move_to_hand.bind(int(e.data["uid"])))
				else:
					tween = _leave(host, card)
			"card_hidden":
				Juice.float_text(host, card, TranslationServer.translate("CARD_HIDDEN"), OPP_COLOR)
				tween = _pulse(host, card)
			"effect_blocked":
				var text: String = BLOCKED_TEXT.get(str(e.data.get("reason", "")), "")
				if text != "":
					Juice.float_text(host, card, TranslationServer.translate(text), BLOCKED_COLOR)
					tween = _pulse(host, card)
					tween.tween_interval(BLOCKED_WAIT)
		if tween != null:
			await tween.finished
		if renderer != null:
			renderer.live_totals()


## کارت برجسته می‌شود، به جای تازه می‌لغزد و می‌نشیند.
static func _travel(host: Control, card: BoardCard, shift: Callable) -> Tween:
	var tween: Tween = _pulse(host, card)
	tween.tween_callback(shift)
	tween.tween_interval(TRAVEL_SECONDS)
	return tween


## کارت حریف به دستش برمی‌گردد: بالا می‌رود و محو می‌شود.
static func _leave(host: Control, card: BoardCard) -> Tween:
	var tween: Tween = host.create_tween().set_parallel()
	tween.tween_property(card, "global_position:y", card.global_position.y - LEAVE_RISE, TRAVEL_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_property(card, "modulate:a", 0.0, TRAVEL_SECONDS).set_ease(Tween.EASE_IN)
	return tween


static func _change_power(host: Control, card: BoardCard, power: int, step: int = 0) -> Tween:
	var delta: int = power - int(card.card_info.get("power", power))
	card.set_power(power)
	if delta != 0:
		Sfx.play("power_up" if delta > 0 else "power_down", maxi(step, 0))
		Juice.float_number(host, card, delta)
	return _pulse(host, card)


## کارت پنهان می‌چرخد و رو می‌شود، لحظه‌ای بالا در هوا می‌ماند، بعد روی سنگر می‌کوبد (کمی پهن می‌شود و برمی‌گردد).
## شکوه ورود با رده‌ی کارت بالا می‌رود؛ شرحش در TierEntrance.
## کارت دیده‌شده فقط ضربان می‌زند.
static func _reveal(host: Control, card: BoardCard, cards: Dictionary = {}, can_leap: bool = true) -> Tween:
	if card.modulate.a >= 1.0:
		return _pulse(host, card)
	var hero: String = Sfx.hero_id(str(card.card_info.get("id", "")))
	var lift: float = LIFT_SCALE if hero == "" else HERO_LIFT
	var tier: int = CardLook.art_tier(int(card.card_info.get("level", 1)))
	card.pivot_offset = card.size / 2.0 if hero == "" else inside_pivot(card.position.x if card.get_parent() == host else card.global_position.x - host.global_position.x, card.size, lift, host.size.x)
	card.scale = Vector2(0.05, lift)
	card.rotation = -0.12
	card.z_index += LIFT_Z
	var tween: Tween = host.create_tween()
	tween.set_parallel()
	tween.tween_property(card, "modulate:a", 1.0, STEP * 0.6)
	tween.tween_property(card, "scale", Vector2(lift, lift), REVEAL_SECONDS * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation", 0.0, REVEAL_SECONDS * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	# رده‌ی کارت: چرخ سه‌بعدی، و در رده‌ی آخر پریدن پهلوان به میدان
	TierEntrance.add_spin(tween, card, lift, tier)
	var show: float = TierEntrance.leap_seconds(str(card.card_info.get("id", "")), tier) if can_leap else 0.0
	if show > 0.0:
		tween.tween_callback(TierEntrance.leap.bind(host, card, tier))
		tween.tween_interval(show)
	show += TierEntrance.TURN_SECONDS * TierEntrance.turns(tier)
	if hero == "":
		Sfx.play("card_reveal")
		tween.tween_interval(HANG_SECONDS)
	else:
		Juice.veil(host, LIFT_Z - 1, HERO_VEIL, REVEAL_SECONDS * 0.6 + show + HERO_HANG + SLAM_SECONDS)
		var before_hit: float = HERO_HIT_AT - SLAM_SECONDS
		tween.tween_interval(HERO_HANG - before_hit)
		tween.tween_callback(Sfx.play.bind(hero))
		tween.tween_interval(before_hit)
	tween.tween_property(card, "scale", SQUASH, SLAM_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_impact.bind(host, card, tier) if hero == "" else _hero_impact.bind(host, card, tier, cards))
	if hero != "":
		tween.tween_interval(HERO_FREEZE) # مکث کوتاه روی لحظه‌ی برخورد
	tween.tween_property(card, "scale", Vector2.ONE, SETTLE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


static func _impact(host: Control, card: BoardCard, tier: int) -> void:
	card.z_index -= LIFT_Z
	Sfx.play("card_slam")
	Juice.flash_ring(host, card)
	Juice.burst(host, card)
	Juice.flash_screen(host, Juice.FLASH_COLOR, 0.1 + 0.03 * tier)
	Haptics.buzz(BUZZ_REVEAL_MS * tier)
	Juice.shake(host)
	if tier >= 2:
		TierEntrance.hit(host, card, tier)
	if tier >= 4:
		host.get_tree().create_timer(SHAKE_AGAIN).timeout.connect(Juice.shake.bind(host))


## مرکز بزرگ شدن کارت طوری که کارتِ بزرگ‌شده از لبه‌ی چپ و راست صفحه بیرون نزند.
static func inside_pivot(left: float, card_size: Vector2, lift: float, width: float) -> Vector2:
	var grow: float = lift - 1.0
	var lowest: float = (left + card_size.x * lift + HERO_EDGE - width) / grow
	var highest: float = (left - HERO_EDGE) / grow
	return Vector2(clampf(card_size.x * 0.5, minf(lowest, highest), highest), card_size.y * 0.5)


## فرود کارت افسانه‌ای: موج ضربه‌ی سه‌لایه به رنگ خودش، لرزش سنگین و تکان خوردن کارت‌های دیگر تخته.
static func _hero_impact(host: Control, card: BoardCard, tier: int, cards: Dictionary) -> void:
	card.z_index -= LIFT_Z
	var color: Color = HERO_COLORS.get(str(card.card_info.get("id", "")), Juice.GOLD_COLOR)
	Juice.flash_screen(host, color.lightened(0.55), 0.22)
	Juice.shockwave(host, card, color)
	Juice.burst(host, card, color)
	Juice.burst(host, card, Juice.GOLD_COLOR if tier >= 3 else color.lightened(0.35))
	Juice.flash_ring(host, card, color)
	if tier >= 3:
		TierEntrance.pillar(host, card, color.lightened(0.2))
	Haptics.buzz(BUZZ_RAJAZ_MS)
	Juice.shake(host, HERO_SHAKE)
	for other: Variant in cards.values():
		if is_instance_valid(other) and other != card and other is BoardCard and (other as BoardCard).modulate.a >= 1.0:
			Juice.jolt(other as BoardCard, card.global_position)


static func _pulse(host: Node, card: BoardCard) -> Tween:
	card.pivot_offset = card.size / 2.0
	var tween: Tween = host.create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), STEP / 2.0)
	tween.tween_property(card, "scale", Vector2.ONE, STEP / 2.0)
	return tween
