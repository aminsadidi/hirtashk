extends GdUnitTestSuite
## کار ۰۴: resolve_turn، ترتیب رو شدن و فهرست رویدادها.


func _play(uid: int, loc: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = [PlayAction.make(uid, loc)]
	return out


func _types(r: TurnResult) -> Array:
	var out: Array = []
	for e: GameEvent in r.events:
		out.append(e.type)
	return out


func _revealed_uids(r: TurnResult) -> Array:
	var out: Array = []
	for e: GameEvent in r.events:
		if e.type == "card_revealed":
			out.append(e.data["uid"])
	return out


func test_leader_reveals_first() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	TestFixture.to_board(s, 1, "rostam", 2)
	var a: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var b: CardInstance = TestFixture.to_hand(s, 1, "rakhsh")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(a.uid, 0), _play(b.uid, 0))
	assert_bool(r.ok()).is_true()
	assert_int(r.events[0].data["first"]).is_equal(1)
	assert_array(_revealed_uids(r)).is_equal([b.uid, a.uid])


func test_tie_is_broken_by_rng() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var expected: int = Pcg32.from_dict(s.rng.to_dict()).range_int(0, 1)
	var a: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var b: CardInstance = TestFixture.to_hand(s, 1, "rakhsh")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(a.uid, 0), _play(b.uid, 1))
	assert_int(r.events[0].data["first"]).is_equal(expected)


func test_no_rng_used_without_tie() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	TestFixture.to_board(s, 0, "javidan", 0)
	var snapshot: Dictionary = s.rng.to_dict()
	var empty: Array[PlayAction] = []
	var r: TurnResult = RulesEngine.resolve_turn(s, empty, empty)
	assert_dict(r.state.rng.to_dict()).is_equal(snapshot)


func test_each_player_reveals_in_play_order() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "rostam", 2)
	var a1: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var a2: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var b1: CardInstance = TestFixture.to_hand(s, 1, "sattar_khan")
	var b2: CardInstance = TestFixture.to_hand(s, 1, "chapar")
	var p0: Array[PlayAction] = [PlayAction.make(a2.uid, 1), PlayAction.make(a1.uid, 0)]
	var p1: Array[PlayAction] = [PlayAction.make(b2.uid, 2), PlayAction.make(b1.uid, 1)]
	var r: TurnResult = RulesEngine.resolve_turn(s, p0, p1)
	assert_array(_revealed_uids(r)).is_equal([a2.uid, a1.uid, b2.uid, b1.uid])
	assert_int(r.state.locations[1].cards[0][0].uid).is_equal(a2.uid)
	assert_bool(r.state.players[0].hand.has(a1)).is_false()


func test_event_sequence() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var enemy: CardInstance = TestFixture.to_board(s, 1, "rostam", 0)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var chapar: CardInstance = TestFixture.to_hand(s, 1, "chapar")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _play(chapar.uid, 1))
	# حریف (۱۰ قدرت) جلوست پس اول رو می‌کند: چاپار یک کارت می‌کشد، بعد کماندار رستم را −۱ می‌کند.
	assert_array(_types(r)).is_equal(
		["reveal_order", "card_revealed", "card_drawn", "card_revealed", "power_changed"])
	assert_dict(r.events[4].data).is_equal({"uid": enemy.uid, "delta": -1, "power": 9})
	assert_str(r.state.phase).is_equal(MatchState.PHASE_RESOLVED)


func test_unrevealed_cards_are_not_targets() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	TestFixture.to_board(s, 0, "rostam", 2)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var foe: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _play(foe.uid, 0))
	assert_array(_types(r)).not_contains(["power_changed"])
	assert_int(r.state.locations[0].cards[1][0].power()).is_equal(3)


func test_invalid_actions_change_nothing() -> void:
	var s: MatchState = TestFixture.plain_board(1)
	var rostam: CardInstance = TestFixture.to_hand(s, 1, "rostam")
	var snapshot: Dictionary = s.to_dict()
	var empty: Array[PlayAction] = []
	var r: TurnResult = RulesEngine.resolve_turn(s, empty, _play(rostam.uid, 0))
	assert_str(r.error).is_equal("over_budget")
	assert_int(r.error_player).is_equal(1)
	assert_dict(s.to_dict()).is_equal(snapshot)


func test_input_state_is_not_modified() -> void:
	var s: MatchState = TestFixture.plain_board(1)
	var chapar: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	var snapshot: Dictionary = s.to_dict()
	var empty: Array[PlayAction] = []
	RulesEngine.resolve_turn(s, _play(chapar.uid, 0), empty)
	assert_dict(s.to_dict()).is_equal(snapshot)


func test_same_seed_and_actions_give_same_result() -> void:
	var results: Array = []
	for i: int in 2:
		var s: MatchState = TestFixture.plain_board(4)
		TestFixture.to_board(s, 1, "javidan", 1)
		TestFixture.to_board(s, 1, "dariush", 0)
		var topchi: CardInstance = TestFixture.to_hand(s, 0, "topchi")
		var empty: Array[PlayAction] = []
		var r: TurnResult = RulesEngine.resolve_turn(s, _play(topchi.uid, 0), empty)
		results.append([r.state.to_dict(), GameEvent.list_to_dicts(r.events)])
	assert_array(results[0]).is_equal(results[1])
