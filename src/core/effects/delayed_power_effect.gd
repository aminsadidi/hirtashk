class_name DelayedPowerEffect
extends RefCounted
## delayed_power (عیار): اگر نوبت بعد صاحبش کارت دیگری در همین سنگر نگذارد، در پایان آن نوبت +amount.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	var s: MatchState = ctx.state
	s.pending.append({"turn": s.turn + 1, "uid": ctx.source.uid, "owner": ctx.owner, "location": ctx.location,
		"played": s.locations[ctx.location].played[ctx.owner], "amount": int(ab.get("amount", 0))})


## پایان نوبت: موردهای این نوبت بررسی و حذف می‌شوند (به ترتیب ثبت).
static func settle(ctx: EffectContext) -> void:
	var s: MatchState = ctx.state
	var kept: Array[Dictionary] = []
	for e: Dictionary in s.pending:
		if e["turn"] > s.turn:
			kept.append(e)
			continue
		var c: CardInstance = RulesEngine.find_in(s.locations[e["location"]].cards[e["owner"]], e["uid"])
		if c != null and s.locations[e["location"]].played[e["owner"]] == e["played"]:
			AddPowerEffect.change(ctx, c, e["amount"])
	s.pending = kept
