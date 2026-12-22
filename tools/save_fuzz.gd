extends SceneTree
## فایل ذخیره‌ی پر را تصادفی خراب می‌کند (مقدار اشتباه، کلید گم‌شده، فایل نصفه) و همه‌ی منطق پیشرفت را رویش اجرا می‌کند.
## هیچ خرابی نباید خطای اسکریپت بدهد و بازیکن همیشه باید بتواند ذخیره کند.
## XDG_DATA_HOME=/tmp/s godot --headless --path . -s res://tools/save_fuzz.gd -- FIRST_SEED SECONDS

const PATH: String = "user://fuzz_save.json"
const DAY: int = 86400
const NOW: int = 20809 * DAY + 40000

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var good: String = _rich_save()
	var until: int = Time.get_ticks_msec() + int(args[1]) * 1000
	var n: int = 0
	while Time.get_ticks_msec() < until and _bad < 10:
		_rng.seed = int(args[0]) + n
		_round(good, int(args[0]) + n)
		n += 1
	print("SAVEFUZZ from %s files %d bad %d" % [args[0], n, _bad])
	quit(1 if _bad > 0 else 0)


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)


func _write(text: String) -> void:
	_clean()
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _rich_save() -> String:
	_clean()
	for i: int in 8:
		PlayerData.on_match_end(true, PATH)
		PlayerData.record_missions({"won": true, "rajaz_used": true, "kings_in_one_location": 3, "max_location_power_won": 12, "cards": ["rostam", "arash"],
			"cards_played_by_era": {"myth": 5, "kings": 4, "modern": 5}}, PATH, NOW - i * 3600)
	var d: SaveData = PlayerData.load(PATH)
	d.story_khan = 9
	d.tutorial_done = true
	MonthCard.add(d.player, NOW)
	DailyLogin.claim(d, NOW - DAY)
	d.player.chests.start_unlock(0, NOW - 600)
	GemSkip.sync_day(d.player, NOW)
	PlayerData.save(d, PATH)
	return FileAccess.get_file_as_string(PATH)


func _round(good: String, id: int) -> void:
	var text: String = good
	if _rng.randf() < 0.15:
		text = good.left(_rng.randi_range(0, good.length()))
	else:
		var d: Variant = JSON.parse_string(good)
		for i: int in _rng.randi_range(1, 4):
			_break(d)
		text = JSON.stringify(d)
	_write(text)
	print_verbose("seed %d" % id)
	_use(id, text)


func _junk() -> Variant:
	return [null, -1, 0, 99999999999, 1.5, -0.25, "", "x", "7", true, [], {}, [null], {"id": 3}][_rng.randi_range(0, 13)]


## یک گره‌ی تصادفی درخت را عوض یا پاک می‌کند.
func _break(node: Variant) -> void:
	while true:
		var keys: Array = (node as Dictionary).keys() if node is Dictionary else range((node as Array).size())
		if keys.is_empty():
			return
		var key: Variant = keys[_rng.randi_range(0, keys.size() - 1)]
		var child: Variant = node[key]
		if (child is Dictionary or child is Array) and _rng.randf() < 0.85:
			node = child
			continue
		if node is Dictionary and _rng.randf() < 0.25:
			(node as Dictionary).erase(key)
		elif node is Array and _rng.randf() < 0.25:
			(node as Array).remove_at(key)
		else:
			node[key] = _junk()
		return


func _use(id: int, text: String) -> void:
	PlayerData.fix_future_days(NOW, PATH)
	PlayerData.on_match_end(true, PATH)
	PlayerData.record_missions({"won": true, "cards_played_by_era": {"myth": 5}}, PATH, NOW)
	var d: SaveData = PlayerData.load(PATH)
	Missions.ensure(d.missions, NOW, 5)
	for i: int in Missions.COUNT:
		Missions.claim(d.missions, i, d.player.collection)
	Tales.earn(d.missions, TaleBook.total())
	Tales.buy_next(d.missions, d.player, TaleBook.total())
	Tales.mark_read(d.missions, 0)
	var walk: Dictionary = MonthPath.state(d.missions, d.player, NOW)
	for step: int in MonthPath.REWARDS.size():
		MonthPath.claim(walk, step, d.player)
	MonthCard.claim(d.player, NOW)
	League.pay({"last_season": {"season": "1405-09", "league": "gold"}}, d.missions, d.player)
	for hero: String in BookScreen.heroes():
		HeroBook.claim(HeroBook.state(d.missions), hero, d.player)
	for sky: String in Skies.ALL:
		Skies.pick(d.player, d.story_khan, sky)
	SkyLook.apply(ShaderMaterial.new(), Skies.current(d.player, d.story_khan))
	DailyLogin.claim(d, NOW)
	for slot: int in ChestSlots.SIZE:
		d.player.chests.start_unlock(slot, NOW)
		GemSkip.apply(d.player, slot, NOW)
		Profile.open_ready(d.player, slot, NOW + 2 * DAY)
	for card: String in d.player.collection.cards:
		d.player.collection.level_up(card)
	if PlayerData.save(d, PATH) != OK and not SaveStore.is_newer_version(PATH):
		_fail(id, "cannot save", text)
	var again: SaveData = PlayerData.load(PATH)
	if not SaveStore.is_newer_version(PATH):
		if JSON.stringify(again.player.to_dict()) != JSON.stringify(d.player.to_dict()):
			_fail(id, "profile changes on reload", text)
		if again.player.gems < 0 or again.player.collection.coins < 0:
			_fail(id, "negative money", text)
	if PlayerData.player_deck(PATH).size() != SaveData.DECK_SIZE:
		_fail(id, "bad deck", text)


func _fail(id: int, what: String, text: String) -> void:
	_bad += 1
	print("BAD seed %d: %s" % [id, what])
	print(text.left(200))
