class_name BalanceStats
extends RefCounted
## شبیه‌سازی تعادل: مسابقه‌های تصادفی بات‌به‌بات و جمع‌بندی آماری. فقط ابزار است، به محتوا دست نمی‌زند.

const Z: float = 1.96
const FLAG_HI: float = 0.58
const FLAG_LO: float = 0.42

var db: ContentDb
var _card_ids: Array[String] = []


func _init() -> void:
	db = ContentDb.new()
	db.load_all()
	for id: Variant in db.cards.keys():
		_card_ids.append(id)
	_card_ids.sort()


## n مسابقه با دو دسته و فرمانده و نامه‌ی تصادفی؛ خروجی = رکورد هر مسابقه. برای یک seed کاملاً قطعی است.
func run(matches: int, seed_value: int, hard: bool = true) -> Array[Dictionary]:
	var rng: Pcg32 = Pcg32.new(seed_value)
	var letters: Array[String] = [""]
	var lids: Array = db.letters.keys()
	lids.sort()
	for l: Variant in lids:
		letters.append(l)
	var out: Array[Dictionary] = []
	for i: int in matches:
		var cfg: MatchConfig = MatchConfig.new()
		cfg.db = db
		var cmds: Array = db.commanders.keys()
		cmds.sort()
		for p: int in 2:
			var pool: Array[String] = _card_ids.duplicate()
			rng.shuffle(pool)
			cfg.decks[p] = pool.slice(0, MatchConfig.DECK_SIZE)
			cfg.commanders[p] = cmds[rng.range_int(0, cmds.size() - 1)]
			cfg.letters[p] = letters[rng.range_int(0, letters.size() - 1)] if cfg.commanders[p] == "hirtashk" else ""
		var bot_seed: int = rng.next_u32()
		out.append(_play(cfg, rng.next_u32(), bot_seed, hard))
	return out


func _play(cfg: MatchConfig, seed_value: int, bot_seed: int, hard: bool) -> Dictionary:
	var s: MatchState = RulesEngine.new_match(cfg, seed_value)
	var def_of: Dictionary = {}
	for ps: PlayerState in s.players:
		for c: CardInstance in ps.deck + ps.hand:
			def_of[c.uid] = c.def_id
	var bots: Array[Bot] = []
	for p: int in 2:
		bots.append(HardBot.new(bot_seed + p) if hard else (GreedyBot.new() as Bot))
	var rec: Dictionary = {"decks": cfg.decks.duplicate(true), "cmds": cfg.commanders.duplicate(), "letters": cfg.letters.duplicate(),
		"played": [[], []], "farman": [false, false], "first6": -1, "locs": []}
	for l: LocationState in s.locations:
		rec["locs"].append(l.def_id)
	while s.phase != MatchState.PHASE_ENDED:
		var b: TurnResult = RulesEngine.begin_turn(s)
		s = b.state
		var acts: Array = []
		for p: int in 2:
			var a: Array[PlayAction] = bots[p].choose(s, p)
			if not RulesEngine.validate_actions(s, p, a).is_empty():
				a = []
			acts.append(a)
		var r: TurnResult = RulesEngine.resolve_turn(s, acts[0], acts[1])
		assert(r.error.is_empty(), "balance_sim: " + r.error)
		s = r.state
		for e: GameEvent in r.events:
			if e.type == "card_revealed":
				rec["played"][e.data["player"]].append([def_of[e.data["uid"]], s.turn])
			elif e.type == "farman":
				rec["farman"][e.data["player"]] = true
			elif e.type == "reveal_order":
				rec["first6"] = e.data["first"]
	rec["winner"] = s.winner
	rec["reason"] = s.end_reason
	rec["turns"] = s.turn
	var lw: Array = []
	for loc: int in s.locations.size():
		lw.append(signi(RulesEngine.location_power(s, loc, 0) - RulesEngine.location_power(s, loc, 1)))
	rec["loc_win"] = lw
	return rec


## Wilson 95%: [lo, hi] برای نسبت score از n نمونه.
static func wilson(score: float, n: int) -> Array[float]:
	if n == 0:
		return [0.0, 1.0]
	var z2: float = Z * Z
	var den: float = 1.0 + z2 / n
	var centre: float = (score + z2 / (2.0 * n)) / den
	var half: float = Z * sqrt(score * (1.0 - score) / n + z2 / (4.0 * n * n)) / den
	return [centre - half, centre + half]


## امتیاز بازیکن p از رکورد: برد ۱، مساوی ۰٫۵، باخت ۰.
static func _score(rec: Dictionary, p: int) -> float:
	if rec["winner"] == MatchState.DRAW:
		return 0.5
	return 1.0 if rec["winner"] == p else 0.0


static func _bump(table: Dictionary, key: String, score: float) -> void:
	var row: Dictionary = table.get(key, {"n": 0, "score": 0.0})
	row["n"] += 1
	row["score"] += score
	table[key] = row


