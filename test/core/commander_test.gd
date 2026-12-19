extends GdUnitTestSuite
## کار ۰۸: یک تست برای هر فرمانده + فرمان دوم رد می‌شود.


func _board(commander: String, turn: int = 3) -> MatchState:
	var s: MatchState = TestFixture.plain_board(turn)
	s.players[0].commander_id = commander
	return s


func _acts(items: Array) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	out.assign(items)
	return out


func _none() -> Array[PlayAction]:
	return _acts([])


func test_hirtashk_chosen_card_plus_two() -> void:
	var s: MatchState = _board("hirtashk")
	var c: CardInstance = TestFixture.to_hand(s, 0, "javidan")
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make(c.uid, 1), PlayAction.make_farman(c.uid)]), _none())
	assert_str(r.error).is_empty()
	assert_int(RulesEngine.board_card(r.state, 0, c.uid).power()).is_equal(5)
	assert_bool(r.state.players[0].farman_used).is_true()


func test_gordafarid_hides_enemy_card_for_two_turns() -> void:
	var s: MatchState = _board("gordafarid")
	var foe: CardInstance = TestFixture.to_board(s, 1, "javidan", 0)
	assert_int(RulesEngine.location_power(s, 0, 1)).is_equal(3)
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make_farman(foe.uid)]), _none())
	assert_str(r.error).is_empty()
	assert_int(RulesEngine.location_power(r.state, 0, 1)).is_equal(0)
	var s4: MatchState = RulesEngine.begin_turn(r.state).state
	assert_int(RulesEngine.location_power(s4, 0, 1)).is_equal(0)
	var s5: MatchState = RulesEngine.begin_turn(RulesEngine.resolve_turn(s4, _none(), _none()).state).state
	assert_int(RulesEngine.location_power(s5, 0, 1)).is_equal(0)
	var s6: MatchState = RulesEngine.begin_turn(RulesEngine.resolve_turn(s5, _none(), _none()).state).state
	assert_int(RulesEngine.location_power(s6, 0, 1)).is_equal(3)
	assert_str(RulesEngine.validate_actions(s, 0, _acts([PlayAction.make_farman(999)]))).is_equal("bad_target")


func test_pourya_vali_cheap_cards_plus_one() -> void:
	var s: MatchState = _board("pourya_vali")
	var cheap: CardInstance = TestFixture.to_board(s, 0, "chapar", 0)
	var big: CardInstance = TestFixture.to_board(s, 0, "rostam", 1)
	var foe: CardInstance = TestFixture.to_board(s, 1, "kaveh", 0)
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make_farman()]), _none())
	assert_int(RulesEngine.board_card(r.state, 0, cheap.uid).power()).is_equal(cheap.power_base + 1)
	assert_int(RulesEngine.board_card(r.state, 0, big.uid).power()).is_equal(big.power_base)
	assert_int(RulesEngine.board_card(r.state, 1, foe.uid).power()).is_equal(foe.power_base)


func test_artemisia_moves_own_card() -> void:
	var s: MatchState = _board("artemisia")
	var c: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make_farman(c.uid, 2)]), _none())
	assert_str(r.error).is_empty()
	assert_int(r.state.locations[0].cards[0].size()).is_equal(0)
	assert_int(RulesEngine.location_of_uid(r.state, 0, c.uid)).is_equal(2)
	assert_str(RulesEngine.validate_actions(s, 0, _acts([PlayAction.make_farman(c.uid, 0)]))).is_equal("bad_location")


func test_zal_adds_one_power_to_myth_cards_only() -> void:
	var s: MatchState = _board("zal")
	var myth: CardInstance = TestFixture.to_board(s, 0, "rakhsh", 0)
	var other: CardInstance = TestFixture.to_board(s, 0, "javidan", 1)
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make_farman()]), _none())
	assert_str(r.error).is_empty()
	assert_int(RulesEngine.board_card(r.state, 0, myth.uid).power()).is_equal(4)
	assert_int(RulesEngine.board_card(r.state, 0, other.uid).power()).is_equal(3)
	assert_bool(r.state.players[0].farman_used).is_true()


## مسیر return_destroyed فعلاً در هیچ فرماندهی استفاده نمی‌شود ولی در موتور مانده؛ مستقیم تست می‌شود.
func test_return_destroyed_bonus_applies_only_with_amount() -> void:
	var s: MatchState = _board("zal")
	var dead: CardInstance = TestFixture.to_hand(s, 0, "rostam")
	s.players[0].hand.erase(dead)
	s.players[0].graveyard.append(dead)
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	assert_bool(Farman._return(ctx, 0, dead.uid, 2)).is_true()
	assert_int(dead.power()).is_equal(dead.power_base + 2)


func test_return_destroyed_without_amount_gives_no_bonus() -> void:
	var s: MatchState = _board("zal")
	var dead: CardInstance = TestFixture.to_hand(s, 0, "rostam")
	s.players[0].hand.erase(dead)
	s.players[0].graveyard.append(dead)
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	assert_bool(Farman._return(ctx, 0, dead.uid)).is_true()
	assert_int(dead.power_mods).is_equal(0)
	assert_int(dead.power()).is_equal(dead.power_base)


func test_second_farman_rejected() -> void:
	var s: MatchState = _board("pourya_vali")
	var two: Array[PlayAction] = _acts([PlayAction.make_farman(), PlayAction.make_farman()])
	assert_str(RulesEngine.validate_actions(s, 0, two)).is_equal("farman_used")
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([PlayAction.make_farman()]), _none())
	var s4: MatchState = RulesEngine.begin_turn(r.state).state
	assert_str(RulesEngine.validate_actions(s4, 0, _acts([PlayAction.make_farman()]))).is_equal("farman_used")


func test_farman_round_trips_and_state_serializes_hidden() -> void:
	var a: PlayAction = PlayAction.from_dict(PlayAction.make_farman(5, 2).to_dict())
	assert_bool(a.farman).is_true()
	assert_int(a.card_uid).is_equal(5)
	assert_dict(PlayAction.make(1, 0).to_dict()).is_equal({"card_uid": 1, "location": 0})
