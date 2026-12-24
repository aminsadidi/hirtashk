class_name Collection
extends RefCounted
## کلکسیون کارت‌ها و سکه؛ سطح کارت فقط ظاهری است و قدرت را عوض نمی‌کند.

const MAX_LEVEL: int = 10
## نسخه‌ی لازم برای رفتن از سطح L به L+1 (اندیس = سطح فعلی)، جدا برای هر کمیابی: شروع تند، پایان کند.
## عددها با tools/economy_sim.gd تنظیم شده‌اند: اولین کارت سطح ۱۰ با روزی ۱۰۰ جم خریده و بسته‌ی خریدنی در هر جای خالی دست‌کم ۶ ماه می‌برد.
const COPIES: Dictionary = {
	"common": [0, 2, 5, 12, 26, 50, 90, 150, 270, 520],
	"rare": [0, 1, 3, 7, 14, 27, 48, 78, 135, 260],
	"epic": [0, 1, 2, 4, 6, 10, 16, 24, 38, 72],
	"legendary": [0, 1, 1, 1, 2, 3, 3, 4, 6, 12],
}
const COINS: Array[int] = [0, 20, 60, 140, 280, 500, 800, 1200, 1900, 3000]

var cards: Dictionary = {}  # id -> {"level": int, "copies": int}
var coins: int = 0
var db: ContentDb = null  # برای کمیابی کارت‌ها؛ Profile می‌گذارد


func owns(id: String) -> bool:
	return cards.has(id)


func add_card(id: String, copies: int = 0) -> void:
	if not cards.has(id):
		cards[id] = {"level": 1, "copies": 0}
	cards[id]["copies"] += copies


func level_of(id: String) -> int:
	return cards[id]["level"] if cards.has(id) else 0


## نسخه‌ی لازم برای ارتقای بعدی کارت (۰ در آخرین سطح).
func copies_needed(id: String) -> int:
	var lv: int = level_of(id)
	return copies_for(db.cards[id].rarity if db != null and db.cards.has(id) else "common", lv)


static func copies_for(rarity: String, level: int) -> int:
	return COPIES[rarity][level] if level >= 1 and level < MAX_LEVEL else 0


## کد خطا یا "" اگر ارتقا ممکن باشد.
func check_level_up(id: String) -> String:
	if not cards.has(id):
		return "not_owned"
	var lv: int = cards[id]["level"]
	if lv >= MAX_LEVEL:
		return "max_level"
	if cards[id]["copies"] < copies_needed(id):
		return "not_enough_copies"
	if coins < COINS[lv]:
		return "not_enough_coins"
	return ""


func can_level_up(id: String) -> bool:
	return check_level_up(id) == ""


func level_up(id: String) -> String:
	var err: String = check_level_up(id)
	if err != "":
		return err
	var lv: int = cards[id]["level"]
	cards[id]["copies"] -= copies_needed(id)
	coins -= COINS[lv]
	cards[id]["level"] = lv + 1
	return ""


func to_dict() -> Dictionary:
	return {"cards": cards.duplicate(true), "coins": coins}


## خوانشِ بخشنده: فیلد نبودنِ یک کارت یا نوع نادرست آن کرش نمی‌کند (سطح ۱..MAX_LEVEL، نسخه ≥ ۰،
## ورودی غیردیکشنری حذف می‌شود).
static func from_dict(d: Dictionary) -> Collection:
	var c: Collection = Collection.new()
	c.coins = maxi(Lenient.int_or(d.get("coins"), 0), 0)
	var raw: Variant = d.get("cards")
	if not raw is Dictionary:
		return c
	for id: Variant in raw:
		var entry: Variant = raw[id]
		if not id is String or not entry is Dictionary:
			continue
		var e: Dictionary = entry
		c.cards[id] = {"level": clampi(Lenient.int_or(e.get("level"), 1), 1, MAX_LEVEL),
			"copies": maxi(Lenient.int_or(e.get("copies"), 0), 0)}
	return c
