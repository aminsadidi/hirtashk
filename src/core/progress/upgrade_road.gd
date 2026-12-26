class_name UpgradeRoad
extends RefCounted
## «راه ارتقا»: هر ارتقای کارت چند قدم در یک راه بی‌پایان جلو می‌برد و سر هر منزل یک جایزه هست.
## ارتقا قدرت کارت را عوض نمی‌کند؛ دلیل ارتقا همین راه (کارت تازه) و چهره‌ی تازه‌ی کارت است.
## قدم‌ها از سطح کارت‌ها حساب می‌شوند؛ فقط شمار جایزه‌های گرفته‌شده ذخیره می‌شود: missions["road"].

const KEY: String = "road"
## قدمِ رسیدن به هر سطح (اندیس = سطح تازه): ارتقای گران‌تر، قدم بیشتر.
const STEPS: Array[int] = [0, 0, 1, 2, 4, 6, 8, 10, 12, 14, 16]
## فاصله‌ی منزل‌ها کم‌کم زیاد می‌شود تا سقف.
const FIRST_GAP: int = 2
const MAX_GAP: int = 20
const CYCLE: Array[String] = ["card", "coins", "card", "gems"]
const COINS_BASE: int = 40
const COINS_STEP: int = 5
const COINS_MAX: int = 120
const GEMS: int = 1
const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]


## همه‌ی قدم‌هایی که بازیکن تا امروز با ارتقا برداشته.
static func walked(col: Collection) -> int:
	var sum: int = 0
	for id: String in col.cards:
		for lv: int in range(2, col.level_of(id) + 1):
			sum += STEPS[lv]
	return sum


## قدم‌های ارتقای بعدی کارت (۰ در آخرین سطح).
static func steps_of_next(col: Collection, id: String) -> int:
	var lv: int = col.level_of(id)
	return STEPS[lv + 1] if lv >= 1 and lv < Collection.MAX_LEVEL else 0


static func gap(stop: int) -> int:
	return mini(FIRST_GAP + stop, MAX_GAP)


## همه‌ی قدم‌های لازم تا رسیدن به منزل stop (از ۰).
static func total_to(stop: int) -> int:
	var sum: int = 0
	for i: int in stop + 1:
		sum += gap(i)
	return sum


static func claimed(missions: Dictionary) -> int:
	return maxi(Lenient.int_or(missions.get(KEY), 0), 0)


## منزل پیش رو: {"stop", "done": قدم‌های برداشته در این منزل، "need", "ready", "kind"}.
static func next(missions: Dictionary, p: Profile) -> Dictionary:
	var stop: int = claimed(missions)
	var need: int = gap(stop)
	var done: int = clampi(walked(p.collection) - total_to(stop) + need, 0, need)
	return {"stop": stop, "done": done, "need": need, "ready": done >= need, "kind": kind_of(stop, p)}


## کارت فقط وقتی جایزه است که بازیکن هنوز کارتی کم دارد.
static func kind_of(stop: int, p: Profile) -> String:
	var kind: String = CYCLE[stop % CYCLE.size()]
	return "coins" if kind == "card" and _missing(p).is_empty() else kind


static func coins_of(stop: int) -> int:
	return mini(COINS_BASE + COINS_STEP * stop, COINS_MAX)


## جایزه را می‌دهد (به شکل ChestRoll.open) یا {} اگر هنوز نرسیده.
static func claim(missions: Dictionary, p: Profile) -> Dictionary:
	var at: Dictionary = next(missions, p)
	if not at["ready"]:
		return {}
	var out: Dictionary = {"coins": 0, "gems": 0, "cards": []}
	match String(at["kind"]):
		"card":
			var pool: Array[String] = _missing(p)
			var id: String = pool[p.rng.range_int(0, pool.size() - 1)]
			p.collection.add_card(id)
			out["cards"] = [{"id": id, "copies": 1, "new": true}]
		"gems":
			out["gems"] = GEMS
			p.gems += GEMS
		_:
			out["coins"] = coins_of(at["stop"])
			p.collection.coins += int(out["coins"])
	missions[KEY] = int(at["stop"]) + 1
	return out


## کارت‌های نداشته از پایین‌ترین کمیابیِ باقی‌مانده؛ کارت‌های کمیاب‌تر برای منزل‌های دورترند.
static func _missing(p: Profile) -> Array[String]:
	var ids: Array = p.db.cards.keys()
	ids.sort()
	for rarity: String in RARITY_ORDER:
		var out: Array[String] = []
		for id: String in ids:
			if (p.db.cards[id] as CardDef).rarity == rarity and not p.collection.owns(id):
				out.append(id)
		if not out.is_empty():
			return out
	return []
