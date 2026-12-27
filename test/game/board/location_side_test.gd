extends GdUnitTestSuite
## LocationSide: چهار خانه (با معمار تا ۶)، سمت حریف نمی‌پذیرد، مجموع قدرت.

const BOARD: String = "res://scenes/board/board.tscn"


func _fill(board: Board, side: LocationSide, ids: Array[String]) -> void:
	for card_id: String in ids:
		board.card_manager.card_factory.create_card(card_id, side)


## کارت پنجم (خانه‌ی اضافه‌ی معمار تخت جمشید) جا می‌شود و هیچ کارتی از ستون بیرون نمی‌زند؛ هفتمی نه.
func test_side_makes_room_for_the_extra_slot() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var side: LocationSide = (board.locations[0] as LocationColumn).player_side
	_fill(board, side, ["kaveh", "rakhsh", "chapar", "topchi"])
	assert_float(side._slot_offset(1).x).is_equal(LocationSide.SLOT_SIZE.x + LocationSide.SLOT_GAP)
	_fill(board, side, ["rostam", "arash"])
	assert_int(side.get_card_count()).is_equal(6)
	for i: int in 6:
		assert_float(side._slot_offset(i).x + LocationSide.SLOT_SIZE.x).is_less_equal(side.size.x)
		assert_float(side._slot_offset(i).y + LocationSide.SLOT_SIZE.y).is_less_equal(side.size.y)
	assert_object(board.card_manager.card_factory.create_card("sohrab", side)).is_null()


func test_closed_slots_are_not_shown() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var side: LocationSide = ((runner.scene() as Board).locations[0] as LocationColumn).player_side
	for want: int in [2, 3, 4, 5]:
		side.set_capacity(want)
		assert_int(side.get_node("Slots").get_children().filter(func(c: Node) -> bool: return (c as Control).visible).size()).is_equal(want)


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
