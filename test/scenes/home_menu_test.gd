extends GdUnitTestSuite
## منوی اصلی بازطراحی‌شده: صفحه‌های کشیدنی، حالت بازی، صندوق در جا، آموزش بار اول و پنجره‌ی منو.

const MENU: String = "res://scenes/menu/main_menu.tscn"
const SAVE: String = "user://home_menu_test.json"
const SETTINGS: String = "user://home_menu_test_settings.cfg"
const ACCOUNT: String = "user://home_menu_test_account.json"
const NOW: int = 20000 * 86400 + 5 * 3600

var _opened: Array[String] = []


func after_test() -> void:
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", SETTINGS, ACCOUNT]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_opened.clear()


func _save_with_chests(ready: bool = true) -> void:
	var d: SaveData = SaveData.new()
	d.player = Profile.new_profile(7, PlayerData.content())
	d.tutorial_done = true
	d.login_day = Missions.day_of(NOW) # جایزه‌ی روزانه گرفته شده
	d.login_streak = 1
	d.player.chests.slots[0] = {"type": "pack_m", "state": "unlocking", "ready_at": NOW - 5 if ready else NOW + 600}
	d.player.chests.slots[1] = {"type": "pouch_s", "state": "locked", "ready_at": 0}
	PlayerData.save(d, SAVE)


func _home(offered: bool = true, with_save: bool = true) -> HomeMenu:
	if with_save:
		_save_with_chests()
	var settings: SettingsStore = SettingsStore.load_from(SETTINGS)
	settings.tutorial_offered = offered
	settings.save_to(SETTINGS)
	var menu: HomeMenu = auto_free(load(MENU).instantiate())
	menu.save_path = SAVE
	menu.settings_path = SETTINGS
	menu.account_path = ACCOUNT
	menu.now = NOW
	menu.on_open = func(path: String) -> void: _opened.append(path)
	return menu


func test_home_is_default_page_and_pages_switch() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	assert_int(menu.page).is_equal(HomeMenu.Page.HOME)
	menu.go_to_page(HomeMenu.Page.SHOP, false)
	assert_int(menu.page).is_equal(HomeMenu.Page.SHOP)
	assert_object(runner.find_child("ShopScreen", true, false)).is_not_null()
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	assert_object(menu.page_content(HomeMenu.Page.CARDS)).is_not_null()
	assert_object(runner.find_child("CollectionScreen", true, false)).is_not_null()
	menu.go_to_page(HomeMenu.Page.HOME, false)
	assert_int(menu.page).is_equal(HomeMenu.Page.HOME)


func test_tab_buttons_switch_pages() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("ShopTab") as Button).pressed.emit()
	assert_int(menu.page).is_equal(HomeMenu.Page.SHOP)
	(runner.find_child("CardsTab") as Button).pressed.emit()
	assert_int(menu.page).is_equal(HomeMenu.Page.CARDS)
	(runner.find_child("HomeTab") as Button).pressed.emit()
	assert_int(menu.page).is_equal(HomeMenu.Page.HOME)


func test_shop_is_on_the_right_and_cards_on_the_left() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	await runner.simulate_frames(3)
	var cards: float = (runner.find_child("CardsPage") as Control).position.x
	var home: float = (runner.find_child("HomePage") as Control).position.x
	var shop: float = (runner.find_child("ShopPage") as Control).position.x
	assert_bool(cards < home and home < shop).is_true()
	var tabs: Node = runner.find_child("Tabs")
	assert_str(tabs.get_child(0).name).is_equal("CardsTab")
	assert_str(tabs.get_child(2).name).is_equal("ShopTab")


func test_embedded_pages_hide_back_and_ignore_back_requests() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var shop: Control = menu.page_content(HomeMenu.Page.SHOP)
	assert_bool(shop.get("embedded")).is_true()
	assert_bool((runner.find_child("BackButton", true, false) as Control).visible).is_false()
	shop.call("go_back") # باید بی‌اثر باشد، نه بازگشت به منو
	assert_array(_opened).is_empty()
	assert_bool(shop.is_inside_tree()).is_true()


