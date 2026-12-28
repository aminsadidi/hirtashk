extends GdUnitTestSuite
## صحنه‌ی تخته: ساختار، رندر جلسه، برچسب‌ها و سیگنال پایان نوبت.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_test_save.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE # تست هرگز ذخیره‌ی واقعی را نمی‌خواند و نمی‌نویسد


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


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
			assert_int(side.get_node("Slots").get_children().filter(func(c: Node) -> bool: return (c as Control).visible).size()).is_equal(LocationSide.MAX_CARDS)


func test_attach_renders_hand_and_location_names() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	assert_int(board.hand.get_card_count()).is_equal(session.state.players[0].hand.size())
	var first_name: String = (board.locations[0] as LocationColumn).find_child("NameLabel").text
	assert_str(first_name).is_not_equal("نوبت ۱ رو می‌شود")
	assert_str((board.locations[2] as LocationColumn).find_child("NameLabel").text).is_equal("نوبت ۳ رو می‌شود") # سنگر سوم در نوبت ۳ رو می‌شود


func test_end_turn_button_advances_session() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	(runner.find_child("EndTurnButton") as Button).pressed.emit()
	await await_millis(800)
	assert_int(session.state.turn).is_equal(2)
	assert_int(board.hand.get_card_count()).is_equal(session.state.players[0].hand.size())


func test_farr_and_turn_use_persian_digits() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	board.set_farr(2, 5)
	board.set_turn(4)
	assert_str((runner.find_child("FarrLabel") as Label).text).is_equal("۲")
	assert_str((runner.find_child("TurnLabel") as Label).text).is_equal("نوبت ۴ از ۶")


func test_end_turn_button_emits_signal() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var button: Button = runner.find_child("EndTurnButton")
	assert_str(tr(button.text)).is_equal("پایان نوبت")
	var hits: Array[int] = [0]
	board.end_turn_pressed.connect(func() -> void: hits[0] += 1)
	button.pressed.emit()
	assert_int(hits[0]).is_equal(1)


func test_refresh_keeps_nodes_of_unchanged_cards() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	var old_cards: Dictionary = board._renderer.cards.duplicate()
	board.refresh()
	assert_int(board._renderer.cards.size()).is_equal(old_cards.size())
	for uid: int in old_cards:
		assert_object(board._renderer.cards[uid]).is_same(old_cards[uid])
	assert_int(board.hand.get_card_count()).is_equal(session.state.players[0].hand.size())


func test_end_turn_keeps_unplayed_hand_cards_and_adds_new_ones() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	var old_cards: Dictionary = board._renderer.cards.duplicate()
	(runner.find_child("EndTurnButton") as Button).pressed.emit()
	await await_millis(1500)
	assert_int(session.state.turn).is_equal(2)
	for ci: CardInstance in session.state.players[0].hand:
		if old_cards.has(ci.uid):
			assert_object(board._renderer.cards[ci.uid]).is_same(old_cards[ci.uid])
		else:
			assert_bool(is_instance_valid(board._renderer.cards[ci.uid])).is_true()
	assert_int(board.hand.get_card_count()).is_equal(session.state.players[0].hand.size())


func test_incremental_render_moves_and_removes_cards() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	var ci: CardInstance = session.state.players[0].hand[0]
	var node: BoardCard = board._renderer.cards[ci.uid]
	session.state.players[0].hand.erase(ci)
	session.state.locations[0].cards[0].append(ci)
	board.refresh()
	assert_object(board._renderer.cards[ci.uid]).is_same(node)
	assert_bool((board.locations[0] as LocationColumn).player_side.has_card(node)).is_true()
	assert_bool(board.hand.has_card(node)).is_false()
	session.state.locations[0].cards[0].erase(ci)
	board.refresh()
	assert_bool(board._renderer.cards.has(ci.uid)).is_false()
	assert_bool((board.locations[0] as LocationColumn).player_side.has_card(node)).is_false()


func test_story_taunt_shows_at_start_and_hides() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	var bubble: TauntBubble = runner.find_child("TauntBubble")
	assert_bool(bubble.visible).is_false()
	board.attach(session, {"start": "سلام پهلوان", "losing": "آخ", "winning": "هه"})
	await await_millis(200)
	assert_bool(bubble.visible).is_true()
	assert_str((runner.find_child("TauntLabel") as Label).text).is_equal("سلام پهلوان")
	await await_millis(int(TauntBubble.SHOW_SECONDS * 1000) + 400)
	assert_bool(bubble.visible).is_false()


func test_match_end_rewards_chest_once_on_temp_save() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	board.attach(session)
	await await_millis(100)
	session.state.phase = MatchState.PHASE_ENDED
	session.state.winner = 0
	session.state.end_reason = "locations"
	await board._show_result()
	var chest: Label = board.find_child("ChestLabel", true, false)
	assert_str(chest.text).is_equal("بسته‌ی فیروزه گرفتی!\nبرای دیدنش بزن")
	assert_int(PlayerData.load().player.chests.slots.filter(func(x: Variant) -> bool: return x != null).size()).is_equal(1)


