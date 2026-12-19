extends GdUnitTestSuite


func _v(s: MatchState, p: int, actions: Array[PlayAction]) -> String:
	return RulesEngine.validate_actions(s, p, actions)


func test_valid_actions() -> void:
	var s: MatchState = TestFixture.empty_board(6)
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var b: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0), PlayAction.make(b.uid, 1)])).is_empty()
	assert_str(_v(s, 0, [])).is_empty()


func test_over_budget() -> void:
	var s: MatchState = TestFixture.empty_board(2)
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var b: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0), PlayAction.make(b.uid, 0)])).is_equal("over_budget")
	assert_str(_v(s, 0, [PlayAction.make(b.uid, 0)])).is_empty()


func test_card_not_in_hand() -> void:
	var s: MatchState = TestFixture.empty_board(6)
	var enemy: CardInstance = TestFixture.to_hand(s, 1, "kaveh")
	var deck_card: CardInstance = s.players[0].deck[0]
	assert_str(_v(s, 0, [PlayAction.make(enemy.uid, 0)])).is_equal("not_in_hand")
	assert_str(_v(s, 0, [PlayAction.make(deck_card.uid, 0)])).is_equal("not_in_hand")
	assert_str(_v(s, 0, [PlayAction.make(9999, 0)])).is_equal("not_in_hand")


func test_duplicate_and_bad_location() -> void:
	var s: MatchState = TestFixture.empty_board(6)
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0), PlayAction.make(a.uid, 1)])).is_equal("duplicate_card")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 3)])).is_equal("bad_location")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, -1)])).is_equal("bad_location")


func test_full_location_counts_board_and_same_turn_plays() -> void:
	var s: MatchState = TestFixture.empty_board(6)
	for id: String in ["rostam", "dariush", "topchi"]:
		TestFixture.to_board(s, 0, id, 0)
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var b: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0)])).is_empty()
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0), PlayAction.make(b.uid, 0)])).is_equal("location_full")
	# خانه‌ی اضافه جا باز می‌کند
	s.locations[0].extra_slots[0] = 1
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0), PlayAction.make(b.uid, 0)])).is_empty()
	# دشمن هنوز جا دارد
	var e: CardInstance = TestFixture.to_hand(s, 1, "kaveh")
	assert_str(_v(s, 1, [PlayAction.make(e.uid, 0)])).is_empty()


func test_tange_pars_has_three_slots() -> void:
	var s: MatchState = TestFixture.empty_board(6, ["tange_pars", "arg_bam", "bisotun"])
	for id: String in ["rostam", "dariush", "topchi"]:
		TestFixture.to_board(s, 0, id, 0)
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0)])).is_equal("location_full")


func test_hidden_location_play_allowed() -> void:
	var s: MatchState = TestFixture.empty_board(2)
	assert_bool(s.locations[2].revealed).is_false()
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 2)])).is_empty()


func test_kavir_lut_forbids_turn_4_and_5_only_when_revealed() -> void:
	var s: MatchState = TestFixture.empty_board(4, ["damavand", "arg_bam", "kavir_lut"])
	var a: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 2)])).is_equal("location_forbidden")
	s.turn = 5
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 2)])).is_equal("location_forbidden")
	s.turn = 6
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 2)])).is_empty()
	s.turn = 4
	s.locations[2].revealed = false
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 2)])).is_empty()


func test_wrong_phase() -> void:
	var s: MatchState = TestFixture.match_state()
	assert_str(_v(s, 0, [])).is_equal("wrong_phase")


func test_validation_does_not_change_state() -> void:
	var s: MatchState = TestFixture.empty_board(1)
	var a: CardInstance = TestFixture.to_hand(s, 0, "rostam")
	var snapshot: Dictionary = s.to_dict()
	assert_str(_v(s, 0, [PlayAction.make(a.uid, 0)])).is_equal("over_budget")
	assert_dict(s.to_dict()).is_equal(snapshot)
