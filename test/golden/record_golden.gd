extends SceneTree
## ضبط مسابقه‌های golden با حرکت‌های تصادفیِ قانونی (همراه فرمان و رجز). فقط وقتی قانون عمداً عوض شده دوباره اجرا شود:
## godot --headless --path . -s res://test/golden/record_golden.gd

const COUNT: int = 5
const OUT: String = "res://test/golden/matches/match_%d.json"


func _init() -> void:
	var db: ContentDb = GoldenMatch.db()
	var ids: Array = db.cards.keys()
	ids.sort()
	var commanders: Array = db.commanders.keys()
	commanders.sort()
	for i: int in COUNT:
		var rng: Pcg32 = Pcg32.new(1000 + i)
		var decks: Array = []
		for p: int in 2:
			var pool: Array = ids.duplicate()
			rng.shuffle(pool)
			decks.append(pool.slice(0, MatchConfig.DECK_SIZE))
		var rec: Dictionary = {"seed": 7 + i * 101, "decks": decks,
			"commanders": [commanders[i % commanders.size()], commanders[(i + 2) % commanders.size()]], "turns": []}
		var s: MatchState = RulesEngine.new_match(GoldenMatch.config(rec), rec["seed"])
		while s.phase != MatchState.PHASE_ENDED:
			s = RulesEngine.begin_turn(s).state
			var t: Dictionary = {"rajaz": [], "p0": [], "p1": []}
			for p: int in 2:
				if s.turn < RulesEngine.LAST_TURN and rng.range_int(0, 4) == 0:
					s = RulesEngine.rajaz(s, p).state
					t["rajaz"].append(p)
			var acts: Array = [_choose(s, 0, rng), _choose(s, 1, rng)]
			for p: int in 2:
				for a: PlayAction in acts[p]:
					t["p%d" % p].append(a.to_dict())
			rec["turns"].append(t)
			s = RulesEngine.resolve_turn(s, acts[0], acts[1]).state
		rec["winner"] = s.winner
		rec["final"] = s.to_dict()
		var f: FileAccess = FileAccess.open(OUT % i, FileAccess.WRITE)
		f.store_string(JSON.stringify(rec, "\t", true) + "\n")
		print("match %d: winner %d, reason %s" % [i, s.winner, s.end_reason])
	quit()


## کارت‌های دست به ترتیب تصادفی در سنگر تصادفی؛ گاهی فرمان با اولین هدفی که معتبر باشد.
func _choose(s: MatchState, p: int, rng: Pcg32) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	var hand: Array = s.players[p].hand.duplicate()
	rng.shuffle(hand)
	for c: CardInstance in hand:
		out.append(PlayAction.make(c.uid, rng.range_int(0, 2)))
		if not RulesEngine.validate_actions(s, p, out).is_empty():
			out.pop_back()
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
	for uid: int in targets:
		for loc: int in 3:
			out.append(PlayAction.make_farman(uid, loc))
			if RulesEngine.validate_actions(s, p, out).is_empty():
				return out
			out.pop_back()
	return out
