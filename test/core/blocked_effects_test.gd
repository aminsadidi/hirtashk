extends GdUnitTestSuite
## اثرهایی که انجام نمی‌شوند دلیل دارند، و آنچه بازیکن می‌بیند با حساب موتور یکی است.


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


func _board(locations: Array[String]) -> MatchState:
	var s: MatchState = TestFixture.empty_board(5, locations)
	for p: PlayerState in s.players:
		p.farr = 20
	return s


func _go(s: MatchState, actions: Array[PlayAction]) -> TurnResult:
	return RulesEngine.resolve_turn(s, actions, [] as Array[PlayAction])


func _reasons(r: TurnResult) -> Array:
	return r.events.filter(func(e: GameEvent) -> bool: return e.type == "effect_blocked").map(func(e: GameEvent) -> String: return e.data["reason"])


func _fizzled(r: TurnResult) -> bool:
	return r.events.any(func(e: GameEvent) -> bool: return e.type == "farman_fizzled")


func test_shapur_says_why_a_card_stays() -> void:
	var s: MatchState = _board(["gilan_forest", "plain_a", "plain_b"])
	_put(s, 1, "topchi", 0)
	_put(s, 1, "topchi", 1)
	var shapur: CardInstance = _put(s, 0, "shapur")
	assert_array(_reasons(_go(s, [PlayAction.make(shapur.uid, 0)]))).contains_exactly(["locked"])
	for i: int in RulesEngine.MAX_HAND:
		_put(s, 1, "chapar")
	assert_array(_reasons(_go(s, [PlayAction.make(shapur.uid, 1)]))).contains_exactly(["hand_full"])


func test_nader_and_divband_say_locked_in_the_forest() -> void:
	for id: String in ["nader_shah", "divband"]:
		var s: MatchState = _board(["gilan_forest", "plain_a", "plain_b"])
		_put(s, 1, "chapar", 0)
		var card: CardInstance = _put(s, 0, id)
		assert_array(_reasons(_go(s, [PlayAction.make(card.uid, 0)]))).contains_exactly(["locked"])


func test_power_locks_say_why() -> void:
	var s: MatchState = _board(["arg_bam", "chahkooh", "plain_a"])
	_put(s, 1, "topchi", 0)
	_put(s, 0, "chapar", 1)
	var archer: CardInstance = _put(s, 0, "parsi_archer")
	var maryam: CardInstance = _put(s, 0, "bibi_maryam")
	assert_array(_reasons(_go(s, [PlayAction.make(archer.uid, 0), PlayAction.make(maryam.uid, 1)]))).contains_exactly(["no_loss", "no_gain"])


func test_a_protected_card_keeps_its_gain_when_the_place_takes_power() -> void:
	var s: MatchState = _board(["sahand", "chahkooh", "plain_a"])
	var esfandiyar: CardInstance = _put(s, 0, "esfandiyar", 0)
	_put(s, 0, "kourosh", 0)
	var r: TurnResult = _go(s, [])
	assert_int(RulesEngine.board_card(r.state, 0, esfandiyar.uid).power()).is_equal(esfandiyar.power_base + 1)


func test_yaqub_counts_the_era_bond_he_sees() -> void:
	var s: MatchState = _board(["plain_a", "plain_b", "plain_c"])
	for id: String in ["parsi_archer", "javidan", "elephant_rider"]:
		_put(s, 1, id, 0)
	_put(s, 0, "topchi", 0)
	_put(s, 0, "bagher_khan", 0)
	var yaqub: CardInstance = _put(s, 0, "yaqub_leys")
	var r: TurnResult = _go(s, [PlayAction.make(yaqub.uid, 0)])
	assert_int(RulesEngine.board_card(r.state, 0, yaqub.uid).power()).is_equal(yaqub.power_base + 3)


func test_artemisia_cannot_waste_her_order_on_the_forest() -> void:
	var s: MatchState = _board(["gilan_forest", "plain_a", "plain_b"])
	s.players[0].commander_id = "artemisia"
	var here: CardInstance = _put(s, 0, "topchi", 0)
	var free: CardInstance = _put(s, 0, "chapar", 1)
	assert_str(RulesEngine.validate_actions(s, 0, [PlayAction.make_farman(here.uid, 1)])).is_equal("location_locked")
	assert_str(RulesEngine.validate_actions(s, 0, [PlayAction.make_farman(free.uid, 0)])).is_equal("location_locked")
	assert_str(RulesEngine.validate_actions(s, 0, [PlayAction.make_farman(free.uid, 2)])).is_empty()


func test_an_order_fits_the_slot_the_architect_adds_this_turn() -> void:
	var s: MatchState = _board(["plain_a", "plain_b", "plain_c"])
	s.players[0].commander_id = "artemisia"
	for i: int in 3:
		_put(s, 0, "chapar", 0)
	var far: CardInstance = _put(s, 0, "topchi", 1)
	var architect: CardInstance = _put(s, 0, "persepolis_architect")
	var r: TurnResult = _go(s, [PlayAction.make(architect.uid, 0), PlayAction.make_farman(far.uid, 0)])
	assert_str(r.error).is_empty()
	assert_int(r.state.locations[0].cards[0].size()).is_equal(5)


func test_an_order_without_effect_fizzles_and_the_player_is_not_allowed_to_waste_it() -> void:
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	session.state = _board(["chahkooh", "plain_a", "plain_b"])
	var s: MatchState = session.state
	s.players[0].commander_id = "zal"
	_put(s, 0, "topchi", 1)
	assert_bool(_fizzled(_go(s, [PlayAction.make_farman(0, 0)]))).is_true()
	assert_bool(session.set_farman(0, 0)).is_false()
	_put(s, 0, "rakhsh", 1)
	assert_bool(_fizzled(_go(s, [PlayAction.make_farman(0, 0)]))).is_false()
	assert_bool(session.set_farman(0, 0)).is_true()
	session.clear_farman()
	s.players[0].commander_id = "hirtashk"
	var stuck: CardInstance = _put(s, 0, "chapar", 0)
	assert_array(session.farman_candidates()).has_size(2).not_contains([stuck.uid])
