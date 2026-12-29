class_name Occasion
extends RefCounted
## مناسبت‌های سال در فروشگاه: چند روز، هر سال خودکار از روی تقویم شمسی، یک هدیه‌ی رایگان و دو بسته‌ی پولی با کارت
## قهرمان همان مناسبت. زمان از بیرون می‌آید (GameClock)، پس با جلو بردن ساعت گوشی باز نمی‌شود.
## شناسه‌ی محصول‌ها در مایکت ثابت است و فقط نام و قهرمانشان عوض می‌شود.

const PACK: String = "event_pack"
const PACK_BIG: String = "event_pack_big"
## هر قهرمان پیوند تاریخی یا اسطوره‌ای با روزش دارد و همان در بازی گفته می‌شود (متن OCCASION_WHY_*).
## month و day: روز شروع شمسی؛ days: طول؛ card: قهرمان. بازه‌ها روی هم نمی‌افتند.
const ALL: Array[Dictionary] = [
	{"id": "nowruz", "month": 1, "day": 1, "days": 13, "card": "dariush"},
	{"id": "farvardingan", "month": 1, "day": 17, "days": 4, "card": "javidan"},
	{"id": "saadi", "month": 2, "day": 1, "days": 4, "card": "qaem_magham"},
	{"id": "gulf", "month": 2, "day": 9, "days": 4, "card": "shah_abbas"},
	{"id": "shahnameh", "month": 2, "day": 23, "days": 7, "card": "rostam"},
	{"id": "khordadgan", "month": 3, "day": 4, "days": 4, "card": "shapur"},
	{"id": "tirgan", "month": 4, "day": 10, "days": 8, "card": "arash"},
	{"id": "amordadgan", "month": 5, "day": 3, "days": 5, "card": "simorgh"},
	{"id": "mashruteh", "month": 5, "day": 12, "days": 5, "card": "sattar_khan"},
	{"id": "shahrivargan", "month": 6, "day": 3, "days": 4, "card": "anushirvan"},
	{"id": "delvari", "month": 6, "day": 10, "days": 5, "card": "raisali_delvari"},
	{"id": "mehr", "month": 7, "day": 1, "days": 5, "card": "amir_kabir"},
	{"id": "mehregan", "month": 7, "day": 13, "days": 8, "card": "fereydun"},
	{"id": "kourosh", "month": 8, "day": 5, "days": 5, "card": "kourosh"},
	{"id": "sardaran", "month": 8, "day": 23, "days": 5, "card": "bagher_khan"},
	{"id": "azargan", "month": 9, "day": 7, "days": 4, "card": "esfandiyar"},
	{"id": "jangal", "month": 9, "day": 11, "days": 4, "card": "mirza_kuchak_khan"},
	{"id": "yalda", "month": 9, "day": 27, "days": 11, "card": "tahmineh"},
	{"id": "takhti", "month": 10, "day": 15, "days": 5, "card": "takhti"},
	{"id": "bahmangan", "month": 11, "day": 1, "days": 4, "card": "rakhsh"},
	{"id": "sadeh", "month": 11, "day": 8, "days": 5, "card": "kaveh"},
	{"id": "esfandgan", "month": 11, "day": 29, "days": 7, "card": "bibi_maryam"},
	{"id": "nader", "month": 12, "day": 15, "days": 5, "card": "nader_shah"},
	{"id": "suri", "month": 12, "day": 22, "days": 8, "card": "ayyar"},
]
const GIFT: Dictionary = {"coins": 100, "gems": 10}
## نسخه‌ی کارت قهرمان در هر بسته، به کمیابی.
const COPIES: Dictionary = {
	PACK: {"common": 12, "rare": 8, "epic": 4, "legendary": 2},
	PACK_BIG: {"common": 24, "rare": 16, "epic": 8, "legendary": 4},
}


## صاحب بازی مناسبت‌ها را از دور بسته است (GameNews). خریدی که پولش رفته با latest همچنان جایزه‌اش را می‌گیرد.
static var closed: bool = false


## مناسبت امروز: {"id", "key", "card", "left" (روزهای مانده با امروز)} یا {}.
static func today(now: int) -> Dictionary:
	if closed:
		return {}
	var last: Dictionary = latest(now)
	return last if int(last["left"]) > 0 else {}


## مناسبت امروز یا آخرین مناسبت گذشته (left صفر یا منفی): خریدی که پولش در روز آخر رفته و جایزه‌اش دیرتر رسیده،
## همان قهرمان را می‌دهد.
static func latest(now: int) -> Dictionary:
	var day: int = DayClock.day_of(now)
	for gone: int in 400:
		var date: Dictionary = Jalali.from_day(day - gone)
		for o: Dictionary in ALL:
			if date["month"] == o["month"] and date["day"] == o["day"]:
				return {"id": o["id"], "key": "%s-%d" % [o["id"], date["year"]], "card": o["card"], "left": int(o["days"]) - gone}
	return {"id": "nowruz", "key": "nowruz-0", "card": ALL[0]["card"], "left": 0}


static func gift_ready(p: Profile, now: int) -> bool:
	var o: Dictionary = today(now)
	return not o.is_empty() and p.occasion_gift != o["key"]


## هدیه‌ی رایگان، هر مناسبت یک بار: GIFT یا {}.
static func claim_gift(p: Profile, now: int) -> Dictionary:
	if not gift_ready(p, now):
		return {}
	p.occasion_gift = today(now)["key"]
	p.collection.coins += int(GIFT["coins"])
	p.gems += int(GIFT["gems"])
	return GIFT.duplicate()


## این بسته در همین مناسبت خریده شده؟
static func bought(p: Profile, sku: String, now: int) -> bool:
	return p.occasion_buys.has("%s:%s" % [latest(now)["key"], sku])


static func copies(p: Profile, sku: String, card: String) -> int:
	return int(COPIES[sku][p.db.cards[card].rarity])


## کارت قهرمان را می‌دهد و خرید این مناسبت را ثبت می‌کند؛ فقط مناسبت جاری نگه داشته می‌شود.
static func grant(p: Profile, sku: String, now: int) -> void:
	var o: Dictionary = latest(now)
	p.collection.add_card(o["card"], copies(p, sku, o["card"]))
	p.occasion_buys = p.occasion_buys.filter(func(b: String) -> bool: return b.begins_with(String(o["key"]) + ":"))
	p.occasion_buys.append("%s:%s" % [o["key"], sku])
