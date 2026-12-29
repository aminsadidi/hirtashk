class_name LegendWin
extends RefCounted
## «پیروزی ماندگار»: بردی چنان ویژه که بازی برایش می‌ایستد. بیشترِ بردها ماندگار نیستند و دست‌کم GAP_DAYS روز میانشان فاصله است.
## حالت کنار مأموریت‌هاست: missions["legends"] = {"list": [{day, at, why, hero, power, foe, score}]}، تازه‌ترین اول.

const KEY: String = "legends"
const GAP_DAYS: int = 7
const KEEP: int = 12
const DAY: int = 86400
## دلیل‌ها، مهم‌ترین اول.
const WHYS: Array[String] = ["boss", "giant", "comeback", "hair"]
## برگشت: پیش از نوبت آخر در دو سنگر عقب بودن و دست‌کم این‌قدر قدرت کم داشتن.
## tools/legend_sim.gd، هزار برد هم‌سطح: ۸ یعنی ۱٫۵٪ بردها؛ با فاصله‌ی هفت‌روزه برای بازیکن هرروزه حدود ماهی یک تا دو بار.
const COMEBACK_BEHIND: int = 8
## مو به مو: سنگر سرنوشت‌ساز با یک قدرت برده شود، وقتی گرو دست‌کم این‌قدر است.
const HAIR_STAKE: int = 4
## غول‌کُشی: حریف امتیازی دست‌کم این‌قدر بالاتر.
const GIANT_RATING: int = 250


## وضعیت سنگرها پیش از پایان نوبت: چند سنگر جلو یا عقب، اختلاف قدرت کل، و کارت‌های ما روی زمین.
static func standing(s: MatchState) -> Dictionary:
	var ahead: int = 0
	var behind: int = 0
	for i: int in s.locations.size():
		var gap: int = RulesEngine.location_power(s, i, 0) - RulesEngine.location_power(s, i, 1)
		ahead += 1 if gap > 0 else 0
		behind += 1 if gap < 0 else 0
	var cards: Array[int] = []
	for loc: LocationState in s.locations:
		for c: CardInstance in loc.cards[0]:
			cards.append(c.uid)
	return {"cards": cards, "ahead": ahead, "behind": behind, "gap": RulesEngine.total_power(s, 0) - RulesEngine.total_power(s, 1)}


## چرا این برد ماندگار است، یا "". before = standing() پیش از نوبت آخر؛ boss = نخستین برد بر غول پایان فصل؛ rating_gap = امتیاز حریف منهای ما.
static func why(before: Dictionary, s: MatchState, boss: bool, rating_gap: int = 0) -> String:
	if s.winner != 0 or not s.end_reason in ["locations", "total"]:
		return "" # عقب‌نشینی حریف هنرنمایی نیست
	if boss:
		return "boss"
	if rating_gap >= GIANT_RATING:
		return "giant"
	if int(before.get("behind", 0)) >= 2 and int(before.get("gap", 0)) <= -COMEBACK_BEHIND:
		return "comeback"
	if s.stake >= HAIR_STAKE and _by_a_hair(s):
		return "hair"
	return ""


## همه‌ی سنگرهای برده فقط با یک قدرت برده شده‌اند.
static func _by_a_hair(s: MatchState) -> bool:
	var won: int = 0
	for i: int in s.locations.size():
		var gap: int = RulesEngine.location_power(s, i, 0) - RulesEngine.location_power(s, i, 1)
		if gap > 1:
			return false
		won += 1 if gap == 1 else 0
	return won > 0


## کارتی که برد را ساخت: در سنگرهای برده، اول کارت‌های نوبت آخر، و میان آن‌ها قوی‌ترین.
static func hero(s: MatchState, before: Dictionary) -> CardInstance:
	var best: CardInstance = null
	var best_worth: int = -1
	for i: int in s.locations.size():
		if RulesEngine.location_power(s, i, 0) <= RulesEngine.location_power(s, i, 1):
			continue
		for c: CardInstance in s.locations[i].cards[0]:
			if c.is_hidden(s.turn):
				continue
			var worth: int = maxi(c.power(), 0) + (0 if (before.get("cards", []) as Array).has(c.uid) else 1000)
			if worth > best_worth:
				best = c
				best_worth = worth
	return best


static func list(missions: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raw: Variant = missions.get(KEY)
	if raw is Dictionary and raw.get("list") is Array:
		for e: Variant in raw["list"]:
			if e is Dictionary and e.get("hero") is String and WHYS.has(e.get("why")) and out.size() < KEEP:
				out.append({"at": maxi(Lenient.int_or(e.get("at"), 0), 0), "why": e["why"], "hero": e["hero"], "power": Lenient.int_or(e.get("power"), 0),
					"foe": str(e.get("foe", "")).left(40), "score": _score(e.get("score"))})
	return out


static func _score(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for row: Variant in raw:
			if row is Array and row.size() == 3 and row[0] is String and out.size() < 3:
				out.append([row[0], Lenient.int_or(row[1], 0), Lenient.int_or(row[2], 0)])
	return out


## فاصله‌ی GAP_DAYS روز از آخرین بار؛ ساعتِ عقب‌رفته هم یعنی هنوز نه.
static func due(missions: Dictionary, now: int) -> bool:
	var all: Array[Dictionary] = list(missions)
	return all.is_empty() or now - int(all[0]["at"]) >= GAP_DAYS * DAY


static func add(missions: Dictionary, entry: Dictionary) -> void:
	var all: Array[Dictionary] = list(missions)
	all.push_front(entry)
	missions[KEY] = {"list": all.slice(0, KEEP)}


## سطر ماندگار این برد.
static func entry(s: MatchState, before: Dictionary, reason: String, foe: String, now: int) -> Dictionary:
	var h: CardInstance = hero(s, before)
	var score: Array = []
	for i: int in s.locations.size():
		score.append([s.locations[i].def_id if s.locations[i].revealed else "", RulesEngine.location_power(s, i, 0), RulesEngine.location_power(s, i, 1)])
	return {"at": now, "why": reason, "hero": h.def_id if h != null else "", "power": h.power() if h != null else 0, "foe": foe, "score": score}
