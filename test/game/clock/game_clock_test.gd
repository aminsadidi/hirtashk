extends GdUnitTestSuite
## ساعت بازی با جلو و عقب بردن ساعت گوشی تکان نمی‌خورد.

const PATH: String = "user://clock_test.json"
const SAVE: String = "user://clock_test_save.json"
const T: int = 1800000000
const DAY: int = 86400

var device: int
var uptime: int


func before_test() -> void:
	_clean()
	device = T
	uptime = 5000
	GameClock.path = PATH
	GameClock.uptime_source = func() -> int: return uptime
	GameClock.device_source = func() -> int: return device
	GameClock.forget()


func after_test() -> void:
	GameClock.path = GameClock.DEFAULT_PATH
	GameClock.uptime_source = Callable()
	GameClock.device_source = Callable()
	GameClock.forget()
	_clean()


func _clean() -> void:
	for file: String in [PATH, SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## واقعاً seconds ثانیه می‌گذرد.
func _pass(seconds: int) -> void:
	device += seconds
	uptime += seconds


func _restart_game() -> void:
	GameClock.save()
	GameClock.forget()


func test_changing_the_device_clock_does_nothing() -> void:
	GameClock.set_true_time(T)
	device += 30 * DAY
	assert_int(GameClock.now()).is_equal(T)
	_restart_game() # بستن بازی، جلو بردن ساعت و باز کردن دوباره
	device += 30 * DAY
	assert_int(GameClock.now()).is_equal(T)
	assert_bool(GameClock.confirmed).is_true()


func test_time_passes_offline_while_the_game_is_closed() -> void:
	GameClock.set_true_time(T)
	_restart_game()
	_pass(8 * 3600)
	assert_int(GameClock.now()).is_equal(T + 8 * 3600)


func test_reboot_offline_never_gains_time_and_internet_repairs_it() -> void:
	GameClock.set_true_time(T)
	_pass(100)
	_restart_game()
	device += 90 * DAY
	uptime = 10
	assert_int(GameClock.now()).is_equal(T + 100)
	assert_bool(GameClock.confirmed).is_false()
	_pass(60)
	assert_int(GameClock.now()).is_equal(T + 160)
	assert_int(GameClock.set_true_time(T + 5000)).is_equal(4840)
	assert_int(GameClock.now()).is_equal(T + 5000)


func test_first_run_with_a_wrong_clock_is_corrected() -> void:
	device = T + 400 * DAY
	assert_int(GameClock.now()).is_equal(T + 400 * DAY)
	assert_bool(GameClock.confirmed).is_false()
	assert_int(GameClock.set_true_time(T)).is_equal(-400 * DAY)
	assert_int(GameClock.now()).is_equal(T)


func test_broken_answers_and_files_are_ignored() -> void:
	GameClock.set_true_time(T)
	assert_int(GameClock.set_true_time(12)).is_equal(0)
	assert_int(GameClock.now()).is_equal(T)
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[1,2")
	file.close()
	GameClock.forget()
	assert_int(GameClock.now()).is_equal(device)


func test_reads_the_http_date() -> void:
	var sync: GDScript = load("res://src/game/clock/clock_sync.gd")
	assert_int(sync.time_from(PackedStringArray(["Server: x", "date: Tue, 22 Dec 2026 08:27:37 GMT"]))).is_equal(1797928057)
	for bad: String in ["Date: soon", "Date: Tue, 22 Foo 2026 08:27:37 GMT", "Server: x"]:
		assert_int(sync.time_from(PackedStringArray([bad]))).is_equal(0)


## کسی که پیش از این ساعت را جلو برده بود: روزهای ثبت‌شده در آینده به امروز می‌آیند تا جایزه‌ی فردا قفل نماند.
func test_days_saved_in_the_future_come_back_to_today() -> void:
	var today: int = DayClock.day_of(T)
	var data: SaveData = SaveData.new()
	data.player = Profile.new_profile(1, PlayerData.content())
	data.login_day = today + 50
	data.player.skip_day = today + 50
	Missions.ensure(data.missions, T + 50 * DAY, 1)
	PlayerData.save(data, SAVE)
	assert_bool(PlayerData.fix_future_days(T, SAVE)).is_true()
	var fixed: SaveData = PlayerData.load(SAVE)
	assert_int(fixed.login_day).is_equal(today)
	assert_int(fixed.player.skip_day).is_equal(today)
	assert_int(int(fixed.missions["day"])).is_equal(today)
	assert_bool(DailyLogin.can_claim(fixed, T)).is_false()
	assert_bool(DailyLogin.can_claim(fixed, T + DAY)).is_true()
	assert_bool(PlayerData.fix_future_days(T, SAVE)).is_false()