func test_mode_selector_persists() -> void:
	var menu: HomeMenu = _home()
	scene_runner(menu)
	assert_str(menu.mode).is_equal("story") # پیش‌فرض بازیکن تازه
	menu.set_mode("offline")
	assert_str(SettingsStore.load_from(SETTINGS).play_mode).is_equal("offline")
	var again: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(again)
	assert_str(again.mode).is_equal("offline")
	assert_str((runner.find_child("BattleButton") as Button).text).is_equal("HOME_BATTLE_OFFLINE")
	assert_bool((runner.find_child("ModeOffline") as Button).button_pressed).is_true()


func test_battle_button_follows_mode() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var battle: Button = runner.find_child("BattleButton")
	battle.pressed.emit()
	assert_str(_opened[-1]).is_equal(HomeMenu.STORY_SCENE)
	menu.set_mode("offline")
	battle.pressed.emit()
	assert_str(_opened[-1]).is_equal(HomeMenu.BOARD_SCENE)
	# بدون سرور: آنلاین انتخاب نمی‌شود و پیام می‌دهد
	(runner.find_child("ModeOnline") as Button).pressed.emit()
	assert_str(menu.mode).is_equal("offline")


func test_unavailable_online_mode_in_save_falls_back() -> void:
	var s: SettingsStore = SettingsStore.new()
	s.play_mode = "online"
	s.save_to(SETTINGS)
	var menu: HomeMenu = _home()
	scene_runner(menu)
	assert_str(menu.mode).is_equal("offline")


func test_ready_chest_opens_in_place_and_shows_rewards() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var coins_before: int = PlayerData.load(SAVE).player.collection.coins
	(runner.find_child("Chest0") as Button).pressed.emit()
	var popup: Control = runner.find_child("ChestPopup")
	assert_bool(popup.visible).is_true()
	assert_array(_opened).is_empty() # صفحه عوض نشده
	(menu.get("_chest_popup") as RewardPopup).skip() # لمس هنگام نمایش، به نتیجه می‌پرد
	assert_str((runner.find_child("RewardCoins") as Label).text).contains(Fa.digits(menu.last_rewards["coins"]))
	assert_int((runner.find_child("RewardCards") as Control).get_child_count()).is_equal((menu.last_rewards["cards"] as Array).size())
	assert_bool((runner.find_child("RewardClose") as Button).visible).is_true()
	var after: SaveData = PlayerData.load(SAVE)
	assert_int(after.player.collection.coins).is_equal(coins_before + int(menu.last_rewards["coins"]))
	assert_str(after.player.chests.status(0, NOW)).is_equal("empty")
	(runner.find_child("RewardClose") as Button).pressed.emit()
	assert_bool(popup.visible).is_false()


func test_locked_chest_starts_unlocking_and_busy_is_explained() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("Chest1") as Button).pressed.emit()
	# صندوق ۰ آماده است و در حال باز شدن نیست، پس شروع می‌شود
	assert_str(PlayerData.load(SAVE).player.chests.status(1, NOW)).is_equal("unlocking")
	assert_bool((runner.find_child("ChestPopup") as Control).visible).is_false()


func test_empty_slot_tap_gives_feedback_without_popup() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("Chest3") as Button).pressed.emit()
	assert_bool((runner.find_child("ChestPopup") as Control).visible).is_false()


func test_ready_chest_has_red_dot_and_home_tab_badge() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	assert_bool((menu.chest_strip.tiles[0]["dot"] as Control).visible).is_true()
	assert_bool((menu.chest_strip.tiles[1]["dot"] as Control).visible).is_false()
	assert_bool((runner.find_child("HomeTab").get_node("Dot") as Control).visible).is_true()


