@tool
class_name ContentCardFactory
extends CardFactory
## کارخانه‌ی کارت تخته: BoardCard را از داده‌ی ContentDb (data/cards) می‌سازد، بدون تصویر.

## def_id کارت پنهان‌شده‌ی حریف در نمای آنلاین (docs/online-protocol.md).
const HIDDEN_ID: String = "hidden"
const CARD_SCENE: PackedScene = preload("res://scenes/board/board_card.tscn")

var db: ContentDb


## CardManager این را در _ready صدا می‌زند: همه‌ی محتوا یک بار بار می‌شود.
func preload_card_data() -> void:
	db = ContentDb.new()
	for error: String in db.load_all():
		push_error(error)


func create_card(card_name: String, target: CardContainer) -> Card:
	var def: CardDef = null
	if card_name != HIDDEN_ID:
		def = db.cards.get(card_name)
		if def == null:
			push_error("Unknown card: %s" % card_name)
			return null
	var card: BoardCard = CARD_SCENE.instantiate()
	if not target._card_can_be_added([card]):
		card.free()
		return null
	if def == null:
		card.card_info = {"id": HIDDEN_ID, "hidden": true, "cost": 0, "power": 0} # پشت کارت: بدون نام، عدد و بزرگ‌نما
	else:
		card.card_info = {
			"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power,
			"text_fa": def.text_fa, "rarity": def.rarity, "def": def,
		}
	card.card_name = card_name
	card.card_size = card_size
	target.cards_node.add_child(card)
	target.add_card(card)
	card.show_info()
	return card
