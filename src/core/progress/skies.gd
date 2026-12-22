class_name Skies
extends RefCounted
## «آسمان بازی»: زمینه‌ی منوها و نبرد. فقط ظاهر است و قدرتی نمی‌دهد؛ بعضی با داستان باز می‌شوند و بعضی با جم.

const DEFAULT: String = "night"
## khan: پس از گذشتن از این خوان مال بازیکن است؛ gems: قیمت.
const ALL: Dictionary = {
	"night": {},
	"dawn": {"khan": 7},
	"desert": {"khan": 14},
	"yalda": {"gems": 60},
	"gulf": {"gems": 60},
	"golden": {"gems": 100},
}


static func owned(p: Profile, story_khan: int, id: String) -> bool:
	if not ALL.has(id):
		return false
	var rule: Dictionary = ALL[id]
	return rule.is_empty() or p.skies.has(id) or (rule.has("khan") and story_khan >= int(rule["khan"]))


## آسمان انتخاب‌شده، یا پیش‌فرض اگر دیگر مال بازیکن نباشد.
static func current(p: Profile, story_khan: int) -> String:
	return p.sky if owned(p, story_khan, p.sky) else DEFAULT


## انتخاب، و خرید اگر لازم باشد. "" یا: unknown، locked (با داستان باز می‌شود)، no_gems (بدون تغییر).
static func pick(p: Profile, story_khan: int, id: String) -> String:
	if not ALL.has(id):
		return "unknown"
	if not owned(p, story_khan, id):
		var price: int = int((ALL[id] as Dictionary).get("gems", 0))
		if price == 0:
			return "locked"
		if p.gems < price:
			return "no_gems"
		p.gems -= price
		p.skies.append(id)
	p.sky = id
	return ""