func test_first_start_flag() -> void:
	var fresh: SettingsStore = SettingsStore.new()
	assert_bool(HomeMenu.first_start(fresh, false)).is_true()
	assert_bool(HomeMenu.first_start(fresh, true)).is_false() # آموزش دیده یا رد شده
	fresh.tutorial_offered = true
	assert_bool(HomeMenu.first_start(fresh, false)).is_false()
	# پایدار می‌ماند
	fresh.save_to(SETTINGS)
	assert_bool(SettingsStore.load_from(SETTINGS).tutorial_offered).is_true()


func test_first_start_opens_prologue_once_and_skips_daily() -> void:
	var d: SaveData = SaveData.new()
	d.player = Profile.new_profile(3, PlayerData.content())
	PlayerData.save(d, SAVE)
	var menu: HomeMenu = _home(false, false)
	var runner: GdUnitSceneRunner = scene_runner(menu)
	await await_idle_frame()
	await await_idle_frame()
	assert_array(_opened).is_equal([HomeMenu.PROLOGUE_SCENE])
	assert_bool(SettingsStore.load_from(SETTINGS).tutorial_offered).is_true()
	assert_bool((runner.find_child("DailyOverlay") as Control).visible).is_false()
	# شروع دوباره‌ی برنامه (حتی اگر آموزش رد نشده باشد): دیگر خودکار باز نمی‌شود
	_opened.clear()
	var again: HomeMenu = _home(true, false)
	scene_runner(again)
	await await_idle_frame()
	assert_array(_opened).is_empty()


func test_cards_page_has_no_extra_buttons_and_replay_lives_in_settings() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	menu.page_content(HomeMenu.Page.CARDS)
	assert_object(runner.find_child("BookButton", true, false)).is_null()
	assert_object(runner.find_child("TutorialButton", true, false)).is_null()
	var settings: Control = auto_free(load(HomeMenu.SETTINGS_SCENE).instantiate())
	add_child(settings)
	assert_object(settings.find_child("TutorialButton", true, false)).is_not_null()


func test_hero_card_of_a_player_with_an_upgraded_card_has_its_name() -> void:
	var d: SaveData = PlayerData.load(SAVE)
	d.player.collection.cards["rostam"]["level"] = 2
	PlayerData.save(d, SAVE)
	var menu: HomeMenu = _home(true, false)
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var hero: BoardCard = runner.find_child("HeroCard", true, false)
	assert_str(hero._name_label.text).is_equal("رستم")


func test_menu_panel_reaches_every_destination() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("MenuButton") as Button).pressed.emit()
	assert_bool((runner.find_child("MenuPopup") as Control).visible).is_true()
	var expected: Dictionary = {
		"MenuSettings": HomeMenu.SETTINGS_SCENE, "MenuAccount": HomeMenu.ACCOUNT_SCENE,
		"MenuLeaderboard": HomeMenu.LEADERBOARD_SCENE, "MenuChests": HomeMenu.CHESTS_SCENE,
		"MenuContact": HomeMenu.CONTACT_SCENE, "MenuAbout": HomeMenu.ABOUT_SCENE,
		"MenuTales": TalesScreen.PATH, "MenuPath": PathScreen.PATH, "MenuBook": BookScreen.PATH, "MenuFriends": FriendsScreen.PATH, "MenuHall": HallScreen.PATH}
	for button_name: String in expected:
		_opened.clear()
		(runner.find_child(button_name) as Button).pressed.emit()
		assert_array(_opened).is_equal([expected[button_name]])
		assert_bool(ResourceLoader.exists(expected[button_name])).is_true()
	# بازیابی خریدها: به فروشگاه می‌رود و منو بسته می‌شود
	(runner.find_child("MenuButton") as Button).pressed.emit()
	(runner.find_child("MenuRestore") as Button).pressed.emit()
	assert_int(menu.page).is_equal(HomeMenu.Page.SHOP)
	assert_bool((runner.find_child("MenuPopup") as Control).visible).is_false()
	# خروج: تأیید می‌خواهد
	(runner.find_child("MenuButton") as Button).pressed.emit()
	(runner.find_child("MenuQuit") as Button).pressed.emit()
	assert_bool((runner.find_child("QuitPopup") as Control).visible).is_true()
	(runner.find_child("QuitNo") as Button).pressed.emit()
	assert_bool((runner.find_child("QuitPopup") as Control).visible).is_false()


