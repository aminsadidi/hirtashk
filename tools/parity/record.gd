extends SceneTree
## نبردهای تصادفی برای مقایسه با موتور سرور (هر سطر یک مسابقه به قالب golden، با وضعیت پایان هر نوبت):
## godot --headless --path . -s res://tools/parity/record.gd -- OUT.jsonl SEED COUNT


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rng: Pcg32 = Pcg32.new(int(args[1]))
	var db: ContentDb = GoldenMatch.db()
	var out: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	for i: int in int(args[2]):
		out.store_line(JSON.stringify(_record(db, rng, int(args[1]) * 1000003 + i)))
	quit()


static func _sorted(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	keys.sort()
	return keys


func _record(db: ContentDb, rng: Pcg32, seed_value: int) -> Dictionary:
	var decks: Array = []
	for p: int in 2:
		var pool: Array = _sorted(db.cards)
		rng.shuffle(pool)
		decks.append(pool.slice(0, MatchConfig.DECK_SIZE))
	var commanders: Array = _sorted(db.commanders)
	var letters: Array = _sorted(db.letters) + [""]
	var rec: Dictionary = {"seed": seed_value, "decks": decks, "turns": [], "states": [],
		"commanders": [commanders[rng.range_int(0, commanders.size() - 1)], commanders[rng.range_int(0, commanders.size() - 1)]],
		"letters": [letters[rng.range_int(0, letters.size() - 1)], letters[rng.range_int(0, letters.size() - 1)]]}
	var s: MatchState = RulesEngine.new_match(GoldenMatch.config(rec), seed_value)
	while s.phase != MatchState.PHASE_ENDED:
		s = RulesEngine.begin_turn(s).state
		var turn: Dictionary = {"rajaz": [], "p0": [], "p1": []}
		for p: int in 2:
			if s.turn < RulesEngine.LAST_TURN and rng.range_int(0, 4) == 0:
				s = RulesEngine.rajaz(s, p).state
				turn["rajaz"].append(p)
		if rng.range_int(0, 80) == 0:
			turn["retreat"] = rng.range_int(0, 1)
			s = RulesEngine.retreat(s, turn["retreat"]).state
			rec["turns"].append(turn)
			rec["states"].append(s.to_dict())
			break
		var acts: Array = [_choose(s, 0, rng), _choose(s, 1, rng)]
		for p: int in 2:
			for a: PlayAction in acts[p]:
				turn["p%d" % p].append(a.to_dict())
		rec["turns"].append(turn)
		s = RulesEngine.resolve_turn(s, acts[0], acts[1]).state
		rec["states"].append(s.to_dict())
	return rec


func _choose(s: MatchState, p: int, rng: Pcg32) -> Array[PlayAction]:
	var out: Array[PlayAction] = RandomBot.new(rng.range_int(0, 1 << 30)).choose(s, p)
	if s.players[p].farman_used or rng.range_int(0, 2) != 0:
		return out
	var targets: Array[int] = [0]
	for l: LocationState in s.locations:
		for side: int in 2:
			for c: CardInstance in l.cards[side]:
				targets.append(c.uid)
	for a: PlayAction in out:
		targets.append(a.card_uid)
	for c: CardInstance in s.players[p].graveyard:
		targets.append(c.uid)
	rng.shuffle(targets)
	for uid: int in targets:
		for loc: int in 3:
			out.append(PlayAction.make_farman(uid, loc))
			if RulesEngine.validate_actions(s, p, out).is_empty():
				return out
			out.pop_back()
	return out
