extends GdUnitTestSuite
## آنچه بازیکن هنگام رو شدن کارت‌ها می‌بیند.

const BOARD: String = "res://scenes/board/board.tscn"


class FixedBot extends Bot:
	var actions: Array[PlayAction] = []

	func choose(_s: MatchState, _p: int) -> Array[PlayAction]:
		return actions


func _put(s: MatchState, p: int, id: String, loc: int = -1) -> CardInstance:
	var c: CardInstance = CardInstance.new()
	c.uid = s.next_uid
	s.next_uid += 1
	c.def_id = id
	c.owner = p
	c.power_base = (s.db.cards[id] as CardDef).power
	if loc < 0:
		s.players[p].hand.append(c)
	else:
		s.locations[loc].cards[p].append(c)
	return c


func test_an_enemy_card_sent_back_in_the_same_turn_is_still_seen_and_totals_do_not_give_it_away() -> void:
	var runner: GdUnitSceneRunner = scene_runner(BOARD)
	var board: Board = runner.scene() as Board
	var bot: FixedBot = FixedBot.new()
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"], bot)
	var s: MatchState = session.state
	for l: LocationState in s.locations:
		l.def_id = "tange_pars"
		l.revealed = true
	for p: int in 2:
		s.players[p].hand.clear()
		s.players[p].farr = 20
	_put(s, 1, "topchi", 0) # حریف جلوتر است و اول رو می‌کند
	var sohrab: CardInstance = _put(s, 1, "sohrab")
	var shapur: CardInstance = _put(s, 0, "shapur")
	bot.actions = [PlayAction.make(sohrab.uid, 1)]
	board.attach(session)
	await await_millis(100)
	assert_bool(session.play(shapur.uid, 1)).is_true()
	var events: Array[GameEvent] = session.end_turn()
	board._renderer.stage_opponent(session, events)
	board._renderer.live_totals()
	var side: LocationSide = (board.locations[1] as LocationColumn).opponent_side
	assert_int(side.get_card_count()).is_equal(1)
	assert_int(side.get_total_power()).is_equal(0)
	Engine.time_scale = 8.0
	await EventAnimator.play(board, board._renderer.cards, events, s.db, board._renderer)
	Engine.time_scale = 1.0
	assert_float((board._renderer.cards[sohrab.uid] as BoardCard).modulate.a).is_equal(0.0)
	board._render()
	assert_int(side.get_card_count()).is_equal(0)