func test_menu_tiles_show_their_pictures_and_what_is_new() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	menu.save.missions["tales"] = {"open": 0, "day": 1, "read": 0}
	(runner.find_child("MenuButton") as Button).pressed.emit()
	for i: int in 120:
		await await_idle_frame()
	for id: String in ["MenuTales", "MenuFriends", "MenuHall", "MenuPath", "MenuBook", "MenuLeaderboard", "MenuChests"]:
		var tile: MenuTile = runner.find_child(id)
		assert_bool(ResourceLoader.exists(tile.art_path)).is_true()
		assert_object((tile.get("_art") as TextureRect).texture).is_not_null()
	var tales: MenuTile = runner.find_child("MenuTales")
	assert_bool((tales.get_node("Dot") as Control).visible).is_true() # شب اول خوانده نشده
	assert_str(tales.status.text).is_equal(menu.tr("TALES_READY_SHORT"))
	assert_bool((runner.find_child("MenuPath").get_node("Dot") as Control).visible).is_false()


func test_android_back_closes_overlay_then_home_then_asks_to_quit() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("MenuButton") as Button).pressed.emit()
	menu.handle_back()
	assert_bool((runner.find_child("MenuPopup") as Control).visible).is_false()
	menu.go_to_page(HomeMenu.Page.SHOP, false)
	menu.handle_back()
	assert_int(menu.page).is_equal(HomeMenu.Page.HOME)
	menu.handle_back()
	assert_bool((runner.find_child("QuitPopup") as Control).visible).is_true()
	menu.handle_back()
	assert_bool((runner.find_child("QuitPopup") as Control).visible).is_false()


func test_missions_entry_opens_popup_with_progress_badge() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	assert_str((runner.find_child("MissionsBadge") as Label).text).is_equal("۰/۳")
	(runner.find_child("MissionsButton") as Button).pressed.emit()
	assert_bool((runner.find_child("MissionsPopup") as Control).visible).is_true()
	assert_object(runner.find_child("MissionsScreen", true, false)).is_not_null()
	menu.handle_back()
	assert_bool((runner.find_child("MissionsPopup") as Control).visible).is_false()


func test_event_panel_is_disabled_without_an_event() -> void:
	assert_str(HomeInfoRow.event_place(NOW, ContentDb.new())).is_empty()
	var db: ContentDb = PlayerData.content()
	assert_str(HomeInfoRow.event_place(NOW, db)).is_not_empty()


func test_rating_pill_only_with_account_profile() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	assert_bool((runner.find_child("RatingPill") as Control).visible).is_false()
	var account: AccountStore = AccountStore.new()
	account.path = ACCOUNT
	account.profile = {"name": "x", "rating": 1200, "wins": 1, "losses": 0, "draws": 0}
	var file: FileAccess = FileAccess.open(ACCOUNT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"profile": account.profile}))
	file.close()
	var other: HomeMenu = _home()
	var other_runner: GdUnitSceneRunner = scene_runner(other)
	assert_bool((other_runner.find_child("RatingPill") as Control).visible).is_true()
	assert_str((other_runner.find_child("RatingLabel") as Label).text).contains("۱۲۰۰")


func test_embedded_pages_hide_titles_and_coin_labels_but_standalone_keeps_them() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var cards: Control = menu.page_content(HomeMenu.Page.CARDS)
	var shop: Control = menu.page_content(HomeMenu.Page.SHOP)
	for screen: Control in [cards, shop]:
		assert_bool((screen.find_child("Title", true, false) as Control).is_visible_in_tree()).is_false()
	assert_bool((cards.find_child("Coins", true, false) as Control).is_visible_in_tree()).is_false()
	assert_bool((cards.find_child("Age", true, false) as Control).is_visible_in_tree()).is_false()
	assert_bool((shop.find_child("CoinsLabel", true, false) as Control).is_visible_in_tree()).is_false()
	var alone: Control = auto_free(load(HomeMenu.COLLECTION_SCENE).instantiate())
	alone.set("save_path", SAVE)
	var alone_runner: GdUnitSceneRunner = scene_runner(alone)
	assert_bool((alone_runner.find_child("Title") as Control).is_visible_in_tree()).is_true()
	assert_object(runner).is_not_null()


