class_name DestroyEffect
extends RefCounted
## destroy: کارت‌های سنگرِ قفل‌شده (جنگل گیلان، lock_cards) نابود نمی‌شوند. هدف‌ها از سنگر به گورستان صاحبشان می‌روند؛ power_mods و cost_mod صفر می‌شود.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	for c: CardInstance in Targets.cards(ctx, ab):
		for loc: int in ctx.state.locations.size():
			var side: Array[CardInstance] = ctx.state.locations[loc].cards[c.owner]
			if side.has(c) and RulesEngine.active_rule(ctx.state, loc).get("effect", "") != "lock_cards":
				side.erase(c)
				c.power_mods = 0
				c.cost_mod = 0
				c.power_ongoing = 0
				ctx.state.players[c.owner].graveyard.append(c)
				ctx.events.append(GameEvent.make("card_destroyed", {"player": c.owner, "uid": c.uid, "location": loc}))
				break
