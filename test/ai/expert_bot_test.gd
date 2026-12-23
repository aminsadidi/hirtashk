extends GdUnitTestSuite
## بات خبره: قانونی، بی‌تغییر، قطعی، در بودجه؛ رجز/عقب‌نشینی قطعی؛ رفتار MatchSession برای بات‌های دیگر ثابت.

var _db: ContentDb
var _cat: BotCatalog


class RetreatBot extends Bot:
	func wants_retreat(_state: MatchState, _p: int) -> bool:
		return true


func before_test() -> void:
	_db = TestFixture.db()
	_cat = BotCatalog.new()
	_cat.load_all(_db)


## وضعیت‌های نمونه: بازی‌ای با دو GreedyBot و نمونه‌برداری از هر نوبت.
func _states(seed_value: int) -> Array[MatchState]:
	var out: Array[MatchState] = []
	var s: MatchState = TestFixture.match_state(seed_value)
	for t: int in 6:
		s = RulesEngine.begin_turn(s).state
		out.append(s)
		var acts: Array = []
		for p: int in 2:
			acts.append(GreedyBot.new().choose(s, p))
		s = RulesEngine.resolve_turn(s, acts[0], acts[1]).state
	return out


func test_expert_legal_and_pure() -> void:
	for lvl: int in [1, 4, 8]:
		for seed_value: int in 4:
			var bot: ExpertBot = _cat.make_bot(lvl, "trickster", seed_value)
			for s: MatchState in _states(seed_value + 20):
				for p: int in 2:
					var snap: Dictionary = s.to_dict()
					var acts: Array[PlayAction] = bot.choose(s, p)
					assert_str(RulesEngine.validate_actions(s, p, acts)).is_empty()
					assert_dict(s.to_dict()).is_equal(snap)


func test_same_seed_same_actions() -> void:
	for s: MatchState in _states(5):
		var a: Array[PlayAction] = _cat.make_bot(6, "balanced", 99).choose(s, 0)
		var b: Array[PlayAction] = _cat.make_bot(6, "balanced", 99).choose(s, 0)
		assert_array(a.map(func(x: PlayAction) -> Dictionary: return x.to_dict())).is_equal(b.map(func(x: PlayAction) -> Dictionary: return x.to_dict()))


func test_different_seeds_can_differ() -> void:
	var differs: bool = false
	for s: MatchState in _states(8):
		var seen: Dictionary = {}
		for seed_value: int in 12:
			var acts: Array[PlayAction] = _cat.make_bot(1, "balanced", seed_value).choose(s, 0)
			seen[str(acts.map(func(x: PlayAction) -> Dictionary: return x.to_dict()))] = true
		differs = differs or seen.size() > 1
	assert_bool(differs).is_true()


func test_respects_sim_budget() -> void:
	for lvl: int in range(1, 11):
		for pe: String in ["aggressive", "defensive"]:
			var bot: ExpertBot = _cat.make_bot(lvl, pe, lvl)
			for s: MatchState in _states(30 + lvl):
				bot.choose(s, 1)
				assert_int(bot.last_sims).is_less_equal(bot.profile.sim_budget)
	var tiny: BotProfile = _cat.profile(10)
	tiny.sim_budget = BotProfile.MIN_BUDGET
	var capped: ExpertBot = ExpertBot.new(tiny, 3)
	for s: MatchState in _states(77):
		capped.choose(s, 0)
		assert_int(capped.last_sims).is_less_equal(BotProfile.MIN_BUDGET)


func test_rajaz_and_retreat_deterministic() -> void:
	var a: ExpertBot = _cat.make_bot(9, "trickster", 4)
	var b: ExpertBot = _cat.make_bot(9, "trickster", 4)
	for s: MatchState in _states(12):
		for p: int in 2:
			assert_bool(a.wants_rajaz(s, p)).is_equal(b.wants_rajaz(s, p))
			assert_bool(a.wants_retreat(s, p)).is_equal(b.wants_retreat(s, p))
			assert_array(a.choose(s, p).map(func(x: PlayAction) -> Dictionary: return x.to_dict())).is_equal(b.choose(s, p).map(func(x: PlayAction) -> Dictionary: return x.to_dict()))


func test_no_retreat_at_base_stake_and_no_rajaz_last_turn() -> void:
	var bot: ExpertBot = _cat.make_bot(10, "balanced", 1)
	for s: MatchState in _states(3):
		assert_bool(bot.wants_retreat(s, 0)).is_false()
		if s.turn == RulesEngine.LAST_TURN:
			assert_bool(bot.wants_rajaz(s, 0)).is_false()


## بات جلو یا برابر تسلیم نمی‌شود، نوبت آخر را هم همیشه رو می‌کند.
func test_never_gives_up_while_ahead_or_on_the_last_turn() -> void:
	for lvl: int in [1, 4, 10]:
		for seed_value: int in 6:
			for s: MatchState in _states(40 + seed_value):
				s.stake = 4
				for p: int in 2:
					if _cat.make_bot(lvl, "balanced", seed_value).wants_retreat(s, p):
						assert_int(s.turn).is_less(RulesEngine.LAST_TURN)
						assert_int(ExpertBot._lead(s, p)).is_less_equal(-ExpertBot.RETREAT_BEHIND)


func test_gives_up_when_every_lane_is_lost() -> void:
	var s: MatchState = TestFixture.empty_board(5)
	s.stake = 2
	for loc: int in 3:
		for c: CardInstance in s.players[1].deck.slice(0, 2):
			s.players[1].deck.erase(c)
			c.power_base = 12
			s.locations[loc].cards[1].append(c)
	assert_bool(_cat.make_bot(5, "balanced", 1).wants_retreat(s, 0)).is_true()
	assert_bool(_cat.make_bot(5, "balanced", 1).wants_retreat(s, 1)).is_false()
	s.turn = RulesEngine.LAST_TURN
	assert_bool(_cat.make_bot(5, "balanced", 1).wants_retreat(s, 0)).is_false()


func test_base_bot_rajaz_rule_unchanged() -> void:
	var s: MatchState = TestFixture.empty_board(2)
	TestFixture.to_board(s, 0, "dariush", 0)
	assert_bool(Bot.new().wants_rajaz(s, 0)).is_true()
	assert_bool(Bot.new().wants_rajaz(s, 1)).is_false()
	assert_bool(Bot.new().wants_retreat(s, 0)).is_false()
	assert_bool(GreedyBot.new().wants_retreat(s, 1)).is_false()


func test_session_uses_bot_rajaz_and_retreat() -> void:
	var deck: Array[String] = Profile.STARTER.duplicate()
	var session: MatchSession = MatchSession.start(1, deck, deck, ["hirtashk", "hirtashk"])
	session.bot = RetreatBot.new()
	session.end_turn()
	assert_str(session.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_int(session.state.winner).is_equal(0)
	var plain: MatchSession = MatchSession.start(1, deck, deck, ["hirtashk", "hirtashk"])
	plain.end_turn()
	assert_str(plain.state.phase).is_not_equal(MatchState.PHASE_ENDED)
