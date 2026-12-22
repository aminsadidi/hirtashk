class_name DeckCode
extends RefCounted
## کد کوتاه دسته برای فرستادن به دوست («HT-ABCD-EFGH-J»): هر کارت یک بیت، در پایه‌ی ۳۲، با یک حرف آزمون. خالص و قطعی.

const PREFIX: String = "HT"
## بدون I، L، O و U تا با عدد یا هم اشتباه نشوند.
const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
## جای هر کارت در کد. کارت تازه فقط به آخر اضافه شود؛ جابه‌جایی کدهای قبلی را خراب می‌کند.
const ORDER: Array[String] = [
	"alborz_archer", "amir_kabir", "anushirvan", "arash", "ariobarzan", "ayyar", "bagher_khan", "bibi_maryam", "chapar", "dariush",
	"divband", "elephant_rider", "esfandiyar", "fereydun", "jangali_fighter", "javidan", "kaveh", "kourosh", "mashruteh_fadai",
	"mirza_kuchak_khan", "nader_shah", "parsi_archer", "persepolis_architect", "qaem_magham", "raisali_delvari", "rakhsh", "rostam",
	"sasanian_rider", "sattar_khan", "shah_abbas", "shapur", "simorgh", "sohrab", "tahmineh", "takhti", "tangestani_rifleman",
	"topchi", "yaqub_leys", "zurkhaneh_pahlavan",
]


## دسته‌ای با کارت ناشناخته کد ندارد ("").
static func encode(deck: Array) -> String:
	var digits: Array[int] = []
	digits.resize(ceili(ORDER.size() / 5.0))
	digits.fill(0)
	for id: Variant in deck:
		var at: int = ORDER.find(str(id))
		if at < 0:
			return ""
		digits[at / 5] |= 1 << (at % 5)
	var body: String = ""
	for d: int in digits:
		body += ALPHABET[d]
	body += ALPHABET[_check(digits)]
	var out: String = PREFIX
	for i: int in range(0, body.length(), 4):
		out += "-" + body.substr(i, 4)
	return out


## اولین کد درست در متن (پیام دوست می‌تواند دور کد حرف داشته باشد)؛ نبود یا خراب بود: آرایه‌ی خالی.
static func decode(text: String) -> Array[String]:
	var finder: RegEx = RegEx.create_from_string(PREFIX + "((?:-[0-9A-Z]{1,4})+)")
	for found: RegExMatch in finder.search_all(text.to_upper()):
		var ids: Array[String] = _read(found.get_string(1).replace("-", ""))
		if not ids.is_empty():
			return ids
	return []


static func _read(body: String) -> Array[String]:
	var digits: Array[int] = []
	for c: String in body:
		digits.append(ALPHABET.find(c))
	if digits.size() < 2 or digits.has(-1):
		return []
	var check: int = digits.pop_back()
	if check != _check(digits):
		return []
	var ids: Array[String] = []
	for i: int in digits.size() * 5:
		if digits[i / 5] & (1 << (i % 5)):
			if i >= ORDER.size(): # کد از نسخه‌ی تازه‌تر بازی
				return []
			ids.append(ORDER[i])
	return ids if ids.size() == DeckBuilder.SIZE else ([] as Array[String])


static func _check(digits: Array[int]) -> int:
	var sum: int = 7
	for d: int in digits:
		sum = (sum * 3 + d) % 31
	return sum
