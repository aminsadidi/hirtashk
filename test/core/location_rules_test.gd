extends GdUnitTestSuite
## کار ۰۶: یک تست برای هر سنگر. قانون فقط وقتی سنگر رو شده اثر دارد.


func _play(uid: int, loc: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = [PlayAction.make(uid, loc)]
	return out


func _none() -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	return out


func _board(turn: int, here: String) -> MatchState:
	var locs: Array[String] = [here, "tange_pars", "kavir_lut"]
	if here == "tange_pars":
		locs = [here, "damavand", "kavir_lut"]
	elif here == "kavir_lut":
		locs = [here, "damavand", "tange_pars"]
	return TestFixture.empty_board(turn, locs)


func _power(s: MatchState, loc: int, p: int, uid: int) -> int:
	return RulesEngine.find_in(s.locations[loc].cards[p], uid).power()


func test_damavand_myth_cards_plus_two() -> void:
	var s: MatchState = _board(3, "damavand")
	var myth: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	var kings: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(myth.uid, 0), _play(kings.uid, 0))
	assert_int(_power(r.state, 0, 0, myth.uid)).is_equal(5)
	assert_int(_power(r.state, 0, 1, kings.uid)).is_equal(3)
	s.locations[0].revealed = false
	var hidden: TurnResult = RulesEngine.resolve_turn(s, _play(myth.uid, 0), _none())
	assert_int(_power(hidden.state, 0, 0, myth.uid)).is_equal(3)


func test_takht_jamshid_first_card_each_side_plus_three() -> void:
	var s: MatchState = _board(3, "takht_jamshid")
	var a: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	var b: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var foe: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var p0: Array[PlayAction] = [PlayAction.make(a.uid, 0), PlayAction.make(b.uid, 0)]
	var s1: MatchState = RulesEngine.resolve_turn(s, p0, _play(foe.uid, 0)).state
	assert_int(_power(s1, 0, 0, a.uid)).is_equal(4)
	assert_int(_power(s1, 0, 0, b.uid)).is_equal(1)
	assert_int(_power(s1, 0, 1, foe.uid)).is_equal(6)
	s1.phase = MatchState.PHASE_ACTION
	var later: CardInstance = TestFixture.to_hand(s1, 1, "parsi_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s1, _none(), _play(later.uid, 0))
	assert_int(_power(r.state, 0, 1, later.uid)).is_equal(1)


func test_gilan_forest_cards_cannot_be_destroyed() -> void:
	var s: MatchState = _board(3, "gilan_forest")
	var foe: CardInstance = TestFixture.to_board(s, 1, "rakhsh", 0)
	var src: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	ctx.source = src
	ctx.location = 0
	DestroyEffect.apply(ctx, {"effect": "destroy", "target": "enemy_cards_this_location"})
	assert_bool(s.locations[0].cards[1].has(foe)).is_true()
	assert_array(ctx.events).is_empty()


func test_tange_pars_only_three_slots() -> void:
	var s: MatchState = _board(6, "tange_pars")
	TestFixture.to_board(s, 0, "rakhsh", 0)
	TestFixture.to_board(s, 0, "javidan", 0)
	TestFixture.to_board(s, 0, "chapar", 0)
	var extra: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	assert_str(RulesEngine.validate_actions(s, 0, _play(extra.uid, 0))).is_equal("location_full")


func test_bisotun_counts_ongoing_twice() -> void:
	var s: MatchState = TestFixture.empty_board(6, ["bisotun", "damavand", "tange_pars"])
	TestFixture.to_board(s, 0, "dariush", 0)
	var javidan: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var sattar: CardInstance = TestFixture.to_hand(s, 1, "sattar_khan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(javidan.uid, 0), _play(sattar.uid, 0))
	assert_int(_power(r.state, 0, 0, javidan.uid)).is_equal(5)
	assert_int(_power(r.state, 0, 1, sattar.uid)).is_equal(11)


func test_kavir_lut_no_plays_on_turns_4_and_5() -> void:
	var s: MatchState = _board(4, "kavir_lut")
	var c: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	assert_str(RulesEngine.validate_actions(s, 0, _play(c.uid, 0))).is_equal("location_forbidden")
	s.turn = 6
	assert_str(RulesEngine.validate_actions(s, 0, _play(c.uid, 0))).is_empty()


func test_persian_gulf_one_cost_cards_grow_each_turn() -> void:
	var s: MatchState = _board(3, "persian_gulf")
	var mine: CardInstance = TestFixture.to_board(s, 0, "chapar", 0)
	var big: CardInstance = TestFixture.to_board(s, 0, "rakhsh", 0)
	var theirs: CardInstance = TestFixture.to_hand(s, 1, "chapar")
	var r: TurnResult = RulesEngine.resolve_turn(s, _none(), _play(theirs.uid, 0))
	assert_int(_power(r.state, 0, 0, mine.uid)).is_equal(2)
	assert_int(_power(r.state, 0, 0, big.uid)).is_equal(3)
	assert_int(_power(r.state, 0, 1, theirs.uid)).is_equal(2)
	var r2: TurnResult = RulesEngine.resolve_turn(_again(r.state), _none(), _none())
	assert_int(_power(r2.state, 0, 0, mine.uid)).is_equal(3)


func test_arg_bam_power_is_not_reduced_here() -> void:
	var s: MatchState = _board(3, "arg_bam")
	var foe: CardInstance = TestFixture.to_board(s, 1, "rakhsh", 0)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _none())
	assert_int(_power(r.state, 0, 1, foe.uid)).is_equal(3)


func _again(s: MatchState) -> MatchState:
	s.phase = MatchState.PHASE_ACTION
	return s
