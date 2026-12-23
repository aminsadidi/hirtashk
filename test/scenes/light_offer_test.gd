extends GdUnitTestSuite
## سنجش روانی نبرد و پیشنهاد یک‌باره‌ی «جلوه‌های سبک».

const MENU: String = "res://scenes/menu/main_menu.tscn"
const SAVE: String = "user://light_offer_test.json"
const SETTINGS: String = "user://light_offer_test.cfg"


func after_test() -> void:
	FrameWatch.slow_seen = false
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", SETTINGS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _feed(usec: int, count: int) -> void:
	var watch: FrameWatch = auto_free(FrameWatch.new())
	for i: int in count:
		watch.add_frame(usec)


func test_only_a_really_slow_battle_counts() -> void:
	_feed(16_000, 600)
	assert_bool(FrameWatch.slow_seen).is_false()
	_feed(50_000, 300) # نبرد کوتاه: هنوز معلوم نیست
	assert_bool(FrameWatch.slow_seen).is_false()
	_feed(900_000, 900) # بازی در پس‌زمینه بود
	assert_bool(FrameWatch.slow_seen).is_false()
	_feed(50_000, 600)
	assert_bool(FrameWatch.slow_seen).is_true()


func _menu() -> HomeMenu:
	var settings: SettingsStore = SettingsStore.load_from(SETTINGS)
	settings.tutorial_offered = true
	settings.save_to(SETTINGS)
	var menu: HomeMenu = auto_free(load(MENU).instantiate())
	menu.save_path = SAVE
	menu.settings_path = SETTINGS
	menu.now = 20000 * 86400
	menu.on_open = func(_path: String) -> void: pass
	scene_runner(menu)
	return menu


func test_offer_comes_once_and_changes_nothing_by_itself() -> void:
	assert_object(_menu().find_child("LightOffer", true, false)).is_null()
	FrameWatch.slow_seen = true
	var offer: LightOffer = _menu().find_child("LightOffer", true, false)
	assert_object(offer).is_not_null()
	assert_bool(SettingsStore.load_from(SETTINGS).light_effects).is_false()
	offer.no.pressed.emit()
	await await_idle_frame()
	assert_bool(SettingsStore.load_from(SETTINGS).light_effects).is_false()
	assert_object(_menu().find_child("LightOffer", true, false)).is_null()


func test_yes_turns_light_effects_on() -> void:
	FrameWatch.slow_seen = true
	var offer: LightOffer = _menu().find_child("LightOffer", true, false)
	offer.yes.pressed.emit()
	assert_bool(SettingsStore.load_from(SETTINGS).light_effects).is_true()


func test_back_button_closes_the_offer_not_the_game() -> void:
	var data: SaveData = SaveData.new()
	data.player = Profile.new_profile(1, PlayerData.content())
	data.tutorial_done = true
	PlayerData.save(data, SAVE)
	FrameWatch.slow_seen = true
	var menu: HomeMenu = _menu()
	menu.handle_back()
	await await_idle_frame()
	assert_object(menu.find_child("LightOffer", true, false)).is_null()
	assert_bool((menu.get("_quit_popup") as Control).visible).is_false()
	assert_bool((menu.get("_daily_overlay") as Control).visible).is_true() # جایزه‌ی روزانه پس از آن می‌آید
