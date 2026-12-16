class_name AddFarrEffect
extends RefCounted
## add_farr: فرّ بازیکن هدف += amount؛ با delay_turns >= 1 برای نوبت بعد ذخیره می‌شود (امیرکبیر).


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var p: int = Targets.player(ctx, ab)
	var amount: int = ab.get("amount", 0)
	var later: bool = int(ab.get("delay_turns", 0)) >= 1
	if later:
		ctx.state.players[p].farr_next += amount
	else:
		ctx.state.players[p].farr += amount
	ctx.events.append(GameEvent.make("farr_added", {"player": p, "amount": amount, "next_turn": later}))
