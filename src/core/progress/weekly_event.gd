class_name WeeklyEvent
extends RefCounted
## رویداد هفته: یک سنگر ثابت در هر هفته (شاخص هفته = (روز تهران + ۳) / ۷؛ روز از DayClock)، بدون زمان یا تصادف.

const BONUS_COINS: int = 20
const POOL_SIZE: int = 3


static func week_of(now: int) -> int:
	@warning_ignore("integer_division")
	return (DayClock.day_of(now) + 3) / 7


## شناسه‌های مرتب‌شده‌ی سنگرهای غیرداستانی.
static func candidates(db: ContentDb) -> Array[String]:
	var out: Array[String] = []
	var keys: Array = db.locations.keys()
	keys.sort()
	for id: String in keys:
		if not (db.locations[id] as Object).get("story_only"):
			out.append(id)
	return out


static func location_for(now: int, db: ContentDb) -> String:
	var c: Array[String] = candidates(db)
	return c[week_of(now) % c.size()] if not c.is_empty() else ""


## مثل «هفته‌ی دماوند».
static func title_fa(now: int, db: ContentDb) -> String:
	var id: String = location_for(now, db)
	return "هفته‌ی " + (db.locations[id] as LocationDef).name_fa if id != "" else ""


## استخر سه‌سنگری برای بازی سریع؛ هر سه سنگر استفاده می‌شوند، پس سنگر رویداد همیشه در مسابقه هست.
static func event_pool(now: int, db: ContentDb) -> Array[String]:
	var c: Array[String] = candidates(db)
	var out: Array[String] = []
	if c.is_empty():
		return out
	var start: int = week_of(now) % c.size()
	for i: int in mini(POOL_SIZE, c.size()):
		out.append(c[(start + i) % c.size()])
	return out


## سکه‌ی جایزه: برد در مسابقه‌ای که سنگر رویداد در آن بوده.
static func bonus_for(state: MatchState, won: bool, now: int, db: ContentDb) -> int:
	if not won:
		return 0
	var id: String = location_for(now, db)
	for l: LocationState in state.locations:
		if l.def_id == id:
			return BONUS_COINS
	return 0
