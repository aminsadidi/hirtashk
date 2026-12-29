class_name LegendKeeper
extends RefCounted
## «پیروزی ماندگار» را می‌سنجد و در ذخیره نگه می‌دارد: کم‌یاب، با ساعتی که با ساعت گوشی تکان نمی‌خورد.

## بردهای نخستِ یک تازه‌کار ماندگار نیستند؛ غول پایان فصل همیشه هست.
const MIN_WINS: int = 5


## سطر ماندگار، یا {} اگر این برد مثل بقیه است.
static func keep(state: MatchState, before: Dictionary, boss: bool, rating_gap: int, foe: String, now: int, path: String = "") -> Dictionary:
	var why: String = LegendWin.why(before, state, boss, rating_gap)
	if why.is_empty():
		return {}
	var save: SaveData = PlayerData.load(path)
	if not LegendWin.due(save.missions, now) or (not boss and int(HeroBook.state(save.missions)["won"]) < MIN_WINS):
		return {}
	var entry: Dictionary = LegendWin.entry(state, before, why, foe, now)
	if CardLook.art_path(String(entry["hero"]), "_fg").is_empty():
		return {}
	LegendWin.add(save.missions, entry)
	PlayerData.save(save, path)
	return LegendWin.list(save.missions)[0]
