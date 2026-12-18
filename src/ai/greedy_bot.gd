class_name GreedyBot
extends Bot
## بات حریص: هر بار حرکتی را اضافه می‌کند که امتیاز نتیجه‌ی شبیه‌سازی‌شده (حریف بی‌حرکت) را بیشتر بالا ببرد.

## تعداد فراخوانی resolve_turn از ابتدای عمر بات (برای محاسبه‌ی بودجه‌ی شبیه‌سازی در بات‌های بالاتر).
var sims: int = 0


func choose(state: MatchState, p: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	var best: int = _score(state, p, out)
	while true:
		var pick: PlayAction = null
		for c: CardInstance in state.players[p].hand:
			for loc: int in state.locations.size():
				var cand: PlayAction = PlayAction.make(c.uid, loc)
				var trial: Array[PlayAction] = out.duplicate()
				trial.append(cand)
				if not RulesEngine.validate_actions(state, p, trial).is_empty():
					continue
				var s: int = _score(state, p, trial)
				if s > best:
					best = s
					pick = cand
		if pick == null:
			break
		out.append(pick)
	return out


## امتیاز = ۱۰ × اختلاف سنگرهای برده + اختلاف قدرت کل، پس از حل نوبت با حریف بی‌حرکت.
func _score(state: MatchState, p: int, actions: Array[PlayAction]) -> int:
	sims += 1
	var none: Array[PlayAction] = []
	var r: TurnResult = RulesEngine.resolve_turn(state, actions if p == 0 else none, actions if p == 1 else none)
	if not r.error.is_empty():
		return -1000000
	var s: MatchState = r.state
	var margin: int = 0
	for loc: int in s.locations.size():
		margin += signi(RulesEngine.location_power(s, loc, p) - RulesEngine.location_power(s, loc, 1 - p))
	return 10 * margin + RulesEngine.total_power(s, p) - RulesEngine.total_power(s, 1 - p)
