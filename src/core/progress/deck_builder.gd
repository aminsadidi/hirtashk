class_name DeckBuilder
extends RefCounted
## دسته‌ی پیشنهادی از کارت‌های خود بازیکن: قوی‌ترین‌ها با هزینه‌های پخش‌شده. خالص و قطعی.

const SIZE: int = 12
## بیشترین و کمترین شمار کارت در هر گروه هزینه: [هزینه‌ی کمینه، بیشینه، کمترین، بیشترین]
const CURVE: Array = [[1, 2, 4, 6], [3, 4, 3, 5], [5, 9, 2, 3]]
const STRENGTH_PATH: String = "res://data/deck_strength.json"
const UNKNOWN: float = 0.5
## با ۵ کارت تازه، دسته‌ی پیشنهادی ۶۱٪ از ۳۶۰ نبرد را از دسته‌ی شروع برد (tools/deck_strength.gd -- check).
const NEW_CARDS: int = 5


## شناسه -> نرخ برد دسته‌هایی که این کارت را داشتند (ساخته‌ی tools/deck_strength.gd).
static func load_strength() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRENGTH_PATH))
	return parsed if parsed is Dictionary else {}


## ۱۲ کارت از میان ids؛ اگر کمتر از ۱۲ کارت معتبر باشد همان‌ها برمی‌گردند.
static func build(ids: Array, cards: Dictionary, strength: Dictionary) -> Array[String]:
	var pool: Array[String] = []
	for id: Variant in ids:
		if cards.has(id) and not pool.has(id):
			pool.append(id)
	pool.sort_custom(func(a: String, b: String) -> bool:
		var sa: float = strength.get(a, UNKNOWN)
		var sb: float = strength.get(b, UNKNOWN)
		return sa > sb if sa != sb else a < b)
	var out: Array[String] = []
	var used: Array[int] = [0, 0, 0]
	for pass_index: int in 3: # اول کف هر گروه، بعد قوی‌ترین‌ها تا سقف، آخر هرچه مانده
		for id: String in pool:
			if out.size() >= SIZE:
				break
			var g: int = _group((cards[id] as CardDef).cost)
			if out.has(id) or (pass_index < 2 and used[g] >= int(CURVE[g][2 + pass_index])):
				continue
			out.append(id)
			used[g] += 1
	out.sort_custom(func(a: String, b: String) -> bool:
		var ca: int = (cards[a] as CardDef).cost
		var cb: int = (cards[b] as CardDef).cost
		return ca < cb if ca != cb else a < b)
	return out


## بازیکنی که کارت تازه دارد ولی هنوز با دسته‌ی شروع می‌جنگد.
static func outgrew_starter(deck: Array, ids: Array, cards: Dictionary) -> bool:
	if ids.filter(func(id: Variant) -> bool: return cards.has(id)).size() < SIZE + NEW_CARDS:
		return false
	return deck.size() == SIZE and deck.all(func(id: Variant) -> bool: return Profile.STARTER.has(id))


static func _group(cost: int) -> int:
	for g: int in CURVE.size():
		if cost <= int(CURVE[g][1]):
			return g
	return CURVE.size() - 1
