class_name Board
extends Control
## تخته‌ی بازی (عمودی): ۳ سنگر، دست بازیکن، فرّ، نوبت و دکمه‌ی پایان نوبت.
## منطق نوبت و اعتبارسنجی در کار ۱۳ اضافه می‌شود.

## وقتی بازیکن دکمه‌ی پایان نوبت را زد.
signal end_turn_pressed

const MAX_TURNS: int = 6
const DEMO_HAND: Array[String] = ["kaveh", "rakhsh", "esfandiyar"]

@onready var card_manager: CardManager = %CardManager
@onready var hand: Hand = %Hand
@onready var locations: Array[Node] = %Locations.get_children()
@onready var _farr_label: Label = %FarrLabel
@onready var _turn_label: Label = %TurnLabel
@onready var _end_turn_button: Button = %EndTurnButton


func _ready() -> void:
	_end_turn_button.pressed.connect(end_turn_pressed.emit)
	set_turn(1)
	set_farr(3, 3)
	var db: ContentDb = (card_manager.card_factory as ContentCardFactory).db
	for column: LocationColumn in locations:
		column.set_location_name((db.locations[column.location_id] as LocationDef).name_fa)
	await get_tree().process_frame # صبر برای چیدمان کامل ظرف‌ها
	for card_id: String in DEMO_HAND:
		card_manager.card_factory.create_card(card_id, hand)


func set_farr(current: int, maximum: int) -> void:
	_farr_label.text = "فرّ: %s/%s" % [Fa.digits(current), Fa.digits(maximum)]


func set_turn(turn: int) -> void:
	_turn_label.text = "نوبت %s از %s" % [Fa.digits(turn), Fa.digits(MAX_TURNS)]
