extends GdUnitTestSuite
## کارت پنهان‌شده‌ی حریف (گردآفرید): نمای آنلاین "hidden" و حالت آفلاین؛ پشت کارت، بدون نشت قدرت، و بازسازی هنگام آشکار شدن.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_hidden_card_test_save.json"
const UID: int = 9001

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _board() -> Board:
	return scene_runner(BOARD).scene() as Board


func _state(turn: int) -> MatchState:
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	offline.state.turn = turn
	var ci: CardInstance = CardInstance.new()
	ci.uid = UID
	ci.def_id = "rostam"
	ci.owner = 1
	ci.power_base = 10
	ci.hidden_until = 2
	offline.state.locations[0].cards[1].append(ci)
	return offline.state


func _online(view: MatchState, mask: bool) -> OnlineSession:
	var d: Dictionary = OnlineHelper.view_of(view)
	if mask:
		for c: Dictionary in d["locations"][0]["cards"][1]:
			if int(c["hidden_until"]) >= int(d["turn"]):
				c["def_id"] = "hidden"
				c["power_base"] = 0
				c["power_mods"] = 0
				c["cost_mod"] = 0
				c["power_ongoing"] = 0
	var msg: Dictionary = {"t": "match_start", "match_id": "m1", "token": "tok", "view": d, "events": [], "deadline_ms": 40000}
	return OnlineSession.from_start(auto_free(OnlineClient.new()), msg)


func _card(board: Board) -> BoardCard:
	return board._renderer.cards.get(UID) as BoardCard


func _assert_back(card: BoardCard) -> void:
	assert_object(card).is_not_null()
	assert_bool(card.card_info.get("hidden", false)).is_true()
	assert_bool(card.card_info.has("def")).is_false()
	assert_str((card.find_child("NameLabel", true, false) as Label).text).is_empty()
	assert_str((card.find_child("PowerLabel", true, false) as Label).text).is_empty()
	assert_str((card.find_child("CostLabel", true, false) as Label).text).is_empty()


func test_online_masked_card_renders_as_back_without_error() -> void:
	var board: Board = _board()
	var session: OnlineSession = _online(_state(2), true)
	assert_str(session.state.locations[0].cards[1][0].def_id).is_equal("hidden")
	board.attach(session)
	await await_millis(100)
	_assert_back(_card(board))
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	card_zoom_does_not_open(_card(board))
	assert_str((board.locations[0] as LocationColumn).opponent_power.text).is_equal(Fa.digits(0)) # لوزی قدرت سنگر فقط عدد را نشان می‌دهد
	assert_int(session.preview().size()).is_equal(3)


func card_zoom_does_not_open(card: BoardCard) -> void:
	card._open_zoom()
	assert_bool(CardZoom.is_open(get_tree())).is_false()


func test_reveal_rebuilds_the_node_with_the_real_card() -> void:
	var board: Board = _board()
	board.attach(_online(_state(2), true))
	await await_millis(100)
	var back: BoardCard = _card(board)
	_assert_back(back)
	var revealed: OnlineSession = _online(_state(3), true) # hidden_until 2 < turn 3: سرور کارت واقعی می‌فرستد
	board.attach(revealed)
	await await_millis(100)
	var face: BoardCard = _card(board)
	assert_bool(face.card_info.get("hidden", false)).is_false()
	assert_str(face.card_info["name_fa"]).is_equal("رستم")
	assert_object(face.card_info.get("def")).is_not_null()
	assert_int(face.card_info["power"]).is_equal(10)


func test_incremental_refresh_rebuilds_when_def_id_changes() -> void:
	var board: Board = _board()
	var session: OnlineSession = _online(_state(2), true)
	board.attach(session)
	await await_millis(100)
	var ci: CardInstance = session.state.locations[0].cards[1][0]
	ci.def_id = "rostam"
	ci.power_base = 10
	ci.hidden_until = 0
	board.refresh()
	await await_millis(50)
	assert_str(_card(board).card_info["name_fa"]).is_equal("رستم")
	assert_bool(is_instance_valid(board._renderer.cards[UID])).is_true()


func test_offline_hidden_card_is_face_down_and_not_counted() -> void:
	var board: Board = _board()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	offline.state = _state(2)
	board.attach(offline)
	await await_millis(100)
	_assert_back(_card(board)) # state حاوی رستم واقعی است ولی بازیکن نباید ببیند
	assert_str((board.locations[0] as LocationColumn).opponent_power.text).is_equal(Fa.digits(0)) # لوزی قدرت سنگر فقط عدد را نشان می‌دهد
	assert_int((board.locations[0] as LocationColumn).opponent_side.get_total_power()).is_equal(0)
	assert_int(offline.preview()[0][1]).is_equal(0)


func test_offline_own_hidden_card_stays_visible_to_owner() -> void:
	var board: Board = _board()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	offline.state = _state(2)
	var ci: CardInstance = offline.state.locations[0].cards[1].pop_back()
	ci.owner = 0
	offline.state.locations[0].cards[0].append(ci)
	board.attach(offline)
	await await_millis(100)
	assert_str(_card(board).card_info["name_fa"]).is_equal("رستم")


func test_offline_card_is_revealed_when_hiding_expires() -> void:
	var board: Board = _board()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	offline.state = _state(2)
	board.attach(offline)
	await await_millis(100)
	_assert_back(_card(board))
	offline.state.turn = 3
	board.refresh()
	await await_millis(50)
	assert_str(_card(board).card_info["name_fa"]).is_equal("رستم")


func test_card_cost_tolerates_unknown_def() -> void:
	var s: MatchState = _state(2)
	var ci: CardInstance = CardInstance.new()
	ci.def_id = "hidden"
	assert_int(RulesEngine.card_cost(s, ci)).is_equal(0)


func test_online_opponent_hand_badge_uses_sent_count() -> void:
	var board: Board = _board()
	var session: OnlineSession = _online(_state(2), true)
	session.opponent_hand_count = 5
	session.state.players[1].hand.clear() # آنلاین دست حریف خالی می‌آید؛ فقط شمارش
	board.attach(session)
	await await_millis(100)
	assert_int((board.find_child("OpponentHand", true, false) as OpponentHandBadge).count).is_equal(5)
