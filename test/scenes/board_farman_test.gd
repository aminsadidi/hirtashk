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


func test_button_disabled_and_labelled_after_use() -> void:
	var ctx: Array = await _setup("pourya_vali")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(50)
	assert_bool(session.farman_pending()).is_false() # زمین خالی: فرمان هدر نمی‌رود و دلیلش دیده می‌شود
	assert_str(((board.find_children("*", "FarmanUi", true, false)[0] as FarmanUi)._hint_label).text).contains(tr("FARMAN_NOTHING"))
	_play_first(board, session)
	button.pressed.emit()
	await await_millis(50)
	assert_str(button.text).is_equal(tr("FARMAN_READY"))
	(board.find_child("EndTurnButton", true, false) as Button).pressed.emit()
	await await_millis(4500)
	assert_bool(session.state.players[0].farman_used).is_true()
	assert_bool(button.disabled).is_true()
	assert_str(button.text).is_equal(tr("FARMAN_USED"))


func test_banner_text_for_events() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var e: GameEvent = GameEvent.make("farman", {"player": 0, "commander": "hirtashk", "target": 0})
	assert_str(FarmanBanner.text_for(e, db)).is_equal(tr("FARMAN_BANNER_FMT") % "هیرتاشک")
	assert_str(FarmanBanner.note_for(e, db)).is_empty()
	# فرمان حریف می‌گوید چه کرد؛ وگرنه کارتی که می‌رود انگار خودش رفته است
	for id: String in db.commanders:
		var theirs: GameEvent = GameEvent.make("farman", {"player": 1, "commander": id, "target": 0})
		assert_str(FarmanBanner.text_for(theirs, db)).contains((db.commanders[id] as CommanderDef).name_fa)
		assert_str(FarmanBanner.note_for(theirs, db)).is_not_empty().not_contains("FARMAN_DID")
	var f: GameEvent = GameEvent.make("farman_fizzled", {"player": 0})
	assert_str(FarmanBanner.text_for(f, db)).is_equal(tr("FARMAN_FIZZLED"))


func test_description_keys_exist_for_all_commanders() -> void:
	for id: String in ["hirtashk", "gordafarid", "pourya_vali", "artemisia", "zal"]:
		var key: String = "FARMAN_DESC_" + id.to_upper()
		assert_str(tr(key)).is_not_equal(key)


func test_targeting_hint_explains_the_farman_and_queued_note_follows() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	_play_first(board, ctx[2])
	await await_millis(100)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	var ui: FarmanUi = board.get_node_or_null("FarmanUi") as FarmanUi
	if ui == null:
		ui = board.find_children("*", "FarmanUi", true, false)[0] as FarmanUi
	button.pressed.emit()
	await await_millis(50)
	var hint: Label = ui._hint_label
	assert_str(hint.text).contains(tr("FARMAN_DESC_HIRTASHK")).contains(tr("FARMAN_HINT_CARD"))
	_overlays(board)[0].pressed.emit()
	await await_millis(50)
	assert_str(hint.text).contains(tr("FARMAN_QUEUED_HINT"))


## گزارش گوشی: در زبان فارسی قاب‌های طلایی آینه می‌شدند و بیرون از صفحه می‌افتادند. قاب باید روی خود کارت باشد و لمس واقعی کار کند.
func test_glow_sits_on_the_card_in_persian_and_a_real_tap_picks_it() -> void:
	var old_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("fa")
	var ctx: Array = await _setup("hirtashk")
	var runner: GdUnitSceneRunner = ctx[0]
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	var uid: int = _play_first(board, session)
	await await_millis(800)
	(board.find_child("FarmanButton", true, false) as FarmanBar).pressed.emit()
	await await_millis(50)
	var card: Rect2 = (board._renderer.cards[uid] as BoardCard).get_global_rect()
	var glow: Rect2 = _overlays(board)[0].get_global_rect()
	assert_vector(glow.position).is_equal_approx(card.position, Vector2(2, 2))
	assert_vector(glow.size).is_equal_approx(card.size, Vector2(2, 2))
	runner.set_mouse_position(card.get_center())
	await await_millis(50)
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	await await_millis(150)
	TranslationServer.set_locale(old_locale)
	assert_bool(session.farman_pending()).is_true()


func test_location_glow_sits_on_the_location_in_persian() -> void:
	var old_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("fa")
	var ctx: Array = await _setup("artemisia")
	var board: Board = ctx[1]
	var session: MatchSession = ctx[2]
	_play_first(board, session)
	await await_millis(800)
	(board.find_child("FarmanButton", true, false) as FarmanBar).pressed.emit()
	await await_millis(50)
	_overlays(board)[0].pressed.emit()
	await await_millis(100)
	TranslationServer.set_locale(old_locale)
	var rects: Array[Vector2] = []
	for i: int in session.farman_locations(session.pending[0].card_uid):
		rects.append((board.locations[i] as Control).get_global_rect().position)
	assert_int(rects.size()).is_greater(0)
	for b: Button in _overlays(board):
		assert_bool(rects.any(func(r: Vector2) -> bool: return r.distance_to(b.global_position) < 2.0)).is_true()


## توضیح فرمان باید کامل داخل صفحه و بالای دکمه‌ها باشد (پیش‌تر از پایین صفحه بیرون می‌زد).
func test_hint_is_fully_on_screen_above_the_button() -> void:
	var ctx: Array = await _setup("hirtashk")
	var board: Board = ctx[1]
	_play_first(board, ctx[2])
	await await_millis(300)
	var button: FarmanBar = board.find_child("FarmanButton", true, false) as FarmanBar
	button.pressed.emit()
	await await_millis(100)
	var hint: Rect2 = board._farman._hint.get_global_rect()
	assert_bool(board._farman._hint.visible).is_true()
	assert_bool(board.get_viewport_rect().encloses(hint)).is_true()
	assert_float(hint.size.y).is_less(260.0) # کادر به اندازه‌ی متن
	assert_float(hint.end.y).is_less_equal(button.get_global_rect().position.y)
	assert_str(TranslationServer.get_locale()).is_equal("fa") # تست‌ها هم با زبان واقعی بازیکن
