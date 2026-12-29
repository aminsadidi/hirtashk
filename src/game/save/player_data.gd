class_name PlayerData
extends RefCounted
## پیشرفت بازیکن روی دیسک: پروفایل زنده، دسته و ثبت نتیجه‌ی مسابقه. مسیر پیش‌فرض همان StoryRun.save_path است.

## جای بسته‌ها پر بود: برد بی‌جایزه نمی‌ماند.
const FULL_SLOTS_COINS: int = 10
const PROFILE_KEYS: Array[String] = ["collection", "chests", "cycle_pos", "pity", "rng"]

## با هر ذخیره یکی بالا می‌رود؛ صفحه‌ای که نسخه‌ای در دست دارد از همین می‌فهمد کهنه شده است.
static var writes: int = 0

## مهرهای تازه‌ی آخرین نبرد (Mastery.record)، برای خبرش در صفحه‌ی نتیجه.
static var new_seals: Array[Dictionary] = []



static func content() -> ContentDb:
	return ContentDb.shared()


static func _path(path: String) -> String:
	return path if path != "" else StoryRun.save_path


## ذخیره را می‌خواند و data.player را می‌سازد (پروفایل خالی = پروفایل تازه با بذر زمان).
## پروفایل ناخوانا: نسخه‌ی خراب در «.corrupt» نگه داشته می‌شود، پروفایلِ «.bak» اگر سالم باشد جایگزین می‌شود،
## وگرنه پروفایل تازه؛ هیچ‌وقت پیشرفت بی‌صدا پاک نمی‌شود.
static func load(path: String = "") -> SaveData:
	var p: String = _path(path)
	var data: SaveData = SaveStore.load_from(p)
	if not data.profile.is_empty() and not profile_ok(data.profile):
		_keep_corrupt(p)
		var backup: SaveData = SaveStore.load_file(p + ".bak")
		if backup != null and profile_ok(backup.profile):
			data = backup
	if profile_ok(data.profile):
		data.player = Profile.from_dict(data.profile, content())
	else:
		data.player = Profile.new_profile(int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec(), content())
	return data


## پس از رسیدن ساعت اینترنت: روزهایی که با ساعتِ جلو در آینده ثبت شده‌اند به امروز می‌آیند. true = چیزی عوض و ذخیره شد.
static func fix_future_days(now: int, path: String = "") -> bool:
	if not FileAccess.file_exists(_path(path)):
		return false
	var data: SaveData = PlayerData.load(path)
	var today: int = DayClock.day_of(now)
	var changed: bool = GemSkip.sync_day(data.player, now)
	changed = MonthCard.sync_day(data.player, now) or changed
	changed = SeasonPass.sync_month(data.player, now) or changed
	if data.login_day > today:
		data.login_day = today
		changed = true
	if data.puzzle_day > today:
		data.puzzle_day = today
		changed = true
	if Lenient.int_or(data.missions.get("day"), -1) > today:
		data.missions["day"] = today
		if data.missions.get(MonthPath.KEY) is Dictionary:
			var path_state: Dictionary = data.missions[MonthPath.KEY]
			path_state["month"] = mini(Lenient.int_or(path_state.get("month"), -1), MonthPath.month_of(now))
		var tales: Dictionary = Tales.state(data.missions)
		tales["day"] = mini(int(tales["day"]), today)
		changed = true
	return changed and save(data, path) == OK


## فایل ناخوانا را (یک‌بار، بدون بازنویسی نسخه‌ی قبلی) کنارش نگه می‌دارد.
static func _keep_corrupt(path: String) -> void:
	var keep: String = path + ".corrupt"
	if FileAccess.file_exists(path) and not FileAccess.file_exists(keep):
		DirAccess.copy_absolute(path, keep)


static func save(data: SaveData, path: String = "") -> Error:
	if data.player != null:
		data.profile = data.player.to_dict()
	writes += 1
	return SaveStore.save(data, _path(path))


static func profile_ok(d: Dictionary) -> bool:
	for key: String in PROFILE_KEYS:
		if not d.has(key):
			return false
	return d["collection"] is Dictionary and d["chests"] is Dictionary and d["rng"] is Dictionary \
		and (d["rng"] as Dictionary).get("state") is String and (d["rng"] as Dictionary).get("inc") is String \
		and (d["collection"] as Dictionary).has("cards") and (d["collection"] as Dictionary).has("coins") \
		and (d["chests"] as Dictionary).get("slots") is Array and (d["chests"]["slots"] as Array).size() == ChestSlots.SIZE


## ۱۲ شناسه‌ی متمایز که همه در کلکسیون هستند.
static func deck_valid(deck: Array[String], collection: Collection) -> bool:
	if deck.size() != SaveData.DECK_SIZE:
		return false
	var seen: Dictionary = {}
	for id: String in deck:
		if seen.has(id) or not collection.owns(id) or not content().cards.has(id):
			return false
		seen[id] = true
	return true


## دسته‌ی ذخیره‌شده اگر معتبر باشد، وگرنه دسته‌ی شروع.
static func player_deck(path: String = "") -> Array[String]:
	var data: SaveData = PlayerData.load(path)
	if deck_valid(data.deck, data.player.collection):
		return data.deck.duplicate()
	return BotSim.DECK.duplicate()


## پس از مسابقه: در برد صندوق می‌افتد و ذخیره می‌شود؛ نوع صندوق یا "" (باخت/جای خالی نبود).
static func on_match_end(won: bool, path: String = "") -> String:
	if not won:
		return ""
	var data: SaveData = PlayerData.load(path)
	var chest: String = Profile.on_win(data.player)
	if chest.is_empty():
		data.player.collection.coins += FULL_SLOTS_COINS
	save(data, path)
	return chest


## نتیجه‌ی مسابقه را روی مأموریت‌های روزانه اعمال و ذخیره می‌کند (summary از Missions.summarize).
static func record_missions(summary: Dictionary, path: String = "", now: int = -1) -> void:
	var data: SaveData = PlayerData.load(path)
	var t: int = now if now >= 0 else GameClock.now()
	Missions.ensure(data.missions, t, int(data.player.rng.state))
	var done: int = Tales.done_count(data.missions)
	Missions.record(data.missions, summary, t)
	MonthPath.earn(MonthPath.state(data.missions, data.player, t), bool(summary.get("won", false)), Tales.done_count(data.missions) - done)
	new_seals = Mastery.record(data.missions, bool(summary.get("won", false)), summary.get("cards", []))
	HeroBook.record(HeroBook.state(data.missions), bool(summary.get("won", false)), summary.get("cards", []))
	Tales.earn(data.missions, TaleBook.total())
	if bool(summary.get("won", false)):
		OccasionPath.win(data.missions, t)
	save(data, path)
