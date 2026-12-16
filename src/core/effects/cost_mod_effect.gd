class_name CostModEffect
extends RefCounted
## cost_mod: هزینه‌ی کارت‌های هدف (معمولاً cards_in_hand_mine با شرط) += amount؛ هزینه‌ی نهایی حداقل ۰.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var amount: int = ab.get("amount", 0)
	for c: CardInstance in Targets.cards(ctx, ab):
		c.cost_mod += amount
		ctx.events.append(GameEvent.make("cost_changed", {"uid": c.uid, "delta": amount, "cost": RulesEngine.card_cost(ctx.state, c)}))
