extends GdUnitTestSuite
## تخته: کشیدن کارت از دست، بازگرداندن، جابه‌جایی کارت‌های گذاشته‌شده‌ی همین نوبت، قفل‌ها و بزرگ‌نما.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_cards_test_save.json"
const HOLDING: DraggableObject.DraggableState = DraggableObject.DraggableState.HOLDING
const HOVERING: DraggableObject.DraggableState = DraggableObject.DraggableState.HOVERING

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


## تخته با جلسه‌ای که فرّ زیاد دارد تا چند کارت پشت‌سرهم بشود گذاشت.
func _setup(commander: String = "hirtashk") -> Array:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, [commander, "hirtashk"])
	session.state.players[0].farr = 10
	board.attach(session)
	await await_millis(100)
	return [runner, board, session]


func _node(board: Board, index: int) -> BoardCard:
	var ci: CardInstance = board.session.state.players[0].hand[index]
	return board._renderer.cards[ci.uid] as BoardCard


func _uid(card: Card) -> int:
	return int(card.card_info["uid"])


func _side(board: Board, loc: int) -> LocationSide:
	return (board.locations[loc] as LocationColumn).player_side


func _farr_text(board: Board) -> String:
	return (board.find_child("FarrLabel", true, false) as Label).text


## کارت را بی‌انتظار برای پایان انیمیشن چیدنش در حالت مورد نظر می‌گذارد.
func _force_state(card: BoardCard, state: DraggableObject.DraggableState) -> void:
	if card.move_tween != null and card.move_tween.is_valid():
		card.move_tween.kill()
	card.change_state(DraggableObject.DraggableState.IDLE)
	assert_bool(card.change_state(state)).is_true()


