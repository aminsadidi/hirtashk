extends GdUnitTestSuite
## صفحه‌ی راه هفت‌خوان: گرفتن جایزه با لمس کاشی و ذخیره شدنش.

const SAVE: String = "user://path_screen_test_save.json"
const NOW: int = 20809 * 86400


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _screen(points: int) -> PathScreen:
	var data: SaveData = PlayerData.load(SAVE)
	MonthPath.state(data.missions, data.player, NOW)["points"] = points
	PlayerData.save(data, SAVE)
	var screen: PathScreen = auto_free(load(PathScreen.PATH).instantiate())
	screen.save_path = SAVE
	screen.now = NOW
	add_child(screen)
	return screen


func test_every_step_has_a_tile_and_a_painting() -> void:
	var screen: PathScreen = _screen(0)
	assert_int(screen.tiles.size()).is_equal(MonthPath.REWARDS.size())
	assert_int(PathScreen.PLACES.size() * MonthPath.PER_KHAN).is_equal(MonthPath.REWARDS.size())
	for place: String in PathScreen.PLACES:
		assert_bool(ResourceLoader.exists("%slocations/%s.jpg" % [TaleReader.ART_DIR, place])).is_true()


func test_tapping_a_ready_tile_gives_the_reward_once() -> void:
	var screen: PathScreen = _screen(MonthPath.STEP)
	var before: int = PlayerData.load(SAVE).player.collection.coins
	(screen.tiles[0].find_child("Take", false, false) as Button).pressed.emit()
	assert_object(screen.tiles[0].find_child("Take", false, false)).is_null()
	screen.take(0)
	var data: SaveData = PlayerData.load(SAVE)
	assert_int(data.player.collection.coins - before).is_equal(int(MonthPath.REWARDS[0]["coins"]))
	assert_array(data.missions["path"]["claimed"]).is_equal([0.0])


func test_a_match_gives_points() -> void:
	PlayerData.record_missions({"won": true}, SAVE, NOW)
	PlayerData.record_missions({"won": false}, SAVE, NOW)
	assert_int(int(PlayerData.load(SAVE).missions["path"]["points"])).is_equal(MonthPath.WIN + MonthPath.LOSS)


func test_a_pouch_with_full_slots_pays_and_says_how_much() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	while data.player.chests.add("pack_s"):
		pass
	PlayerData.save(data, SAVE)
	var screen: PathScreen = _screen(MonthPath.STEP * 6)
	var before: Profile = PlayerData.load(SAVE).player
	(screen.tiles[4].find_child("Take", false, false) as Button).pressed.emit()
	var after: Profile = PlayerData.load(SAVE).player
	assert_bool(after.collection.coins > before.collection.coins or after.gems > before.gems).is_true()
	assert_object(screen.tiles[4].find_child("Take", false, false)).is_null()
	# بسته‌ی کارت جا می‌خواهد: می‌ماند و دلیلش گفته می‌شود
	(screen.tiles[5].find_child("Take", false, false) as Button).pressed.emit()
	assert_object(screen.tiles[5].find_child("Take", false, false)).is_not_null()
	assert_str((screen.get("_status") as Label).text).is_equal("جای جایزه‌ها پر است؛ اول یکی را باز کن")
