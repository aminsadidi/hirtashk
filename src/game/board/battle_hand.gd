class_name BattleHand
extends Hand
## دست بازیکن با کارت‌های درشت (مثل بازی‌های کارتی موبایل). کارت در دست بزرگ‌تر است
## و وقتی روی سنگر می‌نشیند LocationSide آن را به اندازه‌ی عادی برمی‌گرداند.
## فاصله‌ی کارت‌ها با تعدادشان تنظیم می‌شود تا ستاره‌ی هزینه زیر کارت بعدی نرود؛ فقط دست پر روی هم می‌افتد.

const HAND_SCALE: Vector2 = Vector2(1.3, 1.3)
## فاصله‌ی دلخواه دو کارت کنار هم (پهنای کارت درشت + کمی فاصله) و بیشترین پهنای دست.
const CARD_STEP: float = 128.0
const MAX_SPREAD: float = 700.0


func _update_target_positions() -> void:
	max_hand_spread = int(minf(CARD_STEP * (_held_cards.size() + 1), MAX_SPREAD))
	super._update_target_positions()


func _update_card_states() -> void:
	super._update_card_states()
	for card: Card in _held_cards:
		card.original_scale = HAND_SCALE
		if card.current_state == DraggableObject.DraggableState.IDLE or card.current_state == DraggableObject.DraggableState.MOVING:
			card.create_tween().tween_property(card, "scale", HAND_SCALE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## کارتی که الان زیر انگشت کشیده می‌شود، یا null.
## کارت‌های دست (برای کدر کردن کارت‌هایی که فرّشان نمی‌رسد).
func cards() -> Array[Card]:
	return _held_cards.duplicate()


func held_card() -> Card:
	for card: Card in _held_cards:
		if card.current_state == DraggableObject.DraggableState.HOLDING:
			return card
	return null
