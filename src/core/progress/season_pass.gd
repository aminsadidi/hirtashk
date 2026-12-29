class_name SeasonPass
extends RefCounted
## «گذرنامه‌ی زرین»: ردیف دوم جایزه‌ها روی همان راه هفت‌خوانِ ماه (MonthPath)، با همان امتیاز. هر ماه یک پهلوان دارد.
## داستان پهلوان برای همه باز است؛ گذرنامه ظاهر، زمرد، سکه و نسخه‌ی کارت همان پهلوان می‌دهد و هیچ برتری دیگری ندارد.
## p.pass_months ماه‌هایی است که خریده شده (سال×۱۲+ماه). جایزه‌های پله‌هایی که پیش از خرید رد شده‌اند هم همان لحظه آماده‌اند.

const SKU: String = "season_pass"
const REWARDS: Array[Dictionary] = [
	{"look": "back"}, {"coins": 60}, {"gems": 10},
	{"coins": 80}, {"copies": true}, {"gems": 15},
	{"coins": 100}, {"gems": 10}, {"copies": true},
	{"coins": 100}, {"look": "board"}, {"gems": 20},
	{"coins": 120}, {"gems": 15}, {"copies": true},
	{"coins": 150}, {"gems": 20}, {"chest": "pack_m"},
	{"copies": true}, {"gems": 30}, {"chest": "pack_l"},
]
const COPIES: Dictionary = {"common": 4, "rare": 3, "epic": 2, "legendary": 1}
## پهلوان هر ماه، از فروردین؛ هر کدام با روزی در همان ماه پیوند دارد (docs/progression-spec.md).
const HEROES: Array[String] = ["persepolis_architect", "sohrab", "yaqub_leys", "bibi_maryam", "mashruteh_fadai", "tangestani_rifleman",
	"kaveh", "chapar", "jangali_fighter", "zurkhaneh_pahlavan", "ariobarzan", "nader_shah"]


## شماره‌ی ماه شمسی، ۱ تا ۱۲.
static func month_number(month: int) -> int:
	return posmod(month, 12) + 1


static func hero(month: int) -> String:
	return HEROES[month_number(month) - 1]


static func active(p: Profile, month: int) -> bool:
	return p.pass_months.has(month)


## خرید: همین ماه؛ اگر همین ماه را دارد (خرید دوباره که دیر رسیده) ماه بعد، تا پولی بی‌جایزه نماند.
static func add(p: Profile, now: int) -> void:
	var month: int = MonthPath.month_of(now)
	while p.pass_months.has(month):
		month += 1
	p.pass_months.append(month)
	while p.pass_months.size() > 24:
		p.pass_months.remove_at(0)


## گذرنامه‌ای که با ساعتِ جلو خریده شده به همین ماه می‌آید. true = باید ذخیره شود.
static func sync_month(p: Profile, now: int) -> bool:
	var month: int = MonthPath.month_of(now)
	if p.pass_months.is_empty() or active(p, month) or int(p.pass_months.max()) < month:
		return false
	var nearest: int = -1
	for m: int in p.pass_months:
		if m > month and (nearest < 0 or m < nearest):
			nearest = m
	p.pass_months[p.pass_months.find(nearest)] = month
	return true


## "none" (گذرنامه ندارد) | "claimed" | "ready" | "later"
static func status(p: Profile, s: Dictionary, step: int) -> String:
	if not active(p, int(s["month"])):
		return "none"
	if s["gold"].has(step):
		return "claimed"
	return "ready" if step < MonthPath.reached(s) else "later"


static func ready_count(p: Profile, s: Dictionary) -> int:
	var n: int = 0
	for step: int in REWARDS.size():
		n += 1 if status(p, s, step) == "ready" else 0
	return n


## جایزه‌های آماده‌ی هر دو ردیف؛ نشان‌های «جایزه آماده است» همین را می‌خوانند.
static func all_ready(p: Profile, s: Dictionary) -> int:
	return MonthPath.ready_count(s) + ready_count(p, s)


## "" یا: not_ready، claimed، no_slot (بدون تغییر).
static func claim(s: Dictionary, step: int, p: Profile) -> String:
	if step < 0 or step >= REWARDS.size():
		return "not_ready"
	var now_is: String = status(p, s, step)
	if now_is == "claimed":
		return "claimed"
	if now_is != "ready":
		return "not_ready"
	if not _grant(step, int(s["month"]), p, false):
		return "no_slot"
	s["gold"].append(step)
	return ""


## پایان ماه: هر چه رسیده و گرفته نشده بود داده می‌شود.
static func settle(s: Dictionary, p: Profile) -> void:
	for step: int in REWARDS.size():
		if status(p, s, step) == "ready":
			_grant(step, int(s["month"]), p, true)


static func copies_of(month: int, db: ContentDb) -> int:
	var id: String = hero(month)
	return int(COPIES[String(db.cards[id].rarity)]) if db != null and db.cards.has(id) else 0


static func _grant(step: int, month: int, p: Profile, or_coins: bool) -> bool:
	var reward: Dictionary = REWARDS[step]
	if reward.has("look"):
		Looks.give(p, Looks.of_month(reward["look"], month_number(month)))
		return true
	if reward.has("copies"):
		var n: int = copies_of(month, p.db)
		if n > 0:
			p.collection.add_card(hero(month), n)
		return true
	return MonthPath.grant(reward, p, or_coins)