func test_vertical_drag_scrolls_the_grid_and_horizontal_drag_switches_pages() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	await runner.simulate_frames(3)
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	await runner.simulate_frames(3)
	var host: Control = runner.find_child("PageHost")
	var scroll: ScrollContainer = menu.page_content(HomeMenu.Page.CARDS).find_child("Scroll", true, false)
	var start: Vector2 = scroll.get_global_rect().get_center()
	# عمودی: صفحه عوض نمی‌شود
	runner.set_mouse_position(start)
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	for i: int in 6:
		runner.set_mouse_position(start + Vector2(4, -40.0 * (i + 1)))
		await runner.simulate_frames(1)
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_int(menu.page).is_equal(HomeMenu.Page.CARDS)
	assert_float(menu.get("_pos")).is_equal(float(HomeMenu.Page.CARDS))
	assert_bool(menu.get("_swiping")).is_false()
	# افقی به چپ از صفحه‌ی کارت‌ها: صفحه‌ی خانه می‌آید (کشیدن به چپ = صفحه‌ی راست‌تر)
	runner.set_mouse_position(start)
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	for i: int in 8:
		runner.set_mouse_position(start + Vector2(-60.0 * (i + 1), 6))
		await runner.simulate_frames(1)
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_int(menu.page).is_equal(HomeMenu.Page.HOME)
	assert_object(host).is_not_null()


func test_new_card_dot_on_cards_tab() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var dot: Control = runner.find_child("CardsTab").get_node("Dot")
	assert_bool(dot.visible).is_false() # بار اول فقط مبنا ثبت می‌شود
	assert_bool(SettingsStore.load_from(SETTINGS).cards_seen_init).is_true()
	# کارتی که دیده نشده
	var d: SaveData = PlayerData.load(SAVE)
	d.player.collection.add_card("kaveh")
	d.player.collection.add_card("arash")
	var store: SettingsStore = SettingsStore.load_from(SETTINGS)
	store.cards_seen.erase("kaveh")
	store.cards_seen.erase("arash")
	store.save_to(SETTINGS)
	PlayerData.save(d, SAVE)
	var fresh: HomeMenu = _home(true, false)
	var fresh_runner: GdUnitSceneRunner = scene_runner(fresh)
	var fresh_dot: Control = fresh_runner.find_child("CardsTab").get_node("Dot")
	assert_bool(fresh_dot.visible).is_true()
	fresh.go_to_page(HomeMenu.Page.CARDS, false)
	assert_bool(fresh_dot.visible).is_false()
	assert_bool(SettingsStore.load_from(SETTINGS).cards_seen.has("kaveh")).is_true()


func test_unlocking_reward_opens_at_once_with_gems() -> void:
	_save_with_chests()
	var data: SaveData = PlayerData.load(SAVE)
	data.player.chests.slots[0] = {"type": "pack_m", "state": "unlocking", "ready_at": NOW + 600}
	data.player.gems = 5
	PlayerData.save(data, SAVE)
	var menu: HomeMenu = _home(true, false)
	scene_runner(menu)
	menu.call("_on_chest", 0)
	var popup: SkipPopup = menu.get("_skip")
	assert_bool(popup.visible).is_true()
	(popup.find_child("SkipButton", true, false) as Button).pressed.emit()
	assert_bool(popup.visible).is_false()
	assert_bool((menu.get("_chest_popup") as Control).visible).is_true()
	var after: Profile = PlayerData.load(SAVE).player
	assert_int(after.gems).is_equal(4)
	assert_object(after.chests.slots[0]).is_null()


