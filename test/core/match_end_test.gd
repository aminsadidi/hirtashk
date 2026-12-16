extends GdUnitTestSuite
## کار ۰۷: پایان مسابقه، رجز (گرو) و عقب‌نشینی.


func _none() -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	return out


## زمین نوبت ۶ با کارت‌های داده‌شده؛ هر عضو [player, def_id, loc]. resolve بدون حرکت، پس مسابقه تمام می‌شود.
func _final(cards: Array) -> TurnResult:
	var s: MatchState = TestFixture.plain_board(6)
	for c: Array in cards:
		TestFixture.to_board(s, c[0], c[1], c[2])
	return RulesEngine.resolve_turn(s, _none(), _none())


func test_more_locations_wins() -> void:
	var r: TurnResult = _final([[0, "rostam", 0], [0, "kaveh", 1], [1, "dariush", 2]])
	assert_int(r.state.winner).is_equal(0)
	assert_str(r.state.end_reason).is_equal("locations")
	assert_str(r.state.phase).is_equal(MatchState.PHASE_ENDED)
	var last: GameEvent = r.events[r.events.size() - 1]
	assert_dict(last.data).is_equal({"winner": 0, "reason": "locations", "stake": 1})


func test_tied_location_counts_for_nobody() -> void:
	# سنگر ۰ مساوی، سنگر ۱ مال بازیکن ۱، سنگر ۲ خالی: ۰ به ۱.
	var r: TurnResult = _final([[0, "rakhsh", 0], [1, "javidan", 0], [1, "chapar", 1]])
	assert_int(r.state.winner).is_equal(1)
	assert_str(r.state.end_reason).is_equal("locations")


func test_equal_locations_then_total_power() -> void:
	var r: TurnResult = _final([[0, "rostam", 0], [1, "kaveh", 1]])
	assert_int(r.state.winner).is_equal(0)
	assert_str(r.state.end_reason).is_equal("total")


func test_everything_equal_is_draw() -> void:
	var r: TurnResult = _final([[0, "rakhsh", 0], [1, "javidan", 0]])
	assert_int(r.state.winner).is_equal(MatchState.DRAW)
	assert_str(r.state.end_reason).is_equal("draw")


func test_match_is_not_over_before_turn_6() -> void:
	var s: MatchState = TestFixture.plain_board(5)
	TestFixture.to_board(s, 0, "rostam", 0)
	var r: TurnResult = RulesEngine.resolve_turn(s, _none(), _none())
	assert_int(r.state.winner).is_equal(-1)
	assert_str(r.state.phase).is_equal(MatchState.PHASE_RESOLVED)


func test_stake_doubles_1_2_4_8_and_last_turn_auto() -> void:
	var s: MatchState = TestFixture.match_state(5)
	var stakes: Array = []
	for t: int in range(1, 7):
		s = RulesEngine.begin_turn(s).state
		stakes.append(s.stake)
		if t <= 3:
			s = RulesEngine.rajaz(s, t % 2).state
		s = RulesEngine.resolve_turn(s, _none(), _none()).state
	assert_array(stakes).is_equal([1, 2, 4, 8, 8, 16])
	assert_int(s.winner).is_not_equal(-1)


func test_both_players_rajaz_same_turn() -> void:
	var s: MatchState = RulesEngine.begin_turn(TestFixture.match_state(5)).state
	s = RulesEngine.rajaz(s, 0).state
	var r: TurnResult = RulesEngine.rajaz(s, 1)
	assert_int(r.events[0].data["stake_next"]).is_equal(4)
	s = RulesEngine.resolve_turn(r.state, _none(), _none()).state
	assert_int(RulesEngine.begin_turn(s).state.stake).is_equal(4)


func test_rajaz_limits() -> void:
	var s: MatchState = RulesEngine.begin_turn(TestFixture.match_state(5)).state
	var once: MatchState = RulesEngine.rajaz(s, 0).state
	assert_str(RulesEngine.rajaz(once, 0).error).is_equal("rajaz_used")
	assert_int(s.stake_doubles).is_equal(0)
	var resolved: MatchState = RulesEngine.resolve_turn(s, _none(), _none()).state
	assert_str(RulesEngine.rajaz(resolved, 0).error).is_equal("wrong_phase")
	var last: MatchState = TestFixture.plain_board(6)
	assert_str(RulesEngine.rajaz(last, 1).error).is_equal("last_turn")


func test_retreat_pays_current_stake() -> void:
	var s: MatchState = RulesEngine.begin_turn(TestFixture.match_state(5)).state
	s = RulesEngine.rajaz(s, 0).state
	s = RulesEngine.resolve_turn(s, _none(), _none()).state
	s = RulesEngine.begin_turn(s).state
	s = RulesEngine.rajaz(s, 1).state
	var r: TurnResult = RulesEngine.retreat(s, 0)
	assert_int(r.state.winner).is_equal(1)
	assert_str(r.state.end_reason).is_equal("retreat")
	assert_dict(r.events[0].data).is_equal({"winner": 1, "reason": "retreat", "stake": 2})
	assert_str(RulesEngine.begin_turn(r.state).error).is_equal("match_over")
	assert_str(RulesEngine.retreat(r.state, 1).error).is_equal("match_over")


func test_round_trip_keeps_stake_and_result() -> void:
	var r: TurnResult = _final([[0, "rostam", 0]])
	assert_dict(MatchState.from_dict(r.state.to_dict()).to_dict()).is_equal(r.state.to_dict())
