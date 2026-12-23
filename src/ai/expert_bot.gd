class_name ExpertBot
extends Bot
## بات خبره: چند «دنیا»ی فرضی از دست پنهان حریف می‌سازد (حریف = GreedyBot)، با beam search لیست حرکت‌ها را
## می‌سازد، میانگین ارزیابی را در دنیاها می‌گیرد و با دما/اشتباه انسانی یکی از بهترین‌ها را برمی‌گزیند.
## قطعی و فقط صحیح: همه‌ی تصادف از Pcg32 با seed سازنده است، بودجه با «شمارش شبیه‌سازی» (نه زمان) اعمال می‌شود و
## تقسیم‌ها صحیح (گرد به سمت صفر) است تا پورت TypeScript عیناً همان نتیجه را بدهد.

## برتری بیش از این در یک سنگر ارزش اضافه ندارد.
const MARGIN_CAP: int = 5
## ارزش برد/باخت نهایی در ارزیابی (واحد: ۱۰۰۰ = یک امتیاز قدرت).
const WIN_SCORE: int = 100000
## کمترین بهبود ارزیابی برای مصرف فرمان.
const FARMAN_GAIN: int = 2500
## سهمی از بودجه (permille) که برای ساخت دنیاها مصرف می‌شود و سهمی که برای فرمان کنار می‌ماند.
const WORLD_SHARE: int = 400
const FARMAN_SHARE: int = 100
## سهمی از بودجه (permille) که برای rollout گزینه‌های برتر کنار می‌ماند.
const ROLLOUT_SHARE: int = 500
## ارزش برد/باخت در rollout (تا هم‌مقیاس با ارزیابی ایستا بماند).
const ROLLOUT_WIN: int = 12000
## چند گزینه‌ی برتر برای انتخاب نهایی.
const TOP_K: int = 6
## عدم‌قطعیت نتیجه‌ی بازی: ۴۰٪ در نوبت صفر تا ۱۰۰٪ در نوبت ۶ (permille).
const CERT_BASE: int = 800
const CERT_RANGE: int = 200
## logistic(k/2) به permille برای k = 0..8 (درون‌یابی خطی).
const SQUASH: Array[int] = [500, 622, 731, 818, 881, 924, 953, 971, 982]
## حد عقب‌نشینی: برد کمتر از ۵٪.
const RETREAT_WIN: int = 50
const RETREAT_MIN_TURN: int = 4
## دست‌کم این تعداد سنگر عقب (باخته منهای برده).
const RETREAT_BEHIND: int = 2
## «کمی عقب» برای رجز بلوف: برد بین این دو مقدار.
const BLUFF_MIN_WIN: int = 250
const BLUFF_MAX_WIN: int = 480

var profile: BotProfile
var rng: Pcg32
## تعداد resolve_turn در آخرین تحلیل (شامل پاسخ‌های حریصانه) و مجموع عمر بات.
var last_sims: int = 0
var total_sims: int = 0

var _worlds: Array[Dictionary] = []
var _sims: int = 0
var _plan: Dictionary = {}


func _init(profile_value: BotProfile, seed_value: int) -> void:
	profile = profile_value
	rng = Pcg32.new(seed_value)


func choose(state: MatchState, p: int) -> Array[PlayAction]:
	var plan: Dictionary = _get_plan(state, p)
	_plan = {}
	var out: Array[PlayAction] = []
	out.assign(plan["actions"])
	return out


## رجز: اگر برد برآوردی ≥ آستانه (با کمی سختگیری برای گروی بالا) یا بلوف وقتی کمی عقب است.
func wants_rajaz(state: MatchState, p: int) -> bool:
	if state.phase != MatchState.PHASE_ACTION or state.turn >= RulesEngine.LAST_TURN or state.rajaz_used[p]:
		return false
	var win: int = int(_get_plan(state, p)["win"])
	var need: int = profile.rajaz_confidence_permille
	var s: int = state.stake
	while s > 1:
		need += 30
		s >>= 1
	if win >= need:
		return true
	if win >= BLUFF_MIN_WIN and win <= BLUFF_MAX_WIN:
		return rng.range_int(0, 999) < profile.bluff_permille
	return false


