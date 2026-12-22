extends GdUnitTestSuite
## جایزه‌ی ورود روزانه: پشت سر هم، روز جاافتاده، دوبار در روز، صندوق روز هفتم، ساعت عقب‌رفته و ذخیره.

const DAY0: int = 20000
const PATH: String = "user://daily_login_test.json"


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _data() -> SaveData:
	var d: SaveData = SaveData.new()
	d.player = Profile.new_profile(1, PlayerData.content())
	return d


func _t(day: int, secs: int = 3600) -> int:
	return day * DayClock.DAY_SECONDS - DayClock.TEHRAN_OFFSET + secs # «ساعت secs» روز day به وقت تهران


func test_first_claim_is_day_one() -> void:
	var d: SaveData = _data()
	var coins: int = d.player.collection.coins
	var r: Dictionary = DailyLogin.claim(d, _t(DAY0))
	assert_int(r["day"]).is_equal(1)
	assert_int(r["coins"]).is_equal(10)
	assert_int(d.player.collection.coins).is_equal(coins + 10)
	assert_int(d.login_day).is_equal(DAY0)
	assert_int(d.login_streak).is_equal(1)


func test_streak_continues_on_consecutive_days() -> void:
	var d: SaveData = _data()
	var expected: Array[int] = [10, 15, 20, 25, 30, 40]
	for i: int in 6:
		var r: Dictionary = DailyLogin.claim(d, _t(DAY0 + i, 86399))
		assert_int(r["day"]).is_equal(i + 1)
		assert_int(r["coins"]).is_equal(expected[i])


func test_missed_day_resets_to_day_one() -> void:
	var d: SaveData = _data()
	DailyLogin.claim(d, _t(DAY0))
	DailyLogin.claim(d, _t(DAY0 + 1))
	var r: Dictionary = DailyLogin.claim(d, _t(DAY0 + 3))
	assert_int(r["day"]).is_equal(1)
	assert_int(r["coins"]).is_equal(10)
	assert_int(d.login_streak).is_equal(1)


func test_second_claim_same_day_refused() -> void:
	var d: SaveData = _data()
	DailyLogin.claim(d, _t(DAY0, 10))
	var coins: int = d.player.collection.coins
	assert_bool(DailyLogin.can_claim(d, _t(DAY0, 86399))).is_false()
	assert_dict(DailyLogin.claim(d, _t(DAY0, 86399))).is_empty()
	assert_int(d.player.collection.coins).is_equal(coins)
	assert_int(d.login_streak).is_equal(1)


func test_day_seven_gives_chest_and_cycle_restarts() -> void:
	var d: SaveData = _data()
	for i: int in 6:
		DailyLogin.claim(d, _t(DAY0 + i))
	var coins: int = d.player.collection.coins
	var r: Dictionary = DailyLogin.claim(d, _t(DAY0 + 6))
	assert_int(r["day"]).is_equal(7)
	assert_str(r["chest"]).is_equal(DailyLogin.CHEST_TYPE)
	assert_int(r["coins"]).is_equal(0)
	assert_int(d.player.collection.coins).is_equal(coins)
	assert_bool(d.player.chests.slots.has(null)).is_true()
	assert_int(d.player.chests.slots.count(null)).is_equal(ChestSlots.SIZE - 1)
	var r8: Dictionary = DailyLogin.claim(d, _t(DAY0 + 7))
	assert_int(r8["day"]).is_equal(1)
	assert_int(r8["coins"]).is_equal(10)


func test_full_chest_slots_give_coins_instead() -> void:
	var d: SaveData = _data()
	while d.player.chests.add("pack_s"):
		pass
	d.login_day = DAY0
	d.login_streak = 6
	var coins: int = d.player.collection.coins
	var r: Dictionary = DailyLogin.claim(d, _t(DAY0 + 1))
	assert_int(r["day"]).is_equal(7)
	assert_str(r["chest"]).is_empty()
	assert_bool(r["chest_full"]).is_true()
	assert_int(r["coins"]).is_equal(60)
	assert_int(d.player.collection.coins).is_equal(coins + 60)


func test_clock_rollback_blocks_claim_without_reset() -> void:
	var d: SaveData = _data()
	DailyLogin.claim(d, _t(DAY0))
	DailyLogin.claim(d, _t(DAY0 + 1))
	assert_bool(DailyLogin.can_claim(d, _t(DAY0 - 5))).is_false()
	assert_dict(DailyLogin.claim(d, _t(DAY0 - 5))).is_empty()
	assert_int(d.login_day).is_equal(DAY0 + 1)
	assert_int(d.login_streak).is_equal(2)
	assert_dict(DailyLogin.claim(d, _t(DAY0 + 1, 80000))).is_empty()
	assert_int(DailyLogin.claim(d, _t(DAY0 + 2))["day"]).is_equal(3)


func test_save_round_trip() -> void:
	var d: SaveData = _data()
	DailyLogin.claim(d, _t(DAY0))
	DailyLogin.claim(d, _t(DAY0 + 1))
	PlayerData.save(d, PATH)
	var back: SaveData = PlayerData.load(PATH)
	assert_int(back.login_day).is_equal(DAY0 + 1)
	assert_int(back.login_streak).is_equal(2)
	assert_int(back.player.collection.coins).is_equal(d.player.collection.coins)


func test_old_save_migrates_with_defaults() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"version": 2, "story_khan": 3, "wins": 4}')
	f.close()
	var s: SaveData = SaveStore.load_from(PATH)
	assert_int(s.story_khan).is_equal(3)
	assert_int(s.login_day).is_equal(-1)
	assert_int(s.login_streak).is_equal(0)
	assert_bool(DailyLogin.can_claim(s, _t(DAY0))).is_true()


func test_corrupt_login_fields_are_sanitised() -> void:
	var s: SaveData = SaveData.from_dict({"version": 3, "login_day": "x", "login_streak": 99})
	assert_int(s.login_day).is_equal(-1)
	assert_int(s.login_streak).is_equal(7)
