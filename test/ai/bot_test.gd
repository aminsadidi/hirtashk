extends GdUnitTestSuite
## کار ۱۱: بات‌ها.


func test_random_bot_always_legal() -> void:
	for i: int in 50:
		var s: MatchState = BotSim.play(RandomBot.new(i), RandomBot.new(i + 1000), i)
		assert_object(s).is_not_null()
		assert_str(s.phase).is_equal(MatchState.PHASE_ENDED)
		assert_int(s.winner).is_not_equal(-1)


## بات‌ها حرکت نامعتبر نمی‌دهند (BotSim در صورت نامعتبر بودن [] می‌گذارد، اینجا مستقیم چک می‌کنیم).
func test_bots_choose_legal_actions() -> void:
	var bots: Array[Bot] = [RandomBot.new(3), GreedyBot.new()]
	var s: MatchState = TestFixture.match_state(9)
	for t: int in 6:
		s = RulesEngine.begin_turn(s).state
		var acts: Array = []
		for p: int in 2:
			var a: Array[PlayAction] = bots[p].choose(s, p)
			assert_str(RulesEngine.validate_actions(s, p, a)).is_empty()
			acts.append(a)
		s = RulesEngine.resolve_turn(s, acts[0], acts[1]).state


func test_greedy_beats_random() -> void:
	var wins: int = 0
	var games: int = 60
	for i: int in games:
		var greedy_seat: int = i % 2
		var bots: Array[Bot] = [RandomBot.new(i), RandomBot.new(i)]
		bots[greedy_seat] = GreedyBot.new()
		var s: MatchState = BotSim.play(bots[0], bots[1], 100 + i)
		if s.winner == greedy_seat:
			wins += 1
	print("greedy wins: %d/%d" % [wins, games])
	assert_int(int(wins * 100.0 / games)).is_greater(70)


func test_bots_do_not_mutate_state() -> void:
	var s: MatchState = RulesEngine.begin_turn(TestFixture.match_state(4)).state
	var snapshot: Dictionary = s.to_dict()
	for bot: Bot in [RandomBot.new(1), GreedyBot.new(), Bot.new()]:
		for p: int in 2:
			bot.choose(s, p)
	assert_dict(s.to_dict()).is_equal(snapshot)
