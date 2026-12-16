class_name MoveEffect
extends RefCounted
## جابه‌جایی کارت روی زمین به سنگر دیگر. از سنگرِ قفل‌شده (lock_cards) یا به آن، یا به سنگر پر انجام نمی‌شود.


static func move(ctx: EffectContext, c: CardInstance, to: int) -> bool:
	var s: MatchState = ctx.state
	var from: int = RulesEngine.location_of(s, c)
	if from < 0 or from == to or to < 0 or to >= s.locations.size():
		return false
	if _locked(s, from) or _locked(s, to):
		return false
	if s.locations[to].cards[c.owner].size() >= RulesEngine.location_capacity(s, to, c.owner):
		return false
	s.locations[from].cards[c.owner].erase(c)
	s.locations[to].cards[c.owner].append(c)
	ctx.events.append(GameEvent.make("card_moved", {"player": c.owner, "uid": c.uid, "from": from, "to": to}))
	return true


static func _locked(s: MatchState, loc: int) -> bool:
	return RulesEngine.active_rule(s, loc).get("effect", "") == "lock_cards"
