extends GdUnitTestSuite
## پنجره‌ی جایزه‌ی روزانه در منوی اصلی.

const MENU: String = "res://scenes/menu/main_menu.tscn"
const PATH: String = "user://daily_menu_test.json"
const NOW: int = 20100 * 86400 + 3600 # روزی بی‌مناسبت
const FEAST: int = 20000 * 86400 + 3600 # روزهای مهرگان
const SETTINGS: String = "user://daily_menu_test_settings.cfg"


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp", SETTINGS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _menu(tutorial_done: bool, claimed_today: bool = false) -> GdUnitSceneRunner:
	var d: SaveData = SaveData.new()
	d.player = Profile.new_profile(1, PlayerData.content())
	d.tutorial_done = tutorial_done
	if claimed_today:
		DailyLogin.claim(d, NOW)
	PlayerData.save(d, PATH)
	var menu: Control = auto_free(load(MENU).instantiate())
	var settings: SettingsStore = SettingsStore.new()
	settings.tutorial_offered = true # بار اول مستقیم به آموزش نمی‌رود
	settings.save_to(SETTINGS)
	menu.set("save_path", PATH)
	menu.set("settings_path", SETTINGS)
	menu.set("now", NOW)
	return scene_runner(menu)


func test_dialog_shown_when_claim_available() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	assert_bool((runner.find_child("DailyOverlay") as Control).visible).is_true()
	assert_int((runner.find_child("Days") as Control).get_child_count()).is_equal(6) # روز ۷ ردیف پهن جداست
	assert_object(runner.find_child("GrandPrize")).is_not_null()


func test_dialog_waits_for_the_occasion_poster() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	var menu: HomeMenu = runner.scene()
	assert_bool(menu._light_offer is OccasionPoster).is_false()
	menu.free()
	var feast: HomeMenu = auto_free(load(MENU).instantiate())
	feast.save_path = PATH
	feast.settings_path = SETTINGS
	feast.now = FEAST
	add_child(feast)
	var overlay: Control = feast.get_node("%DailyOverlay")
	assert_bool(overlay.visible).is_false()
	(feast._light_offer as OccasionPoster).close()
	await await_millis(200)
	assert_bool(overlay.visible).is_true()


func test_grand_prize_names_its_chest_and_glows() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	var prize: Control = runner.find_child("GrandPrize")
	var texts: Array[String] = []
	for l: Node in prize.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert_array(texts).contains([RewardArt.title(DailyLogin.CHEST_TYPE)])
	var pack: RewardArt = prize.get_child(0).get_child(1)
	assert_str(pack.type).is_equal(DailyLogin.CHEST_TYPE)
	assert_str(pack.status).is_equal("ready")


func test_dialog_hidden_during_tutorial() -> void:
	var runner: GdUnitSceneRunner = _menu(false)
	assert_bool((runner.find_child("DailyOverlay") as Control).visible).is_false()


func test_dialog_hidden_after_today_claimed() -> void:
	var runner: GdUnitSceneRunner = _menu(true, true)
	assert_bool((runner.find_child("DailyOverlay") as Control).visible).is_false()


func test_claim_adds_coins_shows_result_and_closes() -> void:
	var coins_before: int = PlayerData.load(PATH).player.collection.coins
	var runner: GdUnitSceneRunner = _menu(true)
	var button: Button = runner.find_child("ClaimButton")
	button.pressed.emit()
	var result: Label = runner.find_child("Result")
	assert_bool(result.visible).is_true()
	assert_str(result.text).is_equal(tr("DAILY_GOT_COINS_FMT") % Fa.digits(10))
	var saved: SaveData = PlayerData.load(PATH)
	assert_int(saved.player.collection.coins).is_equal(coins_before + 10)
	assert_int(saved.login_streak).is_equal(1)
	button.pressed.emit()
	assert_bool((runner.find_child("DailyOverlay") as Control).visible).is_false()
	assert_int(PlayerData.load(PATH).player.collection.coins).is_equal(coins_before + 10)


func test_claimed_days_carry_a_stamp() -> void:
	var claimed: PanelContainer = auto_free(RewardTile.make("x", "y", "", "claimed"))
	var later: PanelContainer = auto_free(RewardTile.make("x", "y", "", "later"))
	assert_object(claimed.find_child("Stamp", true, false)).is_not_null()
	assert_object(later.find_child("Stamp", true, false)).is_null()
	# یک نشانه کافی است: عنوان روز تیک دوم نمی‌گیرد.
	var titles: Array = claimed.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_bool(titles.any(func(t: String) -> bool: return t.contains("✓"))).is_false()


## چیزی که هنگام باز بودن پنجره ذخیره شده (خریدِ بازیابی‌شده) با گرفتن جایزه پاک نمی‌شود.
func test_claim_keeps_what_was_saved_meanwhile() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	var d: SaveData = PlayerData.load(PATH)
	d.player.gems = 100
	PlayerData.save(d, PATH)
	(runner.find_child("ClaimButton") as Button).pressed.emit()
	assert_int(PlayerData.load(PATH).player.gems).is_equal(100)
	assert_int(PlayerData.load(PATH).login_day).is_equal(DayClock.day_of(NOW))


## بازی شب تا صبح روی خانه باز مانده: جایزه و مأموریت‌های روز تازه خودشان می‌آیند.
func test_a_new_day_offers_a_new_gift_without_leaving_home() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	var menu: Node = runner.scene()
	var overlay: Control = runner.find_child("DailyOverlay")
	var button: Button = runner.find_child("ClaimButton")
	button.pressed.emit()
	button.pressed.emit()
	assert_bool(overlay.visible).is_false()
	menu.call("_tick")
	assert_bool(overlay.visible).is_false()
	menu.set("now", NOW + 86400)
	menu.call("_tick")
	assert_bool(overlay.visible).is_true()
	assert_int((runner.find_child("Days") as Control).get_child_count()).is_equal(6)
	button.pressed.emit()
	assert_int(PlayerData.load(PATH).login_streak).is_equal(2)
	button.pressed.emit()
	assert_bool(overlay.visible).is_false()
	menu.call("_tick")
	assert_bool(overlay.visible).is_false()


## پنجره‌ای که بازیکن بسته، همان روز دوباره جلویش نمی‌آید.
func test_a_dismissed_gift_does_not_come_back_the_same_day() -> void:
	var runner: GdUnitSceneRunner = _menu(true)
	var overlay: Control = runner.find_child("DailyOverlay")
	overlay.hide()
	runner.scene().call("_on_clock_synced")
	runner.scene().call("_tick")
	assert_bool(overlay.visible).is_false()
