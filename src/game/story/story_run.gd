class_name StoryRun
extends RefCounted
## وضعیت مسابقه‌ی داستانی جاری (بین صحنه‌ها) و ثبت نتیجه در ذخیره.

const MAP_SCENE: String = "res://scenes/story/story_map.tscn"
## جم بردِ نخستِ هر باس (خوان معمولی جم ندارد؛ جم کمیاب است).
const BOSS_GEMS: int = 3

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
## خوانی که تازه برای اولین بار برده شده و گفت‌وگوی پایانش هنوز روی نقشه نشان داده نشده (۰ = هیچ).
static var just_won: int = 0


## چهره‌ی حریف خوان جاری (assets/art/faces/c<فصل>_<خوان>.webp)؛ null بیرون از داستان.
static func opponent_face() -> Texture2D:
	if not active():
		return null
	var path: String = "res://assets/art/faces/c%d_%d.webp" % [StoryData.chapter_of(current_khan) + 1, StoryData.local_khan(current_khan)]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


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


## جم بردِ نخستِ باس را برمی‌گرداند (۰ = خوان معمولی، تکراری یا باخت).
## نتیجه را روی save اعمال می‌کند: برد/باخت و باز شدن خوان بعدی (فقط بردِ خوانِ بعدیِ باز نشده).
## played_level > 0 یعنی مهارت پنهان، رشته و شمارنده‌ی باخت باس هم به‌روز شود.
static func apply_result(save: SaveData, khan: int, won: bool, played_level: int = 0, boss: bool = false) -> int:
	var gems: int = 0
	if won:
		save.wins += 1
		if khan == save.story_khan + 1:
			save.story_khan = mini(khan, SaveData.MAX_KHAN)
			just_won = khan
			gems = BOSS_GEMS if boss else 0
			_add_gems(save, gems)
	else:
		save.losses += 1
	if played_level > 0:
		_adapt(save, khan, won, played_level, boss)
	return gems


## پروفایل زنده فقط در ذخیره‌ی PlayerData هست؛ در ذخیره‌ی خام همان مقدار در دیکشنری می‌نشیند.
static func _add_gems(save: SaveData, gems: int) -> void:
	if save.player != null:
		save.player.gems += gems
	elif not save.profile.is_empty():
		save.profile["gems"] = Lenient.int_or(save.profile.get("gems"), 0) + gems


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
static func record(winner: int) -> int:
	if not active() or winner == MatchState.DRAW or winner < 0: # مساوی یا بدون نتیجه: برد و باختی ثبت نمی‌شود
		return 0
	var save: SaveData = SaveStore.load_from(save_path)
	var gems: int = apply_result(save, current_khan, winner == 0, current_level, current_boss)
	SaveStore.save(save, save_path)
	return gems
