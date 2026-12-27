extends SceneTree
## نبردهای تصادفی روی موتور؛ هر شکست با بذرش چاپ می‌شود.
## godot --headless --path . -s res://tools/engine_fuzz.gd -- FIRST_SEED SECONDS
## بررسی: ورودی دست نمی‌خورد، ذخیره‌ی JSON وسط نبرد نتیجه را عوض نمی‌کند، بازپخش یکی است، کارت گم یا تکراری نمی‌شود،
## فرّ و ظرفیت رعایت می‌شود، حرکت نامعتبر رد می‌شود و هیچ چیزی را عوض نمی‌کند.

var _bad: int = 0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var until: int = Time.get_ticks_msec() + int(args[1]) * 1000
	var n: int = 0
	while Time.get_ticks_msec() < until and _bad < 10:
		_game(db, int(args[0]) + n)
		n += 1
	print("FUZZ from %s games %d bad %d" % [args[0], n, _bad])
	quit(1 if _bad > 0 else 0)


func _fail(game: int, s: MatchState, what: String) -> void:
	_bad += 1
	print("BAD seed %d turn %d: %s" % [game, s.turn, what])


func _game(db: ContentDb, game: int) -> void:
	var rng: Pcg32 = Pcg32.new(game)
	var s: MatchState = RulesEngine.new_match(_config(rng, db), game)
	while s.phase != MatchState.PHASE_ENDED:
		s = RulesEngine.begin_turn(s).state
		for p: int in 2:
			if rng.range_int(0, 3) == 0:
				var r: TurnResult = RulesEngine.rajaz(s, p)
				s = r.state if r.ok() else s
		var acts: Array = [_actions(s, 0, rng), _actions(s, 1, rng)]
		var before: String = JSON.stringify(s.to_dict())
		_try_invalid(game, s, rng, before)
		var done: TurnResult = RulesEngine.resolve_turn(s, acts[0], acts[1])
		if not done.ok():
			_fail(game, s, "resolve " + done.error)
			return
		if JSON.stringify(s.to_dict()) != before:
			_fail(game, s, "input changed")
		var loaded: MatchState = MatchState.from_dict(JSON.parse_string(before))
		loaded.db = db
		var again: TurnResult = RulesEngine.resolve_turn(loaded, acts[0], acts[1])
		if JSON.stringify(again.state.to_dict()) != JSON.stringify(done.state.to_dict()):
			_fail(game, s, "saved match plays differently")
		s = done.state
		_check(game, s)
		if s.phase != MatchState.PHASE_ENDED and rng.range_int(0, 80) == 0:
			s = RulesEngine.retreat(s, rng.range_int(0, 1)).state


func _config(rng: Pcg32, db: ContentDb) -> MatchConfig:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = db
	cfg.decks = []
	for p: int in 2:
		var pool: Array = _sorted(db.cards)
		rng.shuffle(pool)
		var deck: Array[String] = []
		deck.assign(pool.slice(0, MatchConfig.DECK_SIZE))
		cfg.decks.append(deck)
	var cmds: Array = _sorted(db.commanders)
	var letters: Array = _sorted(db.letters) + [""]
	for p: int in 2:
		cfg.commanders[p] = cmds[rng.range_int(0, cmds.size() - 1)]
		cfg.letters[p] = letters[rng.range_int(0, letters.size() - 1)]
	var locs: Array = _sorted(db.locations)
	rng.shuffle(locs)
	cfg.location_pool.assign(locs.slice(0, 3))
	return cfg


func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


func _uids(s: MatchState) -> Array[int]:
	var out: Array[int] = [0]
	for ps: PlayerState in s.players:
		for c: CardInstance in ps.graveyard + ps.hand + ps.deck:
			out.append(c.uid)
	for l: LocationState in s.locations:
		for side: int in 2:
			for c: CardInstance in l.cards[side]:
				out.append(c.uid)
	return out


func _actions(s: MatchState, p: int, rng: Pcg32) -> Array[PlayAction]:
	var out: Array[PlayAction] = RandomBot.new(rng.range_int(0, 1000000)).choose(s, p)
	if not s.players[p].farman_used and rng.range_int(0, 1) == 0:
		var uids: Array[int] = _uids(s)
		for i: int in 12:
			var trial: Array[PlayAction] = out.duplicate()
			trial.append(PlayAction.make_farman(uids[rng.range_int(0, uids.size() - 1)], rng.range_int(0, 2)))
			if RulesEngine.validate_actions(s, p, trial).is_empty():
				return trial
	return out


## حرکت‌های کاملاً تصادفی (uid و سنگر ناموجود هم): یا معتبرند یا رد می‌شوند، بی خطا و بی تغییر.
func _try_invalid(game: int, s: MatchState, rng: Pcg32, before: String) -> void:
	var uids: Array[int] = _uids(s)
	uids.append_array([-1, 9999])
	for p: int in 2:
		var acts: Array[PlayAction] = []
		for i: int in rng.range_int(1, 4):
			var a: PlayAction = PlayAction.make(uids[rng.range_int(0, uids.size() - 1)], rng.range_int(0, 4) - 1)
			a.farman = rng.range_int(0, 3) == 0
			acts.append(a)
		var error: String = RulesEngine.validate_actions(s, p, acts)
		var empty: Array[PlayAction] = []
		var r: TurnResult = RulesEngine.resolve_turn(s, acts if p == 0 else empty, acts if p == 1 else empty)
		if r.ok() != error.is_empty():
			_fail(game, s, "validate says '%s' but resolve says '%s'" % [error, r.error])
	if JSON.stringify(s.to_dict()) != before:
		_fail(game, s, "a rejected action changed the match")


func _check(game: int, s: MatchState) -> void:
	var seen: Dictionary = {}
	var all: Array[CardInstance] = []
	for p: int in 2:
		var ps: PlayerState = s.players[p]
		all.append_array(ps.deck + ps.hand + ps.graveyard)
		if ps.hand.size() > RulesEngine.MAX_HAND:
			_fail(game, s, "hand %d" % ps.hand.size())
		if ps.farr < 0 or ps.farr_next < 0 or ps.discount < 0:
			_fail(game, s, "farr %d next %d discount %d" % [ps.farr, ps.farr_next, ps.discount])
		for c: CardInstance in ps.deck + ps.hand + ps.graveyard:
			if c.owner != p:
				_fail(game, s, "%s owned by the other side" % c.def_id)
	for loc: int in s.locations.size():
		for p: int in 2:
			all.append_array(s.locations[loc].cards[p])
			var size: int = s.locations[loc].cards[p].size()
			# کارت‌های محدودکننده‌ی حریف فقط جلوی کارت تازه را می‌گیرند، پس سقف خود سنگر سنجیده می‌شود
			# تنگه‌ی پارس تا رو نشده چهار خانه دارد
			var room: int = maxi(RulesEngine.DEFAULT_SLOTS, (s.db.locations[s.locations[loc].def_id] as LocationDef).slots) + s.locations[loc].extra_slots[p]
			if size > room:
				_fail(game, s, "%s holds %d of %d" % [s.locations[loc].def_id, size, room])
	for c: CardInstance in all:
		if seen.has(c.uid):
			_fail(game, s, "%s twice" % c.def_id)
		seen[c.uid] = true
	if seen.size() != MatchConfig.DECK_SIZE * 2:
		_fail(game, s, "%d cards" % seen.size())