## عقب‌نشینی فقط وقتی گرو قبلاً دو برابر شده، نوبت ۴ یا ۵ است، بات همین حالا بیشتر سنگرها را باخته و حتی بهترین حرکتش
## هم امیدی ندارد. نوبت آخر همیشه رو می‌شود: کسی که کارت آخرش را گذاشته باید نتیجه‌اش را ببیند.
func wants_retreat(state: MatchState, p: int) -> bool:
	if state.phase != MatchState.PHASE_ACTION or state.turn < RETREAT_MIN_TURN or state.turn >= RulesEngine.LAST_TURN or state.stake <= 1:
		return false
	if _lead(state, p) > -RETREAT_BEHIND:
		return false
	return int(_get_plan(state, p)["hope"]) <= RETREAT_WIN


## سنگرهای برده منهای سنگرهای باخته، روی تخته‌ی کنونی.
static func _lead(state: MatchState, p: int) -> int:
	var lead: int = 0
	for loc: int in state.locations.size():
		lead += signi(RulesEngine.location_power(state, loc, p) - RulesEngine.location_power(state, loc, 1 - p))
	return lead


## تقسیم صحیح با گرد به سمت صفر (مثل Math.trunc در TypeScript).
static func _div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return a / b


# ---------- تحلیل ----------

func _get_plan(state: MatchState, p: int) -> Dictionary:
	var key: String = _signature(state, p)
	if _plan.is_empty() or _plan["key"] != key:
		_plan = _analyze(state, p)
		_plan["key"] = key
	return _plan


## امضای وضعیت قابل‌تصمیم (بدون گرو/رجز) تا رجز پیش از choose همان تحلیل را دوباره مصرف کند.
func _signature(state: MatchState, p: int) -> String:
	var parts: PackedStringArray = PackedStringArray([str(p), str(state.turn), str(state.players[p].farr), str(state.players[p].farman_used)])
	for side: int in 2:
		var hand: PackedStringArray = PackedStringArray()
		for c: CardInstance in state.players[side].hand:
			hand.append(str(c.uid))
		parts.append(",".join(hand))
	for loc: LocationState in state.locations:
		for side: int in 2:
			var on: PackedStringArray = PackedStringArray()
			for c: CardInstance in loc.cards[side]:
				on.append("%d.%d" % [c.uid, c.power()])
			parts.append(",".join(on))
	return "|".join(parts)


func _analyze(state: MatchState, p: int) -> Dictionary:
	_sims = 0
	_build_worlds(state, p)
	var pool: Array[Dictionary] = []
	var budget: int = profile.sim_budget
	var reserve: int = _div(budget * ROLLOUT_SHARE, 1000) + (0 if state.players[p].farman_used else _div(budget * FARMAN_SHARE, 1000))
	var empty: Array[PlayAction] = []
	pool.append(_candidate(empty, p, 0))
	var seen: Dictionary = {"": true}
	var frontier: Array[Dictionary] = [pool[0]]
	var stop: bool = false
	while not frontier.is_empty() and not stop:
		var next: Array[Dictionary] = []
		for base: Dictionary in frontier:
			var base_acts: Array[PlayAction] = []
			base_acts.assign(base["acts"])
			for c: CardInstance in state.players[p].hand:
				if _uses(base_acts, c.uid):
					continue
				for loc: int in state.locations.size():
					var trial: Array[PlayAction] = base_acts.duplicate()
					trial.append(PlayAction.make(c.uid, loc))
					var key: String = _key(trial)
					if seen.has(key) or not RulesEngine.validate_actions(state, p, trial).is_empty():
						continue
					seen[key] = true
					if _sims + _worlds.size() > budget - reserve:
						stop = true
						break
					var cand: Dictionary = _candidate(trial, p, pool.size())
					pool.append(cand)
					next.append(cand)
				if stop:
					break
			if stop:
				break
		next.sort_custom(_better)
		frontier = next.slice(0, profile.beam)
	pool.sort_custom(_better)
	if not state.players[p].farman_used:
		_try_farman(state, p, pool, budget - _div(budget * ROLLOUT_SHARE, 1000))
		pool.sort_custom(_better)
	pool = _rollouts(state, p, pool, budget)
	var pick: Dictionary = _pick(pool)
	last_sims = _sims
	total_sims += _sims
	var hope: int = 0
	for cand: Dictionary in pool:
		hope = maxi(hope, int(cand["win"]))
	return {"actions": pick["acts"], "win": pick["win"], "hope": hope}


