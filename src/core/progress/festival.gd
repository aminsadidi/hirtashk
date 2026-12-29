class_name Festival
extends RefCounted
## جشن‌های سال: هر فصل چند روز یک جشن ایرانی با قانون ویژه برای «نبرد جشن» (فقط برابر ربات) و سه جایزه.
## قانون برای هر دو طرف یکسان است و پس از begin_turn روی وضعیت می‌نشیند؛ خود موتور و نبرد آنلاین دست نمی‌خورند.
## حالت کنار مأموریت‌هاست: missions["festival"] = {"key": "yalda-1405"، "wins": برد این جشن، "done": جشن‌های کامل‌شده}.

const KEY: String = "festival"
## month و day: روز شروع شمسی؛ days: طول.
const ALL: Array[Dictionary] = [
	{"id": "nowruz", "month": 1, "day": 1, "days": 13},
	{"id": "tirgan", "month": 4, "day": 10, "days": 8},
	{"id": "mehregan", "month": 7, "day": 13, "days": 8},
	{"id": "yalda", "month": 9, "day": 27, "days": 11},
]
## جایزه با رسیدن شمار بردها به wins خودش داده می‌شود.
const STEPS: Array[Dictionary] = [{"wins": 1, "coins": 40}, {"wins": 3, "pack": "pack_s"}, {"wins": 7, "gems": 5}]
const FULL_SLOTS_COINS: int = 40
## جشنی که پله‌ی آخرش پشت کارت هم دارد؛ فقط همان روزها به دست می‌آید.
const LOOKS: Dictionary[String, String] = {"nowruz": "back_nowruz"}
const YALDA_CARDS: int = 2
const TIRGAN_FARR: int = 3


## جشن امروز: {"id", "key", "left" (روزهای مانده با امروز)} یا {}.
static func today(now: int) -> Dictionary:
	var day: int = DayClock.day_of(now)
	for f: Dictionary in ALL:
		for gone: int in int(f["days"]):
			var start: Dictionary = Jalali.from_day(day - gone)
			if start["month"] == f["month"] and start["day"] == f["day"]:
				return {"id": f["id"], "key": "%s-%d" % [f["id"], start["year"]], "left": int(f["days"]) - gone}
	return {}


static func state(missions: Dictionary, now: int) -> Dictionary:
	var old: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	var key: String = old["key"] if old.get("key") is String else ""
	var wins: int = maxi(Lenient.int_or(old.get("wins"), 0), 0)
	var current: Dictionary = today(now)
	if not current.is_empty() and current["key"] != key:
		key = current["key"]
		wins = 0
	missions[KEY] = {"key": key, "wins": wins, "done": maxi(Lenient.int_or(old.get("done"), 0), 0)}
	return missions[KEY]


## یک برد جشن؛ جایزه‌ی همان پله را می‌دهد: {} یا {"coins"/"gems"/"pack": ...}.
static func win(missions: Dictionary, p: Profile, now: int) -> Dictionary:
	if today(now).is_empty():
		return {}
	var s: Dictionary = state(missions, now)
	s["wins"] = int(s["wins"]) + 1
	for step: Dictionary in STEPS:
		if int(step["wins"]) != int(s["wins"]):
			continue
		if step == STEPS[-1]:
			s["done"] = int(s["done"]) + 1
		var got: Dictionary = step.duplicate()
		var look: String = LOOKS.get(today(now)["id"], "")
		if step == STEPS[-1] and look != "" and Looks.give(p, look):
			got["look"] = look
		got.erase("wins")
		if got.has("pack") and not p.chests.add(got["pack"]):
			got = {"coins": FULL_SLOTS_COINS} # جای بسته پر است
		p.collection.coins += int(got.get("coins", 0))
		p.gems += int(got.get("gems", 0))
		return got
	return {}


## قانون جشن روی نوبت تازه‌شروع‌شده؛ state را درجا عوض می‌کند.
static func bless(s: MatchState, id: String, events: Array[GameEvent]) -> void:
	for p: int in 2:
		var ps: PlayerState = s.players[p]
		match id:
			"nowruz":
				ps.farr += 1
			"tirgan":
				if s.turn == RulesEngine.LAST_TURN:
					ps.farr += TIRGAN_FARR
			"yalda":
				if s.turn == 1:
					for i: int in YALDA_CARDS:
						RulesEngine.draw_card(s, p, events)
			"mehregan":
				if s.turn == 1:
					for c: CardInstance in ps.hand + ps.deck:
						if (s.db.cards[c.def_id] as CardDef).era == "myth":
							c.power_base += 1
