@tool
class_name LocationSide
extends CardContainer
## یک سمت از یک سنگر: حداکثر ۴ کارت در شبکه‌ی ۲×۲.

## وقتی مجموع قدرت کارت‌های این سمت عوض شد.
signal power_changed(total: int)
## وقتی بازیکن کارتی را روی این سمت رها کرد و پذیرفته شد.
signal card_played(card: Card)

const MAX_CARDS: int = 4
const SLOT_SIZE: Vector2 = Vector2(100, 140)
const SLOT_GAP: float = 8.0

## سمت حریف نباید از بازیکن کارت بپذیرد.
@export var accepts_player_drops: bool = true
## سمت حریف: کارت‌ها از ردیف نزدیک به سنگر (پایین) پر می‌شوند.
@export var fill_from_bottom: bool = false
## (کارت) -> bool؛ اگر تنظیم باشد، رها کردن فقط وقتی true بدهد پذیرفته می‌شود.
var can_drop: Callable


func _ready() -> void:
	super._ready()
	for i: int in MAX_CARDS:
		var slot: Control = $Slots.get_child(i)
		slot.position = _slot_offset(i)
		slot.size = SLOT_SIZE


## مجموع قدرت کارت‌های روی این سمت.
func get_total_power() -> int:
	var total: int = 0
	for card: Card in _held_cards:
		total += card.card_info.get("power", 0)
	return total


func update_card_ui() -> void:
	super.update_card_ui()
	power_changed.emit(get_total_power())


## رها کردن بازیکن؛ اعتبارسنجی موتور از راه can_drop.
func check_card_can_be_dropped(cards: Array) -> bool:
	if not accepts_player_drops or cards.size() != 1:
		return false
	if can_drop.is_valid() and not can_drop.call(cards[0]):
		return false
	return super.check_card_can_be_dropped(cards)


## بعد از رهاشدن موفق، Board حرکت را به جلسه می‌دهد.
func move_cards(cards: Array, index: int = -1, with_history: bool = true) -> bool:
	var fresh: bool = cards.any(func(c: Card) -> bool: return not _held_cards.has(c))
	var moved: bool = super.move_cards(cards, index, with_history)
	if moved and fresh:
		card_played.emit(cards[0])
	return moved


func _card_can_be_added(cards: Array) -> bool:
	var new_count: int = 0
	for card: Card in cards:
		if not _held_cards.has(card):
			new_count += 1
	return _held_cards.size() + new_count <= MAX_CARDS


func _update_target_positions() -> void:
	for i: int in _held_cards.size():
		_held_cards[i].move(global_position + _slot_offset(i), 0)


func _update_card_states() -> void:
	for card: Card in _held_cards:
		card.show_front = true
		card.can_be_interacted_with = false
		if card.original_scale != Vector2.ONE: # از دست درشت آمده: با فنر کوچک می‌شود
			card.original_scale = Vector2.ONE
			card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func get_target_pose_for(card: Card) -> Dictionary:
	var index: int = _held_cards.find(card)
	if index == -1:
		return {}
	return {"position": global_position + _slot_offset(index), "rotation": 0.0}


func _slot_offset(index: int) -> Vector2:
	var row: int = floori(index / 2.0)
	if fill_from_bottom:
		row = floori((MAX_CARDS - 1) / 2.0) - row
	return Vector2(index % 2, row) * (SLOT_SIZE + Vector2(SLOT_GAP, SLOT_GAP))