func _press(card: BoardCard, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	card.gui_input.emit(e)


func test_hand_card_drops_to_location_and_back_to_hand() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var hand_before: int = board.hand.get_card_count()
	var farr_before: String = _farr_text(board)
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	assert_bool(session.is_pending(_uid(card))).is_true()
	assert_int(board.hand.get_card_count()).is_equal(hand_before - 1)
	assert_str(_farr_text(board)).is_not_equal(farr_before)
	board.hand.move_cards([card])
	assert_bool(session.is_pending(_uid(card))).is_false()
	assert_bool(board.hand.has_card(card)).is_true()
	assert_bool(_side(board, 0).has_card(card)).is_false()
	assert_int(board.hand.get_card_count()).is_equal(hand_before)
	assert_str(_farr_text(board)).is_equal(farr_before)
	assert_bool(card.can_be_interacted_with).is_true()


func test_returned_card_can_be_replaced_or_another_taken() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var first: BoardCard = _node(board, 0)
	var second: BoardCard = _node(board, 1)
	_side(board, 0).move_cards([first])
	board.hand.move_cards([first])
	_side(board, 1).move_cards([second])
	assert_array(session.pending.map(func(a: PlayAction) -> int: return a.card_uid)).contains_exactly([_uid(second)])
	assert_int(session.pending[0].location).is_equal(1)
	assert_bool(board.hand.has_card(first)).is_true()


func test_pending_card_stays_on_board_after_refresh() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	_side(board, 2).move_cards([card])
	board.refresh()
	await await_millis(60)
	assert_bool(_side(board, 2).has_card(card)).is_true()
	assert_bool(board.hand.has_card(card)).is_false()
	assert_object(board._renderer.cards[_uid(card)]).is_same(card)
	board.session.updated.emit() # مثلاً رجز حریف در بازی آنلاین
	await await_millis(60)
	assert_bool(_side(board, 2).has_card(card)).is_true()


func test_pending_card_is_draggable_and_moves_between_locations_keeping_order() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var a: BoardCard = _node(board, 0)
	var b: BoardCard = _node(board, 1)
	_side(board, 0).move_cards([a])
	_side(board, 0).move_cards([b])
	assert_bool(a.can_be_interacted_with).is_true()
	assert_bool(b.can_be_interacted_with).is_true()
	var farr: String = _farr_text(board)
	_side(board, 1).move_cards([a])
	assert_bool(_side(board, 1).has_card(a)).is_true()
	assert_bool(_side(board, 0).has_card(a)).is_false()
	assert_int(session.pending_location(_uid(a))).is_equal(1)
	assert_int(session.pending[0].card_uid).is_equal(_uid(a)) # ترتیب رو شدن حفظ می‌شود
	assert_str(_farr_text(board)).is_equal(farr)
	assert_bool(a.can_be_interacted_with).is_true()
	assert_int(session.pending.size()).is_equal(2)


func test_move_to_invalid_location_restores_original_play() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	# سنگر ۱ پر می‌شود (موتور ۴ کارت را می‌پذیرد، پنجمی نه)
	var deck: Array[CardInstance] = session.state.players[0].deck
	for i: int in 4:
		session.state.locations[1].cards[0].append(deck[i])
	assert_bool(board._can_drop(card, 1)).is_false()
	assert_bool(session.move_pending(_uid(card), 1)).is_false()
	board._on_card_played(card, 1)  # نمایش دوباره، کارت سر جای اول
	await await_millis(60)
	assert_int(session.pending_location(_uid(card))).is_equal(0)
	assert_bool(_side(board, 0).has_card(card)).is_true()


func test_dropping_on_own_location_changes_nothing() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	assert_bool(board._can_drop(card, 0)).is_false()
	assert_bool(session.can_move(_uid(card), 0)).is_false()
	assert_int(session.pending.size()).is_equal(1)


func test_card_from_earlier_turn_is_locked() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	assert_bool(card.can_be_interacted_with).is_true()
	(runner.find_child("EndTurnButton") as Button).pressed.emit()
	await await_millis(1500)
	assert_int(session.state.turn).is_equal(2)
	assert_bool(session.is_pending(_uid(card))).is_false()
	assert_bool(card.can_be_interacted_with).is_false()
	assert_bool(board._can_move(card)).is_false()
	assert_bool(board.hand.has_card(card)).is_false()
	assert_bool(board._can_drop(card, 1)).is_false()


func test_opponent_side_cards_are_never_interactive() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	var opp: LocationSide = (board.locations[0] as LocationColumn).opponent_side
	assert_bool(opp.accepts_player_drops).is_false()
	assert_bool(opp.check_card_can_be_dropped([card])).is_false()
	assert_bool(opp.can_move.is_valid()).is_false()


func test_busy_locks_hand_and_board_cards_and_cancels_drag() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var played: BoardCard = _node(board, 0)
	var held: BoardCard = _node(board, 1)
	_side(board, 0).move_cards([played])
	var holding_before: int = Card.holding_card_count
	_force_state(held, HOLDING)
	assert_bool(held.is_dragging()).is_true()
	assert_int(Card.holding_card_count).is_equal(holding_before + 1)
	board._set_busy(true) # مثلاً زمان نوبت تمام شد
	assert_bool(held.is_dragging()).is_false()
	assert_int(Card.holding_card_count).is_equal(holding_before)
	assert_array(board.hand._holding_cards).is_empty()
	assert_bool(held.can_be_interacted_with).is_false()
	assert_bool(played.can_be_interacted_with).is_false()
	assert_bool(board._can_drop(held, 1)).is_false()
	board._set_busy(false)
	assert_bool(held.can_be_interacted_with).is_true()
	assert_bool(played.can_be_interacted_with).is_true()


func test_timer_running_out_while_dragging_ends_turn_cleanly() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var held: BoardCard = _node(board, 0)
	var holding_before: int = Card.holding_card_count
	_force_state(held, HOLDING)
	board._time_left = 0.0
	await await_millis(1500)
	for i: int in 30: # دستگاه شلوغ: نوبت هنوز در حال نمایش است
		if session.state.turn == 2 and not board._busy:
			break
		await await_millis(100)
	assert_bool(board._busy).is_false()
	assert_int(session.state.turn).is_equal(2)
	assert_int(Card.holding_card_count).is_equal(holding_before)
	assert_array(board.hand._holding_cards).is_empty()
	assert_bool(is_instance_valid(held)).is_true()
	assert_bool(board.hand.has_card(held)).is_true()
	assert_int(board.hand.get_card_count()).is_equal(session.state.players[0].hand.size())


func test_render_is_deferred_while_dragging() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var held: BoardCard = _node(board, 0)
	var other: BoardCard = _node(board, 1)
	_force_state(held, HOLDING)
	session.play(_uid(other), 1)
	board.refresh()
	assert_bool(board.hand.has_card(other)).is_true() # هنوز دست نخورده
	assert_bool(held.is_dragging()).is_true()
	held.cancel_drag()
	await await_millis(100)
	assert_bool(_side(board, 1).has_card(other)).is_true()
	assert_bool(board.hand.has_card(held)).is_true()


func test_farman_targeting_locks_cards() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	var other: BoardCard = _node(board, 1)
	_side(board, 0).move_cards([card])
	board._farman_button.activated.emit()
	await await_millis(50)
	assert_bool(board._farman.targeting.is_targeting()).is_true()
	assert_bool(card.can_be_interacted_with).is_false()
	assert_bool(other.can_be_interacted_with).is_false()
	assert_bool(board._can_drop(other, 1)).is_false()
	board._farman.cancel_targeting()
	assert_bool(card.can_be_interacted_with).is_true()
	assert_bool(other.can_be_interacted_with).is_true()


func test_unplaying_the_farman_target_drops_the_farman() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	assert_bool(session.set_farman(_uid(card), 0)).is_true()
	board.refresh()
	board.hand.move_cards([card])
	assert_bool(session.farman_pending()).is_false()
	assert_bool(session.pending.is_empty()).is_true()


func test_preview_refreshes_after_return() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	var column: LocationColumn = board.locations[0]
	var power_before: String = column.player_power.text
	_side(board, 0).move_cards([card])
	assert_str(column.player_power.text).is_not_equal(power_before)
	board.hand.move_cards([card])
	assert_str(column.player_power.text).is_equal(power_before)


func test_drop_rejection_hints() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var card: BoardCard = _node(board, 0)
	var label: Label = board.find_child("TauntLabel", true, false)
	session.state.players[0].farr = 0
	board._on_drop_rejected(card, 0)
	assert_str(label.text).is_equal(tr("BOARD_DROP_FARR"))
	session.state.players[0].farr = 10
	var deck: Array[CardInstance] = session.state.players[0].deck
	for i: int in LocationSide.MAX_CARDS:
		session.state.locations[2].cards[0].append(deck[i])
		board.card_manager.card_factory.create_card(deck[i].def_id, _side(board, 2))
	board._on_drop_rejected(card, 2)
	assert_str(label.text).is_equal(tr("BOARD_DROP_FULL"))


func test_android_back_closes_zoom_then_cancels_drag_then_leaves() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	CardZoom.open(board, card.card_info["def"])
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	BackGuard.reset() # هر کدام یک فشار تازه است
	board._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	assert_bool(board._left).is_false()
	_force_state(card, HOLDING)
	BackGuard.reset() # هر کدام یک فشار تازه است
	board._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool(card.is_dragging()).is_false()
	assert_bool(board._left).is_false()
	var dialog: ConfirmationDialog = board._stake_bar._dialog
	BackGuard.reset() # هر کدام یک فشار تازه است
	board._notification(NOTIFICATION_WM_GO_BACK_REQUEST) # وسط بازی: فقط پنجره‌ی عقب‌نشینی، نه خروج
	assert_bool(dialog.visible).is_true()
	assert_bool(board._left).is_false()
	BackGuard.reset() # هر کدام یک فشار تازه است
	board._notification(NOTIFICATION_WM_GO_BACK_REQUEST) # دوباره: پنجره بسته می‌شود
	assert_bool(dialog.visible).is_false()
	assert_bool(board._left).is_false()


func test_hold_zoom_cancels_the_drag_and_input_works_afterwards() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	_force_state(card, HOLDING)
	_press(card, true)
	card._process(BoardCard.HOLD_SEC + 0.05)
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	assert_bool(card.is_dragging()).is_false()
	assert_array(board.hand._holding_cards).is_empty()
	assert_int(Card.holding_card_count).is_equal(0)
	_press(card, false) # رها کردن پس از بزرگ‌نما: چیزی نباید باز شود یا گیر کند
	assert_bool(CardZoom.close_open(get_tree())).is_true()
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	assert_bool(card._can_start_hovering()).is_true()
	if card.move_tween != null and card.move_tween.is_valid():
		card.move_tween.kill()
	card.change_state(DraggableObject.DraggableState.IDLE)
	card.is_mouse_inside = true
	card._handle_mouse_pressed()
	assert_bool(card.is_dragging()).is_true()
	card.cancel_drag()


func test_no_drag_starts_while_zoom_is_open() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	CardZoom.open(board, card.card_info["def"])
	card.is_mouse_inside = true
	card._handle_mouse_pressed()
	assert_bool(card.is_dragging()).is_false()
	assert_bool(card._can_start_hovering()).is_false()
	assert_object(CardZoom.open(board, card.card_info["def"])).is_null() # فقط یکی


func test_right_click_zooms_hand_and_board_cards() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	_press(card, true, MOUSE_BUTTON_RIGHT)
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	CardZoom.close_open(get_tree())
	_side(board, 0).move_cards([card])
	_press(card, true, MOUSE_BUTTON_RIGHT)
	assert_bool(CardZoom.is_open(get_tree())).is_true()


func test_tap_on_locked_card_opens_zoom_but_end_of_drag_does_not() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	board._set_busy(true)
	assert_bool(card.can_be_interacted_with).is_false()
	_press(card, true)
	_press(card, false)
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	CardZoom.close_open(get_tree())
	card.can_be_interacted_with = true  # کشیده و رها شد؛ بعد قفل شد
	_press(card, true)
	_force_state(card, HOLDING)
	card.cancel_drag()
	card.can_be_interacted_with = false
	_press(card, false)
	assert_bool(CardZoom.is_open(get_tree())).is_false()


func test_freed_card_does_not_leak_static_drag_counters() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var holding_before: int = Card.holding_card_count
	var hovering_before: int = Card.hovering_card_count
	var held: BoardCard = _node(board, 0)
	var hovered: BoardCard = _node(board, 1)
	_force_state(held, HOLDING)
	_force_state(hovered, HOVERING)
	held.free()
	hovered.free()
	assert_int(Card.holding_card_count).is_equal(holding_before)
	assert_int(Card.hovering_card_count).is_equal(hovering_before)


func test_leaving_the_board_closes_zoom() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	CardZoom.open(board, _node(board, 0).card_info["def"])
	var parent: Node = board.get_parent()
	parent.remove_child(board)
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	parent.add_child(board)


func test_renderer_does_not_leak_nodes_across_turns() -> void:
	var ctx: Array = await _setup()
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	for t: int in 3:
		(runner.find_child("EndTurnButton") as Button).pressed.emit()
		await await_millis(1500)
		if session.state.phase == MatchState.PHASE_ENDED:
			break
		var alive: int = 0
		for node: Variant in board._renderer.cards.values():
			assert_bool(is_instance_valid(node)).is_true()
			alive += 1
		var on_board: int = board.hand.get_card_count()
		for column: LocationColumn in board.locations:
			on_board += column.player_side.get_card_count() + column.opponent_side.get_card_count()
		assert_int(on_board).is_equal(alive)
		assert_int(board.card_manager.find_children("*", "BoardCard", true, false).size()).is_equal(alive)


func test_framework_drop_history_is_freed() -> void:
	var ctx: Array = await _setup()
	var board: Board = ctx[1]
	var card: BoardCard = _node(board, 0)
	_side(board, 0).move_cards([card])
	assert_array(board.card_manager.history).is_empty()
	board.hand.move_cards([card])
	assert_array(board.card_manager.history).is_empty()
