class_name StoryRun
extends RefCounted
## وضعیت مسابقه‌ی داستانی جاری (بین صحنه‌ها) و ثبت نتیجه در ذخیره.

const MAP_SCENE: String = "res://scenes/story/story_map.tscn"

## خوان کلِ در حال بازی (۱ تا ۷ فصل ۱، ۸ تا ۱۴ فصل ۲)؛ ۱- یعنی بازی سریع.
static var current_khan: int = -1
static var save_path: String = SaveStore.DEFAULT_PATH
## تیکه‌های حریف خوان جاری (start / losing / winning)؛ make_session پرش می‌کند.
static var taunts: Dictionary = {}


static func active() -> bool:
	return current_khan > 0


## جلسه‌ی خوان جاری؛ null اگر بازی داستانی نیست یا داده نامعتبر است.
static func make_session() -> MatchSession:
	if not active():
		return null
	var story: StoryData = StoryData.load_index(StoryData.chapter_of(current_khan))
	if not story.errors.is_empty():
		push_error("StoryRun: " + story.errors[0])
		return null
	var k: Dictionary = story.khans[StoryData.local_khan(current_khan) - 1]
	var seed_value: int = int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec()
	var pool: Array[String] = []
	pool.assign(k["locations"])
	var deck: Array[String] = []
	deck.assign(k["deck"])
	taunts = k.get("taunts", {}) if k.get("taunts") is Dictionary else {}
	var save: SaveData = SaveStore.load_from(save_path)
	return MatchSession.start(seed_value, PlayerData.player_deck(save_path), deck, [Unlocks.effective_commander(save), str(k["commander"])],
		story.make_bot(StoryData.local_khan(current_khan), seed_value), pool, [Unlocks.effective_letter(save), ""])


## نتیجه را روی save اعمال می‌کند: برد/باخت و باز شدن خوان بعدی (فقط بردِ خوانِ بعدیِ باز نشده).
static func apply_result(save: SaveData, khan: int, won: bool) -> void:
	if won:
		save.wins += 1
		if khan == save.story_khan + 1:
			save.story_khan = mini(khan, SaveData.MAX_KHAN)
	else:
		save.losses += 1


## نتیجه‌ی مسابقه‌ی داستانی جاری را در فایل ذخیره می‌نویسد.
static func record(winner: int) -> void:
	if not active() or winner == MatchState.DRAW:
		return
	var save: SaveData = SaveStore.load_from(save_path)
	apply_result(save, current_khan, winner == 0)
	SaveStore.save(save, save_path)
