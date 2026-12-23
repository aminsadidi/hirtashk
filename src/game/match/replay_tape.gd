class_name ReplayTape
extends RefCounted
## نبرد جاری را نوبت به نوبت ضبط می‌کند؛ پایان نبرد به ReplayStore می‌رود.

var frames: Array = []
var _open: Dictionary = {}


## پیش از حل نوبت: وضعیت و حرکت‌های بازیکن.
func before(session: MatchSession) -> void:
	_open = {"state": snapshot(session), "moves": session.pending.map(func(a: PlayAction) -> Dictionary: return a.to_dict())}


func after(events: Array[GameEvent]) -> void:
	if _open.is_empty() or events.is_empty():
		return
	_open["events"] = GameEvent.list_to_dicts(events)
	frames.append(_open)
	_open = {}


## {} اگر هیچ نوبتی بازی نشده.
func finish(session: MatchSession, opponent: String, face: String, now: int) -> Dictionary:
	if frames.is_empty() or session.state.winner < 0:
		return {}
	var s: MatchState = session.state
	var hero: CardInstance = ResultScreen.battle_hero(s, 0)
	return {"frames": frames, "final": snapshot(session), "winner": s.winner, "reason": s.end_reason,
		"margin": RulesEngine.total_power(s, 0) - RulesEngine.total_power(s, 1),
		"hero": hero.def_id if hero != null else "", "opponent": opponent, "face": face, "at": now}


## وضعیت بدون چیزهایی که دیده نمی‌شوند (دسته‌ها، دست حریف)؛ فقط شمارشان می‌ماند.
static func snapshot(session: MatchSession) -> Dictionary:
	var d: Dictionary = session.state.to_dict()
	d["counts"] = [session.deck_left(), session.opponent_hand_left()]
	for p: Dictionary in d["players"]:
		p["deck"] = []
		p["graveyard"] = []
	d["players"][1]["hand"] = []
	return d
