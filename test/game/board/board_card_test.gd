extends GdUnitTestSuite
## BoardCard: نام، هزینه و قدرت با ارقام فارسی.

const CARD_SCENE: PackedScene = preload("res://scenes/board/board_card.tscn")


func test_card_shows_persian_cost_and_power() -> void:
	var card: BoardCard = auto_free(CARD_SCENE.instantiate())
	card.card_info = {"name_fa": "رستم", "cost": 6, "power": 10}
	add_child(card)
	card.show_info()
	assert_str((card.find_child("NameLabel") as Label).text).is_equal("رستم")
	assert_str((card.find_child("CostLabel") as Label).text).is_equal("۶")
	assert_str((card.find_child("PowerLabel") as Label).text).is_equal("۱۰")



func test_card_shows_ability_text_and_rarity_frame() -> void:
	var card: BoardCard = auto_free(CARD_SCENE.instantiate())
	card.card_info = {"name_fa": "سهراب", "cost": 4, "power": 7, "text_fa": "متن توانایی", "rarity": "legendary"}
	add_child(card)
	card.show_info()
	assert_str((card.find_child("TextLabel") as Label).text).is_equal("متن توانایی")
	var style: StyleBoxFlat = (card.find_child("Frame") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	assert_object(style.border_color).is_equal(CardLook.RARITY_COLORS["legendary"])
