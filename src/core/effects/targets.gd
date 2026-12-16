class_name Targets
extends RefCounted
## انتخاب هدف کارت‌ها برای یک ability (target + condition). ترتیب خروجی قطعی است: docs/engine-spec.md.


## کارت‌های هدف. هدف‌های random_* یک کارت (یا هیچ) برمی‌گردانند و فقط وقتی کاندید هست rng مصرف می‌کنند.
static func cards(ctx: EffectContext, ab: Dictionary) -> Array[CardInstance]:
	var target: String = ab.get("target", "self")
	var me: int = ctx.owner
	var foe: int = 1 - me
	var here: int = ctx.location
	var pool: Array[CardInstance] = []
	match target:
		"self":
			pool.append(ctx.source)
		"cards_mine_this_location":
			pool = _at(ctx, here, me)
		"other_cards_mine_this_location":
			pool = _at(ctx, here, me)
			pool.erase(ctx.source)
		"enemy_cards_this_location", "random_enemy_this_location":
			pool = _at(ctx, here, foe)
		"cards_this_location", "all_cards_this_location":
			pool = _at(ctx, here, 0) + _at(ctx, here, 1)
		"cards_mine":
			pool = _all(ctx, me)
		"cards_enemy":
			pool = _all(ctx, foe)
		"random_enemy_adjacent_location":
			for loc: int in [here - 1, here + 1]:
				if loc >= 0 and loc < ctx.state.locations.size():
					pool.append_array(_at(ctx, loc, foe))
		"cards_in_hand_mine":
			pool = ctx.state.players[me].hand.duplicate()
		_:
			assert(false, "unknown target: " + target)
	if not source_condition(ctx, ab.get("condition", {})):
		return []
	pool = _filter(ctx, pool, ab.get("condition", {}))
	if target.begins_with("random_") and not pool.is_empty():
		var pick: CardInstance = pool[ctx.state.rng.range_int(0, pool.size() - 1)]
		pool = [pick]
	return pool


## بازیکن هدف برای اثرهای سطح بازیکن (draw, add_farr).
static func player(ctx: EffectContext, ab: Dictionary) -> int:
	return 1 - ctx.owner if ab.get("target", "player_mine") == "player_enemy" else ctx.owner


## کارت‌های رو‌شده‌ی بازیکن p در سنگر loc، به ترتیب گذاشتن.
static func _at(ctx: EffectContext, loc: int, p: int) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for c: CardInstance in ctx.state.locations[loc].cards[p]:
		if not ctx.unrevealed.has(c.uid) and not c.is_hidden(ctx.state.turn):
			out.append(c)
	return out


static func _all(ctx: EffectContext, p: int) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for loc: int in ctx.state.locations.size():
		out.append_array(_at(ctx, loc, p))
	return out


## شرط‌های وابسته به منبع (نه به هدف): only_card_mine_this_location، card_in_this_location (+ side: mine/enemy/any).
static func source_condition(ctx: EffectContext, cond: Dictionary) -> bool:
	if cond.get("only_card_mine_this_location", false) and _at(ctx, ctx.location, ctx.owner).size() != 1:
		return false
	if cond.has("card_in_this_location"):
		var side: String = cond.get("side", "mine")
		var pool: Array[CardInstance] = []
		if side != "enemy":
			pool.append_array(_at(ctx, ctx.location, ctx.owner))
		if side != "mine":
			pool.append_array(_at(ctx, ctx.location, 1 - ctx.owner))
		for c: CardInstance in pool:
			if c.def_id == cond["card_in_this_location"]:
				return true
		return false
	return true


## شرط‌های پشتیبانی‌شده: era, kind, card_id, cost (هزینه‌ی پایه برابر), cost_max (هزینه‌ی پایه حداکثر).
static func _filter(ctx: EffectContext, pool: Array[CardInstance], cond: Dictionary) -> Array[CardInstance]:
	if cond.is_empty():
		return pool
	var out: Array[CardInstance] = []
	for c: CardInstance in pool:
		var d: CardDef = ctx.state.db.cards[c.def_id]
		if cond.has("era") and d.era != cond["era"]:
			continue
		if cond.has("kind") and d.kind != cond["kind"]:
			continue
		if cond.has("card_id") and d.id != cond["card_id"]:
			continue
		if cond.has("cost") and d.cost != cond["cost"]:
			continue
		if cond.has("cost_max") and d.cost > cond["cost_max"]:
			continue
		out.append(c)
	return out