## ساخت دنیاها: دست حریف از کارت‌های ندیده‌اش (دست + deck) نمونه‌گیری می‌شود و بقیه به deck برمی‌گردد.
func _build_worlds(state: MatchState, p: int) -> void:
	_worlds.clear()
	var q: int = 1 - p
	var hand_n: int = state.players[q].hand.size()
	var plays_max: int = mini(hand_n, state.players[q].farr)
	var bound: int = 1 + (plays_max + 1) * hand_n * state.locations.size()
	for k: int in profile.samples:
		if k > 0 and _sims + bound > _div(profile.sim_budget * WORLD_SHARE, 1000):
			break
		var w: MatchState = state.copy()
		var pool: Array[CardInstance] = w.players[q].hand.duplicate()
		pool.append_array(w.players[q].deck)
		rng.shuffle(pool)
		var hand: Array[CardInstance] = []
		hand.assign(pool.slice(0, hand_n))
		var rest: Array[CardInstance] = []
		rest.assign(pool.slice(hand_n))
		w.players[q].hand = hand
		w.players[q].deck = rest
		var greedy: GreedyBot = GreedyBot.new()
		var reply: Array[PlayAction] = greedy.choose(w, q)
		_sims += greedy.sims
		_worlds.append({"state": w, "opp": reply})


## ارزیابی یک لیست حرکت: میانگین ارزش و برآورد برد (permille) در همه‌ی دنیاها.
func _candidate(acts: Array[PlayAction], p: int, idx: int) -> Dictionary:
	var sum: int = 0
	var win: int = 0
	for w: Dictionary in _worlds:
		var opp: Array[PlayAction] = w["opp"]
		_sims += 1
		var r: TurnResult = RulesEngine.resolve_turn(w["state"], acts if p == 0 else opp, opp if p == 0 else acts)
		if not r.error.is_empty():
			sum += -WIN_SCORE * 2
			continue
		sum += _value(r.state, p)
		win += _win_permille(r.state, p)
	var n: int = _worlds.size()
	return {"acts": acts, "v": _div(sum, n), "win": _div(win, n), "idx": idx}


## ترتیب: ارزش بیشتر اول؛ تساوی با ترتیب تولید (پایدار و قطعی).
static func _better(a: Dictionary, b: Dictionary) -> bool:
	if a["v"] != b["v"]:
		return a["v"] > b["v"]
	return a["idx"] < b["idx"]


static func _uses(acts: Array[PlayAction], uid: int) -> bool:
	for a: PlayAction in acts:
		if not a.farman and a.card_uid == uid:
			return true
	return false


