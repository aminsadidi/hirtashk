extends GdUnitTestSuite
## EventAnimator: رو شدن کارت بالا می‌رود، می‌کوبد و سر جایش آرام می‌گیرد.

const CARD: PackedScene = preload("res://scenes/board/board_card.tscn")


func _hidden_card(level: int) -> BoardCard:
	var card: BoardCard = auto_free(CARD.instantiate())
	card.card_info = {"id": "rostam", "cost": 5, "power": 10, "level": level}
	card.modulate.a = 0.0
	return card


func test_reveal_slam_ends_at_rest_for_every_tier() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	for level: int in [1, 10]:
		var card: BoardCard = _hidden_card(level)
		host.add_child(card)
		var z: int = card.z_index
		var tween: Tween = EventAnimator._reveal(host, card)
		await tween.finished
		assert_vector(card.scale).is_equal(Vector2.ONE)
		assert_float(card.rotation).is_equal(0.0)
		assert_float(card.modulate.a).is_equal(1.0)
		assert_int(card.z_index).is_equal(z)
