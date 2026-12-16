class_name HardBot
extends Bot
## بات سخت: دست حریف را نمی‌بیند؛ چند دست محتمل از کارت‌های ندیده‌اش نمونه می‌گیرد، پاسخ حریصانه‌ی او را حدس می‌زند
## و حرکتی را برمی‌گزیند که در برابر این پاسخ‌ها بهترین امتیاز را دارد.

const SAMPLES: int = 3
## کمترین بهبود امتیاز برای مصرف فرمان.
const FARMAN_GAIN: int = 3
## برتری بیش از این در یک سنگر ارزش اضافه ندارد.
const MARGIN_CAP: int = 5

var rng: Pcg32
var _worlds: Array[Dictionary] = []


func _init(seed_value: int = 0) -> void:
	rng = Pcg32.new(seed_value)


func choose(state: MatchState, p: int) -> Array[PlayAction]:
	_build_worlds(state, p)
	var out: Array[PlayAction] = []
	var best: int = _score(out, p)
	while true:
		var pick: PlayAction = null
		for c: CardInstance in state.players[p].hand:
			for loc: int in state.locations.size():
				var trial: Array[PlayAction] = out.duplicate()
				trial.append(PlayAction.make(c.uid, loc))
				if not RulesEngine.validate_actions(state, p, trial).is_empty():
					continue
				var s: int = _score(trial, p)
				if s > best:
					best = s
					pick = trial[-1]
		if pick == null:
			break
		out.append(pick)
	if not state.players[p].farman_used:
		_try_farman(state, p, out, best)
	return out


## دنیاهای فرضی: حریف دستی تصادفی از کارت‌های بازی‌نشده‌اش دارد و حریصانه بازی می‌کند.
func _build_worlds(state: MatchState, p: int) -> void:
	_worlds.clear()
	var q: int = 1 - p
	for k: int in SAMPLES:
		var w: MatchState = MatchState.from_dict(state.to_dict())
		w.db = state.db
		var pool: Array[CardInstance] = w.players[q].hand.duplicate()
		pool.append_array(w.players[q].deck)
		rng.shuffle(pool)
		var hand: Array[CardInstance] = []
		hand.assign(pool.slice(0, state.players[q].hand.size()))
		w.players[q].hand = hand
		_worlds.append({"state": w, "opp": GreedyBot.new().choose(w, q)})


## میانگین امتیاز حرکت‌ها در همه‌ی دنیاها؛ فرمان‌ها هم در همان لیست‌اند.
func _score(actions: Array[PlayAction], p: int) -> int:
	var sum: int = 0
	for w: Dictionary in _worlds:
		var opp: Array[PlayAction] = w["opp"]
		var r: TurnResult = RulesEngine.resolve_turn(w["state"], actions if p == 0 else opp, opp if p == 0 else actions)
		if not r.error.is_empty():
			return -1000000
		sum += _value(r.state, p)
	@warning_ignore("integer_division")
	return sum / _worlds.size()


## ارزش وضعیت پس از نوبت: سنگرهای برده، حاشیه‌ی محدود، قدرت کل و کمی ارزش برای کارت‌های نگه‌داشته.
func _value(s: MatchState, p: int) -> int:
	var v: int = 0
	for loc: int in s.locations.size():
		var d: int = RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, 1 - p)
		v += 10 * signi(d) + clampi(d, -MARGIN_CAP, MARGIN_CAP)
	@warning_ignore("integer_division")
	v += (RulesEngine.total_power(s, p) - RulesEngine.total_power(s, 1 - p)) / 4
	if s.turn < 6:
		for c: CardInstance in s.players[p].hand:
			@warning_ignore("integer_division")
			v += c.power_base / 4
	return v


## هر هدف قانونی فرمان را امتحان می‌کند؛ اگر دست‌کم FARMAN_GAIN بهتر شد، می‌گیرد.
func _try_farman(state: MatchState, p: int, out: Array[PlayAction], base: int) -> void:
	var uids: Array[int] = [0]
	for a: PlayAction in out:
		uids.append(a.card_uid)
	for side: int in 2:
		for loc: LocationState in state.locations:
			for c: CardInstance in loc.cards[side]:
				uids.append(c.uid)
	for c: CardInstance in state.players[p].graveyard:
		uids.append(c.uid)
	var best: int = base + FARMAN_GAIN - 1
	var pick: PlayAction = null
	for uid: int in uids:
		for loc: int in state.locations.size():
			var trial: Array[PlayAction] = out.duplicate()
			trial.append(PlayAction.make_farman(uid, loc))
			if not RulesEngine.validate_actions(state, p, trial).is_empty():
				continue
			var s: int = _score(trial, p)
			if s > best:
				best = s
				pick = trial[-1]
	if pick != null:
		out.append(pick)
