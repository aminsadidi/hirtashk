class_name League
extends RefCounted
## لیگ آنلاین: رده از روی امتیاز، و جایزه‌ی پایان هر فصل (ماه شمسی). فصل و بهترین امتیاز را سرور نگه می‌دارد؛
## جدول کف امتیازها همان src/server/season.ts است.

const RANKS: Array[Dictionary] = [
	{"id": "clay", "min": 0, "coins": 30, "gems": 0},
	{"id": "copper", "min": 1000, "coins": 60, "gems": 0},
	{"id": "silver", "min": 1100, "coins": 120, "gems": 2},
	{"id": "gold", "min": 1250, "coins": 200, "gems": 4},
	{"id": "lapis", "min": 1400, "coins": 300, "gems": 7},
	{"id": "simorgh", "min": 1600, "coins": 450, "gems": 12},
]
## کمترین نبرد امتیازی یک فصل برای جایزه‌اش (همان MIN_SEASON_GAMES سرور).
const MIN_GAMES: int = 5
const KEY: String = "league_paid"


static func index_of(rating: int) -> int:
	var found: int = 0
	for i: int in RANKS.size():
		if rating >= int(RANKS[i]["min"]):
			found = i
	return found


static func by_id(id: String) -> Dictionary:
	for rank: Dictionary in RANKS:
		if rank["id"] == id:
			return rank
	return {}


## فصل پرداخت‌نشده‌ی پروفایل سرور: {"season", "rank"} یا {}.
static func due(profile: Dictionary, missions: Dictionary) -> Dictionary:
	var last: Variant = profile.get("last_season")
	if not last is Dictionary or not (last as Dictionary).get("season") is String:
		return {}
	var season: String = last["season"]
	var rank: Dictionary = by_id(str(last.get("league", "")))
	# فصل‌ها به ترتیب الفبایی همان ترتیب زمانی‌اند ("1405-09" < "1405-10")؛ فصل قدیمی‌تر دوباره پرداخت نمی‌شود.
	var paid: String = missions[KEY] if missions.get(KEY) is String else ""
	if rank.is_empty() or season <= paid:
		return {}
	return {"season": season, "rank": rank}


static func pay(profile: Dictionary, missions: Dictionary, p: Profile) -> Dictionary:
	var prize: Dictionary = due(profile, missions)
	if prize.is_empty():
		return {}
	missions[KEY] = prize["season"]
	p.collection.coins += int(prize["rank"]["coins"])
	p.gems += int(prize["rank"]["gems"])
	return prize
