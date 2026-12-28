class_name MoveEffect
extends RefCounted
## جابه‌جایی کارت روی زمین به سنگر دیگر. از سنگرِ قفل‌شده (lock_cards) یا به آن، یا به سنگر پر انجام نمی‌شود.
## move (از توانایی): to = random_other_location (تصادفی بین سنگرهای مجاز) یا most_empty_location
## (سنگری که بیشترین خانه‌ی خالی را دارد، بیشتر از سنگر فعلی؛ تساوی = اندیس کمتر).


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var s: MatchState = ctx.state
	for c: CardInstance in Targets.cards(ctx, ab):
		var from: int = RulesEngine.location_of(s, c)
		var options: Array[int] = []
		for loc: int in s.locations.size():
			if _can(s, c, from, loc):
				options.append(loc)
		if options.is_empty():
			ctx.blocked(c, "locked" if locked(s, from) else "no_room")
			continue
		var to: int = -1
		if ab.get("to", "") == "most_empty_location":
			var best: int = _free(s, from, c.owner)
			for loc: int in options:
				if _free(s, loc, c.owner) > best:
					best = _free(s, loc, c.owner)
					to = loc
		else:
			to = options[s.rng.range_int(0, options.size() - 1)]
		if to >= 0:
			move(ctx, c, to)


static func move(ctx: EffectContext, c: CardInstance, to: int) -> bool:
	var s: MatchState = ctx.state
	var from: int = RulesEngine.location_of(s, c)
	if not _can(s, c, from, to):
		return false
	s.locations[from].cards[c.owner].erase(c)
	s.locations[to].cards[c.owner].append(c)
	ctx.events.append(GameEvent.make("card_moved", {"player": c.owner, "uid": c.uid, "from": from, "to": to}))
	return true


static func locked(s: MatchState, loc: int) -> bool:
	return RulesEngine.active_rule(s, loc).get("effect", "") == "lock_cards"


static func _can(s: MatchState, c: CardInstance, from: int, to: int) -> bool:
	if from < 0 or from == to or to < 0 or to >= s.locations.size():
		return false
	return not locked(s, from) and not locked(s, to) and _free(s, to, c.owner) > 0


static func _free(s: MatchState, loc: int, p: int) -> int:
	return RulesEngine.location_capacity(s, loc, p) - s.locations[loc].cards[p].size()
