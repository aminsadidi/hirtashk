class_name MatchState
extends RefCounted
## کل وضعیت مسابقه؛ فقط داده، قابل تبدیل به/از Dictionary.

const PHASE_SETUP: String = "setup"
const PHASE_ACTION: String = "action"
const PHASE_RESOLVED: String = "resolved"
const PHASE_ENDED: String = "ended"
## winner برای مساوی.
const DRAW: int = 2

## مرجع محتوا؛ سریال نمی‌شود. بعد از from_dict باید دوباره تنظیم شود.
var db: ContentDb
var seed_value: int = 0
var turn: int = 0
## setup (بعد از new_match) -> action (بعد از begin_turn) -> resolved (بعد از resolve_turn) -> ... -> ended.
var phase: String = PHASE_SETUP
var next_uid: int = 1
var rng: Pcg32
var players: Array[PlayerState] = []
var locations: Array[LocationState] = []
## گرو (رجز) فعلی؛ بازنده این مقدار را می‌پردازد.
var stake: int = 1
## تعداد رجزهای این نوبت؛ گرو در شروع نوبت بعد به همین تعداد دو برابر می‌شود.
var stake_doubles: int = 0
## آیا هر بازیکن در این نوبت رجز خوانده؟
var rajaz_used: Array[bool] = [false, false]
## -1 = تمام نشده، 0/1 = برنده، DRAW = مساوی.
var winner: int = -1
## "" / locations / total / draw / retreat
var end_reason: String = ""
## اثرهای عقب‌افتاده که در پایان نوبت turn بررسی می‌شوند (عیار): Dictionary با کلیدهای turn, uid, owner, location, played, amount.
var pending: Array[Dictionary] = []


func to_dict() -> Dictionary:
	var ps: Array = []
	for p: PlayerState in players:
		ps.append(p.to_dict())
	var ls: Array = []
	for l: LocationState in locations:
		ls.append(l.to_dict())
	return {"seed": Pcg32.to_hex(seed_value), "turn": turn, "phase": phase, "next_uid": next_uid, "rng": rng.to_dict(), "players": ps, "locations": ls,
		"stake": stake, "stake_doubles": stake_doubles, "rajaz_used": rajaz_used.duplicate(),
		"winner": winner, "end_reason": end_reason, "pending": pending.duplicate(true)}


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
	s.stake = int(d["stake"])
	s.stake_doubles = int(d["stake_doubles"])
	s.rajaz_used = [bool(d["rajaz_used"][0]), bool(d["rajaz_used"][1])]
	s.winner = int(d["winner"])
	s.end_reason = d["end_reason"]
	for e: Variant in d.get("pending", []):
		var item: Dictionary = {}
		for k: String in (e as Dictionary):
			item[k] = int(e[k])
		s.pending.append(item)
	return s


## کپی عمیق (همراه با db)؛ موتور همیشه روی کپی کار می‌کند تا ورودی دست‌نخورده بماند.
## ربات در هر نوبت صدها بار کپی می‌گیرد، پس مستقیم است و از to_dict رد نمی‌شود؛ هر فیلد تازه باید این‌جا هم بیاید.
func copy() -> MatchState:
	var c: MatchState = MatchState.new()
	c.db = db
	c.seed_value = seed_value
	c.turn = turn
	c.phase = phase
	c.next_uid = next_uid
	c.rng = Pcg32.new()
	c.rng.state = rng.state
	c.rng.inc = rng.inc
	for p: PlayerState in players:
		c.players.append(p.copy())
	for l: LocationState in locations:
		c.locations.append(l.copy())
	c.stake = stake
	c.stake_doubles = stake_doubles
	c.rajaz_used = rajaz_used.duplicate()
	c.winner = winner
	c.end_reason = end_reason
	c.pending = pending.duplicate(true)
	return c
