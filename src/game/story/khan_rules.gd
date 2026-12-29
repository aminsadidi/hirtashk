class_name KhanRules
extends RefCounted
## قانون ویژه‌ی خوان‌ها و اثر توشه‌ها روی نبرد داستانی (فقط برابر ربات). مثل Festival پس از begin_turn روی وضعیت می‌نشیند؛
## خود موتور دست نمی‌خورد و نبرد آنلاین هیچ‌وقت اینجا نمی‌آید. هر «اثر» یک دیکشنری است:
## {"op", "who": "me"/"foe"/"both", "turns": [نوبت‌ها] (بی‌آن: فقط نوبت ۱), "n": عدد، و بسته به op: "loc", "card", "era", "min_cost", "max_cost"}

const OPS: Array[String] = ["farr", "draw", "power", "cost", "guard", "join", "lock_farman", "forget", "late", "tire", "wound", "grow", "slots"]
const WHO: Dictionary = {"me": [0], "foe": [1], "both": [0, 1]}
## اثرهایی که یک طلسم می‌تواند از بازیکن دور کند (شناسه‌ی سپر در op ها).
const SHIELDS: Dictionary = {"no_wounds": ["wound", "tire"], "no_forget": ["forget", "late"]}


## فهرست خطاهای یک اثر؛ خالی = معتبر.
static func check(o: Dictionary, db: ContentDb) -> Array[String]:
	var errs: Array[String] = []
	var op: String = str(o.get("op", ""))
	if not OPS.has(op):
		return ["op ناشناخته «%s»" % op]
	if not WHO.has(str(o.get("who", "me"))):
		errs.append("%s: who نامعتبر" % op)
	for t: Variant in o.get("turns", [1]):
		if int(t) < 1 or int(t) > RulesEngine.LAST_TURN:
			errs.append("%s: نوبت نامعتبر" % op)
	if o.has("card") and not db.cards.has(str(o["card"])):
		errs.append("%s: کارت ناشناخته «%s»" % [op, str(o["card"])])
	if (op == "guard" or op == "join") and not o.has("card"):
		errs.append("%s: card لازم است" % op)
	if (op == "guard" or op == "slots") and (int(o.get("loc", -1)) < 0 or int(o.get("loc", -1)) >= MatchConfig.LOCATION_COUNT):
		errs.append("%s: loc نامعتبر" % op)
	return errs


## اثرهای نوبت تازه‌شروع‌شده را روی s می‌نشاند؛ true اگر چیزی برای این نوبت بود.
static func bless(s: MatchState, ops: Array, events: Array[GameEvent]) -> bool:
	var hit: bool = false
	for o: Dictionary in ops:
		var turns: Array = o.get("turns", [1])
		if not turns.any(func(t: Variant) -> bool: return int(t) == s.turn):
			continue
		hit = true
		for p: int in WHO[str(o.get("who", "me"))]:
			_apply(s, p, o, events)
	if hit:
		var ctx: EffectContext = EffectContext.new()
		ctx.state = s
		Ongoing.recompute(ctx)
		events.append_array(ctx.events)
	return hit


## اثرهایی که سپرهای بازیکن (no_wounds، no_forget) از او دور می‌کنند از فهرست قانون خوان برداشته می‌شوند.
static func shielded(ops: Array, shields: Array) -> Array:
	var out: Array = []
	for o: Dictionary in ops:
		var kept: Dictionary = o
		for id: Variant in shields:
			if (SHIELDS.get(str(id), []) as Array).has(o["op"]) and str(o.get("who", "me")) != "foe":
				kept = {}
				if str(o["who"]) == "both": # سپر فقط بازیکن را می‌پوشاند
					kept = o.duplicate()
					kept["who"] = "foe"
		if not kept.is_empty():
			out.append(kept)
	return out


static func _apply(s: MatchState, p: int, o: Dictionary, events: Array[GameEvent]) -> void:
	var ps: PlayerState = s.players[p]
	var n: int = int(o.get("n", 1))
	match str(o["op"]):
		"farr":
			ps.farr = maxi(0, ps.farr + n)
		"draw":
			for i: int in n:
				RulesEngine.draw_card(s, p, events)
		"power":
			for c: CardInstance in ps.hand + ps.deck:
				if _matches(s, c, o):
					c.power_base = maxi(0, c.power_base + n)
		"cost":
			for c: CardInstance in ps.hand + ps.deck:
				if _matches(s, c, o):
					c.cost_mod += n
		"guard":
			var l: LocationState = s.locations[int(o["loc"])]
			l.cards[p].append(_new_card(s, p, str(o["card"]), n))
		"join":
			ps.deck.insert(mini(int(o.get("at", 1)), ps.deck.size()), _new_card(s, p, str(o["card"]), n))
		"lock_farman":
			ps.farman_used = true
		"forget":
			for i: int in n:
				if not ps.deck.is_empty():
					ps.deck.pop_front()
		"late":
			var held: CardInstance = _strongest(ps.hand)
			if held != null:
				ps.hand.erase(held)
				ps.deck.append(held)
		"tire":
			var c: CardInstance = _strongest(ps.hand)
			if c != null:
				c.power_base = maxi(0, c.power_base - n)
		"wound", "grow":
			var target: CardInstance = _strongest(_on_board(s, p))
			if target != null:
				var ctx: EffectContext = EffectContext.new()
				ctx.state = s
				ctx.source = target
				ctx.owner = p
				ctx.location = maxi(RulesEngine.location_of(s, target), 0)
				AddPowerEffect.change(ctx, target, n if str(o["op"]) == "grow" else -n)
				events.append_array(ctx.events)
		"slots":
			s.locations[int(o["loc"])].extra_slots[p] += n


## کارت تازه‌ای که در دسته‌ی هیچ‌کس نبود؛ bonus به قدرت پایه‌اش اضافه می‌شود.
static func _new_card(s: MatchState, p: int, id: String, bonus: int) -> CardInstance:
	var c: CardInstance = CardInstance.new()
	c.uid = s.next_uid
	s.next_uid += 1
	c.def_id = id
	c.owner = p
	c.power_base = maxi(0, (s.db.cards[id] as CardDef).power + bonus)
	return c


static func _matches(s: MatchState, c: CardInstance, o: Dictionary) -> bool:
	var def: CardDef = s.db.cards[c.def_id] as CardDef
	return (not o.has("card") or str(o["card"]) == c.def_id) and (not o.has("era") or str(o["era"]) == def.era) \
		and def.cost >= int(o.get("min_cost", 0)) and def.cost <= int(o.get("max_cost", 99))


## قوی‌ترین کارت؛ در تساوی، اولی.
static func _strongest(cards: Array) -> CardInstance:
	var best: CardInstance = null
	for c: CardInstance in cards:
		if best == null or c.power() > best.power():
			best = c
	return best


static func _on_board(s: MatchState, p: int) -> Array:
	var out: Array = []
	for l: LocationState in s.locations:
		out.append_array(l.cards[p].filter(func(c: CardInstance) -> bool: return not c.is_hidden(s.turn)))
	return out
