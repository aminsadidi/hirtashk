class_name HeroBook
extends RefCounted
## «دفتر یاد»: هر پهلوان یک صفحه‌ی خاکستری دارد؛ NEED برد همراه او نامش را زنده می‌کند و صفحه رنگ می‌گیرد.
## حالت کنار مأموریت‌هاست: missions["book"] = {"wins": {شناسه: برد}، "claimed": [شناسه]، "battles"، "won"، "streak"، "best"}.

const KEY: String = "book"
const NEED: int = 3
const COINS: int = 15
## با رسیدن شمار نام‌های زنده به این عددها، جم هم می‌رسد.
const GEMS: Dictionary = {5: 2, 10: 3, 15: 5, 20: 7}


static func state(missions: Dictionary) -> Dictionary:
	var old: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	var s: Dictionary = {"wins": {}, "claimed": []}
	if old.get("wins") is Dictionary:
		for id: Variant in old["wins"]:
			if id is String:
				s["wins"][id] = clampi(Lenient.int_or(old["wins"][id], 0), 0, NEED)
	if old.get("claimed") is Array:
		for id: Variant in old["claimed"]:
			if id is String and not s["claimed"].has(id):
				s["claimed"].append(id)
	for key: String in ["battles", "won", "streak", "best"]:
		s[key] = maxi(Lenient.int_or(old.get(key), 0), 0)
	missions[KEY] = s
	return s


## پس از هر نبرد؛ cards = کارت‌های بازیکن که تا پایان در میدان ماندند.
static func record(s: Dictionary, won: bool, cards: Array) -> void:
	s["battles"] = int(s["battles"]) + 1
	s["streak"] = int(s["streak"]) + 1 if won else 0
	s["best"] = maxi(int(s["best"]), int(s["streak"]))
	if not won:
		return
	s["won"] = int(s["won"]) + 1
	for id: Variant in cards:
		s["wins"][id] = mini(int(s["wins"].get(id, 0)) + 1, NEED)


static func wins_of(s: Dictionary, id: String) -> int:
	return int(s["wins"].get(id, 0))


static func alive(s: Dictionary, id: String) -> bool:
	return wins_of(s, id) >= NEED


static func ready(s: Dictionary, id: String) -> bool:
	return alive(s, id) and not s["claimed"].has(id)


static func ready_count(s: Dictionary, heroes: Array[String]) -> int:
	var n: int = 0
	for id: String in heroes:
		n += 1 if ready(s, id) else 0
	return n


## {} اگر آماده نیست، وگرنه {"coins", "gems"}.
static func claim(s: Dictionary, id: String, p: Profile) -> Dictionary:
	if not ready(s, id):
		return {}
	s["claimed"].append(id)
	var gems: int = int(GEMS.get(s["claimed"].size(), 0))
	p.collection.coins += COINS
	p.gems += gems
	return {"coins": COINS, "gems": gems}
