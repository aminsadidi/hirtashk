extends GdUnitTestSuite
## تخته با ورودی واقعی ماوس (scene runner): کشیدن و رها کردن با CardManager، ناحیه‌های رهاسازی و hit-test واقعی.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_real_input_test_save.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	CardZoom.close_open(get_tree())
	StoryRun.save_path = _old_path
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _setup() -> Array:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	session.state.players[0].farr = 10
	board.attach(session)
	await await_millis(1500) # چیدمان و پایان انیمیشن‌های جابه‌جایی
	return [runner, board, session]


func _node(board: Board, index: int) -> BoardCard:
	return board._renderer.cards[board.session.state.players[0].hand[index].uid] as BoardCard


func _center(card: Control) -> Vector2:
	return card.get_global_rect().get_center()


func _side_center(board: Board, loc: int) -> Vector2:
	return ((board.locations[loc] as LocationColumn).player_side.drop_zone.sensor as Control).get_global_rect().get_center()


func _hand_center(board: Board) -> Vector2:
	return (board.hand.drop_zone.sensor as Control).get_global_rect().get_center()


## کشیدن واقعی: فشردن روی کارت، حرکت تدریجی تا نقطه، رها کردن.
func _drag(runner: Variant, from: Vector2, to: Vector2) -> void:
	runner.simulate_mouse_move(from)
	await runner.await_input_processed()
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	await runner.simulate_mouse_move_absolute(to, 0.3)
	await runner.simulate_frames(3)
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	await await_millis(900) # بازگشت/چیدن


func _assert_clean(board: Board) -> void:
	assert_int(Card.holding_card_count).is_equal(0)
	assert_array(board.hand._holding_cards).is_empty()
	for card: Variant in board._renderer.cards.values():
		assert_bool((card as BoardCard).is_dragging()).is_false()


func test_hand_card_dragged_to_location_is_played() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var hand_before: int = board.hand.get_card_count()
	await _drag(runner, _center(card), _side_center(board, 1))
	assert_int(session.pending_location(int(card.card_info["uid"]))).is_equal(1)
	assert_bool((board.locations[1] as LocationColumn).player_side.has_card(card)).is_true()
	assert_int(board.hand.get_card_count()).is_equal(hand_before - 1)
	assert_bool(card.can_be_interacted_with).is_true()
	_assert_clean(board)


func test_released_over_empty_space_returns_to_hand() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var hand_before: int = board.hand.get_card_count()
	var start: Vector2 = _center(card)
	await _drag(runner, start, Vector2(360, 40)) # نوار بالا: هیچ منطقه‌ی رها نیست
	assert_bool(session.pending.is_empty()).is_true()
	assert_bool(board.hand.has_card(card)).is_true()
	assert_int(board.hand.get_card_count()).is_equal(hand_before)
	assert_float(_center(card).distance_to(start)).is_less(30.0)
	assert_int(board.card_manager.find_children("*", "BoardCard", true, false).size()).is_equal(board._renderer.cards.size())
	_assert_clean(board)


func test_pending_card_dragged_to_another_location() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var uid: int = int(card.card_info["uid"])
	await _drag(runner, _center(card), _side_center(board, 0))
	assert_int(session.pending_location(uid)).is_equal(0)
	await _drag(runner, _center(card), _side_center(board, 2))
	assert_int(session.pending_location(uid)).is_equal(2)
	assert_bool((board.locations[2] as LocationColumn).player_side.has_card(card)).is_true()
	assert_bool((board.locations[0] as LocationColumn).player_side.has_card(card)).is_false()
	assert_int(session.pending.size()).is_equal(1)
	_assert_clean(board)


