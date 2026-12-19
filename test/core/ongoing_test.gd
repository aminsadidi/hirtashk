extends GdUnitTestSuite
## کار ۰۵: اثرهای پایدار، پیوند، پیوند دوره و محاسبه‌ی دوباره‌ی قدرت.


func _play(uid: int, loc: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = [PlayAction.make(uid, loc)]
	return out


func _none() -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	return out


func _power(s: MatchState, loc: int, p: int, uid: int) -> int:
	return RulesEngine.find_in(s.locations[loc].cards[p], uid).power()


## کوروش هنوز در data نیست (کار ۰۹)؛ برای تست مستقیم به db اضافه می‌شود.
func _ensure_kourosh() -> void:
	var db: ContentDb = TestFixture.db()
	if db.cards.has("kourosh"):
		return
	db.cards["kourosh"] = CardDef.from_dict({
		"id": "kourosh", "name_fa": "کوروش", "kind": "hero", "rarity": "legendary", "era": "kings",
		"cost": 5, "power": 5,
		"abilities": [{"trigger": "ongoing", "effect": "add_power", "target": "cards_mine_this_location", "amount": 1}],
	})


func test_dariush_buffs_other_kings_cards() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "dariush", 0)
	var javidan: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var rakhsh: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	var p0: Array[PlayAction] = [PlayAction.make(javidan.uid, 0), PlayAction.make(rakhsh.uid, 0)]
	var r: TurnResult = RulesEngine.resolve_turn(s, p0, _none())
	assert_int(_power(r.state, 0, 0, javidan.uid)).is_equal(4)
	assert_int(_power(r.state, 0, 0, rakhsh.uid)).is_equal(3)
	assert_dict(r.events[r.events.size() - 2].data).is_equal({"uid": javidan.uid, "delta": 1, "power": 4})
	assert_str(r.events[r.events.size() - 1].type).is_equal("match_ended")


func test_rostam_blocks_enemy_gains_here() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "rostam", 0)
	TestFixture.to_board(s, 1, "dariush", 0)
	TestFixture.to_board(s, 1, "kaveh", 0)
	s.locations[0].next_card_buffs.append({"owner": 1, "amount": 2})
	var javidan: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _none(), _play(javidan.uid, 0))
	assert_int(_power(r.state, 0, 1, javidan.uid)).is_equal(3)
	assert_array(r.state.locations[0].next_card_buffs).is_empty()


func test_rostam_does_not_block_own_or_other_locations() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "rostam", 0)
	TestFixture.to_board(s, 1, "dariush", 1)
	var javidan: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _none(), _play(javidan.uid, 1))
	assert_int(_power(r.state, 1, 1, javidan.uid)).is_equal(4)


func test_esfandiyar_power_is_never_reduced() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var esf: CardInstance = TestFixture.to_board(s, 1, "esfandiyar", 0)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _none())
	assert_int(_power(r.state, 0, 1, esf.uid)).is_equal(6)
	for e: GameEvent in r.events:
		assert_str(e.type).is_not_equal("power_changed")


func test_rakhsh_bond_with_own_rostam_only_here() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "rostam", 1)
	TestFixture.to_board(s, 1, "rostam", 0)
	var here: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(here.uid, 1), _none())
	assert_int(_power(r.state, 1, 0, here.uid)).is_equal(6)
	var s2: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s2, 1, "rostam", 0)
	var there: CardInstance = TestFixture.to_hand(s2, 0, "rakhsh")
	var r2: TurnResult = RulesEngine.resolve_turn(s2, _play(there.uid, 0), _none())
	assert_int(_power(r2.state, 0, 0, there.uid)).is_equal(3)


func test_sattar_khan_only_when_alone() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	var sattar: CardInstance = TestFixture.to_hand(s, 0, "sattar_khan")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play(sattar.uid, 2), _none()).state
	assert_int(_power(s1, 2, 0, sattar.uid)).is_equal(6)
	s1.phase = MatchState.PHASE_ACTION
	var chapar: CardInstance = TestFixture.to_hand(s1, 0, "chapar")
	var r: TurnResult = RulesEngine.resolve_turn(s1, _play(chapar.uid, 2), _none())
	assert_int(_power(r.state, 2, 0, sattar.uid)).is_equal(2)
	var last: GameEvent = r.events[r.events.size() - 2]
	assert_dict(last.data).is_equal({"uid": sattar.uid, "delta": -4, "power": 2})


func test_kourosh_buffs_all_own_cards_here() -> void:
	_ensure_kourosh()
	var s: MatchState = TestFixture.plain_board(6)
	var kourosh: CardInstance = CardInstance.new()
	kourosh.uid = 99
	kourosh.def_id = "kourosh"
	kourosh.owner = 0
	kourosh.power_base = 5
	s.locations[0].cards[0].append(kourosh)
	var javidan: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(javidan.uid, 0), _none())
	assert_int(_power(r.state, 0, 0, javidan.uid)).is_equal(4)
	assert_int(_power(r.state, 0, 0, 99)).is_equal(6)


func test_era_bond_needs_three_cards_of_one_era() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "javidan", 0)
	TestFixture.to_board(s, 0, "parsi_archer", 0)
	TestFixture.to_board(s, 0, "chapar", 0)
	assert_int(RulesEngine.location_power(s, 0, 0)).is_equal(5)
	var shah: CardInstance = TestFixture.to_board(s, 0, "shah_abbas", 0)
	assert_int(RulesEngine.location_power(s, 0, 0)).is_equal(5 + shah.power_base + Ongoing.ERA_BOND_POWER)
	assert_int(RulesEngine.total_power(s, 0)).is_equal(5 + shah.power_base + Ongoing.ERA_BOND_POWER)


func test_power_ongoing_survives_round_trip() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	TestFixture.to_board(s, 0, "dariush", 0)
	var javidan: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play(javidan.uid, 0), _none()).state
	assert_dict(MatchState.from_dict(s1.to_dict()).to_dict()).is_equal(s1.to_dict())
