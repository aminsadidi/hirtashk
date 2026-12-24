class_name ChestRoll
extends RefCounted
## باز کردن جایزه: بسته‌ی کارت (کارت و pity، تضمین افسانه‌ای) یا کیسه‌ی زر (سکه و به‌ندرت جم).

## copies = نسخه‌ی هر کارت بر پایه‌ی کمیابی‌اش (کمیاب‌تر = کمتر)؛ floor = آخرین کارت بسته دست‌کم از این رده است.
const PACKS: Dictionary = {
	"pack_s": {"picks": 3, "copies": {"common": 2, "rare": 1, "epic": 1, "legendary": 1}, "floor": "common"},
	"pack_m": {"picks": 4, "copies": {"common": 3, "rare": 2, "epic": 1, "legendary": 1}, "floor": "rare"},
	"pack_l": {"picks": 5, "copies": {"common": 5, "rare": 3, "epic": 2, "legendary": 1}, "floor": "epic"},
}
const RARITIES: Array[String] = ["common", "rare", "epic", "legendary"]
## gem_odds در هزار: کیسه به‌جای سکه چند جم دارد. جم کمیاب می‌ماند (بازیکن فعال: هر چند روز یکی دو تا).
const POUCHES: Dictionary = {
	"pouch_s": {"min": 40, "max": 60, "gem_odds": 30, "gems": 1},
	"pouch_m": {"min": 100, "max": 150, "gem_odds": 80, "gems": 2},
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


## شانس هر رده در هزار برای یک کارت بسته (بی‌حساب تضمین PITY)؛ کارت آخر رده‌های پایین‌تر از floor را به floor می‌دهد.
static func odds_of(type: String, last_card: bool) -> Dictionary:
	var lowest: int = RARITIES.find(PACKS[type]["floor"]) if last_card else 0
	var out: Dictionary = {}
	for o: Array in ODDS:
		var rarity: String = RARITIES[maxi(RARITIES.find(o[0]), lowest)]
		out[rarity] = int(out.get(rarity, 0)) + int(o[1])
	return out


static func _ids_of(db: ContentDb, rarity: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in db.cards:
		if db.cards[id].rarity == rarity:
			out.append(id)
	out.sort()
	return out


## fresh = هدیه‌ی آغاز: فقط کارت‌هایی که بازیکن ندارد، و بسته‌ی بزرگش یک بی‌همتا دارد.
static func open(profile: Profile, type: String, rng: Pcg32, fresh: bool = false) -> Dictionary:
	if PACKS.has(type):
		return _open_pack(profile, PACKS[type], rng, fresh, fresh and type == "pack_l")
	if POUCHES.has(type):
		var pouch: Dictionary = POUCHES[type]
		if rng.range_int(0, 999) < int(pouch["gem_odds"]):
			profile.gems += int(pouch["gems"])
			return {"coins": 0, "gems": int(pouch["gems"]), "cards": []}
		var zar: int = rng.range_int(pouch["min"], pouch["max"])
		profile.collection.coins += zar
		return {"coins": zar, "gems": 0, "cards": []}
	var cfg: Dictionary = CHESTS[type]
	var coins: int = rng.range_int(cfg["min"], cfg["max"])
	var picks: int = cfg["picks"]
	var total: int = cfg["copies"]
	@warning_ignore("integer_division")
	var share: int = total / picks
	var rewards: Dictionary = {"coins": coins, "gems": 0, "cards": []}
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
static func _open_pack(profile: Profile, cfg: Dictionary, rng: Pcg32, only_new: bool = false, legendary_first: bool = false) -> Dictionary:
	var picks: int = cfg["picks"]
	var cards: Array = []
	var taken: Array[String] = []
	var got_legendary: bool = false
	for i: int in picks:
		var rarity: String = _roll_rarity(rng)
		if i == 0 and (profile.pity >= PITY_LIMIT or legendary_first):
			rarity = "legendary"
		if i == picks - 1 and RARITIES.find(rarity) < RARITIES.find(cfg["floor"]):
			rarity = cfg["floor"]
		got_legendary = got_legendary or rarity == "legendary"
		var all: Array[String] = _ids_of(profile.db, rarity)
		var fresh: Array[String] = all.filter(func(id: String) -> bool: return not taken.has(id))
		var ids: Array[String] = fresh if not fresh.is_empty() else all
		if only_new:
			var unseen: Array[String] = _unseen(profile, rarity)
			if not unseen.is_empty():
				ids = unseen
		var id: String = ids[rng.range_int(0, ids.size() - 1)]
		rarity = profile.db.cards[id].rarity
		taken.append(id)
		var copies: int = cfg["copies"][rarity]
		var is_new: bool = not profile.collection.owns(id)
		profile.collection.add_card(id, copies)
		cards.append({"id": id, "copies": copies, "new": is_new})
	profile.pity = 0 if got_legendary else profile.pity + 1
	return {"coins": 0, "gems": 0, "cards": cards}


## کارت‌های نداشته‌ی این رده؛ اگر همه را دارد، نداشته‌های رده‌های دیگر.
static func _unseen(profile: Profile, rarity: String) -> Array[String]:
	var out: Array[String] = _ids_of(profile.db, rarity).filter(func(id: String) -> bool: return not profile.collection.owns(id))
	if out.is_empty():
		for other: String in RARITIES:
			out.append_array(_ids_of(profile.db, other).filter(func(id: String) -> bool: return not profile.collection.owns(id)))
	return out