func test_pending_card_dragged_back_to_hand() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var hand_before: int = board.hand.get_card_count()
	await _drag(runner, _center(card), _side_center(board, 1))
	assert_int(board.hand.get_card_count()).is_equal(hand_before - 1)
	await _drag(runner, _center(card), _hand_center(board))
	assert_bool(session.pending.is_empty()).is_true()
	assert_bool(board.hand.has_card(card)).is_true()
	assert_int(board.hand.get_card_count()).is_equal(hand_before)
	_assert_clean(board)


## رها کردن هر جای بیرون از سنگرها هم کارت را به دست برمی‌گرداند، نه فقط درست روی کارت‌های دست.
func test_pending_card_dropped_off_the_board_returns_to_hand() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	await _drag(runner, _center(card), _side_center(board, 1))
	var under: float = (board.locations[0] as Control).get_global_rect().end.y
	await _drag(runner, _center(card), Vector2(30, under + 8.0))
	assert_bool(session.pending.is_empty()).is_true()
	assert_bool(board.hand.has_card(card)).is_true()
	_assert_clean(board)


## پایان نوبت زده شد: کارت روی سنگر می‌ماند و دیگر به دست برنمی‌گردد.
func test_after_the_turn_ends_the_card_stays() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var uid: int = int(card.card_info["uid"])
	await _drag(runner, _center(card), _side_center(board, 1))
	board._end_turn()
	assert_bool(card.can_be_interacted_with).is_false()
	assert_bool(board.hand.check_card_can_be_dropped([card])).is_false()
	while session.state.turn < 2 or board._busy:
		await get_tree().process_frame
	assert_object(RulesEngine.board_card(session.state, 0, uid)).is_not_null()
	await _drag(runner, _center(board._renderer.cards[uid]), _hand_center(board))
	assert_bool(board.hand.has_card(board._renderer.cards[uid])).is_false()
	_assert_clean(board)


func test_hold_still_opens_zoom_without_stuck_card_and_next_drag_works() -> void:
	var ctx: Array = await _setup()
	var runner: Variant = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var first: BoardCard = _node(board, 0)
	runner.simulate_mouse_move(_center(first))
	await runner.await_input_processed()
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	await await_millis(700)
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	assert_bool(first.is_dragging()).is_false()
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	_assert_clean(board)
	# بزرگ‌نما روی ریشه‌ی درخت است و scene runner ورودی را به SubViewport خودش می‌فرستد؛ پس لمس بستن را مستقیم به پنل می‌دهیم.
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	(get_tree().get_first_node_in_group(CardZoom.GROUP) as CardZoom).gui_input.emit(tap)
	tap.pressed = false
	(get_tree().get_first_node_in_group(CardZoom.GROUP) as CardZoom).gui_input.emit(tap)
	await await_millis(900)
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	assert_bool(board.hand.has_card(first)).is_true()
	var second: BoardCard = _node(board, 1)
	await _drag(runner, _center(second), _side_center(board, 0))
	assert_int(session.pending_location(int(second.card_info["uid"]))).is_equal(0)
	_assert_clean(board)


func test_drop_on_full_location_returns_card() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var deck: Array[CardInstance] = session.state.players[0].deck
	for i: int in LocationSide.MAX_CARDS:
		session.state.locations[1].cards[0].append(deck[i])
	board.refresh()
	await await_millis(900)
	var card: BoardCard = _node(board, 0)
	await _drag(runner, _center(card), _side_center(board, 1))
	assert_bool(session.pending.is_empty()).is_true()
	assert_bool(board.hand.has_card(card)).is_true()
	assert_int((board.locations[1] as LocationColumn).player_side.get_card_count()).is_equal(LocationSide.MAX_CARDS)
	_assert_clean(board)


func test_drop_on_opponent_side_returns_card() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var target: Vector2 = ((board.locations[0] as LocationColumn).opponent_side.drop_zone.sensor as Control).get_global_rect().get_center()
	await _drag(runner, _center(card), target)
	assert_bool(session.pending.is_empty()).is_true()
	assert_bool(board.hand.has_card(card)).is_true()
	_assert_clean(board)
