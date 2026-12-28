class_name RulesEngine
extends RefCounted
## نقطه‌ی ورود موتور قوانین (خالص و قطعی). ترتیب دقیق هر مرحله: docs/engine-spec.md.

const MAX_HAND: int = 7
const LAST_TURN: int = 6
const DEFAULT_SLOTS: int = 4 ## خانه‌های سنگر بدون تعریف (نمای آنلاین)


## فهرست خطاهای config؛ خالی = معتبر.
static func validate_config(config: MatchConfig) -> Array[String]:
	var errors: Array[String] = []
	if config.db == null:
		errors.append("db تعیین نشده")
		return errors
	if config.decks.size() != 2 or config.commanders.size() != 2 or config.letters.size() != 2:
		errors.append("decks و commanders و letters باید دقیقاً ۲ عضو داشته باشند")
		return errors
	if config.start_hand < 0 or config.start_hand > MatchConfig.DECK_SIZE:
		errors.append("start_hand باید بین ۰ و %d باشد" % MatchConfig.DECK_SIZE)
	for p: int in 2:
		var deck: Array = config.decks[p]
		if deck.size() != MatchConfig.DECK_SIZE:
			errors.append("دک بازیکن %d باید %d کارت باشد (الان %d)" % [p, MatchConfig.DECK_SIZE, deck.size()])
		var seen: Dictionary = {}
		for id: Variant in deck:
			if not id is String or not config.db.cards.has(id):
				errors.append("کارت ناشناخته «%s» در دک بازیکن %d" % [id, p])
			elif seen.has(id):
				errors.append("کارت تکراری «%s» در دک بازیکن %d" % [id, p])
			else:
				seen[id] = true
		if not config.db.commanders.has(config.commanders[p]):
			errors.append("فرمانده ناشناخته «%s»" % config.commanders[p])
		if config.letters[p] != "" and not config.db.letters.has(config.letters[p]):
			errors.append("نامه‌ی ناشناخته «%s»" % config.letters[p])
	for id: String in config.location_pool:
		if not config.db.locations.has(id):
			errors.append("سنگر ناشناخته «%s»" % id)
	if _location_candidates(config).size() < MatchConfig.LOCATION_COUNT:
		errors.append("حداقل %d سنگر لازم است" % MatchConfig.LOCATION_COUNT)
	return errors


## مسابقه‌ی جدید؛ اگر config نامعتبر باشد null (ابتدا validate_config را ببین).
static func new_match(config: MatchConfig, seed_value: int) -> MatchState:
	if not validate_config(config).is_empty():
		return null
	var s: MatchState = MatchState.new()
	s.db = config.db
	s.seed_value = seed_value
	s.rng = Pcg32.new(seed_value)
	for p: int in 2:
		var ps: PlayerState = PlayerState.new()
		ps.commander_id = config.commanders[p]
		ps.letter_id = config.letters[p]
		for id: String in config.decks[p]:
			var c: CardInstance = CardInstance.new()
			c.uid = s.next_uid
			s.next_uid += 1
			c.def_id = id
			c.owner = p
			c.power_base = (config.db.cards[id] as CardDef).power
			ps.deck.append(c)
		s.rng.shuffle(ps.deck)
		for i: int in config.start_hand:
			ps.hand.append(ps.deck.pop_front())
		s.players.append(ps)
	var pool: Array[String] = _location_candidates(config)
	s.rng.shuffle(pool)
	for i: int in MatchConfig.LOCATION_COUNT:
		var l: LocationState = LocationState.new()
		l.def_id = pool[i]
		s.locations.append(l)
	return s


