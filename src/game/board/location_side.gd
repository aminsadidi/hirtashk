@tool
class_name LocationSide
extends CardContainer
## یک سمت از یک سنگر: حداکثر ۴ کارت در شبکه‌ی ۲×۲.

## وقتی مجموع قدرت کارت‌های این سمت عوض شد.
signal power_changed(total: int)

const MAX_CARDS: int = 4
const SLOT_SIZE: Vector2 = Vector2(100, 140)
const SLOT_GAP: float = 8.0

## سمت حریف نباید از بازیکن کارت بپذیرد.
@export var accepts_player_drops: bool = true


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


func _card_can_be_added(cards: Array) -> bool:
	if not accepts_player_drops:
		return false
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


func get_target_pose_for(card: Card) -> Dictionary:
	var index: int = _held_cards.find(card)
	if index == -1:
		return {}
	return {"position": global_position + _slot_offset(index), "rotation": 0.0}


func _slot_offset(index: int) -> Vector2:
	return Vector2(index % 2, floori(index / 2.0)) * (SLOT_SIZE + Vector2(SLOT_GAP, SLOT_GAP))
