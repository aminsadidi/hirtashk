class_name StoryRun
extends RefCounted
## وضعیت مسابقه‌ی داستانی جاری (بین صحنه‌ها) و ثبت نتیجه در ذخیره.

const MAP_SCENE: String = "res://scenes/story/story_map.tscn"
## جم بردِ نخستِ هر باس (خوان معمولی جم ندارد؛ جم کمیاب است).
const BOSS_GEMS: int = 3
## زمردِ هر خوان معمولیِ دورِ زرین (باس همان BOSS_GEMS).
const GOLD_GEMS: int = 1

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
## خوانی که تازه یک میدانش برده شده و هنوز میدان دارد؛ نقشه پنجره‌ی میدان بعد را خودش باز می‌کند (۰ = هیچ).
static var just_stage: int = 0
## میدانِ در حال بازی آخرین میدان خوان است؟ شمار میدان‌های خوان و اینکه دورِ زرین است یا نه.
static var current_last: bool = true
static var current_stages: int = 1
static var current_gold: bool = false
## میدان جاری (از ۰) در همین خوان.
static var current_stage: int = 0
## نتیجه‌ی آخرین باختِ روی راه برای صفحه‌ی نتیجه و نقشه: ""، "feather"، "life" یا "fall" (Journey.lost).
static var last_loss: String = ""


## چهره‌ی حریف خوان جاری: حریف اصلی c<فصل>_<خوان>.webp، جنگجویان سر راه foe_<میدان>.webp؛ null بیرون از داستان.
static func opponent_face() -> Texture2D:
	if not active():
		return null
	var path: String = "res://assets/art/faces/"
	if current_last:
		path += "c%d_%d.webp" % [StoryData.chapter_of(current_khan) + 1, StoryData.local_khan(current_khan)]
	else:
		path += "foe_%d.webp" % (current_stage + 1)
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
	current_last = true
	current_stage = 0
	current_stages = 1
	current_gold = false


## میدانی (از ۰) که اگر خوان khan همین حالا بازی شود به آن می‌رسیم؛ خوان گذشته دوباره فقط حریف اصلی را دارد.
static func stage_of(save: SaveData, khan: int, stages: int) -> int:
	return mini(save.story_stage, stages - 1) if khan == Journey.front(save) else stages - 1


## دورِ زرین: داستان تمام شده و نوبت همین خوان است.
static func is_gold(save: SaveData, khan: int) -> bool:
	return save.story_khan >= SaveData.MAX_KHAN and khan == save.story_gold + 1 and khan <= SaveData.MAX_KHAN


static func foe_title(story: StoryData, local: int, stage: int) -> String:
	if stage >= story.stages(local) - 1:
		return str(story.khans[local - 1].get("title_fa", ""))
	return TranslationServer.translate("STORY_FOE_%d" % (stage + 1))


## جلسه‌ی خوان جاری؛ null اگر بازی داستانی نیست یا داده نامعتبر است.
static func make_session() -> MatchSession:
	if not active():
		return null
	var story: StoryData = StoryData.load_index(StoryData.chapter_of(current_khan))
	if not story.errors.is_empty():
		push_error("StoryRun: " + story.errors[0])
		return null
	var k: Dictionary = story.khans[StoryData.local_khan(current_khan) - 1]
	var save: SaveData = SaveStore.load_from(save_path)
	var local: int = StoryData.local_khan(current_khan)
	current_stages = story.stages(local)
	var stage: int = stage_of(save, current_khan, current_stages)
	current_last = stage == current_stages - 1
	current_gold = is_gold(save, current_khan)
	current_stage = stage
	var foe: Dictionary = story.foe(local, stage)
	var seed_value: int = int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec()
	var pool: Array[String] = []
	pool.assign(foe["locations"])
	var deck: Array[String] = []
	deck.assign(foe["deck"])
	taunts = k.get("taunts", {}) if current_last and k.get("taunts") is Dictionary else {}
	opponent_title = foe_title(story, local, stage)
	current_boss = story.is_boss(local) and current_last
	current_level = story.level_for(local, current_khan, save, current_last, current_gold)
	var session: MatchSession = MatchSession.start(seed_value, PlayerData.player_deck(save_path), deck, [Unlocks.effective_commander(save), str(foe["commander"])],
		story.make_bot(local, seed_value, current_level), pool, [Unlocks.effective_letter(save), ""])
	if session != null:
		session.story = true
		session.foe_edge = story.edge_for(local, current_khan, save, current_last, current_gold)
		session.join_journey(Journey.ops_for(save, current_khan))
		var rule: Dictionary = Journey.rule(current_khan)
		session.khan_note = str(rule.get("short_fa", ""))
		for o: Dictionary in rule.get("ops", []):
			for t: Variant in o.get("turns", [1]):
				session.khan_turns.append(int(t))
		if Journey.on_road(save, current_khan):
			Journey.open_battle(save, current_khan)
			SaveStore.save(save, save_path)
	return session


## stages = میدان‌های این خوان؛ تا آخری برده نشود خوان بعدی باز نمی‌شود (باخت میدان‌های برده را پس نمی‌گیرد).
## جم بردِ نخستِ باس را برمی‌گرداند (۰ = خوان معمولی، تکراری یا باخت).
## نتیجه را روی save اعمال می‌کند: برد/باخت و باز شدن خوان بعدی (فقط بردِ خوانِ بعدیِ باز نشده).
## played_level > 0 یعنی مهارت پنهان، رشته و شمارنده‌ی باخت باس هم به‌روز شود.
static func apply_result(save: SaveData, khan: int, won: bool, played_level: int = 0, boss: bool = false, stages: int = 1) -> int:
	var gems: int = 0
	var road: bool = Journey.on_road(save, khan)
	last_loss = ""
	if road:
		Journey.close_battle(save)
	if won:
		save.wins += 1
		if is_gold(save, khan):
			save.story_gold = khan
			gems = BOSS_GEMS if boss else GOLD_GEMS
			_add_gems(save, gems)
		elif road and save.story_stage + 1 < stages:
			save.story_stage += 1
			just_stage = khan
		elif road:
			var first_time: bool = khan > save.story_khan
			save.story_stage = 0
			Journey.khan_won(save, khan, first_time)
			if first_time:
				just_won = khan
				save.story_khan = mini(khan, SaveData.MAX_KHAN)
				gems = BOSS_GEMS if boss else 0
				_add_gems(save, gems)
	else:
		save.losses += 1
		if road:
			last_loss = Journey.lost(save, khan)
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
	last_loss = ""
	if not active():
		return 0
	var save: SaveData = SaveStore.load_from(save_path)
	if winner == MatchState.DRAW or winner < 0: # مساوی یا بدون نتیجه: برد و باختی ثبت نمی‌شود، جانی هم نمی‌رود
		if Journey.on_road(save, current_khan):
			Journey.close_battle(save)
			SaveStore.save(save, save_path)
		return 0
	var gems: int = apply_result(save, current_khan, winner == 0, current_level, current_boss, current_stages)
	SaveStore.save(save, save_path)
	if last_loss == "life":
		DayStats.add("lost_lives")
	elif last_loss == "fall":
		DayStats.add("falls")
	return gems
