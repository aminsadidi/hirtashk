extends SceneTree
## معماهای روزانه را از نبردهای واقعی بات‌ها می‌سازد: godot --headless --path . -s res://tools/puzzle/make_puzzles.gd -- OUT.json SEED SECONDS
## پس از عوض شدن قدرت کارت‌ها، معماهای پیشین با عددهای تازه دوباره امتحان می‌شوند ؛ معمای خراب روی همان زمین دست تازه می‌گیرد (بخش PART از PARTS):
## ... make_puzzles.gd -- refresh IN.json OUT.json PART PARTS
## وضعیتِ شروع نوبت ۶ برداشته می‌شود؛ می‌ماند اگر راه‌حل دارد، راه‌حل‌ها کم‌اند، با یک کارت حل نمی‌شود،
## GreedyBot پیدایش نمی‌کند و بُرد و باخت هیچ نقشه‌ای به شانس بند نیست.

const HAND: int = 5
const HANDS_PER_MATCH: int = 6
## کفه‌ی حریف در هر سنگر این‌قدر سبک یا سنگین می‌شود تا فقط یک یا دو راه برد بماند.
const LIGHTER: int = -2
const HEAVIER: int = 6
const TUNES_TRIED: int = 4
const MAX_LAYOUTS: int = 2
const MIN_PLANS: int = 60
const MAX_PLANS: int = 900
const NEW_HANDS: int = 220
const LUCK_SEEDS: Array[int] = [11, 222, 3333, 44444]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args[0] == "refresh":
		_refresh(args[1], args[2], int(args[3]), int(args[4]))
		quit()
		return
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var rng: Pcg32 = Pcg32.new(int(args[1]))
	var ids: Array[String] = []
	ids.assign(db.cards.keys())
	ids.sort()
	var found: Array = []
	var played: int = 0
	var until: int = Time.get_ticks_msec() + int(args[2]) * 1000
	while Time.get_ticks_msec() < until:
		played += 1
		var s: MatchState = _turn_six(db, ids, rng)
		var pool: Array[CardInstance] = s.players[0].hand.duplicate()
		for i: int in HANDS_PER_MATCH: # از یک زمین چند دست؛ فقط یک معما از هر زمین
			rng.shuffle(pool)
			s.players[0].hand = pool.slice(0, HAND)
			var puzzle: Dictionary = {}
			for tuned: MatchState in _tunes(s, rng):
				puzzle = _examine(tuned)
				if not puzzle.is_empty():
					break
			if not puzzle.is_empty():
				found.append(puzzle)
				break
	var file: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(found))
	file.close()
	print("matches %d puzzles %d" % [played, found.size()])
	quit()


func _turn_six(db: ContentDb, ids: Array[String], rng: Pcg32) -> MatchState:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = db
	cfg.decks = []
	for p: int in 2:
		var pool: Array[String] = ids.duplicate()
		rng.shuffle(pool)
		cfg.decks.append(pool.slice(0, MatchConfig.DECK_SIZE))
	cfg.commanders = ["hirtashk", "hirtashk"]
	var s: MatchState = RulesEngine.new_match(cfg, rng.range_int(1, 1 << 30))
	var bot: GreedyBot = GreedyBot.new()
	for turn: int in RulesEngine.LAST_TURN:
		s = RulesEngine.begin_turn(s).state
		if turn == RulesEngine.LAST_TURN - 1:
			break
		s = RulesEngine.resolve_turn(s, _no_farman(bot.choose(s, 0)), _no_farman(bot.choose(s, 1))).state
	s.players[0].hand.append_array(s.players[0].deck)
	for p: PlayerState in s.players:
		p.deck.clear()
		p.graveyard.clear()
		p.farman_used = true
	s.players[1].hand.clear()
	s.stake = 1
	return s


static func _no_farman(actions: Array[PlayAction]) -> Array[PlayAction]:
	return actions.filter(func(a: PlayAction) -> bool: return not a.farman)