func _online_session(vs_bot: bool) -> OnlineSession:
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	msg["vs_bot"] = vs_bot
	var client: OnlineClient = auto_free(OnlineClient.new())
	return OnlineSession.from_start(client, msg)


func test_opponent_header_never_says_bot() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var label: Label = board.find_child("OpponentLabel", true, false)
	board.attach(_online_session(true))  # an old server that still sends vs_bot
	assert_str(label.text).is_equal(tr("BOARD_OPPONENT"))
	board.attach(_online_session(false))
	assert_str(label.text).is_equal(tr("BOARD_OPPONENT"))


func test_retreat_dialog_dims_board_and_defaults_to_no() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	board.attach(MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"]))
	await await_millis(100)
	var dialog: ConfirmationDialog = runner.find_child("RetreatDialog") as ConfirmationDialog
	assert_str(dialog.dialog_text).contains("۱")
	(runner.find_child("RetreatButton") as Button).pressed.emit()
	await await_millis(300)
	var dim: ColorRect = runner.find_child("StakeBar").find_children("*", "ColorRect", true, false)[0]
	assert_bool(dim.visible).is_true()
	assert_bool(dialog.get_cancel_button().has_focus()).is_true()
	assert_str(dialog.get_ok_button().theme_type_variation).is_equal("RajazButton")
	dialog.hide()
	assert_bool(dim.visible).is_false()


func test_retreat_dialog_has_a_closed_gold_frame() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var dialog: ConfirmationDialog = runner.find_child("RetreatDialog") as ConfirmationDialog
	# پنجره‌ی شفاف تا گوشه‌های گرد روی مربع تیره ننشینند؛ لبه‌ی طلایی پایین و کناره‌ها روی خود پنل است.
	assert_bool(dialog.transparent_bg).is_true()
	var panel: StyleBoxFlat = dialog.get_theme_stylebox("panel", "AcceptDialog")
	assert_int(panel.border_width_bottom).is_greater(0)
	assert_int(panel.border_width_left).is_greater(0)
	assert_int(dialog.get_theme_constant("close_h_offset")).is_greater(30)


func test_deck_pile_and_opponent_hand_count() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	_board(runner).attach(session)
	await await_millis(100)
	var pile: DeckPile = runner.find_child("DeckPile") as DeckPile
	assert_int(pile.count).is_equal(session.state.players[0].deck.size())
	var opp_hand: OpponentHandBadge = runner.find_child("OpponentHand") as OpponentHandBadge
	assert_int(opp_hand.count).is_equal(session.state.players[1].hand.size())
	(runner.find_child("EndTurnButton") as Button).pressed.emit()
	await await_millis(800)
	assert_int(pile.count).is_equal(session.state.players[0].deck.size())


func _board_in(height: float) -> Board:
	var frame: Control = auto_free(Control.new())
	frame.size = Vector2(720, height)
	add_child(frame)
	var board: Board = load(BOARD).instantiate()
	frame.add_child(board)
	return board


func test_tall_screen_puts_hand_above_bottom_bar_and_centers_lanes() -> void:
	var board: Board = _board_in(1600)
	await await_millis(200)
	var hand_area: Control = board.hand.get_parent()
	var spacer: Control = board.find_child("TallSpacer", true, false)
	assert_bool(spacer.visible).is_true()
	assert_float(spacer.size.y).is_greater(50.0)
	# دست همان فاصله‌ی ۱۲۸۰ را تا پایین ناحیه‌اش دارد، نه اینکه وسط صفحه بماند
	assert_float(hand_area.size.y - board.hand.position.y).is_equal_approx(240.0, 1.0)


func test_standard_screen_layout_is_unchanged() -> void:
	var board: Board = _board_in(1280)
	await await_millis(200)
	assert_bool((board.find_child("TallSpacer", true, false) as Control).visible).is_false()
	assert_float(board.hand.position.y).is_equal_approx(60.0, 1.0)


func test_end_turn_pulses_when_no_hand_card_is_affordable() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var button: Button = runner.find_child("EndTurnButton")
	board.set_farr(3, 3)
	assert_bool(button.has_meta("nudge_tween")).is_false() # فرّ هست و کارتی بازی‌شدنی است
	board.set_farr(3, 3, true)
	assert_bool(button.has_meta("nudge_tween")).is_true() # فرّ مانده ولی هیچ کارتی جا نمی‌شود
	board.set_farr(0, 3)
	assert_bool(button.has_meta("nudge_tween")).is_true()


## دست وسط صفحه است، چه روی گوشی چه روی تبلت پهن.
func test_hand_is_centred_at_any_width() -> void:
	var board: Board = _board_in(1280)
	await await_millis(200)
	var area: Control = board.hand.get_parent()
	for width: float in [696.0, 936.0]:
		area.size.x = width
		assert_float(board.hand.position.x).is_equal_approx(width * 0.5 - 14.0, 0.01)


## «دوباره» پس از نبرد دوستانه هرگز صف غریبه‌ها را باز نمی‌کند، و نشانش برای نبرد بعدی جا نمی‌ماند.
func test_again_after_a_friend_match_stays_with_friends() -> void:
	for from_list: bool in [false, true]:
		Matchmaking.friendly_next = false
		var board: Board = auto_free(Board.new())
		var session: OnlineSession = _online_session(false)
		session.friendly = true
		session.from_friends = from_list
		board.session = session
		assert_str(board.again_scene()).is_equal(FriendsScreen.PATH if from_list else Board.MATCHMAKING_SCENE)
		assert_bool(Matchmaking.friendly_next).is_equal(not from_list)
	Matchmaking.friendly_next = false


## هنگام انتظار حریف، «عقب‌نشینی؟ بله» باید کار کند، نه اینکه بی‌صدا گم شود.
func test_retreat_works_while_waiting_for_the_opponent() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var fake: FakeTransport = FakeTransport.new()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var client: OnlineClient = auto_free(OnlineHelper.connected_client(fake))
	var start: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	client.token = "tok"
	var session: OnlineSession = OnlineSession.from_start(client, start)
	board.attach(session)
	await await_millis(100)
	board._end_turn()
	assert_bool(session.is_waiting()).is_true()
	(runner.find_child("RetreatDialog") as ConfirmationDialog).confirmed.emit()
	assert_str(str(fake.last("retreat"))).contains("retreat")
	offline.retreat()
	session._on_end({"view": OnlineHelper.view_of(offline.state), "events": [], "winner": 1, "reason": "retreat"})
	await await_millis(600)
	assert_object(board._result_screen).is_not_null()


## عقب‌نشینی وسط انیمیشن نبرد آفلاین، پس از آن انجام می‌شود.
func test_retreat_asked_while_busy_is_done_afterwards() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	board.attach(MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"]))
	await await_millis(100)
	board._end_turn()
	board._on_retreat()
	for i: int in 60:
		if board.session.state.phase == MatchState.PHASE_ENDED:
			break
		await await_millis(200)
	assert_str(board.session.state.end_reason).is_equal("retreat")


## شمارنده پس از برگشت به بازی از مهلت سرور خوانده می‌شود، نه از زمانِ یخ‌زده.
func test_the_clock_follows_the_server_after_a_break() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var session: OnlineSession = _online_session(false)
	board.attach(session)
	await await_millis(100)
	board._time_left = 28.0
	session._deadline_at_msec = Time.get_ticks_msec() + 9000
	board.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_float(board._time_left).is_between(7.0, 8.1)
	board._time_left = 2.0
	session._deadline_at_msec = Time.get_ticks_msec() + 21000
	session.updated.emit()
	assert_float(board._time_left).is_between(19.0, 20.1)


## همان لحظه اینترنت هم قطع است: نتیجه بی‌معطلی می‌آید و عقب‌نشینی پس از وصل شدن فرستاده می‌شود.
func test_retreat_while_waiting_and_offline_ends_at_once() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	var fake: FakeTransport = FakeTransport.new()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var client: OnlineClient = auto_free(OnlineHelper.connected_client(fake))
	var session: OnlineSession = OnlineSession.from_start(client, JSON.parse_string(OnlineHelper.start_msg(offline.state)))
	board.attach(session)
	await await_millis(100)
	board._end_turn()
	client._welcomed = false
	board._on_retreat()
	await await_millis(600)
	assert_object(board._result_screen).is_not_null()
	assert_bool(session._retreat_queued).is_true()


## شبیه‌ساز اندروید: صفحه درست پس از باز شدن عوض شد، تخته بیرون از درخت کارت ساخت و نسخه‌ی انتشار بسته شد.
func test_board_that_left_at_once_builds_nothing() -> void:
	var board: Board = (load(BOARD) as PackedScene).instantiate()
	add_child(board)
	remove_child(board)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(board.session).is_null()
	board.free()


## لمس عجولانه پیش از رسیدن جلسه: هیچ دکمه‌ای نباید سراغ جلسه‌ی نبوده برود (نسخه‌ی انتشار بسته می‌شد).
func test_buttons_before_the_session_do_nothing() -> void:
	var board: Board = (load(BOARD) as PackedScene).instantiate()
	add_child(board)
	await assert_error(func() -> void:
		board._farman._on_button()
		board._farman._show_info()
		board._on_rajaz()
		board._on_retreat()
		board._end_turn()).is_success()
	assert_object(board.session).is_null()
	remove_child(board)
	board.free()


func test_tapping_farr_and_stake_explains_the_words() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = _board(runner)
	board.attach(MatchSession.start_default())
	await await_millis(200)
	for pair: Array in [["%FarrOrb", "WORD_FARR"], ["%StakeLabel", "WORD_STAKE"]]:
		var tap: InputEventMouseButton = InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		(board.get_node(pair[0]) as Control).gui_input.emit(tap)
		await await_millis(150)
		assert_bool((runner.find_child("TauntBubble") as Control).visible).is_true()
		assert_str((runner.find_child("TauntLabel") as Label).text).is_equal(tr(pair[1]))