func test_not_enough_gems_leads_to_the_shop() -> void:
	_save_with_chests()
	var data: SaveData = PlayerData.load(SAVE)
	data.player.chests.slots[0] = {"type": "pack_m", "state": "unlocking", "ready_at": NOW + 6000}
	data.player.gems = 5
	PlayerData.save(data, SAVE)
	var menu: HomeMenu = _home(true, false)
	scene_runner(menu)
	menu.call("_on_chest", 0)
	var popup: SkipPopup = menu.get("_skip")
	(popup.find_child("SkipButton", true, false) as Button).pressed.emit()
	assert_int(menu.page).is_equal(HomeMenu.Page.SHOP)
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(5)


func _finish_move(opening: PackOpening) -> void:
	opening._tween.custom_step(20.0)


## سه لمس بسته را پاره می‌کند و بعد هر لمس فقط یک کارت بیرون می‌آورد.
func test_pack_tears_in_three_taps_then_gives_one_card_per_tap() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("Chest0") as Button).pressed.emit()
	var opening: PackOpening = runner.find_child("PackOpening")
	var close: Button = runner.find_child("RewardClose")
	var count: int = (menu.last_rewards["cards"] as Array).size()
	assert_bool(opening.visible).is_true()
	_finish_move(opening)
	for i: int in PackOpening.TEARS:
		assert_int(opening.stage).is_equal(PackOpening.Stage.TEAR)
		opening.tap()
		assert_int(opening.tears).is_equal(i + 1)
		_finish_move(opening)
	assert_int(opening.stage).is_equal(PackOpening.Stage.CARDS)
	assert_int(opening.shown).is_equal(0)
	for i: int in count:
		opening.tap()
		opening.tap() # لمس وسط حرکت کارتی را جا نمی‌اندازد
		assert_int(opening.shown).is_equal(i + 1)
		_finish_move(opening)
		assert_bool((opening._current.get_node("RewardCard") as BoardCard).show_front).is_true()
	assert_bool(close.is_visible_in_tree()).is_false()
	opening.tap()
	assert_bool(opening.visible).is_false()
	assert_bool(close.is_visible_in_tree()).is_true()
	assert_int((runner.find_child("RewardCards") as Control).get_child_count()).is_equal(count)


func test_pack_can_be_skipped_at_any_moment() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	(runner.find_child("Chest0") as Button).pressed.emit()
	var opening: PackOpening = runner.find_child("PackOpening")
	_finish_move(opening)
	opening.tap()
	(runner.find_child("PackSkip") as Button).pressed.emit()
	assert_bool(opening.visible).is_false()
	assert_bool((runner.find_child("RewardClose") as Button).is_visible_in_tree()).is_true()


func test_friend_request_marks_the_menu_and_a_call_is_asked_once() -> void:
	var menu: HomeMenu = _home()
	scene_runner(menu)
	FriendWatch.seen_codes.clear()
	menu._on_friend_news({"list": [], "asks": [{"id": "a", "name": "کاوه"}]})
	assert_bool((menu.find_child("MenuButton", true, false).get_node("Dot") as Control).visible).is_true()
	var news: Dictionary = {"list": [{"id": "b", "name": "گردآفرید", "code": "ABC234"}], "asks": []}
	menu._on_friend_news(news)
	var ask: AskCard = menu.find_child("AskCard", true, false)
	assert_object(ask).is_not_null()
	ask.yes.pressed.emit()
	assert_str(_opened[-1]).is_equal(HomeMenu.MATCHMAKING_SCENE)
	assert_str(Matchmaking.answer_code).is_equal("ABC234")
	Matchmaking.answer_code = ""
	await await_idle_frame()
	menu._on_friend_news(news)
	assert_object(menu.find_child("AskCard", true, false)).is_null()


func _collection(menu: HomeMenu) -> Control:
	return menu.find_child("CollectionScreen", true, false) as Control


