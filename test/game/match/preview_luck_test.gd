extends GdUnitTestSuite
## پیش‌بینی قدرت نباید نتیجه‌ی شانسی را لو بدهد، و فرمان به‌صف‌شده در آن حساب می‌شود.


func _session(card: String, commander: String = "hirtashk") -> MatchSession:
	var ids: Array = ContentDb.shared().cards.keys()
	ids.sort()
	ids.erase(card)
	var mine: Array[String] = [card]
	mine.append_array(ids.slice(0, MatchConfig.DECK_SIZE - 1))
	var theirs: Array[String] = []
	theirs.assign(ids.slice(12, 12 + MatchConfig.DECK_SIZE))
	var pool: Array[String] = ["tange_pars", "bisotun", "kavir_lut"]
	var s: MatchSession = MatchSession.start(3, mine, theirs, [commander, "hirtashk"] as Array[String], RandomBot.new(1), pool)
	for l: LocationState in s.state.locations:
		l.def_id = "tange_pars"
		l.revealed = true
	return s


func _put(s: MatchSession, owner: int, loc: int, uid: int, power: int) -> void:
	var c: CardInstance = CardInstance.new()
	c.uid = uid
	c.def_id = "elephant_rider"
	c.owner = owner
	c.power_base = power
	s.state.locations[loc].cards[owner].append(c)


func test_random_target_is_not_promised() -> void:
	var s: MatchSession = _session("topchi")
	var ps: PlayerState = s.state.players[0]
	var c: CardInstance = CardInstance.new()
	c.uid = 900
	c.def_id = "topchi"
	c.power_base = (ContentDb.shared().cards["topchi"] as CardDef).power
	ps.hand.append(c)
	ps.farr = 10
	_put(s, 1, 0, 901, 5)
	_put(s, 1, 2, 902, 7)
	s.pending = [PlayAction.make(900, 1)]
	var before: int = s.state.rng.state
	var pairs: Array = s.preview()
	assert_array(pairs[0]).is_equal([0, 5])
	assert_array(pairs[2]).is_equal([0, 7])
	assert_int(int(pairs[1][0])).is_equal(c.power_base)
	assert_int(s.state.rng.state).is_equal(before)


func test_a_single_possible_target_is_still_shown() -> void:
	var s: MatchSession = _session("topchi")
	var c: CardInstance = CardInstance.new()
	c.uid = 900
	c.def_id = "topchi"
	c.power_base = 1
	s.state.players[0].hand.append(c)
	s.state.players[0].farr = 10
	_put(s, 1, 0, 901, 5)
	s.pending = [PlayAction.make(900, 1)]
	assert_array(s.preview()[0]).is_equal([0, 3])


func test_startable_agrees_with_the_list_of_targets() -> void:
	for id: String in ContentDb.shared().commanders:
		var s: MatchSession = _session("topchi", id)
		assert_bool(s.farman_startable()).is_equal(s.can_farman() and (s.farman_target_kind().is_empty() or not s.farman_candidates().is_empty()))
		_put(s, 0, 0, 901, 5)
		_put(s, 1, 0, 902, 5)
		assert_bool(s.farman_startable()).is_equal(s.can_farman() and (s.farman_target_kind().is_empty() or not s.farman_candidates().is_empty()))
