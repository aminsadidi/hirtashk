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

