extends GdUnitTestSuite
## MatchSession: بازی/پس‌گرفتن، اعتبارسنجی، پایان نوبت و مسابقه‌ی کامل.


func _session(seed_value: int = 7) -> MatchSession:
	return MatchSession.start(seed_value, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])


func _cheap_card(s: MatchSession) -> CardInstance:
	for c: CardInstance in s.state.players[0].hand:
		if RulesEngine.card_cost(s.state, c) <= s.state.players[0].farr:
			return c
	return null


func test_start_begins_turn_one() -> void:
	var s: MatchSession = _session()
	assert_int(s.state.turn).is_equal(1)
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ACTION)
	assert_int(s.farr_left()).is_equal(1)


func test_invalid_config_returns_null() -> void:
	var bad: Array[String] = ["kaveh"]
	assert_object(MatchSession.start(1, bad, BotSim.DECK, ["hirtashk", "hirtashk"])).is_null()


func test_play_and_unplay() -> void:
	var s: MatchSession = _session()
	var c: CardInstance = _cheap_card(s)
	assert_object(c).is_not_null()
	assert_bool(s.play(c.uid, 0)).is_true()
	assert_int(s.pending.size()).is_equal(1)
	assert_int(s.farr_left()).is_equal(1 - RulesEngine.card_cost(s.state, c))
	assert_bool(s.can_play(c.uid, 1)).is_false() # قبلاً گذاشته شده
	assert_bool(s.unplay(c.uid)).is_true()
	assert_bool(s.unplay(c.uid)).is_false()
	assert_int(s.farr_left()).is_equal(1)


func test_rejects_bad_location_and_foreign_card() -> void:
	var s: MatchSession = _session()
	var c: CardInstance = _cheap_card(s)
	assert_bool(s.can_play(c.uid, 5)).is_false()
	assert_bool(s.play(s.state.players[1].hand[0].uid, 0)).is_false()


func test_over_budget_refused() -> void:
	var s: MatchSession = _session()
	var costly: CardInstance = null
	for c: CardInstance in s.state.players[0].hand:
		if RulesEngine.card_cost(s.state, c) > s.state.players[0].farr:
			costly = c
	if costly != null:
		assert_bool(s.can_play(costly.uid, 0)).is_false()


func test_end_turn_advances_and_returns_events() -> void:
	var s: MatchSession = _session()
	var events: Array[GameEvent] = s.end_turn()
	assert_int(s.state.turn).is_equal(2)
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ACTION)
	assert_bool(events.any(func(e: GameEvent) -> bool: return e.type == "turn_started")).is_true()
	assert_int(s.pending.size()).is_equal(0)


func test_full_match_without_plays_ends() -> void:
	var s: MatchSession = _session(11)
	var guard: int = 0
	while s.state.phase != MatchState.PHASE_ENDED and guard < 10:
		s.end_turn()
		guard += 1
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_int(s.state.winner).is_not_equal(-1)
	assert_int(s.end_turn().size()).is_equal(0)


func test_rajaz_doubles_next_stake_only_once_per_turn() -> void:
	var s: MatchSession = _session()
	assert_bool(s.can_rajaz()).is_true()
	assert_bool(s.rajaz()).is_true()
	assert_int(s.stake_now()).is_equal(1)
	assert_int(s.stake_next()).is_equal(2)
	assert_bool(s.can_rajaz()).is_false()
	assert_bool(s.rajaz()).is_false()
	assert_int(s.stake_next()).is_equal(2)
	s.end_turn()
	assert_int(s.stake_now()).is_greater_equal(2)


func test_retreat_ends_match_with_bot_winning() -> void:
	var s: MatchSession = _session()
	s.retreat()
	assert_int(s.state.winner).is_equal(1)
	assert_str(s.state.end_reason).is_equal("retreat")
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_bool(s.can_rajaz()).is_false()


func test_bot_calls_rajaz_when_far_ahead() -> void:
	var s: MatchSession = _session()
	var big: CardInstance = s.state.players[1].hand.pop_back()
	big.power_base = 9
	var strong: Array[CardInstance] = [big]
	s.state.locations[0].cards[1] = strong
	var count: Array[int] = [0]
	for e: GameEvent in s.end_turn():
		if e.type == "rajaz" and int(e.data["player"]) == 1:
			count[0] += 1
	assert_int(count[0]).is_equal(1)


func test_preview_returns_three_pairs_and_reflects_pending() -> void:
	var s: MatchSession = _session(8) # سنگر اول این بذر به قدرتِ کارت دست نمی‌زند
	var initial: Array = s.preview()
	assert_int(initial.size()).is_equal(3)
	assert_int(initial[0][0]).is_equal(0)
	var c: CardInstance = _cheap_card(s)
	assert_bool(s.play(c.uid, 0)).is_true()
	var planned: Array = s.preview()
	assert_int(planned.size()).is_equal(3)
	assert_int(planned[0][0]).is_equal(c.power())
	assert_int(planned[0][1]).is_equal(0)


func _play_out(async_mode: bool, level: int) -> Array[String]:
	var cat: BotCatalog = BotCatalog.new()
	var db: ContentDb = ContentDb.new()
	db.load_all()
	cat.load_all(db)
	var s: MatchSession = _session(21)
	s.bot = cat.make_bot(level, "trickster", 8)
	var states: Array[String] = []
	while s.state.phase == MatchState.PHASE_ACTION:
		var c: CardInstance = _cheap_card(s)
		if c != null:
			s.play(c.uid, 0)
		if async_mode:
			@warning_ignore("redundant_await")
			await s.end_turn_async()
		else:
			s.end_turn()
		states.append(JSON.stringify(s.state.to_dict()))
	return states


func test_async_end_turn_equals_sync_for_expert_bot() -> void:
	var sync_states: Array[String] = await _play_out(false, 8)
	var async_states: Array[String] = await _play_out(true, 8)
	assert_int(async_states.size()).is_equal(sync_states.size())
	assert_array(async_states).is_equal(sync_states)


func test_async_decision_is_dropped_if_the_player_retreats_meanwhile() -> void:
	var cat: BotCatalog = BotCatalog.new()
	var db: ContentDb = ContentDb.new()
	db.load_all()
	cat.load_all(db)
	var s: MatchSession = _session(21)
	s.bot = cat.make_bot(10, "balanced", 3)
	var pending_call: Callable = func() -> Array[GameEvent]: return await s.end_turn_async()
	var result: Array = [null]
	var runner: Callable = func() -> void: result[0] = await pending_call.call()
	runner.call()
	s.retreat()  # پیش از پایان فکر بات
	while result[0] == null:
		await get_tree().process_frame
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_int(s.state.winner).is_equal(1)
	assert_array(result[0]).is_empty()


## تخفیف قائم‌مقام: فرّ مانده و «می‌خواند؟» باید همان حساب موتور باشد.
func test_discount_counts_in_the_farr_left() -> void:
	var s: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	var me: PlayerState = s.state.players[0]
	me.discount = 1
	assert_bool(s.can_afford(me.farr + 1)).is_true()
	assert_bool(s.can_afford(me.farr + 2)).is_false()
	me.farr = 5
	var c: CardInstance = me.hand[0]
	var cost: int = RulesEngine.card_cost(s.state, c)
	assert_bool(s.play(c.uid, 0)).is_true()
	assert_int(s.farr_left()).is_equal(5 - maxi(0, cost - 1))
	for other: CardInstance in me.hand:
		if other.uid != c.uid:
			assert_bool(s.can_afford(RulesEngine.card_cost(s.state, other))).is_equal(s.can_play(other.uid, 1))
