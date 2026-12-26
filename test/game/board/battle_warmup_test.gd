extends GdUnitTestSuite
## نقاشی کارت‌های دو طرف و سنگرها پیش از رو شدن در حافظه است تا نبرد وسط رو شدن کارت نایستد.


func test_art_of_the_match_is_in_memory_before_it_is_shown() -> void:
	var session: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var warmup: BattleWarmup = auto_free(BattleWarmup.new())
	add_child(warmup)
	warmup.want_match(session.state, {})
	for i: int in 600:
		if warmup._loading.is_empty() and warmup._waiting.is_empty():
			break
		await get_tree().process_frame
	for p: PlayerState in session.state.players:
		for ci: CardInstance in p.hand + p.deck:
			assert_bool(ResourceLoader.has_cached(CardLook.tier_art_path(ci.def_id, 1, "bg"))).override_failure_message(ci.def_id).is_true()
	assert_object(LocationLook.art_for(session.state.locations[0].def_id, "")).is_not_null()


func test_waiting_covers_only_what_is_on_the_table() -> void:
	var session: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var ci: CardInstance = session.state.players[1].deck[0]
	(session.state.locations[0].cards[1] as Array[CardInstance]).append(ci)
	var warmup: BattleWarmup = auto_free(BattleWarmup.new())
	add_child(warmup)
	await warmup.ready_for(session.state, {})
	assert_bool(warmup._missing(BattleWarmup.on_table(session.state, {}))).is_false()
	assert_bool(BattleWarmup.on_table(session.state, {}).has(CardLook.tier_art_path(ci.def_id, 1, "fg"))).is_true()


func test_hidden_cards_and_repeats_ask_for_nothing() -> void:
	var warmup: BattleWarmup = auto_free(BattleWarmup.new())
	add_child(warmup)
	assert_array(BattleWarmup._card(CardInstance.new(), {})).is_empty()
	warmup.want_sounds()
	var asked: int = warmup._asked.size()
	assert_int(asked).is_greater(30)
	warmup.want_sounds()
	assert_int(warmup._asked.size()).is_equal(asked)
