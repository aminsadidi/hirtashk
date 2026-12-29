class_name Mastery
extends RefCounted
## «مهر کارت»: هر کارت بردهای بازیکن با خودش را می‌شمارد و سه مهر دارد. فقط افتخار است؛ نه قدرت می‌دهد نه سکه.
## حالت کنار مأموریت‌هاست: missions["mastery"] = {شناسه: برد}. بردهای دفتر یاد از پیش حساب می‌شوند.

const KEY: String = "mastery"
## بردهای لازم برای مهر ۱ (نوچه)، ۲ (پهلوان) و ۳ (جهان‌پهلوان).
const NEEDS: Array[int] = [10, 30, 75]
const MOST: int = 9999


static func wins(missions: Dictionary, id: String) -> int:
	var all: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	return clampi(Lenient.int_or(all.get(id), HeroBook.wins_of(HeroBook.state(missions), id)), 0, MOST)


## ۰ = هنوز هیچ.
static func rank(won: int) -> int:
	var r: int = 0
	for need: int in NEEDS:
		r += 1 if won >= need else 0
	return r


## بردهای لازم برای مهر بعدی؛ ۰ = همه را دارد.
static func next_need(won: int) -> int:
	var r: int = rank(won)
	return NEEDS[r] if r < NEEDS.size() else 0


## پیش از HeroBook.record صدا زده شود. خروجی: کارت‌هایی که همین حالا مهر تازه گرفتند، بالاترین مهر اول: [{"id", "rank"}].
static func record(missions: Dictionary, won: bool, cards: Array) -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	if not won:
		return fresh
	var all: Dictionary = missions[KEY] if missions.get(KEY) is Dictionary else {}
	for id: Variant in cards:
		if not id is String:
			continue
		var before: int = wins(missions, id)
		all[id] = mini(before + 1, MOST)
		if rank(all[id]) > rank(before):
			fresh.append({"id": id, "rank": rank(all[id])})
	missions[KEY] = all
	fresh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rank"] > b["rank"])
	return fresh
