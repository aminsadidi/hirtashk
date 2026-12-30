class_name Profile
extends RefCounted
## پروفایل بازیکن: کلکسیون، صندوق‌ها، چرخه‌ی دراپ، pity و وضعیت rng (یک‌بار با seed ساخته می‌شود).

const STARTER: Array[String] = ["kaveh", "rakhsh", "esfandiyar", "rostam", "parsi_archer", "javidan",
	"shah_abbas", "dariush", "chapar", "sattar_khan", "amir_kabir", "topchi"]
## کارت و سکه یکی در میان؛ زمان‌ها همان چرخه‌ی قدیم (۷ کوچک، ۴ متوسط، ۱ بزرگ).
const CYCLE: Array[String] = ["pack_s", "pouch_s", "pack_m", "pouch_s", "pack_s", "pouch_m", "pack_s", "pack_l", "pouch_s", "pack_m", "pack_s", "pouch_m"]

## هدیه‌ی آغاز: بردهای نخست به‌جای چرخه، جایزه‌ی بی‌انتظار با کارت‌های تازه می‌دهند تا دسته چیدن زود شروع شود؛
## بعد از آن کارت تازه و ارتقا کم‌کم سخت‌تر می‌شود.
const WELCOME: Array[String] = ["pack_s", "pack_s", "pouch_s", "pack_m", "pouch_s", "pack_l"]
## ذخیره‌های پیش از هدیه‌ی آغاز: کسی که بیش از این کارت دارد از آن گذشته است.
const WELCOME_CARDS: int = 18

var db: ContentDb  # داده‌ی بازی؛ ذخیره نمی‌شود
var collection: Collection = Collection.new()
var chests: ChestSlots = ChestSlots.new()
var cycle_pos: int = 0
var pity: int = 0
var welcome: int = 0 # چند هدیه‌ی آغاز گرفته
var rng: Pcg32 = Pcg32.new()
var gems: int = 0
## باز کردن با جم (GemSkip): آخرین روز استفاده و تعداد آن روز.
var skip_day: int = -1
var skip_count: int = 0
## کارت ماه (MonthCard)؛ ۱- یعنی هیچ‌وقت نداشته.
var card_until: int = -1
var card_claimed: int = -1
## آسمان‌های خریده‌شده و انتخاب‌شده (Skies).
var skies: Array[String] = []
var sky: String = Skies.DEFAULT
## ظاهرهای گرفته‌شده (Looks) و آنچه بازیکن گذاشته؛ "" = ساده.
var looks: Array[String] = []
var card_back: String = ""
var board: String = ""
## ماه‌هایی که بازوبند پهلوانی دارد (SeasonPass).
var pass_months: Array[int] = []
## محصول‌هایی که هدیه‌ی خرید اولشان گرفته شده (Store.FIRST_BUY).
var first_buys: Array[String] = []
## مناسبت‌های فروشگاه (Occasion): کلید آخرین هدیه‌ی رایگان و بسته‌های خریده‌ی همین مناسبت («کلید:محصول»).
var occasion_gift: String = ""
var occasion_buys: Array[String] = []


static func new_profile(seed_value: int, content: ContentDb) -> Profile:
	var p: Profile = Profile.new()
	p.db = content
	p.collection.db = content
	p.rng = Pcg32.new(seed_value)
	for id: String in STARTER:
		p.collection.add_card(id)
	return p


## نوع صندوق افتاده یا "" (جا نبود: چرخه جلو نمی‌رود).
static func on_win(p: Profile) -> String:
	if p.welcome < WELCOME.size():
		if not p.chests.add(WELCOME[p.welcome], true):
			return ""
		p.welcome += 1
		return WELCOME[p.welcome - 1]
	var type: String = CYCLE[p.cycle_pos]
	if not p.chests.add(type):
		return ""
	p.cycle_pos = (p.cycle_pos + 1) % CYCLE.size()
	return type


## جایزه‌ها یا {} اگر صندوق آماده نیست.
static func open_ready(p: Profile, slot: int, now: int) -> Dictionary:
	if p.chests.status(slot, now) != "ready":
		return {}
	var type: String = p.chests.slots[slot]["type"]
	var fresh: bool = p.chests.slots[slot].get("fresh", false)
	p.chests.take(slot)
	return ChestRoll.open(p, type, p.rng, fresh)


func to_dict() -> Dictionary:
	return {"collection": collection.to_dict(), "chests": chests.to_dict(), "cycle_pos": cycle_pos,
		"pity": pity, "welcome": welcome, "rng": rng.to_dict(),
		"gems": gems, "skip_day": skip_day, "skip_count": skip_count, "card_until": card_until, "card_claimed": card_claimed,
		"skies": skies.duplicate(), "sky": sky, "looks": looks.duplicate(), "card_back": card_back, "board": board,
		"pass_months": pass_months.duplicate(), "first_buys": first_buys.duplicate(),
		"occasion_gift": occasion_gift, "occasion_buys": occasion_buys.duplicate()}


static func from_dict(d: Dictionary, content: ContentDb) -> Profile:
	var p: Profile = Profile.new()
	p.db = content
	p.collection = Collection.from_dict(d["collection"])
	p.collection.db = content
	for id: String in p.collection.cards.keys():
		if content != null and not content.cards.has(id):
			p.collection.cards.erase(id)  # کارتی که دیگر در data/cards نیست نادیده گرفته می‌شود
	p.chests = ChestSlots.from_dict(d["chests"])
	p.cycle_pos = posmod(Lenient.int_or(d["cycle_pos"], 0), CYCLE.size())
	p.pity = maxi(Lenient.int_or(d["pity"], 0), 0)
	p.welcome = clampi(Lenient.int_or(d.get("welcome"), WELCOME.size() if p.collection.cards.size() > WELCOME_CARDS else 0), 0, WELCOME.size())
	p.rng = Pcg32.from_dict(d["rng"])
	p.gems = maxi(Lenient.int_or(d.get("gems"), 0), 0)
	p.skip_day = maxi(Lenient.int_or(d.get("skip_day"), -1), -1)
	p.skip_count = clampi(Lenient.int_or(d.get("skip_count"), 0), 0, GemSkip.MAX_DOUBLINGS)
	p.card_until = maxi(Lenient.int_or(d.get("card_until"), -1), -1)
	p.card_claimed = clampi(Lenient.int_or(d.get("card_claimed"), p.card_until), -1, p.card_until)
	if d.get("skies") is Array:
		for id: Variant in d["skies"]:
			if id is String and Skies.ALL.has(id) and not p.skies.has(id):
				p.skies.append(id)
	p.sky = d["sky"] if d.get("sky") is String and Skies.ALL.has(d["sky"]) else Skies.DEFAULT
	if d.get("looks") is Array:
		for id: Variant in d["looks"]:
			if id is String:
				Looks.give(p, id)
	if d.get("card_back") is String:
		Looks.wear(p, "back", d["card_back"])
	if d.get("board") is String:
		Looks.wear(p, "board", d["board"])
	if d.get("pass_months") is Array:
		for m: Variant in d["pass_months"]:
			if Lenient.int_or(m, 0) > 0 and not p.pass_months.has(int(m)):
				p.pass_months.append(int(m))
	if d.get("first_buys") is Array:
		for id: Variant in d["first_buys"]:
			if id is String and not p.first_buys.has(id):
				p.first_buys.append(id)
	p.occasion_gift = d["occasion_gift"] if d.get("occasion_gift") is String else ""
	if d.get("occasion_buys") is Array:
		for b: Variant in d["occasion_buys"]:
			if b is String:
				p.occasion_buys.append(b)
	return p
