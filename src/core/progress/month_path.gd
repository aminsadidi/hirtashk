class_name MonthPath
extends RefCounted
## «راه هفت‌خوان»: هر ماه شمسی هفت خوان و در هر خوان سه جایزه که با امتیاز بازی باز می‌شوند.
## حالت کنار مأموریت‌هاست: missions["path"] = {"month": سال×۱۲+ماه، "points": امتیاز، "claimed": پله‌های گرفته‌شده، "gold": پله‌های گرفته‌شده‌ی بازوبند (SeasonPass)}.

const KEY: String = "path"
const WIN: int = 3
const LOSS: int = 1
const MISSION: int = 5
## امتیاز هر پله؛ کل راه برای بازیکن کم‌بازی حدود سه هفته و نیم است.
const STEP: int = 25
const PER_KHAN: int = 3
## وقت عوض شدن ماه، بسته‌ی نگرفته‌ای که جا ندارد به سکه می‌شود.
const CHEST_COINS: Dictionary = {"pack_s": 20, "pouch_s": 20, "pack_m": 60, "pouch_m": 60, "pack_l": 200}
const REWARDS: Array[Dictionary] = [
	{"coins": 20}, {"coins": 30}, {"gems": 2},
	{"coins": 30}, {"chest": "pouch_s"}, {"chest": "pack_s"},
	{"coins": 40}, {"coins": 40}, {"gems": 3},
	{"coins": 40}, {"chest": "pouch_m"}, {"chest": "pack_m"},
	{"coins": 50}, {"coins": 50}, {"gems": 5},
	{"coins": 60}, {"chest": "pouch_m"}, {"chest": "pack_m"},
	{"coins": 80}, {"gems": 5}, {"chest": "pack_l"},
]


static func month_of(now: int) -> int:
	var d: Dictionary = Jalali.from_day(DayClock.day_of(now))
	return int(d["year"]) * 12 + int(d["month"]) - 1


## روزهای مانده از این ماه با احتساب امروز.
static func days_left(now: int) -> int:
	var d: Dictionary = Jalali.from_day(DayClock.day_of(now))
	return Jalali.month_length(d["year"], d["month"]) - int(d["day"]) + 1


## حالت سالم این ماه؛ با ماه تازه، جایزه‌های رسیده و نگرفته‌ی ماه پیش خودکار داده می‌شوند. missions و p درجا عوض می‌شوند.
static func state(missions: Dictionary, p: Profile, now: int) -> Dictionary:
	var old: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	var month: int = Lenient.int_or(old.get("month"), -1)
	var s: Dictionary = {"month": month, "points": maxi(Lenient.int_or(old.get("points"), 0), 0), "claimed": [], "gold": []}
	for key: String in ["claimed", "gold"]:
		for c: Variant in old[key] if old.get(key) is Array else []:
			var step: int = Lenient.int_or(c, -1)
			if step >= 0 and step < REWARDS.size() and not s[key].has(step):
				s[key].append(step)
	if month < month_of(now): # ساعتِ عقب‌رفته ماه را از نو نمی‌کند
		if month >= 0:
			for step: int in REWARDS.size():
				if _open(s, step):
					grant(REWARDS[step], p, true)
			SeasonPass.settle(s, p)
		s = {"month": month_of(now), "points": 0, "claimed": [], "gold": []}
	missions[KEY] = s
	return s


static func reached(s: Dictionary) -> int:
	@warning_ignore("integer_division")
	return mini(int(s["points"]) / STEP, REWARDS.size())


## "claimed" | "ready" | "later"
static func status(s: Dictionary, step: int) -> String:
	if s["claimed"].has(step):
		return "claimed"
	return "ready" if step < reached(s) else "later"


static func ready_count(s: Dictionary) -> int:
	var n: int = 0
	for step: int in REWARDS.size():
		n += 1 if _open(s, step) else 0
	return n


## امتیاز تا پله‌ی بعد؛ ۰ یعنی راه تمام شده.
static func to_next(s: Dictionary) -> int:
	return 0 if reached(s) >= REWARDS.size() else (reached(s) + 1) * STEP - int(s["points"])


## پس از هر مسابقه؛ missions_done = مأموریت‌هایی که همین مسابقه تمامشان کرد.
static func earn(s: Dictionary, won: bool, missions_done: int) -> int:
	var got: int = (WIN if won else LOSS) + missions_done * MISSION
	s["points"] = mini(int(s["points"]) + got, REWARDS.size() * STEP)
	return got


## "" یا: not_ready، claimed، no_slot (بدون تغییر).
static func claim(s: Dictionary, step: int, p: Profile) -> String:
	if step < 0 or step >= REWARDS.size() or status(s, step) == "later":
		return "not_ready"
	if s["claimed"].has(step):
		return "claimed"
	if not grant(REWARDS[step], p, false):
		return "no_slot"
	s["claimed"].append(step)
	return ""


static func _open(s: Dictionary, step: int) -> bool:
	return status(s, step) == "ready"


static func grant(reward: Dictionary, p: Profile, or_coins: bool) -> bool:
	var chest: String = reward.get("chest", "")
	if ChestRoll.POUCHES.has(chest): # کیسه جا نمی‌گیرد: همان‌جا باز می‌شود، حتی وقتی هر چهار جای جایزه پر است
		ChestRoll.open(p, chest, p.rng)
		return true
	if chest != "" and not p.chests.add(chest):
		if not or_coins:
			return false
		p.collection.coins += int(CHEST_COINS[chest])
	p.collection.coins += int(reward.get("coins", 0))
	p.gems += int(reward.get("gems", 0))
	return true
