class_name Honours
extends RefCounted
## «تالار پهلوان»: لقب‌هایی که با کارهای بازیکن به دست می‌آیند و کارت دلخواهش. فقط افتخارند؛ نه قدرت می‌دهند نه سکه.
## حالت کنار مأموریت‌هاست: missions["hall"] = {"fav": شناسه‌ی کارت، "title": شناسه‌ی لقب}. خود لقب‌ها ذخیره نمی‌شوند؛ از آمار حساب می‌شوند.

const KEY: String = "hall"
## stat: کلید آمار stats()؛ art: پهلوانی که چهره‌اش روی نشان است.
const ALL: Array[Dictionary] = [
	{"id": "novice", "stat": "won", "need": 1, "art": "kaveh"},
	{"id": "pahlavan", "stat": "won", "need": 25, "art": "zurkhaneh_pahlavan"},
	{"id": "world", "stat": "won", "need": 100, "art": "takhti"},
	{"id": "swift", "stat": "best", "need": 3, "art": "rakhsh"},
	{"id": "brazen", "stat": "best", "need": 7, "art": "esfandiyar"},
	{"id": "traveller", "stat": "khan", "need": 7, "art": "rostam"},
	{"id": "arrow", "stat": "khan", "need": 14, "art": "arash"},
	{"id": "guardian", "stat": "khan", "need": 28, "art": "simorgh"},
	{"id": "reminder", "stat": "names", "need": 5, "art": "tahmineh"},
	{"id": "keeper", "stat": "names", "need": 20, "art": "bibi_maryam"},
	{"id": "solver", "stat": "puzzles", "need": 7, "art": "amir_kabir"},
	{"id": "vizier", "stat": "puzzles", "need": 30, "art": "qaem_magham"},
	{"id": "celebrant", "stat": "festivals", "need": 1, "art": "fereydun"},
	{"id": "yearkeeper", "stat": "festivals", "need": 4, "art": "shah_abbas"},
	{"id": "treasurer", "stat": "cards", "need": 30, "art": "kourosh"},
]


static func stats(save: SaveData) -> Dictionary:
	var feast: Dictionary = save.missions[Festival.KEY] if save.missions.get(Festival.KEY) is Dictionary else {}
	var book: Dictionary = HeroBook.state(save.missions)
	var names: int = 0
	for id: String in book["wins"]:
		names += 1 if HeroBook.alive(book, id) else 0
	return {"won": book["won"], "best": book["best"], "khan": save.story_khan, "names": names,
		"puzzles": save.puzzles_solved, "festivals": Lenient.int_or(feast.get("done"), 0), "cards": save.player.collection.cards.size()}


static func by_id(id: String) -> Dictionary:
	for h: Dictionary in ALL:
		if h["id"] == id:
			return h
	return {}


static func earned(h: Dictionary, of: Dictionary) -> bool:
	return int(of[h["stat"]]) >= int(h["need"])


## حالت سالم: کارت دلخواه همیشه مال بازیکن است و لقب همیشه به دست آمده؛ لقب خالی = هنوز هیچ.
static func state(save: SaveData) -> Dictionary:
	var old: Dictionary = save.missions[KEY] if save.missions.get(KEY) is Dictionary else {}
	var fav: String = old["fav"] if old.get("fav") is String else ""
	if not save.player.collection.owns(fav) or not save.player.db.cards.has(fav):
		fav = strongest(save.player)
	var title: String = old["title"] if old.get("title") is String else ""
	var now: Dictionary = stats(save)
	if by_id(title).is_empty() or not earned(by_id(title), now):
		title = ""
		for h: Dictionary in ALL: # تا وقتی بازیکن خودش انتخاب نکرده، سخت‌ترین لقب از آخر فهرست
			if earned(h, now):
				title = h["id"]
	return {"fav": fav, "title": title}


static func set_fav(save: SaveData, id: String) -> bool:
	return _put(save, "fav", id) if save.player.collection.owns(id) else false


static func set_title(save: SaveData, id: String) -> bool:
	var h: Dictionary = by_id(id)
	return _put(save, "title", id) if not h.is_empty() and earned(h, stats(save)) else false


static func _put(save: SaveData, key: String, id: String) -> bool:
	var raw: Dictionary = save.missions[KEY] if save.missions.get(KEY) is Dictionary else {}
	raw[key] = id
	save.missions[KEY] = raw
	return true


## کارت‌های بازیکن به ترتیب شناسه، برای ورق زدن.
static func owned(p: Profile) -> Array[String]:
	var out: Array[String] = []
	for id: String in p.collection.cards:
		if p.db.cards.has(id):
			out.append(id)
	out.sort()
	return out


## بالاترین سطح، و میان آن‌ها بیشترین قدرت.
static func strongest(p: Profile) -> String:
	var best: String = ""
	for id: String in owned(p):
		if best.is_empty() or _worth(p, id) > _worth(p, best):
			best = id
	return best


static func _worth(p: Profile, id: String) -> int:
	return p.collection.level_of(id) * 100 + (p.db.cards[id] as CardDef).power
