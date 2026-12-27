class_name AddPowerEffect
extends RefCounted
## add_power: قدرت هدف‌ها += amount (منفی = کم کردن). هدف next_card_mine_this_location یک «طلب» برای کارت بعدی ثبت می‌کند.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var amount: int = ab.get("amount", 0)
	if ab.get("target", "") == "next_card_mine_this_location":
		ctx.state.locations[ctx.location].next_card_buffs.append({"owner": ctx.owner, "amount": amount})
		return
	for c: CardInstance in Targets.cards(ctx, ab):
		change(ctx, c, amount)


## تنها راه تغییر دائمی قدرت در موتور. «کم نمی‌شود» / «اضافه نمی‌گیرد» (Ongoing.allows) تغییر را بی‌اثر می‌کند (false).
static func change(ctx: EffectContext, c: CardInstance, delta: int) -> bool:
	if delta == 0:
		return false
	if not Ongoing.allows(ctx, c, delta):
		ctx.blocked(c, "no_gain" if delta > 0 else "no_loss")
		return false
	c.power_mods += delta
	ctx.events.append(GameEvent.make("power_changed", {"uid": c.uid, "delta": delta, "power": c.power()}))
	return true
