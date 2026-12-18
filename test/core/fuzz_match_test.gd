extends GdUnitTestSuite
## فاز تصادفی: مسابقه‌های کامل با دسته، فرمانده، نامه، سنگر و حرکت‌های تصادفی؛ ناوردایی‌های موتور هیچ‌وقت نباید بشکنند.

const GAMES: int = 400


func _random_config(rng: Pcg32, db: ContentDb) -> MatchConfig:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = db
	var ids: Array = db.cards.keys()
	ids.sort()
	cfg.decks = []
	for p: int in 2:
		var pool: Array = ids.duplicate()
		rng.shuffle(pool)
		var deck: Array[String] = []
		deck.assign(pool.slice(0, MatchConfig.DECK_SIZE))
		cfg.decks.append(deck)
	var cmds: Array = db.commanders.keys()
	cmds.sort()
	var letters: Array = db.letters.keys()
	letters.sort()
	letters.append("")
	for p: int in 2:
		cfg.commanders[p] = cmds[rng.range_int(0, cmds.size() - 1)]
		cfg.letters[p] = letters[rng.range_int(0, letters.size() - 1)]
	var locs: Array = db.locations.keys()
	locs.sort()
	rng.shuffle(locs)
	cfg.location_pool.assign(locs.slice(0, rng.range_int(3, locs.size())))
	cfg.start_hand = rng.range_int(0, 5)
	return cfg


## همه‌ی uidهای ممکن برای هدف فرمان (تخته‌ی هر دو، گورستان و دست).
func _uids(s: MatchState) -> Array[int]:
	var out: Array[int] = []
	for ps: PlayerState in s.players:
		for c: CardInstance in ps.graveyard + ps.hand:
			out.append(c.uid)
	for l: LocationState in s.locations:
		for side: int in 2:
			for c: CardInstance in l.cards[side]:
				out.append(c.uid)
	return out


func _actions(s: MatchState, p: int, rng: Pcg32) -> Array[PlayAction]:
	var bot: RandomBot = RandomBot.new(rng.range_int(0, 1000000))
	var out: Array[PlayAction] = bot.choose(s, p)
	if not s.players[p].farman_used and rng.range_int(0, 2) == 0:
		var uids: Array[int] = _uids(s)
		uids.append(0)
		for i: int in 8:
			var trial: Array[PlayAction] = out.duplicate()
			trial.append(PlayAction.make_farman(uids[rng.range_int(0, uids.size() - 1)], rng.range_int(0, 2)))
			if RulesEngine.validate_actions(s, p, trial).is_empty():
				return trial
	return out


func _check_invariants(s: MatchState) -> void:
	for p: int in 2:
		var ps: PlayerState = s.players[p]
		assert_int(ps.hand.size()).is_less_equal(RulesEngine.MAX_HAND)
		assert_int(ps.farr).is_greater_equal(0)
		assert_int(ps.farr_next).is_greater_equal(0)
	var seen: Dictionary = {}
	for l: LocationState in s.locations:
		for p: int in 2:
			assert_int(l.cards[p].size()).is_less_equal(8)
	for p: int in 2:
		var ps: PlayerState = s.players[p]
		for c: CardInstance in ps.deck + ps.hand + ps.graveyard:
			assert_bool(seen.has(c.uid)).is_false()
			seen[c.uid] = true
	for l: LocationState in s.locations:
		for p: int in 2:
			for c: CardInstance in l.cards[p]:
				assert_bool(seen.has(c.uid)).is_false()
				seen[c.uid] = true
	assert_int(seen.size()).is_equal(24)
	assert_int(s.stake).is_greater_equal(1)


func test_random_full_matches_keep_invariants() -> void:
	var db: ContentDb = TestFixture.db()
	var rng: Pcg32 = Pcg32.new(20260101)
	for game: int in GAMES:
		var cfg: MatchConfig = _random_config(rng, db)
		assert_array(RulesEngine.validate_config(cfg)).is_empty()
		var s: MatchState = RulesEngine.new_match(cfg, game)
		assert_object(s).is_not_null()
		var turns: int = 0
		while s.phase != MatchState.PHASE_ENDED:
			var b: TurnResult = RulesEngine.begin_turn(s)
			assert_str(b.error).is_empty()
			s = b.state
			turns += 1
			assert_int(s.turn).is_equal(turns)
			for p: int in 2:
				if rng.range_int(0, 3) == 0:
					var rj: TurnResult = RulesEngine.rajaz(s, p)
					if rj.ok():
						s = rj.state
			var a0: Array[PlayAction] = _actions(s, 0, rng)
			var a1: Array[PlayAction] = _actions(s, 1, rng)
			var r: TurnResult = RulesEngine.resolve_turn(s, a0, a1)
			assert_str(r.error).is_empty()
			s = r.state
			_check_invariants(s)
			if s.phase != MatchState.PHASE_ENDED and rng.range_int(0, 60) == 0:
				s = RulesEngine.retreat(s, rng.range_int(0, 1)).state
		assert_int(turns).is_less_equal(RulesEngine.LAST_TURN)
		assert_bool(s.winner in [0, 1, MatchState.DRAW]).is_true()
		assert_bool(RulesEngine.begin_turn(s).ok()).is_false()


## جلسه‌ی بازیکن در برابر ExpertBot با هر سطح، دسته‌ی تصادفی و رجز/عقب‌نشینی تصادفی؛ همیشه تمام می‌شود و برنده معتبر است.
func test_random_sessions_against_expert_bots_always_finish() -> void:
	var db: ContentDb = TestFixture.db()
	var catalog: BotCatalog = BotCatalog.new()
	catalog.load_all(db)
	var rng: Pcg32 = Pcg32.new(77)
	var ids: Array = db.cards.keys()
	ids.sort()
	for game: int in 24:
		var decks: Array = []
		for p: int in 2:
			var pool: Array = ids.duplicate()
			rng.shuffle(pool)
			var deck: Array[String] = []
			deck.assign(pool.slice(0, MatchConfig.DECK_SIZE))
			decks.append(deck)
		var level: int = 1 + game % BotProfile.MAX_LEVEL
		var bot: Bot = catalog.make_bot(level, "balanced", game)
		var session: MatchSession = MatchSession.start(game, decks[0], decks[1], ["hirtashk", "hirtashk"], bot)
		assert_object(session).is_not_null()
		var guard: int = 0
		while session.state.phase != MatchState.PHASE_ENDED and guard < 10:
			guard += 1
			if rng.range_int(0, 2) == 0:
				session.rajaz()
			for a: PlayAction in RandomBot.new(game + guard).choose(session.state, 0):
				assert_bool(session.play(a.card_uid, a.location)).is_true()
			if rng.range_int(0, 40) == 0:
				session.retreat()
				continue
			session.end_turn()
		assert_str(session.state.phase).is_equal(MatchState.PHASE_ENDED)
		assert_bool(session.state.winner in [0, 1, MatchState.DRAW]).is_true()
		assert_int(guard).is_less_equal(RulesEngine.LAST_TURN)
