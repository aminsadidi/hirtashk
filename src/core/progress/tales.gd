class_name Tales
extends RefCounted
## قصه‌های شب: هر روز با تمام کردن NEED مأموریت، یک شبِ تازه از قصه باز می‌شود (روزی یکی).
## حالت کنار مأموریت‌هاست: missions["tales"] = {"open": شب‌های باز، "day": روز آخرین باز شدن، "read": شب‌های خوانده}.

const KEY: String = "tales"
const NEED: int = 2
## هزینه‌ی خواندنِ شب بعد بدون صبر.
const NIGHT_GEMS: int = 20


## حالت سالم؛ شب اول همیشه باز است. missions را درجا کامل می‌کند.
static func state(missions: Dictionary) -> Dictionary:
	var old: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	var open: int = maxi(Lenient.int_or(old.get("open"), 1), 1)
	missions[KEY] = {"open": open, "day": Lenient.int_or(old.get("day"), -1), "read": clampi(Lenient.int_or(old.get("read"), 0), 0, open)}
	return missions[KEY]


static func done_count(missions: Dictionary) -> int:
	var n: int = 0
	for m: Dictionary in missions.get("list", []):
		n += 1 if Missions.is_complete(m) else 0
	return n


## چند مأموریت تا شب بعد مانده؛ اگر سهم امروز باز شده باشد ۱- (یعنی فردا).
static func left_today(missions: Dictionary) -> int:
	if int(state(missions)["day"]) >= Lenient.int_or(missions.get("day"), 0):
		return -1
	return maxi(NEED - done_count(missions), 0)


## پس از ثبت یک مسابقه: اگر مأموریت‌های امروز بس باشد شب بعد را باز می‌کند. total: همه‌ی شب‌های موجود.
static func earn(missions: Dictionary, total: int) -> bool:
	if left_today(missions) != 0:
		return false
	var s: Dictionary = state(missions)
	if int(s["open"]) >= total:
		return false
	s["open"] = int(s["open"]) + 1
	s["day"] = Lenient.int_or(missions.get("day"), 0)
	return true


static func has_unread(missions: Dictionary, total: int) -> bool:
	var s: Dictionary = state(missions)
	return int(s["read"]) < mini(int(s["open"]), total)


## شب بعد را همین حالا با جم باز می‌کند. "" یا: no_more، no_gems (بدون تغییر).
static func buy_next(missions: Dictionary, p: Profile, total: int) -> String:
	var s: Dictionary = state(missions)
	if int(s["open"]) >= total:
		return "no_more"
	if p.gems < NIGHT_GEMS:
		return "no_gems"
	p.gems -= NIGHT_GEMS
	s["open"] = int(s["open"]) + 1
	return ""


## شب شماره‌ی night (از صفر) خوانده شد.
static func mark_read(missions: Dictionary, night: int) -> void:
	var s: Dictionary = state(missions)
	s["read"] = clampi(night + 1, int(s["read"]), int(s["open"]))