## شروع نوبت بعد: turn+1، رو شدن سنگرِ این نوبت، کشیدن یک کارت برای هر بازیکن، farr = turn.
static func begin_turn(state: MatchState) -> TurnResult:
	if state.turn >= LAST_TURN or state.phase == MatchState.PHASE_ENDED:
		return TurnResult.fail(state, "match_over")
	if state.phase == MatchState.PHASE_ACTION:
		return TurnResult.fail(state, "wrong_phase")
	var r: TurnResult = TurnResult.new()
	var s: MatchState = state.copy()
	r.state = s
	s.turn += 1
	s.phase = MatchState.PHASE_ACTION
	r.events.append(GameEvent.make("turn_started", {"turn": s.turn}))
	var doubles: int = s.stake_doubles + (1 if s.turn == LAST_TURN else 0)
	if doubles > 0:
		s.stake <<= doubles
		r.events.append(GameEvent.make("stake_changed", {"stake": s.stake}))
	s.stake_doubles = 0
	s.rajaz_used = [false, false]
	if s.turn <= s.locations.size():
		var l: LocationState = s.locations[s.turn - 1]
		l.revealed = true
		r.events.append(GameEvent.make("location_revealed", {"location": s.turn - 1, "def_id": l.def_id}))
	for p: int in 2:
		draw_card(s, p, r.events)
		s.players[p].farr = s.turn + s.players[p].farr_next
		s.players[p].farr_next = 0
	return r


## یک کارت از بالای deck به دست؛ اگر دست پر یا deck خالی باشد رد می‌شود (رویداد draw_skipped).
static func draw_card(s: MatchState, p: int, events: Array[GameEvent]) -> void:
	var ps: PlayerState = s.players[p]
	if ps.hand.size() >= MAX_HAND:
		events.append(GameEvent.make("draw_skipped", {"player": p, "reason": "hand_full"}))
	elif ps.deck.is_empty():
		events.append(GameEvent.make("draw_skipped", {"player": p, "reason": "deck_empty"}))
	else:
		var c: CardInstance = ps.deck.pop_front()
		ps.hand.append(c)
		events.append(GameEvent.make("card_drawn", {"player": p, "uid": c.uid}))


## کد خطای اولین حرکت نامعتبر بازیکن p، یا "" اگر همه معتبرند. state تغییر نمی‌کند.
static func validate_actions(s: MatchState, p: int, actions: Array[PlayAction]) -> String:
	if s.phase != MatchState.PHASE_ACTION:
		return "wrong_phase"
	var ps: PlayerState = s.players[p]
	var seen: Dictionary = {}
	var per_loc: Array[int] = [0, 0, 0]
	var more_slots: Array[int] = [0, 0, 0]
	var played: Dictionary = {}
	var farman: PlayAction = null
	for a: PlayAction in actions:
		if a.farman:
			if farman != null:
				return "farman_used"
			farman = a
			continue
		if a.location < 0 or a.location >= s.locations.size():
			return "bad_location"
		if seen.has(a.card_uid):
			return "duplicate_card"
		seen[a.card_uid] = true
		var card: CardInstance = find_in(ps.hand, a.card_uid)
		if card == null:
			return "not_in_hand"
		if not location_allows_play(s, a.location):
			return "location_forbidden"
		per_loc[a.location] += 1
		if s.locations[a.location].cards[p].size() + per_loc[a.location] > location_capacity(s, a.location, p, more_slots[a.location]):
			return "location_full"
		more_slots[a.location] += _slots_added(s, card)
		played[a.card_uid] = a.location
	if total_cost(s, p, actions) > ps.farr:
		return "over_budget"
	if farman != null:
		return Farman.validate(s, p, farman, played, per_loc, more_slots, ps.hand.size() - played.size())
	return ""


## فرّی که این حرکت‌ها به ترتیب گذاشتن می‌برند. کارتی که کارت‌های بعدی را ارزان می‌کند (قائم‌مقام، تهمینه)
## در همان نوبت هم روی کارت‌های بعد از خودش حساب می‌شود.
static func total_cost(s: MatchState, p: int, actions: Array[PlayAction]) -> int:
	var ps: PlayerState = s.players[p]
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	var discount: int = ps.discount
	var cheaper: Array[Dictionary] = []
	var total: int = 0
	for a: PlayAction in actions:
		var c: CardInstance = find_in(ps.hand, a.card_uid) if not a.farman else null
		if c == null:
			continue
		var cost: int = card_cost(s, c)
		for ab: Dictionary in cheaper:
			if not Targets.filter(ctx, [c], ab.get("condition", {})).is_empty():
				cost += int(ab.get("amount", 0))
		total += maxi(0, cost - discount)
		discount = 0
		for ab: Dictionary in _on_reveal_abilities(s, c):
			if ab["effect"] == "next_card_discount":
				discount += int(ab.get("amount", 1))
			elif ab["effect"] == "cost_mod" and ab.get("target", "") == "cards_in_hand_mine":
				cheaper.append(ab)
	return total


