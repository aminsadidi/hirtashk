class_name Ongoing
extends RefCounted
## اثرهای «پایدار» و «پیوند»: بعد از همه‌ی on_revealها، سهم پایدار قدرت همه‌ی کارت‌ها از نو حساب می‌شود.
## قدرت کارت = power_base + power_mods (دائمی، از on_reveal) + power_ongoing (همین‌جا حساب می‌شود).
## ترتیب دقیق: docs/engine-spec.md.

const ERA_BOND_SIZE: int = 3
const ERA_BOND_POWER: int = 3


## power_ongoing همه‌ی کارت‌های روی زمین را از نو می‌سازد و برای هر تغییر رویداد power_changed می‌دهد.
static func recompute(ctx: EffectContext) -> void:
	var s: MatchState = ctx.state
	var bonus: Dictionary = {}       # uid -> int
	var no_gain: Dictionary = {}     # uid -> true
	var no_loss: Dictionary = {}     # uid -> true
	for src: Array in _sources(ctx):
		var c: CardInstance = src[0]
		var sub: EffectContext = _sub(ctx, c, src[1])
		for ab: Dictionary in _passive(s, c):
			for t: CardInstance in Targets.cards(sub, ab):
				match ab["effect"]:
					"add_power":
						bonus[t.uid] = bonus.get(t.uid, 0) + int(ab.get("amount", 0))
					"block_power_gain":
						no_gain[t.uid] = true
					"prevent_power_loss":
						no_loss[t.uid] = true
	for src: Array in _sources(ctx):
		var c: CardInstance = src[0]
		var value: int = bonus.get(c.uid, 0)
		if value > 0 and no_gain.has(c.uid):
			value = 0
		if value < 0 and no_loss.has(c.uid):
			value = 0
		if value != c.power_ongoing:
			var delta: int = value - c.power_ongoing
			c.power_ongoing = value
			ctx.events.append(GameEvent.make("power_changed", {"uid": c.uid, "delta": delta, "power": c.power()}))


## آیا تغییر delta (از on_reveal) روی کارت c مجاز است؟ «قدرت اضافه نمی‌گیرد» / «قدرتش کم نمی‌شود».
static func allows(ctx: EffectContext, c: CardInstance, delta: int) -> bool:
	var effect: String = "block_power_gain" if delta > 0 else "prevent_power_loss"
	for src: Array in _sources(ctx):
		for ab: Dictionary in _passive(ctx.state, src[0]):
			if ab["effect"] == effect and Targets.cards(_sub(ctx, src[0], src[1]), ab).has(c):
				return false
	return true


## مجموع قدرت بازیکن p در سنگر loc، به‌علاوه‌ی پیوند دوره (۳ کارت یا بیشتر از یک دوره = +۳).
static func location_power(s: MatchState, loc: int, p: int) -> int:
	var total: int = 0
	var eras: Dictionary = {}
	for c: CardInstance in s.locations[loc].cards[p]:
		total += c.power()
		var era: String = (s.db.cards[c.def_id] as CardDef).era
		eras[era] = eras.get(era, 0) + 1
	for count: int in eras.values():
		if count >= ERA_BOND_SIZE:
			return total + ERA_BOND_POWER
	return total


## کارت‌های رو‌شده روی زمین به ترتیب قطعی: سنگر ۰..۲، بازیکن ۰ سپس ۱، ترتیب گذاشتن. هر عضو [card, loc].
static func _sources(ctx: EffectContext) -> Array[Array]:
	var out: Array[Array] = []
	for loc: int in ctx.state.locations.size():
		for p: int in 2:
			for c: CardInstance in ctx.state.locations[loc].cards[p]:
				if not ctx.unrevealed.has(c.uid):
					out.append([c, loc])
	return out


static func _passive(s: MatchState, c: CardInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ab: Dictionary in (s.db.cards[c.def_id] as CardDef).abilities:
		if ab["trigger"] == "ongoing" or ab["trigger"] == "bond":
			out.append(ab)
	return out


static func _sub(ctx: EffectContext, c: CardInstance, loc: int) -> EffectContext:
	var sub: EffectContext = EffectContext.new()
	sub.state = ctx.state
	sub.events = ctx.events
	sub.unrevealed = ctx.unrevealed
	sub.source = c
	sub.owner = c.owner
	sub.location = loc
	return sub
