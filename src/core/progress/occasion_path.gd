class_name OccasionPath
extends RefCounted
## داستان قهرمان مناسبت: بخش اول باز است و هر برد یک بخش دیگر را باز می‌کند؛ خواندن هر بخش جایزه‌ی خودش را دارد.
## حالت کنار مأموریت‌هاست: missions["occasion"] = {"key": مناسبت، "wins": برد، "read": بخش‌های خوانده}. مناسبت تازه از صفر.

const KEY: String = "occasion"
const PARTS: int = 5
## copies: نسخه‌ی کارت همان قهرمان، به کمیابی.
const REWARDS: Array[Dictionary] = [{"coins": 30}, {"coins": 50}, {"gems": 5}, {"coins": 80}, {"copies": {"common": 4, "rare": 3, "epic": 2, "legendary": 1}}]


## حالت مناسبت امروز؛ {} اگر مناسبتی نیست. missions را درجا کامل می‌کند.
static func state(missions: Dictionary, now: int) -> Dictionary:
	var o: Dictionary = Occasion.today(now)
	if o.is_empty():
		return {}
	var old: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	if not old.get("key") is String or old["key"] != o["key"]:
		old = {}
	var wins: int = clampi(Lenient.int_or(old.get("wins"), 0), 0, PARTS - 1)
	missions[KEY] = {"key": o["key"], "wins": wins, "read": clampi(Lenient.int_or(old.get("read"), 0), 0, wins + 1)}
	return missions[KEY]


static func win(missions: Dictionary, now: int) -> void:
	var s: Dictionary = state(missions, now)
	if not s.is_empty():
		s["wins"] = mini(int(s["wins"]) + 1, PARTS - 1)


static func open_parts(s: Dictionary) -> int:
	return int(s["wins"]) + 1 if not s.is_empty() else 0


static func has_unread(missions: Dictionary, now: int) -> bool:
	var s: Dictionary = state(missions, now)
	return not s.is_empty() and int(s["read"]) < open_parts(s)


## بخش part (از صفر) خوانده شد؛ بار اول جایزه می‌دهد: {"coins"} یا {"gems"} یا {"card", "copies"}، وگرنه {}.
static func read(missions: Dictionary, p: Profile, part: int, now: int) -> Dictionary:
	var s: Dictionary = state(missions, now)
	if s.is_empty() or part != int(s["read"]) or part >= open_parts(s):
		return {}
	s["read"] = part + 1
	var r: Dictionary = REWARDS[part]
	if r.has("copies"):
		var card: String = Occasion.today(now)["card"]
		var copies: int = int(r["copies"][p.db.cards[card].rarity])
		p.collection.add_card(card, copies)
		return {"card": card, "copies": copies}
	p.collection.coins += int(r.get("coins", 0))
	p.gems += int(r.get("gems", 0))
	return r.duplicate()
