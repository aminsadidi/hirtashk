class_name EffectRegistry
extends RefCounted
## نام effect -> پیاده‌سازی. اثر ناشناخته (هنوز پیاده نشده) هیچ کاری نمی‌کند و false برمی‌گرداند.


static func apply(ctx: EffectContext, ab: Dictionary) -> bool:
	match ab.get("effect", ""):
		"add_power":
			AddPowerEffect.apply(ctx, ab)
		"draw":
			DrawEffect.apply(ctx, ab)
		"destroy":
			DestroyEffect.apply(ctx, ab)
		"cost_mod":
			CostModEffect.apply(ctx, ab)
		"add_farr":
			AddFarrEffect.apply(ctx, ab)
		"set_power":
			for c: CardInstance in Targets.cards(ctx, ab):
				AddPowerEffect.change(ctx, c, int(ab.get("amount", 0)) - c.power())
		"move":
			MoveEffect.apply(ctx, ab)
		"return_to_hand":
			ReturnToHandEffect.apply(ctx, ab)
		"extra_slot":
			var amount: int = ab.get("amount", 1)
			ctx.state.locations[ctx.location].extra_slots[ctx.owner] += amount
			ctx.events.append(GameEvent.make("slot_added", {"player": ctx.owner, "location": ctx.location, "amount": amount}))
		"next_card_discount":
			if ctx.source != null and ctx.followed.has(ctx.source.uid):
				return true # کارت بعدی همین نوبت آمده و ارزان حساب شده
			ctx.state.players[ctx.owner].discount += int(ab.get("amount", 1))
			ctx.events.append(GameEvent.make("discount_added", {"player": ctx.owner, "amount": int(ab.get("amount", 1))}))
		"delayed_power":
			DelayedPowerEffect.apply(ctx, ab)
		_:
			return false
	return true
