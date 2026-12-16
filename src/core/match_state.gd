class_name MatchState
extends RefCounted
## کل وضعیت مسابقه؛ فقط داده، قابل تبدیل به/از Dictionary.

const PHASE_SETUP: String = "setup"
const PHASE_ACTION: String = "action"
const PHASE_RESOLVED: String = "resolved"

## مرجع محتوا؛ سریال نمی‌شود. بعد از from_dict باید دوباره تنظیم شود.
var db: ContentDb
var seed_value: int = 0
var turn: int = 0
## setup (بعد از new_match) -> action (بعد از begin_turn) -> resolved (بعد از resolve_turn).
var phase: String = PHASE_SETUP
var next_uid: int = 1
var rng: Pcg32
var players: Array[PlayerState] = []
var locations: Array[LocationState] = []


func to_dict() -> Dictionary:
	var ps: Array = []
	for p: PlayerState in players:
		ps.append(p.to_dict())
	var ls: Array = []
	for l: LocationState in locations:
		ls.append(l.to_dict())
	return {"seed": Pcg32.to_hex(seed_value), "turn": turn, "phase": phase, "next_uid": next_uid, "rng": rng.to_dict(), "players": ps, "locations": ls}


static func from_dict(d: Dictionary) -> MatchState:
	var s: MatchState = MatchState.new()
	s.seed_value = Pcg32.from_hex(d["seed"])
	s.turn = int(d["turn"])
	s.phase = d["phase"]
	s.next_uid = int(d["next_uid"])
	s.rng = Pcg32.from_dict(d["rng"])
	for p: Variant in d["players"]:
		s.players.append(PlayerState.from_dict(p))
	for l: Variant in d["locations"]:
		s.locations.append(LocationState.from_dict(l))
	return s


## کپی عمیق (همراه با db)؛ موتور همیشه روی کپی کار می‌کند تا ورودی دست‌نخورده بماند.
func copy() -> MatchState:
	var c: MatchState = MatchState.from_dict(to_dict())
	c.db = db
	return c
