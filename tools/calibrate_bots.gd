extends SceneTree
## کالیبراسیون بات‌های خبره: دور کامل بین سطح‌های ۱..۱۰ + GreedyBot + HardBot و سنجش درجه‌ی دسته‌ها.
##   godot --headless --path . -s res://tools/calibrate_bots.gd                          (همه در یک پردازش، کم‌بازی)
##   ... -- run <seeds_per_pair> <shard> <nshards> <out.json> [p,q,...]                    (یک تکه؛ چند پردازش موازی؛
##        فهرست اختیاری بازیکن‌ها (۰..۹ = سطح ۱..۱۰، ۱۰ = Greedy، ۱۱ = Hard): فقط بین آن‌ها بازی و بدون سنجش دسته)
##   ... -- merge <seeds_per_pair> a.json b.json ...                                        (جمع‌بندی، نوشتن گزارش و elo)
## متغیر محیطی اختیاری HZ_BOT_MAX_SIMS=<n>: سقف sim_budget هر ExpertBot (مثل سقف سرور ابری)؛ داده و رفتار بازی عوض نمی‌شود.
## هر seed یک بازی با هر دو ترتیب صندلی (دو بازی با همان seed و همان دسته برای هر بات). دسته‌ها: درجه‌ی ۳ برای هر دو طرف.
## نوشته‌ها: reports/bot_calibration.md، "elo" در data/bots/levels.json، "tier_elo" در data/bots/decks.json.

const GREEDY: int = 10
const HARD: int = 11
const PLAYERS: int = 12
const PAIR_TIER: int = 3
const DECK_LEVEL: int = 7
const DECK_SEEDS: int = 40
const ANCHOR_ELO: int = 1000
const REPORT: String = "res://reports/bot_calibration.md"

var _db: ContentDb
var _cat: BotCatalog


## بات را می‌پیچد و زمان تصمیم‌هایش را می‌شمارد.
class TimedBot extends Bot:
	var inner: Bot
	var usec: int = 0
	var count: int = 0

	func _init(b: Bot) -> void:
		inner = b

	func choose(state: MatchState, p: int) -> Array[PlayAction]:
		var t0: int = Time.get_ticks_usec()
		var out: Array[PlayAction] = inner.choose(state, p)
		usec += Time.get_ticks_usec() - t0
		count += 1
		return out


func _init() -> void:
	_db = ContentDb.new()
	_db.load_all()
	_cat = BotCatalog.new()
	var errs: Array[String] = _cat.load_all(_db)
	if not errs.is_empty():
		push_error("catalog: " + "; ".join(errs))
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "all"
	if mode == "run":
		var only: Array[int] = []
		if args.size() > 5:
			for x: String in args[5].split(","):
				only.append(int(x))
		var recs: Array = _run(int(args[1]), int(args[2]), int(args[3]), only)
		FileAccess.open(args[4], FileAccess.WRITE).store_string(JSON.stringify(recs))
	elif mode == "merge":
		var recs: Array = []
		for path: String in args.slice(2):
			recs.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)))
		_merge(recs, int(args[1]))
	else:
		_merge(_run(30, 0, 1), 30)
	quit()


func _make(idx: int, seed_value: int) -> Bot:
	if idx == GREEDY:
		return GreedyBot.new()
	if idx == HARD:
		return HardBot.new(seed_value)
	var cap: int = int(OS.get_environment("HZ_BOT_MAX_SIMS"))
	if cap <= 0:
		return _cat.make_bot(idx + 1, "balanced", seed_value + 101 + idx)
	var p: BotProfile = _cat.profile(idx + 1, "balanced")
	p.sim_budget = mini(p.sim_budget, cap)
	return ExpertBot.new(p, seed_value + 101 + idx)


func _deck(tier: int, seed_value: int, side: int) -> Array[String]:
	return _cat.pick_deck(tier, Pcg32.new(seed_value * 2 + side))


## وظیفه‌های شماره‌دار به‌صورت round-robin بین تکه‌ها پخش می‌شوند.
func _run(seeds: int, shard: int, nshards: int, only: Array[int] = []) -> Array:
	var recs: Array = []
	var task: int = 0
	for s: int in seeds:
		for a: int in PLAYERS:
			for b: int in range(a + 1, PLAYERS):
				if not only.is_empty() and not (only.has(a) and only.has(b)):
					continue
				if task % nshards == shard:
					recs.append(_pair_task(a, b, 1000 + s))
				task += 1
	for i: int in _cat.decks.size() if only.is_empty() else 0:
		for s: int in DECK_SEEDS:
			if task % nshards == shard:
				recs.append(_deck_task(i, 5000 + s))
			task += 1
	return recs


