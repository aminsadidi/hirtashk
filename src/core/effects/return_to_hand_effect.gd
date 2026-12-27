class_name ReturnToHandEffect
extends RefCounted
## return_to_hand: هدف‌ها از زمین به دست صاحبشان برمی‌گردند (همه‌ی تغییرهایشان پاک می‌شود). از سنگر قفل یا با دست پر انجام نمی‌شود.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var s: MatchState = ctx.state
	for c: CardInstance in Targets.cards(ctx, ab):
		var loc: int = RulesEngine.location_of(s, c)
		var hand: Array[CardInstance] = s.players[c.owner].hand
		if loc < 0:
			continue
		if MoveEffect.locked(s, loc) or hand.size() >= RulesEngine.MAX_HAND:
			ctx.blocked(c, "locked" if MoveEffect.locked(s, loc) else "hand_full")
			continue
		s.locations[loc].cards[c.owner].erase(c)
		reset(c)
		hand.append(c)
		ctx.events.append(GameEvent.make("card_returned", {"player": c.owner, "uid": c.uid, "location": loc}))


## کارتی که زمین را ترک می‌کند به حالت پایه برمی‌گردد.
static func reset(c: CardInstance) -> void:
	c.power_mods = 0
	c.cost_mod = 0
	c.power_ongoing = 0
	c.hidden_until = 0
