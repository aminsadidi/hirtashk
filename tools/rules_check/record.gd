extends SceneTree
## نبردهای تصادفی را نوبت به نوبت می‌نویسد تا judge.py (داور مستقل) نتیجه‌ی هر نوبت را از روی متن کارت‌ها دوباره حساب کند.
## godot --headless --path . -s res://tools/rules_check/record.gd -- FIRST_SEED GAMES OUT.jsonl


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var db: ContentDb = ContentDb.shared()
	var out: FileAccess = FileAccess.open(args[2], FileAccess.WRITE)
	for g: int in int(args[1]):
		var rng: Pcg32 = Pcg32.new(int(args[0]) + g)
		var cfg: MatchConfig = MatchConfig.new()
		cfg.db = db
		cfg.decks = [_deck(rng, db), _deck(rng, db)]
		for p: int in 2:
			cfg.commanders[p] = _pick(rng, _sorted(db.commanders))
			cfg.letters[p] = _pick(rng, _sorted(db.letters) + [""])
		var locs: Array = _sorted(db.locations)
		rng.shuffle(locs)
		cfg.location_pool.assign(locs.slice(0, 3))
		var s: MatchState = RulesEngine.new_match(cfg, int(args[0]) + g)
		while s.phase != MatchState.PHASE_ENDED:
			s = RulesEngine.begin_turn(s).state
			# کارت‌های گران هم زود بیایند تا همه‌ی ترکیب‌ها دیده شوند
			for p: int in 2:
				s.players[p].farr += rng.range_int(0, 6)
			var a: Array = [_actions(s, 0, rng), _actions(s, 1, rng)]
			var r: TurnResult = RulesEngine.resolve_turn(s, a[0], a[1])
			out.store_line(JSON.stringify({"seed": int(args[0]) + g, "before": s.to_dict(), "acts": [_dicts(a[0]), _dicts(a[1])], "after": r.state.to_dict()}))
			s = r.state
	quit()


func _dicts(a: Array[PlayAction]) -> Array:
	return a.map(func(x: PlayAction) -> Dictionary: return x.to_dict())


func _pick(rng: Pcg32, from: Array) -> String:
	return from[rng.range_int(0, from.size() - 1)]


func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


func _deck(rng: Pcg32, db: ContentDb) -> Array[String]:
	var pool: Array = _sorted(db.cards)
	rng.shuffle(pool)
	var deck: Array[String] = []
	deck.assign(pool.slice(0, MatchConfig.DECK_SIZE))
	return deck


func _actions(s: MatchState, p: int, rng: Pcg32) -> Array[PlayAction]:
	var out: Array[PlayAction] = RandomBot.new(rng.range_int(0, 1000000)).choose(s, p)
	if s.players[p].farman_used or rng.range_int(0, 2) > 0:
		return out
	var uids: Array[int] = [0]
	for l: LocationState in s.locations:
		for c: CardInstance in l.cards[0] + l.cards[1]:
			uids.append(c.uid)
	for a: PlayAction in out:
		uids.append(a.card_uid)
	for i: int in 12:
		var trial: Array[PlayAction] = out.duplicate()
		trial.append(PlayAction.make_farman(uids[rng.range_int(0, uids.size() - 1)], rng.range_int(0, 2)))
		if RulesEngine.validate_actions(s, p, trial).is_empty():
			return trial
	return out