## [0, a, b, امتیاز a در بازی اول (permille), امتیاز a در بازی دوم, us_a, n_a, us_b, n_b]
func _pair_task(a: int, b: int, seed_value: int) -> Array:
	var da: Array[String] = _deck(PAIR_TIER, seed_value, 0)
	var db_: Array[String] = _deck(PAIR_TIER, seed_value, 1)
	var rec: Array = [0, a, b]
	var us: Array[int] = [0, 0]
	var n: Array[int] = [0, 0]
	for order: int in 2:
		var ta: TimedBot = TimedBot.new(_make(a, seed_value))
		var tb: TimedBot = TimedBot.new(_make(b, seed_value))
		var s: MatchState
		if order == 0:
			s = BotSim.play(ta, tb, seed_value, [da, db_])
		else:
			s = BotSim.play(tb, ta, seed_value, [db_, da])
		var seat_a: int = order
		rec.append(500 if s.winner == MatchState.DRAW else (1000 if s.winner == seat_a else 0))
		us[0] += ta.usec
		n[0] += ta.count
		us[1] += tb.usec
		n[1] += tb.count
	rec.append_array([us[0], n[0], us[1], n[1]])
	return rec


## [1, دسته, دسته‌ی درجه‌ی ۳ حریف, امتیاز بازی اول, بازی دوم]؛ هر دو طرف سطح DECK_LEVEL.
func _deck_task(deck_idx: int, seed_value: int) -> Array:
	var mine: Array[String] = _cat.deck_cards(String(_cat.decks[deck_idx]["id"]))
	var theirs: Array[String] = _deck(PAIR_TIER, seed_value, 1)
	var rec: Array = [1, deck_idx, 0]
	for order: int in 2:
		var x: Bot = _cat.make_bot(DECK_LEVEL, "balanced", seed_value + 1)
		var y: Bot = _cat.make_bot(DECK_LEVEL, "balanced", seed_value + 2)
		var s: MatchState
		if order == 0:
			s = BotSim.play(x, y, seed_value, [mine, theirs])
		else:
			s = BotSim.play(y, x, seed_value, [theirs, mine])
		rec.append(500 if s.winner == MatchState.DRAW else (1000 if s.winner == order else 0))
	return rec


func _merge(recs: Array, _seeds: int) -> void:
	var score: Array = []
	var cnt: Array = []
	var us: Array[int] = []
	var nd: Array[int] = []
	for i: int in PLAYERS:
		score.append([])
		cnt.append([])
		for j: int in PLAYERS:
			score[i].append(0)
			cnt[i].append(0)
		us.append(0)
		nd.append(0)
	var deck_score: Array[int] = []
	var deck_n: Array[int] = []
	for i: int in _cat.decks.size():
		deck_score.append(0)
		deck_n.append(0)
	for r: Array in recs:
		if int(r[0]) == 0:
			var a: int = int(r[1])
			var b: int = int(r[2])
			var sa: int = int(r[3]) + int(r[4])
			score[a][b] += sa
			score[b][a] += 2000 - sa
			cnt[a][b] += 2
			cnt[b][a] += 2
			us[a] += int(r[5])
			nd[a] += int(r[6])
			us[b] += int(r[7])
			nd[b] += int(r[8])
		else:
			deck_score[int(r[1])] += int(r[3]) + int(r[4])
			deck_n[int(r[1])] += 2
	var elo: Array[float] = _fit(score, cnt)
	var shift: float = float(ANCHOR_ELO) - elo[GREEDY]
	var ints: Array[int] = []
	for e: float in elo:
		ints.append(roundi(e + shift))
	var tier_elo: Dictionary = _tier_elo(deck_score, deck_n)
	_write_levels(ints)
	_write_tiers(tier_elo)
	_write_report(ints, score, cnt, us, nd, deck_score, deck_n, tier_elo)
	print(FileAccess.get_file_as_string(REPORT))


## Elo حداکثر درست‌نمایی با تکرار (میانگین امتیاز برای هر بازیکن).
func _fit(score: Array, cnt: Array) -> Array[float]:
	var r: Array[float] = []
	r.resize(PLAYERS)
	r.fill(0.0)
	for _it: int in 3000:
		var nr: Array[float] = r.duplicate()
		for i: int in PLAYERS:
			var actual: float = 0.0
			var expected: float = 0.0
			var total: float = 0.0
			for j: int in PLAYERS:
				if i == j or int(cnt[i][j]) == 0:
					continue
				var n: float = float(cnt[i][j])
				actual += float(score[i][j]) / 1000.0
				expected += n / (1.0 + pow(10.0, (r[j] - r[i]) / 400.0))
				total += n
			if total > 0.0:
				nr[i] = r[i] + 100.0 * (actual - expected) / total
		r = nr
	return r


func _elo_of(score_pm: int, games: int) -> float:
	var s: float = clampf(float(score_pm) / float(games * 1000), 0.02, 0.98)
	return 400.0 * log(s / (1.0 - s)) / log(10.0)


