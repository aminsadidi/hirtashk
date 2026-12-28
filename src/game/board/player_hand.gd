@tool
class_name PlayerHand
extends Hand
## دست بازیکن روی تخته: کارت گذاشته‌شده‌ی همین نوبت را پس می‌گیرد و وقتی قفل است کارتی نمی‌دهد یا نمی‌گیرد.

## وقتی کارتی از تخته به دست برگردانده شد (رها شد و پذیرفته شد).
signal card_returned(card: Card)

## (کارت) -> bool؛ کارتی که از تخته می‌آید فقط وقتی true بدهد پذیرفته می‌شود.
var can_take: Callable
## () -> bool؛ انگشت روی سنگرهاست؟ کارتی که از تخته برداشته شده بیرون از آن‌ها هر جا رها شود به دست برمی‌گردد.
var on_board: Callable
## قفل: هیچ کارتی کشیده یا پذیرفته نمی‌شود (نوبت در حال حل، فرمان، پایان مسابقه).
var locked: bool = false:
	set(value):
		locked = value
		_update_card_states()


func check_card_can_be_dropped(cards: Array) -> bool:
	if locked or cards.size() != 1:
		return false
	if not has_card(cards[0]) and can_take.is_valid() and not can_take.call(cards[0]):
		return false
	if not has_card(cards[0]) and on_board.is_valid() and not on_board.call():
		return _card_can_be_added(cards)
	return super.check_card_can_be_dropped(cards)


func move_cards(cards: Array, index: int = -1, with_history: bool = true) -> bool:
	var fresh: bool = cards.any(func(c: Card) -> bool: return not has_card(c))
	var moved: bool = super.move_cards(cards, index, with_history)
	if moved and fresh:
		card_returned.emit(cards[0])
	return moved


func _update_card_states() -> void:
	super._update_card_states()
	if locked:
		for card: Card in _held_cards:
			card.can_be_interacted_with = false
