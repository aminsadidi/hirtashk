extends GdUnitTestSuite
## جشن در خانه و روی تخته: پنجره، شروع نبرد جشن و جایزه‌اش.

const HOME: PackedScene = preload("res://scenes/menu/main_menu.tscn")
const SAVE: String = "user://festival_menu_save.json"
const YALDA: int = 1798012800 # ۲ دی ۱۴۰۵


func after_test() -> void:
	FestivalRun.leave()
	SkyLook.feast = ""
	for f: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", "user://festival_settings.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func test_home_shows_the_festival_and_starts_its_battle() -> void:
	assert_str(Festival.today(YALDA).get("id", "")).is_equal("yalda")
	var opened: Array[String] = []
	var menu: HomeMenu = auto_free(HOME.instantiate())
	menu.save_path = SAVE
	menu.settings_path = "user://festival_settings.json"
	var old: SettingsStore = SettingsStore.new()
	old.tutorial_offered = true # بازیکنِ قدیمی: پوستر بار اول خودش باز می‌شود
	old.save_to(menu.settings_path)
	menu.now = YALDA
	menu.on_open = func(path: String) -> void: opened.append(path)
	scene_runner(menu)
	assert_str(menu.info_row.event_label.text).is_equal(tr("FESTIVAL_YALDA"))
	var poster: OccasionPoster = menu._light_offer
	menu._on_event_pressed() # لمس دوباره پنجره‌ی دوم باز نمی‌کند
	assert_int(menu.find_children("*", "OccasionPoster", true, false).size()).is_equal(1)
	poster.fight.pressed.emit()
	await await_millis(100)
	assert_int(menu.find_children("*", "FestivalCard", true, false).size()).is_equal(1)
	var card: FestivalCard = menu.find_children("*", "FestivalCard", true, false)[0]
	assert_str((card.find_child("FestivalStatus", true, false) as Label).text).contains("۰ برد")
	card.yes.pressed.emit()
	assert_array(opened).is_equal([HomeMenu.BOARD_SCENE])
	assert_str(FestivalRun.active).is_equal("yalda")


func test_no_festival_no_battle() -> void:
	assert_bool(FestivalRun.begin(YALDA + 86400 * 30)).is_false()
	assert_str(FestivalRun.active).is_empty()


func test_board_plays_with_the_rule() -> void:
	FestivalRun.begin(YALDA)
	var runner: GdUnitSceneRunner = scene_runner("res://scenes/board/board.tscn")
	var board: Board = runner.scene() as Board
	await await_millis(200)
	assert_str(board.session.festival).is_equal("yalda")
	assert_int(board.session.state.players[0].hand.size()).is_equal(MatchConfig.new().start_hand + 1 + Festival.YALDA_CARDS)


func test_every_festival_picture_loads_and_hirtashk_dresses_for_it() -> void:
	for f: Dictionary in Festival.ALL:
		assert_object(load(FestivalRun.PICTURES[f["id"]])).is_not_null()
	var db: ContentDb = PlayerData.content()
	var col: Collection = Collection.new()
	col.cards["kaveh"] = {"level": 3, "copies": 0}
	var feast: HomeShowcase = auto_free(HomeShowcase.new())
	add_child(feast)
	feast.setup(col, db, "yalda")
	assert_str((feast.get_node("Host") as TextureRect).texture.resource_path).is_equal(FestivalRun.HOSTS["yalda"])
	var plain: HomeShowcase = auto_free(HomeShowcase.new())
	add_child(plain)
	plain.setup(col, db, "tirgan") # جشنی که لباس ندارد: همان کارت پرسطح
	assert_object(plain.get_node_or_null("HeroCard")).is_not_null()


## مناسبتی که نبرد جشن ندارد: کاشی خانه نامش را می‌گوید و به فروشگاه می‌برد.
func test_shop_occasion_is_announced_on_the_home_page() -> void:
	var day: int = OccasionTest.at(1406, 8, 7)
	var menu: HomeMenu = auto_free(HOME.instantiate())
	menu.save_path = SAVE
	menu.settings_path = "user://festival_settings.json"
	var old: SettingsStore = SettingsStore.new()
	old.tutorial_offered = true # بازیکنِ قدیمی: پوستر بار اول خودش باز می‌شود
	old.save_to(menu.settings_path)
	menu.now = day
	scene_runner(menu)
	assert_str(menu.info_row.event_label.text).is_equal("هفته‌ی کوروش بزرگ")
	assert_object(menu._light_offer).is_instanceof(OccasionPoster)
	assert_str(SkyLook.feast).is_equal("kourosh")
	menu.handle_back()
	await await_millis(100)
	assert_object(menu._light_offer).is_null()
	assert_str(SettingsStore.load_from("user://festival_settings.json").occasion_seen).is_equal("kourosh-1406")
	menu._on_event_pressed() # پس از بستن، با کاشی خانه دوباره باز می‌شود
	(menu._light_offer as OccasionPoster).shop.pressed.emit()
	await await_millis(100)
	assert_int(menu.page).is_equal(HomeMenu.Page.SHOP)
	menu.now = OccasionTest.at(1406, 8, 12)
	menu._dress()
	assert_str(SkyLook.feast).is_empty()
	assert_bool(menu.get_node("Background").has_node("OccasionAir")).is_false()


func test_a_nowruz_win_says_what_was_laid_on_the_table() -> void:
	var now: int = OccasionTest.at(1406, 1, 3)
	assert_str(FestivalRun.record(SAVE, now)).contains("سبزه").contains("۴۰")
	assert_str(FestivalRun.record(SAVE, now)).contains("سیب").not_contains("جایزه")
	for i: int in 4:
		FestivalRun.record(SAVE, now)
	assert_str(FestivalRun.record(SAVE, now)).contains(tr("NOWRUZ_MIRROR")).contains(tr("LOOK_BACK_NOWRUZ"))
	assert_str(FestivalRun.record(SAVE, now)).is_empty()
	assert_str(FestivalRun.record(SAVE, YALDA)).not_contains("سفره")