func _tier_elo(deck_score: Array[int], deck_n: Array[int]) -> Dictionary:
	var sums: Dictionary = {}
	var counts: Dictionary = {}
	for i: int in _cat.decks.size():
		var tier: int = int(_cat.decks[i]["tier"])
		if deck_n[i] > 0:
			sums[tier] = float(sums.get(tier, 0.0)) + _elo_of(deck_score[i], deck_n[i])
			counts[tier] = int(counts.get(tier, 0)) + 1
	var out: Dictionary = {}
	for t: int in range(BotCatalog.MIN_TIER, BotCatalog.MAX_TIER + 1):
		out[str(t)] = roundi(float(sums.get(t, 0.0)) / maxi(1, int(counts.get(t, 0))))
	# مبنا: میانگین درجه‌ی ۳ = ۰
	var base: int = int(out[str(PAIR_TIER)])
	for k: String in out:
		out[k] = int(out[k]) - base
	return out


func _write_levels(elo: Array[int]) -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string(BotCatalog.LEVELS_PATH).split("\n")
	var rx: RegEx = RegEx.create_from_string("\"elo\": -?\\d+")
	for i: int in lines.size():
		for lvl: int in 10:
			if lines[i].contains("{\"level\": %d," % (lvl + 1)):
				lines[i] = rx.sub(lines[i], "\"elo\": %d" % elo[lvl])
	FileAccess.open(BotCatalog.LEVELS_PATH, FileAccess.WRITE).store_string("\n".join(lines))


func _write_tiers(tier_elo: Dictionary) -> void:
	var parts: PackedStringArray = PackedStringArray()
	for t: int in range(BotCatalog.MIN_TIER, BotCatalog.MAX_TIER + 1):
		parts.append("\"%d\": %d" % [t, int(tier_elo[str(t)])])
	var rx: RegEx = RegEx.create_from_string("\"tier_elo\": \\{[^}]*\\}")
	var text: String = FileAccess.get_file_as_string(BotCatalog.DECKS_PATH)
	FileAccess.open(BotCatalog.DECKS_PATH, FileAccess.WRITE).store_string(rx.sub(text, "\"tier_elo\": {%s}" % ", ".join(parts)))


func _pct(score: Array, cnt: Array, a: int, b: int) -> String:
	if int(cnt[a][b]) == 0:
		return "-"
	return "%.1f%%" % (float(score[a][b]) / float(cnt[a][b]) / 10.0)


func _write_report(elo: Array[int], score: Array, cnt: Array, us: Array[int], nd: Array[int],
		deck_score: Array[int], deck_n: Array[int], tier_elo: Dictionary) -> void:
	var out: PackedStringArray = PackedStringArray()
	out.append("# Bot calibration\n")
	out.append("Generated by `tools/calibrate_bots.gd`. Equal tier-%d decks on both sides, mirrored seeds (both seat orders). Elo anchored so GreedyBot = %d.\n" % [PAIR_TIER, ANCHOR_ELO])
	out.append("| player | elo | win%% vs greedy | win%% vs hard | games/pair | avg ms/decision |")
	out.append("|---|---|---|---|---|---|")
	for i: int in PLAYERS:
		var name: String = "level %d" % (i + 1) if i < GREEDY else ("GreedyBot" if i == GREEDY else "HardBot")
		var ms: String = "%.1f" % (float(us[i]) / 1000.0 / maxi(1, nd[i]))
		var g: int = int(cnt[i][GREEDY if i != GREEDY else HARD])
		out.append("| %s | %d | %s | %s | %d | %s |" % [name, elo[i], _pct(score, cnt, i, GREEDY), _pct(score, cnt, i, HARD), g, ms])
	out.append("\n## Deck tiers (level %d vs level %d, deck X vs tier-%d deck)\n" % [DECK_LEVEL, DECK_LEVEL, PAIR_TIER])
	out.append("| tier | elo offset |")
	out.append("|---|---|")
	for t: int in range(BotCatalog.MIN_TIER, BotCatalog.MAX_TIER + 1):
		out.append("| %d | %d |" % [t, int(tier_elo[str(t)])])
	out.append("\n| deck | tier | style | score | games |")
	out.append("|---|---|---|---|---|")
	for i: int in _cat.decks.size():
		var d: Dictionary = _cat.decks[i]
		out.append("| %s | %d | %s | %.1f%% | %d |" % [d["id"], int(d["tier"]), d["style"], float(deck_score[i]) / maxi(1, deck_n[i]) / 10.0, deck_n[i]])
	DirAccess.make_dir_recursive_absolute(REPORT.get_base_dir())
	FileAccess.open(REPORT, FileAccess.WRITE).store_string("\n".join(out) + "\n")
