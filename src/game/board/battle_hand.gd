class_name BattleHand
extends PlayerHand
## دست بازیکن با کارت‌های درشت (مثل بازی‌های کارتی موبایل). کارت در دست بزرگ‌تر است
## و وقتی روی سنگر می‌نشیند LocationSide آن را به اندازه‌ی عادی برمی‌گرداند.
## فاصله و اندازه‌ی کارت‌ها با تعدادشان تنظیم می‌شود تا ستاره‌ی هزینه زیر کارت بعدی نرود.

## بزرگ‌ترین و کوچک‌ترین بزرگنمایی کارت در دست.
const SCALE_MAX: float = 1.3
const SCALE_MIN: float = 1.1
## پهنای کارت با ستاره‌ی هزینه‌ای که از لبه بیرون زده (پیش از بزرگنمایی) و پهنای قابل استفاده‌ی صفحه.
const SLOT_WIDTH: float = 112.0
const USABLE_WIDTH: float = 660.0 # حاشیه برای چرخش کارت‌های دو سر دست


## بزرگنمایی کارت‌ها برای این تعداد کارت در دست.
static func scale_for(count: int) -> float:
	return clampf(USABLE_WIDTH / (SLOT_WIDTH * maxi(count, 1)), SCALE_MIN, SCALE_MAX)


## فاصله‌ی دو کارت کنار هم؛ اگر جا نشد کارت‌ها کمی روی هم می‌روند ولی دست از صفحه بیرون نمی‌زند.
static func step_for(count: int) -> float:
	var slot: float = SLOT_WIDTH * scale_for(count)
	if count <= 1:
		return slot
	return minf(slot, (USABLE_WIDTH - slot) / float(count - 1))


func _update_target_positions() -> void:
	max_hand_spread = int(step_for(_held_cards.size()) * (_held_cards.size() + 1))
	super._update_target_positions()


func _update_card_states() -> void:
	super._update_card_states()
	var hand_scale: Vector2 = Vector2.ONE * scale_for(_held_cards.size())
	for card: Card in _held_cards:
		card.original_scale = hand_scale
		if card.current_state == DraggableObject.DraggableState.IDLE or card.current_state == DraggableObject.DraggableState.MOVING:
			card.create_tween().tween_property(card, "scale", hand_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## کارتی که الان زیر انگشت کشیده می‌شود، یا null.
## کارت‌های دست (برای کدر کردن کارت‌هایی که فرّشان نمی‌رسد).
func cards() -> Array[Card]:
	return _held_cards.duplicate()


func held_card() -> Card:
	for card: Card in _held_cards:
		if card.current_state == DraggableObject.DraggableState.HOLDING:
			return card
	return null


## در دست شلوغ کارت چپ روی کارت راست می‌افتد تا ستاره‌ی هزینه (گوشه‌ی بالا-راست) همیشه دیده شود.
func _update_target_z_index() -> void:
	var count: int = _held_cards.size()
	for i: int in count:
		_held_cards[i].stored_z_index = count - 1 - i
