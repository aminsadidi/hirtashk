extends GdUnitTestSuite
## بازپخش نبرد: ضبط، نگه‌داشتن بهترین‌ها و پخش دوباره روی تخته.

const BOARD: String = "res://scenes/board/board.tscn"


func before_test() -> void:
	ReplayStore.path = "user://replay_test.dat"
	DirAccess.remove_absolute(ReplayStore.path)


func after_test() -> void:
	DirAccess.remove_absolute(ReplayStore.path)
	ReplayStore.path = "user://replays.dat"
	ReplaySession.next = {}
	ReplaySession.back_to = ""
	Engine.time_scale = 1.0


## یک نبرد کامل با حرکت‌های بات به جای بازیکن.
func _played(seed_value: int = 3) -> Array:
	var session: MatchSession = MatchSession.start(seed_value, BotSim.DECK, BotSim.DECK, ["hirtashk", "zal"])
	var tape: ReplayTape = ReplayTape.new()
	var states: Array = []
	while session.state.phase != MatchState.PHASE_ENDED:
		session.pending = GreedyBot.new().choose(session.state, 0)
		tape.before(session)
		tape.after(session.end_turn())
		states.append(session.state)
	return [tape.finish(session, "گردآفرید", "", 1000), states]


func test_recorded_match_plays_back_the_same_board_after_a_save() -> void:
	var made: Array = _played()
	ReplayStore.add(made[0])
	var replay: ReplaySession = ReplaySession.open(ReplayStore.all()[0])
	for s: MatchState in made[1]:
		assert_bool(replay.has_turn()).is_true()
		replay.show_moves()
		assert_array(replay.end_turn()).is_not_empty()
		assert_int(replay.state.turn).is_equal(s.turn)
		assert_int(replay.state.winner).is_equal(s.winner)
		assert_int(replay.deck_left()).is_equal(s.players[0].deck.size())
		assert_int(replay.opponent_hand_left()).is_equal(s.players[1].hand.size())
		for loc: int in 3:
			for p: int in 2:
				assert_int(RulesEngine.location_power(replay.state, loc, p)).is_equal(RulesEngine.location_power(s, loc, p))
	assert_bool(replay.has_turn()).is_false()


func test_the_opponents_hand_and_the_decks_are_not_stored() -> void:
	for f: Dictionary in _played()[0]["frames"]:
		assert_array(f["state"]["players"][1]["hand"]).is_empty()
		assert_array(f["state"]["players"][0]["deck"]).is_empty()


func test_store_keeps_recent_ones_and_the_biggest_wins() -> void:
	var one: Dictionary = _played()[0]
	for i: int in 12:
		var r: Dictionary = one.duplicate()
		r.merge({"at": i, "winner": 0, "reason": "retreat" if i == 0 else "total", "margin": 100 - i}, true)
		ReplayStore.add(r)
	var kept: Array = ReplayStore.all().map(func(r: Dictionary) -> int: return int(r["at"]))
	assert_array(kept).is_equal([11, 10, 9, 8, 7, 6, 3, 2, 1])
	assert_array(ReplayStore.best_of(ReplayStore.all()).map(func(r: Dictionary) -> int: return int(r["at"]))).is_equal([1, 2, 3])


func test_broken_file_and_unknown_cards_are_harmless() -> void:
	FileAccess.open(ReplayStore.path, FileAccess.WRITE).store_string("{x")
	assert_array(ReplayStore.all()).is_empty()
	var old: Dictionary = _played()[0].duplicate(true)
	old["final"]["locations"][0]["cards"][0] = [CardInstance.new().to_dict()]
	assert_object(ReplaySession.open(old)).is_null()


func test_board_plays_a_replay_locked_and_without_rewards() -> void:
	ReplaySession.next = _played()[0]
	ReplaySession.back_to = Board.MENU_SCENE
	var coins: int = PlayerData.load().player.collection.coins
	var battles: int = int(HeroBook.state(PlayerData.load().missions)["battles"])
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	await await_millis(150)
	Engine.time_scale = 12.0
	assert_bool(board.session is ReplaySession).is_true()
	assert_bool(board._interaction_open()).is_false()
	assert_str((runner.find_child("OpponentLabel") as Label).text).is_equal("گردآفرید")
	assert_bool((runner.find_child("ReplayExit") as Button).disabled).is_false()
	for i: int in 900: # زمان بازی، نه زمان واقعی
		if board.find_child("AskCard", true, false) != null:
			break
		await await_millis(100)
	assert_object(board.find_child("AskCard", true, false)).is_not_null()
	assert_object(board.find_child("ResultScreen", true, false)).is_null()
	assert_int(PlayerData.load().player.collection.coins).is_equal(coins)
	assert_int(int(HeroBook.state(PlayerData.load().missions)["battles"])).is_equal(battles)


func test_result_screen_offers_the_replay_and_keeps_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	board.attach(MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"]))
	await await_millis(100)
	Engine.time_scale = 8.0
	board._end_turn()
	for i: int in 100:
		await await_millis(50)
		if not board._busy:
			break
	board._on_retreat()
	await await_millis(200)
	assert_object(board.find_child("ReplayButton", true, false)).is_not_null()
	assert_array(ReplayStore.all()).has_size(1)
	assert_int(int(ReplayStore.all()[0]["winner"])).is_equal(1)
