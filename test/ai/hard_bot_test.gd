extends GdUnitTestSuite
## بات سخت: قانونی بودن، بی‌تغییر ماندن state و برتری بر بات حریص.


func _rate(make_hard_vs: Callable, games: int, base_seed: int) -> int:
	var wins: int = 0
	for i: int in games:
		var seat: int = i % 2
		var bots: Array[Bot] = [make_hard_vs.call(i), make_hard_vs.call(i)]
		bots[seat] = HardBot.new(i)
		var s: MatchState = BotSim.play(bots[0], bots[1], base_seed + i)
		assert_object(s).is_not_null()
		if s.winner == seat:
			wins += 1
	return wins


func test_hard_beats_random() -> void:
	var wins: int = _rate(func(i: int) -> Bot: return RandomBot.new(i), 50, 500)
	print("hard vs random: %d/50" % wins)
	assert_int(wins).is_greater(35)


func test_hard_beats_greedy() -> void:
	var t0: int = Time.get_ticks_msec()
	var wins: int = _rate(func(_i: int) -> Bot: return GreedyBot.new(), 100, 900)
	print("hard vs greedy: %d/100 in %d ms" % [wins, Time.get_ticks_msec() - t0])
	assert_int(wins).is_greater_equal(55)


func test_hard_bot_legal_and_pure() -> void:
	var bots: Array[Bot] = [HardBot.new(1), HardBot.new(2)]
	var s: MatchState = TestFixture.match_state(9)
	for t: int in 6:
		s = RulesEngine.begin_turn(s).state
		var snapshot: Dictionary = s.to_dict()
		var acts: Array = []
		for p: int in 2:
			var a: Array[PlayAction] = bots[p].choose(s, p)
			assert_str(RulesEngine.validate_actions(s, p, a)).is_empty()
			acts.append(a)
		assert_dict(s.to_dict()).is_equal(snapshot)
		s = RulesEngine.resolve_turn(s, acts[0], acts[1]).state
