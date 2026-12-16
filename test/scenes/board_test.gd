extends GdUnitTestSuite
## صحنه‌ی تخته: ساختار، دست آزمایشی، برچسب‌ها و سیگنال پایان نوبت.

const BOARD: String = "res://scenes/board/board.tscn"


func _board(runner: GdUnitSceneRunner) -> Board:
	return runner.scene() as Board


func test_board_is_rtl() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	assert_int(_board(runner).layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_three_locations_two_sides_four_slots() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	assert_int(board.locations.size()).is_equal(3)
	for column: LocationColumn in board.locations:
		for side: LocationSide in [column.opponent_side, column.player_side]:
			assert_int(side.get_node("Slots").get_child_count()).is_equal(LocationSide.MAX_CARDS)
	assert_str((board.locations[0].find_child("NameLabel") as Label).text).is_equal("دماوند")


func test_hand_gets_cards_from_content_db() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	await await_millis(100)
	var hand: Hand = _board(runner).hand
	assert_int(hand.get_card_count()).is_equal(Board.DEMO_HAND.size())
	var first: BoardCard = hand.find_child("NameLabel", true, false).owner
	assert_str((first.find_child("NameLabel") as Label).text).is_equal("کاوه‌ی آهنگر")


func test_farr_and_turn_use_persian_digits() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	board.set_farr(2, 5)
	board.set_turn(4)
	assert_str((runner.find_child("FarrLabel") as Label).text).is_equal("فرّ: ۲/۵")
	assert_str((runner.find_child("TurnLabel") as Label).text).is_equal("نوبت ۴ از ۶")


func test_end_turn_button_emits_signal() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var button: Button = runner.find_child("EndTurnButton")
	assert_str(button.text).is_equal("پایان نوبت")
	var hits: Array[int] = [0]
	board.end_turn_pressed.connect(func() -> void: hits[0] += 1)
	button.pressed.emit()
	assert_int(hits[0]).is_equal(1)
