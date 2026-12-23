class_name ReplaySession
extends MatchSession
## پخش یک نبرد ضبط‌شده: نه موتور نوبتی حل می‌کند، نه جایزه‌ای هست؛ فقط وضعیت‌های ذخیره‌شده پشت هم می‌آیند.

## نبردی که تخته‌ی بعدی پخش می‌کند ({} = هیچ) و صفحه‌ای که بعد از آن باز می‌شود.
static var next: Dictionary = {}
static var back_to: String = ""

var entry: Dictionary = {}
var _at: int = 0
var _deck_left: int = 0
var _their_hand: int = 0


## null اگر داده خراب است یا کارتی از آن دیگر در بازی نیست.
static func open(from: Dictionary) -> ReplaySession:
	var db: ContentDb = PlayerData.content()
	var views: Array = (from["frames"] as Array).map(func(f: Dictionary) -> Dictionary: return f["state"]) + [from["final"]]
	for d: Dictionary in views:
		if not _known(d, db):
			return null
	var s: ReplaySession = ReplaySession.new()
	s.entry = from
	s._load(views[0])
	return s


static func _known(d: Dictionary, db: ContentDb) -> bool:
	if not (d.get("players") is Array and d.get("locations") is Array and (d["players"] as Array).size() == 2):
		return false
	for l: Dictionary in d["locations"]:
		if bool(l["revealed"]) and not db.locations.has(l["def_id"]):
			return false
		for c: Dictionary in l["cards"][0] + l["cards"][1]:
			if c["def_id"] != ContentCardFactory.HIDDEN_ID and not db.cards.has(c["def_id"]):
				return false
	for p: Dictionary in d["players"]:
		if not db.commanders.has(p["commander_id"]) or (p["hand"] as Array).any(func(c: Dictionary) -> bool: return not db.cards.has(c["def_id"])):
			return false
	return true


func _load(d: Dictionary) -> void:
	state = MatchState.from_dict(d)
	state.db = PlayerData.content()
	pending = []
	var counts: Array = d.get("counts", [0, 0])
	_deck_left = int(counts[0])
	_their_hand = int(counts[1])


func has_turn() -> bool:
	return _at < (entry["frames"] as Array).size()


## حرکت‌های ضبط‌شده‌ی بازیکن روی تخته می‌آیند.
func show_moves() -> void:
	pending = []
	for m: Dictionary in entry["frames"][_at]["moves"]:
		pending.append(PlayAction.from_dict(m))


## نوبت جاری تمام: وضعیت بعدی می‌نشیند و رویدادها برای پویانمایی برمی‌گردند.
func end_turn() -> Array[GameEvent]:
	if not has_turn():
		return []
	var events: Array[GameEvent] = GameEvent.list_from_dicts(entry["frames"][_at]["events"])
	_at += 1
	_load(entry["frames"][_at]["state"] if has_turn() else entry["final"])
	return events


func end_turn_async() -> Array[GameEvent]:
	return end_turn()


func deck_left() -> int:
	return _deck_left


func opponent_hand_left() -> int:
	return _their_hand


func can_rajaz() -> bool:
	return false


func retreat() -> void:
	pass
