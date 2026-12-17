class_name BattleHand
extends Hand
## دست بازیکن با کارت‌های درشت (مثل بازی‌های کارتی موبایل). کارت در دست بزرگ‌تر است
## و وقتی روی سنگر می‌نشیند LocationSide آن را به اندازه‌ی عادی برمی‌گرداند.

const HAND_SCALE: Vector2 = Vector2(1.3, 1.3)


func _update_card_states() -> void:
	super._update_card_states()
	for card: Card in _held_cards:
		card.original_scale = HAND_SCALE
		if card.current_state == DraggableObject.DraggableState.IDLE or card.current_state == DraggableObject.DraggableState.MOVING:
			card.create_tween().tween_property(card, "scale", HAND_SCALE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
