class_name Ongoing
extends RefCounted
## اثرهای «پایدار» و «پیوند»: بعد از همه‌ی on_revealها، سهم پایدار قدرت همه‌ی کارت‌ها از نو حساب می‌شود.
## قدرت کارت = power_base + power_mods (دائمی، از on_reveal) + power_ongoing (همین‌جا حساب می‌شود).
## ترتیب دقیق: docs/engine-spec.md.

const ERA_BOND_SIZE: int = 3
const ERA_BOND_POWER: int = 3
## فقط این اثرها در محاسبه‌ی قدرت پایدار شرکت دارند (بقیه مثل forbid_play یا revive_once جای دیگری اجرا می‌شوند).
const POWER_EFFECTS: Array[String] = ["add_power", "block_power_gain", "prevent_power_loss"]


## power_ongoing همه‌ی کارت‌های روی زمین را از نو می‌سازد و برای هر تغییر رویداد power_changed می‌دهد.
static func recompute(ctx: EffectContext) -> void:
	var gain: Dictionary = {}        # uid -> int (جمع سهم‌های مثبت)
	var loss: Dictionary = {}        # uid -> int (جمع سهم‌های منفی)
	var no_gain: Dictionary = {}     # uid -> true
	var no_loss: Dictionary = {}     # uid -> true
	for item: Array in _abilities(ctx):
		var ab: Dictionary = item[1]
		for t: CardInstance in Targets.cards(item[0], ab):
			match ab["effect"]:
				"add_power":
					var amount: int = int(ab.get("amount", 0)) * int(item[2])
					var part: Dictionary = gain if amount > 0 else loss
					part[t.uid] = part.get(t.uid, 0) + amount
				"block_power_gain":
					no_gain[t.uid] = true
				"prevent_power_loss":
					no_loss[t.uid] = true
	for c: CardInstance in _cards(ctx):
		var value: int = (0 if no_gain.has(c.uid) else int(gain.get(c.uid, 0))) + (0 if no_loss.has(c.uid) else int(loss.get(c.uid, 0)))
		if value != c.power_ongoing:
			var delta: int = value - c.power_ongoing
			c.power_ongoing = value
			ctx.events.append(GameEvent.make("power_changed", {"uid": c.uid, "delta": delta, "power": c.power()}))


## آیا تغییر delta (از on_reveal) روی کارت c مجاز است؟ «قدرت اضافه نمی‌گیرد» / «قدرتش کم نمی‌شود».
static func allows(ctx: EffectContext, c: CardInstance, delta: int) -> bool:
	var effect: String = "block_power_gain" if delta > 0 else "prevent_power_loss"
	for item: Array in _abilities(ctx):
		if item[1]["effect"] == effect and Targets.cards(item[0], item[1]).has(c):
			return false
	return true


## مجموع قدرت بازیکن p در سنگر loc، به‌علاوه‌ی پیوند دوره (۳ کارت یا بیشتر از یک دوره = +۳).
static func location_power(s: MatchState, loc: int, p: int) -> int:
	return shown_power(s, s.locations[loc].cards[p].filter(func(c: CardInstance) -> bool: return not c.is_hidden(s.turn)))


## عددی که کنار سنگر دیده می‌شود: جمع قدرت این کارت‌ها با پیوند دوره‌شان.
static func shown_power(s: MatchState, pool: Array) -> int:
	var total: int = 0
	var eras: Dictionary = {}
	for c: CardInstance in pool:
		total += c.power()
		var era: String = (s.db.cards[c.def_id] as CardDef).era
		eras[era] = eras.get(era, 0) + 1
	for count: int in eras.values():
		if count >= ERA_BOND_SIZE:
			return total + ERA_BOND_POWER
	return total


## همه‌ی توانایی‌های پایدار فعال به ترتیب قطعی: برای هر سنگر ۰..۲ اول قانون سنگرِ رو‌شده، بعد کارت‌های
## رو‌شده‌ی بازیکن ۰ سپس ۱ به ترتیب گذاشتن. هر عضو [context, ability, ضریب]؛ ضریب ۲ = بیستون برای «پایدار» کارت‌ها.
static func _abilities(ctx: EffectContext) -> Array[Array]:
	var out: Array[Array] = []
	for loc: int in ctx.state.locations.size():
		var rule: Dictionary = RulesEngine.active_rule(ctx.state, loc)
		if rule.get("trigger", "") == "ongoing" and POWER_EFFECTS.has(rule.get("effect", "")):
			out.append([_sub(ctx, null, loc), rule, 1])
		var times: int = 2 if rule.get("effect", "") == "double_ongoing" else 1
		for p: int in 2:
			for c: CardInstance in ctx.state.locations[loc].cards[p]:
				if ctx.unrevealed.has(c.uid) or c.is_hidden(ctx.state.turn):
					continue
				for ab: Dictionary in _passive(ctx.state, c):
					if POWER_EFFECTS.has(ab["effect"]):
						out.append([_sub(ctx, c, loc), ab, times if ab["trigger"] == "ongoing" else 1])
	return out


## کارت‌های رو‌شده روی زمین با همان ترتیب.
static func _cards(ctx: EffectContext) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for loc: int in ctx.state.locations.size():
		for p: int in 2:
			for c: CardInstance in ctx.state.locations[loc].cards[p]:
				if not ctx.unrevealed.has(c.uid) and not c.is_hidden(ctx.state.turn):
					out.append(c)
	return out


static func _passive(s: MatchState, c: CardInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ab: Dictionary in (s.db.cards[c.def_id] as CardDef).abilities:
		if ab["trigger"] == "ongoing" or ab["trigger"] == "bond":
			out.append(ab)
	return out


## context برای منبع c در سنگر loc؛ c = null یعنی قانون خود سنگر (owner = 0، هدف‌هایش دوطرفه‌اند).
static func _sub(ctx: EffectContext, c: CardInstance, loc: int) -> EffectContext:
	var sub: EffectContext = EffectContext.new()
	sub.state = ctx.state
	sub.events = ctx.events
	sub.unrevealed = ctx.unrevealed
	sub.source = c
	sub.owner = c.owner if c != null else 0
	sub.location = loc
	return sub
