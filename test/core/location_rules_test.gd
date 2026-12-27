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
	assert_array(ctx.events.map(func(e: GameEvent) -> String: return e.type)).contains_exactly(["effect_blocked"])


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
	assert_int(_power(r.state, 0, 0, javidan.uid)).is_equal(7)
	assert_int(_power(r.state, 0, 1, sattar.uid)).is_equal(10)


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


func test_white_div_cave_weakens_myth_both_sides() -> void:
	var s: MatchState = _board(6, "white_div_cave")
	var myth: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	var foe_myth: CardInstance = TestFixture.to_hand(s, 1, "kaveh")
	var kings: CardInstance = TestFixture.to_hand(s, 1, "javidan")
	var p1: Array[PlayAction] = [PlayAction.make(kings.uid, 0), PlayAction.make(foe_myth.uid, 0)]
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(myth.uid, 0), p1)
	assert_int(_power(r.state, 0, 0, myth.uid)).is_equal(2)
	assert_int(_power(r.state, 0, 1, foe_myth.uid)).is_equal(0)
	assert_int(_power(r.state, 0, 1, kings.uid)).is_equal(3)


func test_chahkooh_nobody_gains_power() -> void:
	var s: MatchState = _board(3, "chahkooh")
	var card: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var away: CardInstance = TestFixture.to_board(s, 0, "rakhsh", 1)
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	AddPowerEffect.change(ctx, card, 3)
	AddPowerEffect.change(ctx, away, 3)
	assert_int(_power(s, 0, 0, card.uid)).is_equal(3)
	assert_int(_power(s, 1, 0, away.uid)).is_equal(6)


func test_lavan_cheap_cards_plus_one() -> void:
	var r: Array[int] = _both_sides("lavan", "chapar", "topchi")
	assert_array(r).is_equal([1, 0])


func test_gahar_heroes_plus_one() -> void:
	var r: Array[int] = _both_sides("gahar", "rakhsh", "javidan")
	assert_array(r).is_equal([1, 0])


func test_sahand_everyone_minus_one() -> void:
	var r: Array[int] = _both_sides("sahand", "rakhsh", "javidan")
	assert_array(r).is_equal([-1, -1])


func test_narin_castle_six_cost_cards_plus_three() -> void:
	var r: Array[int] = _both_sides("narin_castle", "rostam", "javidan")
	assert_array(r).is_equal([3, 0])


func test_shushtar_mills_every_turn_plus_one_for_all() -> void:
	var s: MatchState = _board(3, "shushtar_mills")
	var a: CardInstance = TestFixture.to_board(s, 0, "rakhsh", 0)
	var b: CardInstance = TestFixture.to_board(s, 1, "javidan", 0)
	var away: CardInstance = TestFixture.to_board(s, 0, "javidan", 1)
	var s1: MatchState = RulesEngine.resolve_turn(s, _none(), _none()).state
	assert_int(_power(s1, 0, 0, a.uid)).is_equal(4)
	assert_int(_power(s1, 0, 1, b.uid)).is_equal(4)
	assert_int(_power(s1, 1, 0, away.uid)).is_equal(3)


## تغییر قدرت دو کارت (یکی برای هر طرف) در این سنگر نسبت به قدرت پایه‌شان.
func _both_sides(here: String, mine: String, theirs: String) -> Array[int]:
	var s: MatchState = _board(3, here)
	var a: CardInstance = TestFixture.to_board(s, 0, mine, 0)
	var b: CardInstance = TestFixture.to_board(s, 1, theirs, 0)
	var s1: MatchState = RulesEngine.resolve_turn(s, _none(), _none()).state
	return [_power(s1, 0, 0, a.uid) - s.db.cards[mine].power, _power(s1, 0, 1, b.uid) - s.db.cards[theirs].power]


func test_story_only_location_needs_explicit_pool() -> void:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = ContentDb.new()
	cfg.db.load_all()
	assert_bool((cfg.db.locations["white_div_cave"] as LocationDef).story_only).is_true()
	assert_bool(RulesEngine._location_candidates(cfg).has("white_div_cave")).is_false()
	assert_int(RulesEngine._location_candidates(cfg).size()).is_equal(17)
	cfg.location_pool = ["white_div_cave", "damavand", "arg_bam"]
	assert_bool(RulesEngine._location_candidates(cfg).has("white_div_cave")).is_true()
	cfg.decks = [BotSim.DECK.duplicate(), BotSim.DECK.duplicate()]
	cfg.commanders = ["hirtashk", "hirtashk"]
	var s: MatchState = RulesEngine.new_match(cfg, 1)
	assert_object(s).is_not_null()
	var ids: Array[String] = []
	for l: LocationState in s.locations:
		ids.append(l.def_id)
	assert_bool(ids.has("white_div_cave")).is_true()
