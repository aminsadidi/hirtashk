class_name RandomBot
extends Bot
## بات تصادفی: کارت‌های دست را به ترتیب تصادفی با سنگر تصادفی امتحان می‌کند و هرچه قانونی بماند نگه می‌دارد.

var rng: Pcg32


func _init(seed_value: int = 0) -> void:
	rng = Pcg32.new(seed_value)


func choose(state: MatchState, p: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	var uids: Array = []
	for c: CardInstance in state.players[p].hand:
		uids.append(c.uid)
	rng.shuffle(uids)
	var locs: Array = range(state.locations.size())
	for uid: int in uids:
		rng.shuffle(locs)
		for loc: int in locs:
			out.append(PlayAction.make(uid, loc))
			if RulesEngine.validate_actions(state, p, out).is_empty():
				break
			out.pop_back()
	return out
