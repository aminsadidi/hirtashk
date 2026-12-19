extends GdUnitTestSuite
## LocationSide: حداکثر ۴ کارت، سمت حریف نمی‌پذیرد، مجموع قدرت.

const BOARD: String = "res://scenes/board/board.tscn"


func _fill(board: Board, side: LocationSide, ids: Array[String]) -> void:
	for card_id: String in ids:
		board.card_manager.card_factory.create_card(card_id, side)


func test_side_rejects_fifth_card() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var side: LocationSide = (board.locations[0] as LocationColumn).player_side
	_fill(board, side, ["kaveh", "rakhsh", "chapar", "topchi"])
	assert_int(side.get_card_count()).is_equal(4)
	var fifth: Card = board.card_manager.card_factory.create_card("rostam", side)
	assert_object(fifth).is_null()
	assert_int(side.get_card_count()).is_equal(4)


func test_opponent_side_rejects_player_drops() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var side: LocationSide = (board.locations[0] as LocationColumn).opponent_side
	var card: BoardCard = auto_free(preload("res://scenes/board/board_card.tscn").instantiate())
	assert_bool(side.check_card_can_be_dropped([card])).is_false()


func test_power_total_label_updates() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var column: LocationColumn = board.locations[1]
	_fill(board, column.player_side, ["rakhsh", "topchi"])
	assert_int(column.player_side.get_total_power()).is_equal(8)
	assert_str(column.player_power.text).is_equal("۸")
	assert_str(column.opponent_power.text).is_equal("۰")


func test_empty_slots_glow_while_dragging() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var side: LocationSide = (board.locations[0] as LocationColumn).player_side
	assert_float(side.slot_material.get_shader_parameter("glow")).is_equal(0.0)
	side.set_slot_glow(true)
	await runner.simulate_frames(30, 20)
	assert_float(side.slot_material.get_shader_parameter("glow")).is_equal(1.0)
	side.set_slot_glow(false)
	await runner.simulate_frames(30, 20)
	assert_float(side.slot_material.get_shader_parameter("glow")).is_equal(0.0)
