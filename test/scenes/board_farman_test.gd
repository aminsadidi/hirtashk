extends GdUnitTestSuite
## تخته: دکمه‌ی فرمان، حالت انتخاب هدف، درخشش و بنر.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_farman_test_save.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _setup(commander: String) -> Array:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, [commander, "hirtashk"])
	board.attach(session)
	await await_millis(100)
	return [runner, board, session]


func _play_first(board: Board, session: MatchSession) -> int:
	for c: CardInstance in session.state.players[0].hand:
		if RulesEngine.card_cost(session.state, c) <= session.state.players[0].farr:
			session.play(c.uid, 0)
			board.refresh()
			return c.uid
	return 0


func _overlays(board: Board) -> Array[Button]:
	var out: Array[Button] = []
	for node: Node in board.find_children("*", "Button", true, false):
		if node.get_parent() is FarmanUi:
			out.append(node as Button)
	return out


func test_button_shows_commander_name() -> void:
	var ctx: Array = await _setup("hirtashk")
	var button: FarmanBar = (ctx[1] as Board).find_child("FarmanButton", true, false) as FarmanBar
	assert_str(button.text).is_equal(tr("FARMAN_BTN_FMT") % "هیرتاشک")
	assert_bool(button.disabled).is_true() # هنوز کارتی نیست


func test_targeting_glows_valid_cards_and_hint() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	_play_first(board, ctx[2])
	await await_millis(100)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	await await_millis(50)
	assert_int(_overlays(board).size()).is_equal(1)
	assert_str(button.text).is_equal(tr("FARMAN_CANCEL"))
	button.pressed.emit()
	await await_millis(100)
	assert_int(_overlays(board).size()).is_equal(0)


func test_tapping_glowing_card_queues_farman() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	_play_first(board, session)
	await await_millis(100)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(50)
	_overlays(board)[0].pressed.emit()
	await await_millis(100)
	assert_bool(session.farman_pending()).is_true()
	assert_str(button.text).is_equal(tr("FARMAN_READY"))
	assert_int(_overlays(board).size()).is_equal(0)


func test_artemisia_highlights_locations_after_card() -> void:
	var ctx: Array = await _setup("artemisia")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	_play_first(board, session)
	await await_millis(100)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(50)
	_overlays(board)[0].pressed.emit()
	await await_millis(100)
	assert_int(_overlays(board).size()).is_equal(session.farman_locations(session.pending[0].card_uid).size())
	_overlays(board)[0].pressed.emit()
	await await_millis(100)
	assert_bool(session.farman_pending()).is_true()


func test_zal_shows_graveyard_picker() -> void:
	var ctx: Array = await _setup("zal")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	session.state.players[0].graveyard.append(session.state.players[0].hand.pop_back())
	board.refresh()
	await await_millis(100)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(50)
	var picks: Array[Button] = []
	for node: Node in board.find_children("*", "Button", true, false):
		if node.get_parent() is VBoxContainer and node.get_parent().get_parent() is PanelContainer and node.get_parent().get_parent().get_parent() is FarmanUi:
			picks.append(node as Button)
	assert_int(picks.size()).is_equal(1)
	picks[0].pressed.emit()
	await await_millis(100)
	assert_bool(session.farman_pending()).is_true()


func test_button_disabled_and_labelled_after_use() -> void:
	var ctx: Array = await _setup("pourya_vali")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(50)
	assert_str(button.text).is_equal(tr("FARMAN_READY"))
	(board.find_child("EndTurnButton", true, false) as Button).pressed.emit()
	await await_millis(2500)
	assert_bool(session.state.players[0].farman_used).is_true()
	assert_bool(button.disabled).is_true()
	assert_str(button.text).is_equal(tr("FARMAN_USED"))


func test_banner_text_for_events() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var e: GameEvent = GameEvent.make("farman", {"player": 0, "commander": "hirtashk", "target": 0})
	assert_str(FarmanBanner.text_for(e, db)).is_equal(tr("FARMAN_BANNER_FMT") % "هیرتاشک")
	var f: GameEvent = GameEvent.make("farman_fizzled", {"player": 0})
	assert_str(FarmanBanner.text_for(f, db)).is_equal(tr("FARMAN_FIZZLED"))


func test_description_keys_exist_for_all_commanders() -> void:
	for id: String in ["hirtashk", "gordafarid", "pourya_vali", "artemisia", "zal"]:
		var key: String = "FARMAN_DESC_" + id.to_upper()
		assert_str(tr(key)).is_not_equal(key)
