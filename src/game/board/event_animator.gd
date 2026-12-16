class_name EventAnimator
extends RefCounted
## پخش کوتاه رویدادهای موتور روی کارت‌های تخته، به ترتیب (فقط نمایش؛ state را عوض نمی‌کند).

const STEP: float = 0.25


## cards: uid -> BoardCard. تا پایان همه‌ی رویدادها منتظر می‌ماند.
static func play(host: Node, cards: Dictionary, events: Array[GameEvent]) -> void:
	for e: GameEvent in events:
		var card: BoardCard = cards.get(int(e.data.get("uid", -1))) as BoardCard
		if card == null or not is_instance_valid(card):
			continue
		var tween: Tween = null
		match e.type:
			"card_revealed":
				tween = _reveal(host, card)
			"power_changed":
				card.set_power(int(e.data["power"]))
				tween = _pulse(host, card)
			"card_destroyed":
				tween = host.create_tween()
				tween.tween_property(card, "modulate:a", 0.0, STEP)
		if tween != null:
			await tween.finished


## کارت پنهان (شفاف) ظاهر می‌شود؛ کارت دیده‌شده فقط ضربان می‌زند.
static func _reveal(host: Node, card: BoardCard) -> Tween:
	if card.modulate.a >= 1.0:
		return _pulse(host, card)
	var tween: Tween = host.create_tween().set_parallel()
	tween.tween_property(card, "modulate:a", 1.0, STEP)
	tween.tween_property(card, "scale", Vector2.ONE, STEP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


static func _pulse(host: Node, card: BoardCard) -> Tween:
	card.pivot_offset = card.size / 2.0
	var tween: Tween = host.create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), STEP / 2.0)
	tween.tween_property(card, "scale", Vector2.ONE, STEP / 2.0)
	return tween