static func _key(acts: Array[PlayAction]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for a: PlayAction in acts:
		parts.append("%s%d.%d" % ["f" if a.farman else "", a.card_uid, a.location])
	return ",".join(parts)


# ---------- ارزیابی ----------

## ارزش وضعیت پس از نوبت از دید p (۱۰۰۰ = یک امتیاز قدرت). وزن‌ها از شخصیت می‌آید.
func _value(s: MatchState, p: int) -> int:
	var q: int = 1 - p
	if s.phase == MatchState.PHASE_ENDED:
		var smooth: int = 0
		for loc: int in s.locations.size():
			smooth += 1000 * clampi(RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, q), -3, 3)
		if s.winner == p:
			return WIN_SCORE + smooth
		return (-WIN_SCORE + smooth) if s.winner == q else smooth
	var cert: int = CERT_BASE + _div(CERT_RANGE * s.turn, RulesEngine.LAST_TURN)
	var v: int = 0
	var best: int = 0
	var safe: int = 0
	for loc: int in s.locations.size():
		var d: int = RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, q)
		var term: int = profile.w_lead * signi(d) + profile.w_margin * clampi(d, -MARGIN_CAP, MARGIN_CAP)
		if loc >= s.turn:
			term = _div(term * profile.w_unknown, 1000)
		v += _div(term * cert, 1000)
		best = maxi(best, clampi(d, 0, 2 * MARGIN_CAP))
		if d >= 2:
			safe += 1
	v += profile.w_total * clampi(RulesEngine.total_power(s, p) - RulesEngine.total_power(s, q), -30, 30)
	if s.turn >= 3:
		v += profile.w_concentrate * best
	v += profile.w_spread * safe
	return v + _hand_value(s, p) - _hand_value(s, q)


## ارزش کارت‌های نگه‌داشته: کارت‌ها به ترتیب قدرت در فرّ نوبت‌های باقی‌مانده جا داده می‌شوند (best-fit)؛
## فقط قدرتِ کارت‌هایی که جا می‌شوند × w_hold. نوبت ۶ = صفر (فرّ باقی نیست).
func _hand_value(s: MatchState, p: int) -> int:
	var bins: Array[int] = []
	for t: int in range(s.turn + 1, RulesEngine.LAST_TURN + 1):
		bins.append(t)
	var cards: Array[CardInstance] = s.players[p].hand.duplicate()
	cards.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		return a.power_base > b.power_base or (a.power_base == b.power_base and a.uid < b.uid))
	var fitted: int = 0
	for c: CardInstance in cards:
		var cost: int = RulesEngine.card_cost(s, c)
		var at: int = -1
		for i: int in bins.size():
			if bins[i] >= cost and (at < 0 or bins[i] < bins[at]):
				at = i
		if at >= 0:
			bins[at] -= cost
			fitted += c.power_base
	return fitted * profile.w_hold


## برآورد برد p در permille: پایان‌یافته = ۰/۵۰۰/۱۰۰۰؛ وگرنه جمع برتری‌های سنگر به نسبت نوبت‌های باقی‌مانده، با logistic.
func _win_permille(s: MatchState, p: int) -> int:
	if s.phase == MatchState.PHASE_ENDED:
		if s.winner == MatchState.DRAW:
			return 500
		return 1000 if s.winner == p else 0
	var x: int = 0
	for loc: int in s.locations.size():
		var d: int = RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, 1 - p)
		x += 1000 * clampi(d, -8, 8) + 2000 * signi(d)
	return _squash(_div(x, 3 + 2 * (RulesEngine.LAST_TURN - s.turn)))


## logistic(x/1000) به permille با درون‌یابی خطی روی SQUASH (قرینه برای منفی).
static func _squash(x: int) -> int:
	var a: int = absi(x)
	var i: int = mini(_div(a, 500), SQUASH.size() - 2)
	var frac: int = mini(a - i * 500, 500)
	var y: int = SQUASH[i] + _div((SQUASH[i + 1] - SQUASH[i]) * frac, 500)
	return y if x >= 0 else 1000 - y


# ---------- rollout ----------