## گنجایش سنگر loc برای p با خانه‌هایی که کارت‌های همین نوبت اضافه می‌کنند.
static func planned_capacity(s: MatchState, loc: int, p: int, actions: Array[PlayAction]) -> int:
	var more: int = 0
	for a: PlayAction in actions:
		var c: CardInstance = find_in(s.players[p].hand, a.card_uid) if not a.farman and a.location == loc else null
		if c != null:
			more += _slots_added(s, c)
	return location_capacity(s, loc, p, more)


## خانه‌ای که این کارت با ورودش به سنگر خودش اضافه می‌کند (معمار تخت جمشید)؛ کارت بعدی همان نوبت هم در آن جا می‌شود.
static func _slots_added(s: MatchState, c: CardInstance) -> int:
	var more: int = 0
	for ab: Dictionary in _on_reveal_abilities(s, c):
		if ab["effect"] == "extra_slot":
			more += int(ab.get("amount", 1))
	return more


static func _on_reveal_abilities(s: MatchState, c: CardInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def: CardDef = s.db.cards.get(c.def_id) as CardDef
	if def != null:
		out.assign(def.abilities.filter(func(ab: Dictionary) -> bool: return ab["trigger"] == "on_reveal"))
	return out


## حل نوبت: اعتبارسنجی هر دو، گذاشتن کارت‌ها، رو کردن به ترتیب و اجرای on_reveal. ترتیب دقیق: docs/engine-spec.md.
static func resolve_turn(state: MatchState, actions_p0: Array[PlayAction], actions_p1: Array[PlayAction]) -> TurnResult:
	var actions: Array = [actions_p0, actions_p1]
	for p: int in 2:
		var err: String = validate_actions(state, p, actions[p])
		if not err.is_empty():
			return TurnResult.fail(state, err, p)
	var r: TurnResult = TurnResult.new()
	var s: MatchState = state.copy()
	r.state = s
	var first: int = reveal_first(s)
	r.events.append(GameEvent.make("reveal_order", {"first": first}))
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	ctx.events = r.events
	for p: int in 2:
		var before: int = -1
		for a: PlayAction in actions[p]:
			if a.farman:
				continue
			var c: CardInstance = find_in(s.players[p].hand, a.card_uid)
			s.players[p].hand.erase(c)
			var l: LocationState = s.locations[a.location]
			l.cards[p].append(c)
			l.played[p] += 1
			if l.played[p] == 1:
				ctx.first_here[c.uid] = true
			ctx.unrevealed[c.uid] = true
			s.players[p].discount = 0
			if before >= 0:
				ctx.followed[before] = true
			before = c.uid
	for p: int in [first, 1 - first]:
		for a: PlayAction in actions[p]:
			if not a.farman:
				_reveal(ctx, p, a)
	for p: int in [first, 1 - first]:
		for a: PlayAction in actions[p]:
			if a.farman:
				Farman.apply(ctx, p, a)
	_end_of_turn(ctx)
	Ongoing.recompute(ctx)
	s.phase = MatchState.PHASE_RESOLVED
	if s.turn == LAST_TURN:
		_finish(s, r.events)
	return r


## رجز: بازیکن p گرو را از نوبت بعد دو برابر می‌کند؛ هر بازیکن یک بار در هر نوبت، نه در نوبت آخر.
static func rajaz(state: MatchState, p: int) -> TurnResult:
	if state.phase != MatchState.PHASE_ACTION:
		return TurnResult.fail(state, "wrong_phase", p)
	if state.turn >= LAST_TURN:
		return TurnResult.fail(state, "last_turn", p)
	if state.rajaz_used[p]:
		return TurnResult.fail(state, "rajaz_used", p)
	var r: TurnResult = TurnResult.new()
	r.state = state.copy()
	r.state.rajaz_used[p] = true
	r.state.stake_doubles += 1
	r.events.append(GameEvent.make("rajaz", {"player": p, "stake_next": r.state.stake << r.state.stake_doubles}))
	return r


## عقب‌نشینی: بازیکن p هر وقت مسابقه تمام نشده می‌بازد و فقط گرو فعلی را می‌پردازد.
static func retreat(state: MatchState, p: int) -> TurnResult:
	if state.phase == MatchState.PHASE_ENDED:
		return TurnResult.fail(state, "match_over", p)
	var r: TurnResult = TurnResult.new()
	r.state = state.copy()
	_end(r.state, 1 - p, "retreat", r.events)
	return r


## پایان بعد از نوبت ۶: بیشتر سنگر برده، وگرنه مجموع قدرت بیشتر، وگرنه مساوی. سنگر مساوی مال هیچ‌کس نیست.
static func _finish(s: MatchState, events: Array[GameEvent]) -> void:
	var won: Array[int] = [0, 0]
	for loc: int in s.locations.size():
		var a: int = location_power(s, loc, 0)
		var b: int = location_power(s, loc, 1)
		if a != b:
			won[0 if a > b else 1] += 1
	if won[0] != won[1]:
		_end(s, 0 if won[0] > won[1] else 1, "locations", events)
		return
	var t0: int = total_power(s, 0)
	var t1: int = total_power(s, 1)
	if t0 != t1:
		_end(s, 0 if t0 > t1 else 1, "total", events)
	else:
		_end(s, MatchState.DRAW, "draw", events)


static func _end(s: MatchState, winner: int, reason: String, events: Array[GameEvent]) -> void:
	s.winner = winner
	s.end_reason = reason
	s.phase = MatchState.PHASE_ENDED
	events.append(GameEvent.make("match_ended", {"winner": winner, "reason": reason, "stake": s.stake}))


## بازیکنی که اول رو می‌کند: جلوتر در مجموع قدرت (پیش از گذاشتن کارت‌های این نوبت)؛ تساوی = rng.range_int(0, 1).
static func reveal_first(s: MatchState) -> int:
	var t0: int = total_power(s, 0)
	var t1: int = total_power(s, 1)
	if t0 != t1:
		return 0 if t0 > t1 else 1
	return s.rng.range_int(0, 1)


static func total_power(s: MatchState, p: int) -> int:
	var total: int = 0
	for loc: int in s.locations.size():
		total += location_power(s, loc, p)
	return total


static func location_power(s: MatchState, loc: int, p: int) -> int:
	return Ongoing.location_power(s, loc, p)


static func _reveal(ctx: EffectContext, p: int, a: PlayAction) -> void:
	var c: CardInstance = find_in(ctx.state.locations[a.location].cards[p], a.card_uid)
	ctx.unrevealed.erase(c.uid)
	ctx.source = c
	ctx.owner = p
	ctx.location = a.location
	ctx.events.append(GameEvent.make("card_revealed", {"player": p, "uid": c.uid, "def_id": c.def_id, "location": a.location}))
	var l: LocationState = ctx.state.locations[a.location]
	var kept: Array[Dictionary] = []
	for b: Dictionary in l.next_card_buffs:
		if b["owner"] == p:
			AddPowerEffect.change(ctx, c, b["amount"])
		else:
			kept.append(b)
	l.next_card_buffs = kept
	var rule: Dictionary = active_rule(ctx.state, a.location)
	if rule.get("target", "") == "first_card_each_side" and ctx.first_here.has(c.uid):
		AddPowerEffect.change(ctx, c, int(rule.get("amount", 0)))
	for ab: Dictionary in (ctx.state.db.cards[c.def_id] as CardDef).abilities:
		if ab["trigger"] == "on_reveal":
			EffectRegistry.apply(ctx, ab)


## قانون‌های end_of_turn سنگرهای رو‌شده، سنگر ۰..۲ (مثل خلیج فارس).
static func _end_of_turn(ctx: EffectContext) -> void:
	DelayedPowerEffect.settle(ctx)
	for loc: int in ctx.state.locations.size():
		var rule: Dictionary = active_rule(ctx.state, loc)
		if rule.get("trigger", "") == "end_of_turn":
			ctx.source = null
			ctx.owner = 0
			ctx.location = loc
			EffectRegistry.apply(ctx, rule)


static func find_in(cards: Array[CardInstance], uid: int) -> CardInstance:
	for c: CardInstance in cards:
		if c.uid == uid:
			return c
	return null


## اندیس سنگری که کارت c در آن است، یا -1.
static func location_of(s: MatchState, c: CardInstance) -> int:
	for loc: int in s.locations.size():
		if s.locations[loc].cards[c.owner].has(c):
			return loc
	return -1


static func location_of_uid(s: MatchState, p: int, uid: int) -> int:
	var c: CardInstance = board_card(s, p, uid)
	return -1 if c == null else location_of(s, c)


## کارت uid بازیکن p روی زمین، یا null.
static func board_card(s: MatchState, p: int, uid: int) -> CardInstance:
	for l: LocationState in s.locations:
		var c: CardInstance = find_in(l.cards[p], uid)
		if c != null:
			return c
	return null


static func card_cost(s: MatchState, c: CardInstance) -> int:
	var def: CardDef = s.db.cards.get(c.def_id) as CardDef # نمای آنلاین: کارت پنهان حریف "hidden" تعریف ندارد
	return 0 if def == null else maxi(0, def.cost + c.cost_mod)


## تعداد خانه‌ی بازیکن p در سنگر loc (slots سنگر + خانه‌های اضافه‌ی او + more).
static func location_capacity(s: MatchState, loc: int, p: int, more: int = 0) -> int:
	var l: LocationState = s.locations[loc]
	var def: LocationDef = s.db.locations.get(l.def_id) as LocationDef if l.revealed else null # سنگر پنهان چهار خانه نشان می‌دهد، نه راز خودش را
	var cap: int = (def.slots if def != null else DEFAULT_SLOTS) + l.extra_slots[p] + more
	for c: CardInstance in l.cards[1 - p]:
		if not c.is_hidden(s.turn):
			for ab: Dictionary in (s.db.cards[c.def_id] as CardDef).abilities:
				if ab["effect"] == "limit_enemy_slots":
					cap = mini(cap, int(ab["amount"]))
	return cap


## سنگر پنهان هیچ قانونی ندارد؛ سنگر رو‌شده با forbid_play در نوبت‌های condition.turns بسته است.
static func location_allows_play(s: MatchState, loc: int) -> bool:
	var l: LocationState = s.locations[loc]
	if not l.revealed:
		return true
	var rule: Dictionary = active_rule(s, loc)
	if rule.get("effect", "") != "forbid_play":
		return true
	return not (rule.get("condition", {}) as Dictionary).get("turns", []).has(s.turn)


## قانون سنگر loc اگر رو شده باشد، وگرنه {} (سنگر پنهان هیچ قانونی ندارد).
static func active_rule(s: MatchState, loc: int) -> Dictionary:
	var l: LocationState = s.locations[loc]
	return (s.db.locations[l.def_id] as LocationDef).rule if l.revealed else {}


static func _location_candidates(config: MatchConfig) -> Array[String]:
	var out: Array[String] = []
	if config.location_pool.is_empty():
		var keys: Array = config.db.locations.keys()
		keys.sort()
		for k: String in keys:
			if not (config.db.locations[k] as LocationDef).story_only:
				out.append(k)
	else:
		out.assign(config.location_pool)
	return out
