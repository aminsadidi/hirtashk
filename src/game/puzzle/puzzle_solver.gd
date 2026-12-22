class_name PuzzleSolver
extends RefCounted
## همه‌ی حرکت‌های ممکن بازیکن ۰ در یک نوبت پایانی را با موتور واقعی امتحان می‌کند (برای ساخت و آزمون معماها).


## همه‌ی نقشه‌های معتبر (زیرمجموعه، ترتیب و سنگر)؛ نقشه‌ی خالی هم هست.
static func plans(state: MatchState) -> Array:
	var out: Array = []
	var start: Array[PlayAction] = []
	_grow(state, start, out)
	return out


static func _grow(state: MatchState, plan: Array[PlayAction], out: Array) -> void:
	out.append(plan)
	for card: CardInstance in state.players[0].hand:
		if plan.any(func(a: PlayAction) -> bool: return a.card_uid == card.uid):
			continue
		for loc: int in state.locations.size():
			var next: Array[PlayAction] = plan.duplicate()
			next.append(PlayAction.make(card.uid, loc))
			if RulesEngine.validate_actions(state, 0, next).is_empty():
				_grow(state, next, out)


static func wins(state: MatchState, plan: Array[PlayAction]) -> bool:
	var r: TurnResult = RulesEngine.resolve_turn(state, plan, [])
	return r.ok() and r.state.winner == 0


## چیدمان بدون ترتیب: «uid@سنگر» مرتب‌شده؛ برای شمردن راه‌حل‌های واقعاً متفاوت.
static func layout(plan: Array[PlayAction]) -> String:
	var parts: PackedStringArray = []
	for a: PlayAction in plan:
		parts.append("%d@%d" % [a.card_uid, a.location])
	parts.sort()
	return " ".join(parts)
