class_name DrawEffect
extends RefCounted
## draw: بازیکن هدف amount کارت (پیش‌فرض ۱) می‌کشد، با همان قانون دست پر / deck خالی.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var p: int = Targets.player(ctx, ab)
	for i: int in int(ab.get("amount", 1)):
		RulesEngine.draw_card(ctx.state, p, ctx.events)
