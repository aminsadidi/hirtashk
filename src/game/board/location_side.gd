@tool
class_name LocationSide
extends CardContainer
## یک سمت از یک سنگر: حداکثر ۴ کارت در شبکه‌ی ۲×۲.

## وقتی مجموع قدرت کارت‌های این سمت عوض شد.
signal power_changed(total: int)
## وقتی بازیکن کارتی را روی این سمت رها کرد و پذیرفته شد.
signal card_played(card: Card)
## وقتی کارت روی همین سمت رها شد ولی پذیرفته نشد (پر، فرّ کم، نامعتبر).
signal drop_rejected(card: Card)

const MAX_CARDS: int = 4
const SLOT_SIZE: Vector2 = Vector2(100, 140)
const SLOT_GAP: float = 8.0

## سمت حریف نباید از بازیکن کارت بپذیرد.
@export var accepts_player_drops: bool = true
## (کارت) -> bool؛ اگر تنظیم باشد، رها کردن فقط وقتی true بدهد پذیرفته می‌شود.
var can_drop: Callable
## (کارت) -> bool؛ کارت‌های این سمت فقط وقتی true بدهد کشیده می‌شوند (کارت‌های گذاشته‌شده‌ی همین نوبت). بدون آن همه قفل‌اند.
var can_move: Callable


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
	var ok: bool = super.check_card_can_be_dropped(cards) and (not can_drop.is_valid() or can_drop.call(cards[0]))
	if not ok and drop_zone != null and drop_zone.check_mouse_is_in_drop_zone():
		drop_rejected.emit(cards[0])
	return ok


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
		card.can_be_interacted_with = can_move.is_valid() and can_move.call(card)


## قفل‌ها را دوباره می‌سنجد (بدون چیدن دوباره‌ی کارت‌ها).
func refresh_locks() -> void:
	_update_card_states()


func get_target_pose_for(card: Card) -> Dictionary:
	var index: int = _held_cards.find(card)
	if index == -1:
		return {}
	return {"position": global_position + _slot_offset(index), "rotation": 0.0}


func _slot_offset(index: int) -> Vector2:
	return Vector2(index % 2, floori(index / 2.0)) * (SLOT_SIZE + Vector2(SLOT_GAP, SLOT_GAP))