## خرید در فروشگاه و ارتقای کارت هر دو در خانه‌اند؛ هیچ‌کدام نباید کار دیگری را پاک کند.
func test_a_purchase_survives_a_later_card_level_up() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	menu.go_to_page(HomeMenu.Page.SHOP, false)
	var bought: SaveData = PlayerData.load(SAVE) # مثل Store._apply
	bought.player.gems += 550
	bought.player.collection.coins += 600
	bought.player.collection.add_card("rostam", 5)
	bought.add_granted("token-1")
	PlayerData.save(bought, SAVE)
	await runner.simulate_frames(2)
	assert_str((runner.find_child("GemsLabel") as Label).text).is_equal(Fa.digits(550)) # نوار بالا همان لحظه
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	var cards: Control = _collection(menu)
	cards.call("_on_cell", "rostam")
	cards.call("_do_level_up")
	var after: SaveData = PlayerData.load(SAVE)
	assert_int(after.player.gems).is_equal(550)
	assert_array(after.granted_tokens).contains(["token-1"])
	assert_int(after.player.collection.level_of("rostam")).is_equal(2)


func test_started_chest_keeps_counting_after_a_deck_save() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	menu.go_to_page(HomeMenu.Page.HOME, false)
	_save_with_chests(false)
	var free_slot: SaveData = PlayerData.load(SAVE)
	free_slot.player.chests.slots[0] = null
	free_slot.player.chests.start_unlock(1, NOW)
	PlayerData.save(free_slot, SAVE)
	await runner.simulate_frames(2)
	_collection(menu).call("_keep")
	assert_str(PlayerData.load(SAVE).player.chests.status(1, NOW)).is_equal("unlocking")


## عوض کردن کارت همان لحظه ذخیره می‌شود؛ ورق زدن یا بستن بازی چیزی را گم نمی‌کند.
func test_a_changed_deck_is_saved_at_once() -> void:
	_save_with_chests()
	var d: SaveData = PlayerData.load(SAVE)
	d.player.collection.add_card("arash")
	d.deck = Profile.STARTER.duplicate()
	PlayerData.save(d, SAVE)
	var menu: HomeMenu = _home(true, false)
	scene_runner(menu)
	menu.go_to_page(HomeMenu.Page.CARDS, false)
	_collection(menu).call("open_tab", "deck")
	_collection(menu).call("_start_pick", 0)
	menu.handle_back() # برگشت گوشی فقط فهرست جایگزین را می‌بندد
	assert_int(menu.page).is_equal(HomeMenu.Page.CARDS)
	_collection(menu).call("_start_pick", 0)
	_collection(menu).call("_put_card", "arash")
	assert_str(PlayerData.load(SAVE).deck[0]).is_equal("arash")


## دعوتی که وقتی پنجره‌ای باز است می‌رسد، با بسته شدن آن پرسیده می‌شود.
func test_a_call_waits_for_an_open_window() -> void:
	var menu: HomeMenu = _home()
	scene_runner(menu)
	FriendWatch.seen_codes.clear()
	menu.call("_show_quit")
	menu.call("_on_friend_news", {"list": [{"id": "f", "name": "آرش", "code": "QQQ234"}], "asks": []})
	assert_object(menu.get("_light_offer")).is_null()
	menu.call("_close_quit")
	menu.call("_tick")
	assert_object(menu.get("_light_offer")).is_not_null()
	FriendWatch.seen_codes.clear()


## پنجره‌ای که وسط ورق زدن باز می‌شود (جایزه‌ی روزانه، دعوت دوست، خروج) نباید خانه را بین دو صفحه نگه دارد.
func test_popup_during_a_swipe_does_not_leave_the_page_half_way() -> void:
	var menu: HomeMenu = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	await runner.simulate_frames(3)
	var at: Vector2 = menu.get_viewport_rect().size * 0.5
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = at
	menu._input(press)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.global_position = at + Vector2(menu.size.x * 0.4, 0.0)
	menu._input(move)
	assert_float(menu._pos).is_not_equal(1.0)
	menu.handle_back() # «خارج می‌شوی؟»
	var release: InputEventMouseButton = press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.global_position = move.global_position
	menu._input(release)
	await runner.simulate_frames(60, 16)
	assert_float(menu._pos).is_equal_approx(1.0, 0.001)