## beam گزینه‌ی برتر را تا پایان بازی با سیاست ساده‌ی هر دو طرف جلو می‌برد (همان دنیاها) و ارزش را با ارزیابی ایستا می‌آمیزد
## (۳:۱ به نفع rollout). بقیه‌ی گزینه‌ها ارزیابی ایستای خود را با میانگین تغییرِ گزینه‌های rollout‌شده تعدیل می‌کنند تا هم‌مقیاس بمانند.
## گزینه‌ای که rollout کاملش در بودجه جا نشود دست‌نخورده می‌ماند.
func _rollouts(state: MatchState, p: int, pool: Array[Dictionary], budget: int) -> Array[Dictionary]:
	var per_world: int = 1 + 2 * (RulesEngine.LAST_TURN - state.turn)
	var done: int = 0
	var delta: int = 0
	var out: Array[Dictionary] = []
	for i: int in pool.size():
		var cand: Dictionary = (pool[i] as Dictionary).duplicate()
		if i < profile.beam and _sims + per_world * _worlds.size() <= budget:
			var sum: int = 0
			for w: Dictionary in _worlds:
				sum += _rollout_value(w, cand["acts"], p)
			var blended: int = _div(int(cand["v"]) + 3 * _div(sum, _worlds.size()), 4)
			delta += blended - int(cand["v"])
			cand["v"] = blended
			done += 1
		out.append(cand)
	if done > 0:
		for i: int in range(done, out.size()):
			out[i]["v"] = int(out[i]["v"]) + _div(delta, done)
	out.sort_custom(_better)
	return out


func _rollout_value(w: Dictionary, acts: Array[PlayAction], p: int) -> int:
	var opp: Array[PlayAction] = w["opp"]
	_sims += 1
	var r: TurnResult = RulesEngine.resolve_turn(w["state"], acts if p == 0 else opp, opp if p == 0 else acts)
	if not r.error.is_empty():
		return -ROLLOUT_WIN * 2
	var s: MatchState = r.state
	while s.phase != MatchState.PHASE_ENDED:
		var b: TurnResult = RulesEngine.begin_turn(s)
		if not b.error.is_empty():
			break
		_sims += 1
		var a0: Array[PlayAction] = _policy(b.state, 0)
		var a1: Array[PlayAction] = _policy(b.state, 1)
		var step: TurnResult = RulesEngine.resolve_turn(b.state, a0, a1)
		if not step.error.is_empty():
			break
		s = step.state
	var v: int = 0
	var q: int = 1 - p
	for loc: int in s.locations.size():
		v += 1000 * clampi(RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, q), -3, 3)
	if s.winner == p:
		return ROLLOUT_WIN + v
	return (-ROLLOUT_WIN + v) if s.winner == q else v


## سیاست rollout (بدون شبیه‌سازی): کارت‌ها به ترتیب قدرت، هرکدام در سنگری با کمترین برتری خودی که جا دارد، تا فرّ تمام شود.
func _policy(s: MatchState, side: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	var hand: Array[CardInstance] = s.players[side].hand.duplicate()
	hand.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		return a.power_base > b.power_base or (a.power_base == b.power_base and a.uid < b.uid))
	var left: int = s.players[side].farr
	for c: CardInstance in hand:
		if RulesEngine.card_cost(s, c) > left:
			continue
		var at: int = -1
		var at_d: int = 0
		for loc: int in s.locations.size():
			var trial: Array[PlayAction] = out.duplicate()
			trial.append(PlayAction.make(c.uid, loc))
			if not RulesEngine.validate_actions(s, side, trial).is_empty():
				continue
			var d: int = RulesEngine.location_power(s, loc, side) - RulesEngine.location_power(s, loc, 1 - side)
			if at < 0 or d < at_d:
				at = loc
				at_d = d
		if at >= 0:
			out.append(PlayAction.make(c.uid, at))
			left -= RulesEngine.card_cost(s, c)
	return out


# ---------- فرمان ----------

