extends SceneTree
## معماهای روزانه را از نبردهای واقعی بات‌ها می‌سازد: godot --headless --path . -s res://tools/puzzle/make_puzzles.gd -- OUT.json SEED SECONDS
## وضعیتِ شروع نوبت ۶ برداشته می‌شود؛ می‌ماند اگر راه‌حل دارد، راه‌حل‌ها کم‌اند، با یک کارت حل نمی‌شود،
## GreedyBot پیدایش نمی‌کند و بُرد و باخت هیچ نقشه‌ای به شانس بند نیست.

const HAND: int = 5
const HANDS_PER_MATCH: int = 8
const MAX_LAYOUTS: int = 2
const MIN_PLANS: int = 60
const MAX_PLANS: int = 900
const LUCK_SEEDS: Array[int] = [11, 222, 3333, 44444]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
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
			var puzzle: Dictionary = _examine(s)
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
