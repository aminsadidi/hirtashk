class_name ChestRoll
extends RefCounted
## باز کردن جایزه: بسته‌ی کارت (کارت و pity، تضمین افسانه‌ای) یا کیسه‌ی زر (سکه).

## جمع یک چرخه‌ی ۱۲ برد همان اقتصاد صندوق‌های قدیم است: حدود ۴۰۰ سکه و ۷۳ نسخه.
const PACKS: Dictionary = {
	"pack_s": {"copies": 6, "picks": 3},
	"pack_m": {"copies": 12, "picks": 4},
	"pack_l": {"copies": 25, "picks": 5},
}
const POUCHES: Dictionary = {
	"pouch_s": {"min": 40, "max": 60},
	"pouch_m": {"min": 100, "max": 150},
}
## صندوق‌های قدیم؛ فقط برای کلکسیون بات‌ها (BotCollection) که باید با سرور یکی بماند.
const CHESTS: Dictionary = {
	"wood": {"min": 10, "max": 20, "copies": 3, "picks": 1},
	"silver": {"min": 30, "max": 60, "copies": 8, "picks": 2},
	"gold": {"min": 80, "max": 150, "copies": 20, "picks": 3},
}
const ODDS: Array = [["common", 600], ["rare", 280], ["epic", 100], ["legendary", 20]]  # در هزار
const PITY_LIMIT: int = 30


static func _roll_rarity(rng: Pcg32) -> String:
	var r: int = rng.range_int(0, 999)
	for o: Array in ODDS:
		if r < int(o[1]):
			return o[0]
		r -= int(o[1])
	return "common"


static func _ids_of(db: ContentDb, rarity: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in db.cards:
		if db.cards[id].rarity == rarity:
			out.append(id)
	out.sort()
	return out


static func open(profile: Profile, type: String, rng: Pcg32) -> Dictionary:
	if PACKS.has(type):
		return _open_pack(profile, PACKS[type], rng)
	if POUCHES.has(type):
		var zar: int = rng.range_int(POUCHES[type]["min"], POUCHES[type]["max"])
		profile.collection.coins += zar
		return {"coins": zar, "cards": []}
	var cfg: Dictionary = CHESTS[type]
	var coins: int = rng.range_int(cfg["min"], cfg["max"])
	var picks: int = cfg["picks"]
	var total: int = cfg["copies"]
	@warning_ignore("integer_division")
	var share: int = total / picks
	var rewards: Dictionary = {"coins": coins, "cards": []}
	var got_legendary: bool = false
	for i: int in picks:
		var rarity: String = _roll_rarity(rng)
		if i == 0 and profile.pity >= PITY_LIMIT:
			rarity = "legendary"
		got_legendary = got_legendary or rarity == "legendary"
		var ids: Array[String] = _ids_of(profile.db, rarity)
		var id: String = ids[rng.range_int(0, ids.size() - 1)]
		var copies: int = share + (total % picks if i == 0 else 0)
		var is_new: bool = not profile.collection.owns(id)
		profile.collection.add_card(id, copies)
		rewards["cards"].append({"id": id, "copies": copies, "new": is_new})
	profile.collection.coins += coins
	profile.pity = 0 if got_legendary else profile.pity + 1
	return rewards


## کارت‌های یک بسته تکراری نیستند (مگر همه‌ی کارت‌های آن رده آمده باشند).
static func _open_pack(profile: Profile, cfg: Dictionary, rng: Pcg32) -> Dictionary:
	var picks: int = cfg["picks"]
	var total: int = cfg["copies"]
	@warning_ignore("integer_division")
	var share: int = total / picks
	var cards: Array = []
	var taken: Array[String] = []
	var got_legendary: bool = false
	for i: int in picks:
		var rarity: String = _roll_rarity(rng)
		if i == 0 and profile.pity >= PITY_LIMIT:
			rarity = "legendary"
		got_legendary = got_legendary or rarity == "legendary"
		var all: Array[String] = _ids_of(profile.db, rarity)
		var fresh: Array[String] = all.filter(func(id: String) -> bool: return not taken.has(id))
		var ids: Array[String] = fresh if not fresh.is_empty() else all
		var id: String = ids[rng.range_int(0, ids.size() - 1)]
		taken.append(id)
		var copies: int = share + (total % picks if i == 0 else 0)
		var is_new: bool = not profile.collection.owns(id)
		profile.collection.add_card(id, copies)
		cards.append({"id": id, "copies": copies, "new": is_new})
	profile.pity = 0 if got_legendary else profile.pity + 1
	return {"coins": 0, "cards": cards}
