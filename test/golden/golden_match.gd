class_name GoldenMatch
extends RefCounted
## پخش یک مسابقه‌ی ضبط‌شده (test/golden/matches/*.json). قالب: docs/engine-spec.md بخش Golden matches.

## سنگرهایی که هنگام ضبط این مسابقه‌ها در بازی بود؛ سنگر تازه قرعه‌ی سنگرهای ضبط‌شده را عوض نمی‌کند.
const RECORDED_LOCATIONS: Array[String] = ["arg_bam", "bisotun", "damavand", "gilan_forest", "kavir_lut", "persian_gulf", "takht_jamshid", "tange_pars"]

static var _db: ContentDb


static func db() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		_db.load_all()
	return _db


static func config(rec: Dictionary) -> MatchConfig:
	var c: MatchConfig = MatchConfig.new()
	c.db = db()
	c.location_pool = RECORDED_LOCATIONS
	c.decks = [_strings(rec["decks"][0]), _strings(rec["decks"][1])]
	c.commanders.assign(_strings(rec["commanders"]))
	if rec.has("letters"):
		c.letters.assign(_strings(rec["letters"]))
	return c


## مسابقه را از روی حرکت‌های ضبط‌شده اجرا می‌کند؛ [state, error]. error خالی = همه‌ی گام‌ها پذیرفته شدند.
static func replay(rec: Dictionary) -> Array:
	var s: MatchState = RulesEngine.new_match(config(rec), int(rec["seed"]))
	for t: Dictionary in rec["turns"]:
		var r: TurnResult = RulesEngine.begin_turn(s)
		if not r.error.is_empty():
			return [s, "begin_turn %d: %s" % [s.turn + 1, r.error]]
		s = r.state
		for p: Variant in t.get("rajaz", []):
			r = RulesEngine.rajaz(s, int(p))
			if not r.error.is_empty():
				return [s, "rajaz turn %d: %s" % [s.turn, r.error]]
			s = r.state
		if t.has("retreat"):
			return [RulesEngine.retreat(s, int(t["retreat"])).state, ""]
		r = RulesEngine.resolve_turn(s, actions(t["p0"]), actions(t["p1"]))
		if not r.error.is_empty():
			return [s, "resolve turn %d: %s (player %d)" % [s.turn, r.error, r.error_player]]
		s = r.state
	return [s, ""]


static func actions(items: Array) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	for d: Variant in items:
		out.append(PlayAction.from_dict(d))
	return out


## مقایسه‌ی پایدار: هر دو طرف از JSON عبور می‌کنند (اعداد float، کلیدها مرتب).
static func canonical(d: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


static func _strings(items: Array) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in items:
		out.append(String(v))
	return out