## همین زمین و دست با کفه‌ی تنظیم‌شده‌ی حریف؛ بهترین‌ها اول. حساب اینجا سرانگشتی است و داور نهایی _examine با موتور واقعی است.
func _tunes(s: MatchState, rng: Pcg32) -> Array[MatchState]:
	var out: Array[MatchState] = []
	var plans: Array = PuzzleSolver.plans(s)
	if plans.size() < MIN_PLANS or plans.size() > MAX_PLANS:
		return out
	var ends: Array[PackedInt32Array] = [] # برتری بازیکن در هر سنگر پس از هر نقشه
	var layouts: PackedStringArray = []
	var sizes: PackedInt32Array = []
	for plan: Array[PlayAction] in plans:
		var r: TurnResult = RulesEngine.resolve_turn(s, plan, [])
		if not r.ok():
			return out
		var lead: PackedInt32Array = []
		for i: int in 3:
			lead.append(RulesEngine.location_power(r.state, i, 0) - RulesEngine.location_power(r.state, i, 1))
		ends.append(lead)
		layouts.append(PuzzleSolver.layout(plan))
		sizes.append(plan.size())
	var ranked: Array[Array] = []
	for a: int in range(LIGHTER, HEAVIER + 1):
		for b: int in range(LIGHTER, HEAVIER + 1):
			for c: int in range(LIGHTER, HEAVIER + 1):
				var ways: Dictionary = {}
				var shortest: int = 9
				for i: int in ends.size():
					var x: int = ends[i][0] - a
					var y: int = ends[i][1] - b
					var z: int = ends[i][2] - c
					var net: int = signi(x) + signi(y) + signi(z)
					if net > 0 or (net == 0 and x + y + z > 0):
						shortest = mini(shortest, sizes[i])
						ways[layouts[i]] = true
						if shortest < 2 or ways.size() > MAX_LAYOUTS:
							break
				if shortest >= 2 and shortest < 9 and ways.size() <= MAX_LAYOUTS:
					# سه‌کارتی و تک‌راه بهتر است؛ دست‌کاری کم هم بهتر
					ranked.append([shortest * 10 - ways.size() * 3 - absi(a) - absi(b) - absi(c) + rng.range_int(0, 4), [a, b, c]])
	ranked.sort_custom(func(m: Array, n: Array) -> bool: return m[0] > n[0])
	for pick: Array in ranked.slice(0, TUNES_TRIED):
		var t: MatchState = s.copy()
		var fits: bool = true
		for i: int in 3:
			var need: int = pick[1][i]
			var theirs: Array = t.locations[i].cards[1].filter(func(c: CardInstance) -> bool: return c.power() + need >= 1)
			if need != 0 and theirs.is_empty():
				fits = false
			elif need != 0:
				(theirs[rng.range_int(0, theirs.size() - 1)] as CardInstance).power_mods += need
		if fits:
			out.append(t)
	return out


func _examine(s: MatchState) -> Dictionary:
	if s.players[0].hand.size() < 4 or PuzzleSolver.wins(s, []):
		return {}
	var plans: Array = PuzzleSolver.plans(s)
	if plans.size() < MIN_PLANS or plans.size() > MAX_PLANS:
		return {}
	var layouts: Dictionary = {}
	var best: Array[PlayAction] = []
	var ways: int = 0
	for plan: Array[PlayAction] in plans:
		if PuzzleSolver.wins(s, plan):
			if plan.size() < 2:
				return {}
			ways += 1
			layouts[PuzzleSolver.layout(plan)] = true
			if layouts.size() > MAX_LAYOUTS:
				return {}
			if best.is_empty() or plan.size() < best.size():
				best = plan
	if best.is_empty() or PuzzleSolver.wins(s, _no_farman(GreedyBot.new().choose(s, 0))):
		return {}
	for seed_value: int in LUCK_SEEDS:
		var other: MatchState = s.copy()
		other.rng = Pcg32.new(seed_value)
		for plan: Array[PlayAction] in plans:
			if PuzzleSolver.wins(other, plan) != PuzzleSolver.wins(s, plan):
				return {}
	return {"state": s.to_dict(), "solution": best.map(func(a: PlayAction) -> Dictionary: return a.to_dict()),
		"layouts": layouts.size(), "plans": plans.size(), "ways": ways}


func _refresh(from: String, to: String, part: int, parts: int) -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string(from))
	var kept: Array = []
	for i: int in all.size():
		if i % parts != part:
			continue
		var s: MatchState = MatchState.from_dict(all[i]["state"])
		s.db = db
		var cards: Array[CardInstance] = s.players[0].hand.duplicate()
		for loc: LocationState in s.locations:
			for side: Array in loc.cards:
				cards.append_array(side)
		for c: CardInstance in cards:
			c.power_base = db.cards[c.def_id].power
		var ctx: EffectContext = EffectContext.new()
		ctx.state = s
		Ongoing.recompute(ctx)
		var puzzle: Dictionary = _examine(s)
		var used: Array = cards.slice(s.players[0].hand.size()).map(func(c: CardInstance) -> String: return c.def_id)
		var rest: Array = db.cards.keys().filter(func(id: String) -> bool: return not used.has(id))
		rest.sort()
		var rng: Pcg32 = Pcg32.new(9000 + i)
		var tries: int = 0
		while puzzle.is_empty() and tries < NEW_HANDS:
			tries += 1
			rng.shuffle(rest)
			for n: int in s.players[0].hand.size():
				s.players[0].hand[n].def_id = rest[n]
				s.players[0].hand[n].power_base = db.cards[rest[n]].power
			puzzle = _examine(s)
		if not puzzle.is_empty():
			kept.append(puzzle)
	var file: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	file.store_string(JSON.stringify(kept))
	file.close()
	print("kept %d of part %d" % [kept.size(), part])