## هر هدف قانونی فرمان را روی بهترین لیست امتحان می‌کند (در بودجه)؛ اگر ≥ FARMAN_GAIN بهتر بود، گزینه‌ی تازه به pool می‌رود.
func _try_farman(state: MatchState, p: int, pool: Array[Dictionary], budget: int) -> void:
	var base: Dictionary = pool[0]
	var base_acts: Array[PlayAction] = []
	base_acts.assign(base["acts"])
	var ab: Dictionary = Farman.ability(state, p)
	var target: String = String(ab.get("target", ""))
	var uids: Array[int] = [0]
	var locs: Array[int] = [0]
	if target.begins_with("chosen_"):
		uids = _farman_uids(state, p, base_acts, target)
		if ab.get("effect", "") == "move":
			locs = [0, 1, 2]
	var best: Dictionary = {}
	var best_v: int = int(base["v"]) + FARMAN_GAIN - 1
	for uid: int in uids:
		for loc: int in locs:
			var trial: Array[PlayAction] = base_acts.duplicate()
			trial.append(PlayAction.make_farman(uid, loc))
			if not RulesEngine.validate_actions(state, p, trial).is_empty():
				continue
			if _sims + _worlds.size() > budget:
				return
			var cand: Dictionary = _candidate(trial, p, pool.size() + 1000000)
			if cand["v"] > best_v:
				best_v = cand["v"]
				best = cand
	if not best.is_empty():
		pool.append(best)


func _farman_uids(state: MatchState, p: int, acts: Array[PlayAction], target: String) -> Array[int]:
	var uids: Array[int] = []
	match target:
		"chosen_card_mine":
			for a: PlayAction in acts:
				uids.append(a.card_uid)
			for loc: LocationState in state.locations:
				for c: CardInstance in loc.cards[p]:
					uids.append(c.uid)
		"chosen_card_enemy":
			for loc: LocationState in state.locations:
				for c: CardInstance in loc.cards[1 - p]:
					uids.append(c.uid)
		"chosen_destroyed_card_mine":
			for c: CardInstance in state.players[p].graveyard:
				uids.append(c.uid)
	return uids


# ---------- انتخاب نهایی ----------

## از TOP_K گزینه‌ی برتر: با احتمال blunder_permille یک «اشتباه نزدیک» (فاصله ≤ BLUNDER_MAX_GAP، بدون «هیچ‌کاری» وقتی بهترین حرکت دارد)،
## وگرنه نمونه‌گیری وزنی: وزن = ۱۰۲۴ >> (۴·فاصله/دما) با درون‌یابی خطی (نیمه شدن به‌ازای هر دما/۴). دما صفر = بهترین.
## همیشه دو عدد از rng مصرف می‌شود تا جریان تصادف با پورت هم‌ردیف بماند.
func _pick(pool: Array[Dictionary]) -> Dictionary:
	var top: Array[Dictionary] = pool.slice(0, TOP_K)
	var best: Dictionary = top[0]
	var roll_blunder: int = rng.range_int(0, 999)
	var roll_weight: int = rng.range_int(0, 1023)
	if roll_blunder < profile.blunder_permille:
		var alt: Array[Dictionary] = []
		for i: int in range(1, top.size()):
			var cand: Dictionary = top[i]
			if best["v"] - cand["v"] <= profile.blunder_gap and (not (cand["acts"] as Array).is_empty() or (best["acts"] as Array).is_empty()):
				alt.append(cand)
		if not alt.is_empty():
			return alt[roll_weight % alt.size()]
	if profile.temperature_permille <= 0:
		return best
	var weights: Array[int] = []
	var total: int = 0
	for cand: Dictionary in top:
		var w: int = _weight(int(best["v"]) - int(cand["v"]), profile.temperature_permille)
		weights.append(w)
		total += w
	var r: int = _div(roll_weight * total, 1024)
	for i: int in top.size():
		if r < weights[i]:
			return top[i]
		r -= weights[i]
	return best


static func _weight(gap: int, temperature: int) -> int:
	var scaled: int = gap * 4
	var shift: int = mini(_div(scaled, temperature), 10)
	var floor_w: int = 1024 >> shift
	return maxi(1, floor_w - _div(_div(floor_w, 2) * (scaled % temperature), temperature))
