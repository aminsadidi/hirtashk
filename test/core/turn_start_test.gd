extends GdUnitTestSuite


func test_begin_turn_1() -> void:
	var s0: MatchState = TestFixture.match_state(42)
	var r: TurnResult = RulesEngine.begin_turn(s0)
	assert_bool(r.ok()).is_true()
	var s: MatchState = r.state
	assert_int(s.turn).is_equal(1)
	assert_str(s.phase).is_equal(MatchState.PHASE_ACTION)
	assert_bool(s.locations[0].revealed).is_true()
	assert_bool(s.locations[1].revealed).is_false()
	for p: PlayerState in s.players:
		assert_int(p.hand.size()).is_equal(4)
		assert_int(p.deck.size()).is_equal(8)
		assert_int(p.farr).is_equal(1)
	var types: Array = []
	for e: GameEvent in r.events:
		types.append(e.type)
	assert_array(types).is_equal(["turn_started", "location_revealed", "card_drawn", "card_drawn"])
	# ورودی دست نخورده
	assert_int(s0.turn).is_equal(0)
	assert_int(s0.players[0].hand.size()).is_equal(3)


func test_reveal_schedule_and_farr() -> void:
	var s: MatchState = TestFixture.match_state(3)
	for t: int in range(1, 7):
		s = RulesEngine.begin_turn(s).state
		s.phase = MatchState.PHASE_RESOLVED
		assert_int(s.players[1].farr).is_equal(t)
		for i: int in 3:
			assert_bool(s.locations[i].revealed).is_equal(i < t)
	var r: TurnResult = RulesEngine.begin_turn(s)
	assert_str(r.error).is_equal("match_over")


func test_begin_twice_rejected() -> void:
	var s: MatchState = RulesEngine.begin_turn(TestFixture.match_state()).state
	var r: TurnResult = RulesEngine.begin_turn(s)
	assert_str(r.error).is_equal("wrong_phase")
	assert_object(r.state).is_same(s)


func test_full_hand_skips_draw() -> void:
	var s: MatchState = TestFixture.match_state()
	for i: int in 4:
		s.players[0].hand.append(s.players[0].deck.pop_front())
	assert_int(s.players[0].hand.size()).is_equal(7)
	var r: TurnResult = RulesEngine.begin_turn(s)
	assert_int(r.state.players[0].hand.size()).is_equal(7)
	assert_int(r.state.players[0].deck.size()).is_equal(5)
	assert_int(r.state.players[1].hand.size()).is_equal(4)
	assert_dict(r.events[2].to_dict()).is_equal({"type": "draw_skipped", "data": {"player": 0, "reason": "hand_full"}})


func test_empty_deck_skips_draw() -> void:
	var s: MatchState = TestFixture.match_state()
	s.players[1].graveyard.append_array(s.players[1].deck)
	s.players[1].deck.clear()
	var r: TurnResult = RulesEngine.begin_turn(s)
	assert_int(r.state.players[1].hand.size()).is_equal(3)
	assert_dict(r.events[3].to_dict()).is_equal({"type": "draw_skipped", "data": {"player": 1, "reason": "deck_empty"}})


func test_same_seed_same_turns() -> void:
	var a: MatchState = RulesEngine.begin_turn(TestFixture.match_state(9)).state
	var b: MatchState = RulesEngine.begin_turn(TestFixture.match_state(9)).state
	assert_dict(a.to_dict()).is_equal(b.to_dict())