## جدول‌ها: cards/commanders/letters/locations (کلید -> {n, rate, lo, hi, ...}) و کلی.
static func aggregate(records: Array[Dictionary]) -> Dictionary:
	var deck_t: Dictionary = {}
	var play_t: Dictionary = {}
	var turn_sum: Dictionary = {}
	var cmd_t: Dictionary = {}
	var let_t: Dictionary = {}
	var loc_t: Dictionary = {}
	var seat0: float = 0.0
	var first6: float = 0.0
	var first6_n: int = 0
	var draws: int = 0
	var turns: int = 0
	var reasons: Dictionary = {}
	for rec: Dictionary in records:
		var w: int = rec["winner"]
		draws += 1 if w == MatchState.DRAW else 0
		turns += rec["turns"]
		reasons[rec["reason"]] = reasons.get(rec["reason"], 0) + 1
		seat0 += _score(rec, 0)
		if rec["first6"] >= 0:
			first6 += _score(rec, rec["first6"])
			first6_n += 1
		for p: int in 2:
			var sc: float = _score(rec, p)
			for id: String in rec["decks"][p]:
				_bump(deck_t, id, sc)
			var seen: Dictionary = {}
			for pl: Array in rec["played"][p]:
				if not seen.has(pl[0]):
					seen[pl[0]] = true
					_bump(play_t, pl[0], sc)
					turn_sum[pl[0]] = turn_sum.get(pl[0], 0) + pl[1]
			_bump(cmd_t, rec["cmds"][p], sc)
			if rec["cmds"][p] == "hirtashk":
				_bump(let_t, rec["letters"][p] if rec["letters"][p] != "" else "(default)", sc)
		for loc: int in rec["locs"].size():
			var ahead: int = rec["loc_win"][loc]
			if ahead == 0:
				continue
			var side: int = 0 if ahead > 0 else 1
			_bump(loc_t, rec["locs"][loc], _score(rec, side))
	var cards: Dictionary = {}
	for id: String in deck_t:
		var d: Dictionary = deck_t[id]
		var pl: Dictionary = play_t.get(id, {"n": 0, "score": 0.0})
		var ci: Array[float] = wilson(pl["score"] / maxf(pl["n"], 1), pl["n"])
		cards[id] = {"n_deck": d["n"], "wr_deck": d["score"] / d["n"], "n_played": pl["n"],
			"wr_played": pl["score"] / maxf(pl["n"], 1), "lo": ci[0], "hi": ci[1],
			"play_rate": float(pl["n"]) / d["n"], "avg_turn": float(turn_sum.get(id, 0)) / maxf(pl["n"], 1),
			"flag": "high" if ci[0] > FLAG_HI else ("low" if ci[1] < FLAG_LO else "")}
	return {"matches": records.size(), "cards": cards, "commanders": _rates(cmd_t), "letters": _rates(let_t),
		"locations": _rates(loc_t), "seat0_rate": seat0 / maxf(records.size(), 1), "first6_rate": first6 / maxf(first6_n, 1),
		"draw_rate": float(draws) / maxf(records.size(), 1), "avg_turns": float(turns) / maxf(records.size(), 1), "reasons": reasons}


static func _rates(t: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in t:
		var r: Dictionary = t[k]
		var ci: Array[float] = wilson(r["score"] / r["n"], r["n"])
		out[k] = {"n": r["n"], "rate": r["score"] / r["n"], "lo": ci[0], "hi": ci[1]}
	return out


## جدول متنی (مارک‌داون) مرتب بر اساس نرخ برد.
static func format(stats: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("matches=%d seat0_rate=%.3f first_reveal_t6_rate=%.3f draw_rate=%.3f avg_turns=%.2f reasons=%s" % [
		stats["matches"], stats["seat0_rate"], stats["first6_rate"], stats["draw_rate"], stats["avg_turns"], str(stats["reasons"])])
	lines.append("\n| card | n_deck | WR deck | n_played | WR played | 95% CI | play rate | avg turn | flag |\n|---|---|---|---|---|---|---|---|---|")
	var ids: Array = stats["cards"].keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return stats["cards"][a]["wr_played"] > stats["cards"][b]["wr_played"])
	for id: String in ids:
		var c: Dictionary = stats["cards"][id]
		lines.append("| %s | %d | %.1f%% | %d | %.1f%% | %.1f-%.1f | %.0f%% | %.2f | %s |" % [id, c["n_deck"], 100 * c["wr_deck"],
			c["n_played"], 100 * c["wr_played"], 100 * c["lo"], 100 * c["hi"], 100 * c["play_rate"], c["avg_turn"], c["flag"]])
	for key: String in ["commanders", "letters", "locations"]:
		lines.append("\n| " + key + " | n | win rate | 95% CI |\n|---|---|---|---|")
		var ks: Array = stats[key].keys()
		ks.sort_custom(func(a: String, b: String) -> bool: return stats[key][a]["rate"] > stats[key][b]["rate"])
		for k: String in ks:
			var r: Dictionary = stats[key][k]
			lines.append("| %s | %d | %.1f%% | %.1f-%.1f |" % [k, r["n"], 100 * r["rate"], 100 * r["lo"], 100 * r["hi"]])
	return "\n".join(lines)
