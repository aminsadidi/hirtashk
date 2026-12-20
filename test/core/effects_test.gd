extends GdUnitTestSuite
## کار ۰۴: هر اثر on_reveal جداگانه.


func _play(uid: int, loc: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = [PlayAction.make(uid, loc)]
	return out


func _none() -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	return out


func _ctx(s: MatchState, source: CardInstance, player: int, loc: int) -> EffectContext:
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	ctx.source = source
	ctx.owner = player
	ctx.location = loc
	return ctx


func test_kaveh_buffs_next_own_card_same_turn() -> void:
	var s: MatchState = TestFixture.plain_board(6)
	var kaveh: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var rakhsh: CardInstance = TestFixture.to_hand(s, 0, "rakhsh")
	var p0: Array[PlayAction] = [PlayAction.make(kaveh.uid, 0), PlayAction.make(rakhsh.uid, 0)]
	var r: TurnResult = RulesEngine.resolve_turn(s, p0, _none())
	var cards: Array[CardInstance] = r.state.locations[0].cards[0]
	assert_int(cards[0].power()).is_equal(1)
	assert_int(cards[1].power()).is_equal(5)
	assert_array(r.state.locations[0].next_card_buffs).is_empty()


func test_kaveh_buff_waits_for_next_turn_and_ignores_enemy() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var kaveh: CardInstance = TestFixture.to_hand(s, 0, "kaveh")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play(kaveh.uid, 0), _none()).state
	assert_int(s1.locations[0].next_card_buffs.size()).is_equal(1)
	var s2: MatchState = RulesEngine.begin_turn(s1).state
	var foe: CardInstance = TestFixture.to_hand(s2, 1, "chapar")
	var mine: CardInstance = TestFixture.to_hand(s2, 0, "rakhsh")
	var r: TurnResult = RulesEngine.resolve_turn(s2, _play(mine.uid, 1), _play(foe.uid, 0))
	assert_int(r.state.locations[0].cards[1][0].power()).is_equal(1)
	assert_int(r.state.locations[1].cards[0][0].power()).is_equal(3)
	assert_int(r.state.locations[0].next_card_buffs.size()).is_equal(1)


func test_parsi_archer_hits_one_enemy_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var foe: CardInstance = TestFixture.to_board(s, 1, "rakhsh", 0)
	var far: CardInstance = TestFixture.to_board(s, 1, "javidan", 1)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _none())
	assert_int(RulesEngine.find_in(r.state.locations[0].cards[1], foe.uid).power()).is_equal(2)
	assert_int(RulesEngine.find_in(r.state.locations[1].cards[1], far.uid).power()).is_equal(3)


func test_random_target_without_candidates_uses_no_rng() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	TestFixture.to_board(s, 1, "rostam", 2)
	var archer: CardInstance = TestFixture.to_hand(s, 0, "parsi_archer")
	var snapshot: Dictionary = s.rng.to_dict()
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(archer.uid, 0), _none())
	assert_dict(r.state.rng.to_dict()).is_equal(snapshot)


func test_topchi_hits_adjacent_location_only() -> void:
	var s: MatchState = TestFixture.plain_board(4)
	var same: CardInstance = TestFixture.to_board(s, 1, "rakhsh", 0)
	var next: CardInstance = TestFixture.to_board(s, 1, "javidan", 1)
	var topchi: CardInstance = TestFixture.to_hand(s, 0, "topchi")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(topchi.uid, 0), _none())
	assert_int(RulesEngine.find_in(r.state.locations[0].cards[1], same.uid).power()).is_equal(3)
	assert_int(RulesEngine.find_in(r.state.locations[1].cards[1], next.uid).power()).is_equal(1)


func test_draw_and_full_hand() -> void:
	var s: MatchState = TestFixture.plain_board(1)
	var chapar: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play(chapar.uid, 0), _none())
	assert_int(r.state.players[0].hand.size()).is_equal(1)
	var full: MatchState = TestFixture.plain_board(1)
	var c2: CardInstance = TestFixture.to_hand(full, 0, "chapar")
	for id: String in ["rakhsh", "javidan", "rostam", "dariush", "topchi", "kaveh", "esfandiyar"]:
		TestFixture.to_hand(full, 0, id)
	var r2: TurnResult = RulesEngine.resolve_turn(full, _play(c2.uid, 0), _none())
	assert_int(r2.state.players[0].hand.size()).is_equal(7)
	assert_str(r2.events[r2.events.size() - 1].type).is_equal("draw_skipped")


func test_amir_kabir_adds_farr_next_turn() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var amir: CardInstance = TestFixture.to_hand(s, 0, "amir_kabir")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play(amir.uid, 0), _none()).state
	assert_int(s1.players[0].farr_next).is_equal(1)
	var s2: MatchState = RulesEngine.begin_turn(s1).state
	assert_int(s2.players[0].farr).is_equal(5)
	assert_int(s2.players[1].farr).is_equal(4)
	assert_int(s2.players[0].farr_next).is_equal(0)


func test_destroy_moves_card_to_graveyard() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var foe: CardInstance = TestFixture.to_board(s, 1, "rakhsh", 0)
	foe.power_mods = 2
	var src: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var ctx: EffectContext = _ctx(s, src, 0, 0)
	assert_bool(EffectRegistry.apply(ctx, {"effect": "destroy", "target": "enemy_cards_this_location"})).is_true()
	assert_array(s.locations[0].cards[1]).is_empty()
	assert_int(s.players[1].graveyard.size()).is_equal(1)
	assert_int(s.players[1].graveyard[0].power_mods).is_equal(0)
	assert_dict(ctx.events[0].data).is_equal({"player": 1, "uid": foe.uid, "location": 0})


func test_cost_mod_lowers_cost_in_hand_but_not_below_zero() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var rostam: CardInstance = TestFixture.to_hand(s, 0, "rostam")
	var chapar: CardInstance = TestFixture.to_hand(s, 0, "chapar")
	var src: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var ab: Dictionary = {"effect": "cost_mod", "target": "cards_in_hand_mine", "amount": -3, "condition": {"card_id": "rostam"}}
	EffectRegistry.apply(_ctx(s, src, 0, 0), ab)
	assert_int(RulesEngine.card_cost(s, rostam)).is_equal(3)
	assert_int(RulesEngine.card_cost(s, chapar)).is_equal(1)
	assert_str(RulesEngine.validate_actions(s, 0, _play(rostam.uid, 1))).is_empty()
	ab["condition"] = {"card_id": "chapar"}
	EffectRegistry.apply(_ctx(s, src, 0, 0), ab)
	assert_int(RulesEngine.card_cost(s, chapar)).is_equal(0)


func test_unknown_effect_is_ignored() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var src: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	assert_bool(EffectRegistry.apply(_ctx(s, src, 0, 0), {"effect": "no_such_effect", "target": "self"})).is_false()


func test_add_farr_never_goes_negative() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var ctx: EffectContext = _ctx(s, null, 0, 0)
	AddFarrEffect.apply(ctx, {"type": "add_farr", "amount": -5})
	assert_int(s.players[0].farr).is_equal(0)
	AddFarrEffect.apply(ctx, {"type": "add_farr", "amount": -3, "delay_turns": 1})
	assert_int(s.players[0].farr_next).is_equal(0)
	AddFarrEffect.apply(ctx, {"type": "add_farr", "amount": 2})
	assert_int(s.players[0].farr).is_equal(2)
