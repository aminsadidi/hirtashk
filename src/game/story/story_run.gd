class_name StoryRun
extends RefCounted
## وضعیت مسابقه‌ی داستانی جاری (بین صحنه‌ها) و ثبت نتیجه در ذخیره.

const MAP_SCENE: String = "res://scenes/story/story_map.tscn"

## خوان کلِ در حال بازی (۱ تا ۷ فصل ۱، ۸ تا ۱۴ فصل ۲)؛ ۱- یعنی بازی سریع.
static var current_khan: int = -1
static var save_path: String = SaveStore.DEFAULT_PATH
## تیکه‌های حریف خوان جاری (start / losing / winning)؛ make_session پرش می‌کند.
static var taunts: Dictionary = {}
## سطحی که بات این نبرد واقعاً دارد (برای به‌روزرسانی مهارت پنهان پس از نبرد) و اینکه باس بود یا نه.
static var current_level: int = 0
static var current_boss: bool = false
## نام حریف خوان جاری (عنوان خوان، مثل «دیو سپید») برای نوار بالای تخته و نمایش «در برابر».
static var opponent_title: String = ""


static func active() -> bool:
	return current_khan > 0


## بیرون آمدن از وضعیت داستانی (بازی سریع، آموزش، آنلاین).
static func reset() -> void:
	current_khan = -1
	taunts = {}
	current_level = 0
	current_boss = false
	opponent_title = ""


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
	opponent_title = str(k.get("title_fa", ""))
	var save: SaveData = SaveStore.load_from(save_path)
	var local: int = StoryData.local_khan(current_khan)
	current_boss = story.is_boss(local)
	current_level = story.level_for(local, current_khan, save)
	var session: MatchSession = MatchSession.start(seed_value, PlayerData.player_deck(save_path), deck, [Unlocks.effective_commander(save), str(k["commander"])],
		story.make_bot(local, seed_value, current_level), pool, [Unlocks.effective_letter(save), ""])
	if session != null:
		session.story = true
	return session


## نتیجه را روی save اعمال می‌کند: برد/باخت و باز شدن خوان بعدی (فقط بردِ خوانِ بعدیِ باز نشده).
## played_level > 0 یعنی مهارت پنهان، رشته و شمارنده‌ی باخت باس هم به‌روز شود.
static func apply_result(save: SaveData, khan: int, won: bool, played_level: int = 0, boss: bool = false) -> void:
	if won:
		save.wins += 1
		if khan == save.story_khan + 1:
			save.story_khan = mini(khan, SaveData.MAX_KHAN)
	else:
		save.losses += 1
	if played_level > 0:
		_adapt(save, khan, won, played_level, boss)


static func _adapt(save: SaveData, khan: int, won: bool, played_level: int, boss: bool) -> void:
	var d: StoryDifficulty = StoryDifficulty.load_default()
	if d == null:
		return
	save.story_skill = d.updated_skill(save.story_skill, played_level, won, boss)
	save.story_streak = d.updated_streak(save.story_streak, won)
	if boss:
		if won:
			save.boss_losses.erase(str(khan))
		else:
			save.boss_losses[str(khan)] = mini(int(save.boss_losses.get(str(khan), 0)) + 1, SaveData.MAX_BOSS_LOSSES)


## نتیجه‌ی مسابقه‌ی داستانی جاری را در فایل ذخیره می‌نویسد.
static func record(winner: int) -> void:
	if not active() or winner == MatchState.DRAW or winner < 0: # مساوی یا بدون نتیجه: برد و باختی ثبت نمی‌شود
		return
	var save: SaveData = SaveStore.load_from(save_path)
	apply_result(save, current_khan, winner == 0, current_level, current_boss)
	SaveStore.save(save, save_path)
