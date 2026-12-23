extends GdUnitTestSuite
## جشن در خانه و روی تخته: پنجره، شروع نبرد جشن و جایزه‌اش.

const HOME: PackedScene = preload("res://scenes/menu/main_menu.tscn")
const SAVE: String = "user://festival_menu_save.json"
const YALDA: int = 1798012800 # ۲ دی ۱۴۰۵


func after_test() -> void:
	FestivalRun.leave()
	for f: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", "user://festival_settings.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _click() -> InputEventMouseButton:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func test_home_shows_the_festival_and_starts_its_battle() -> void:
	assert_str(Festival.today(YALDA).get("id", "")).is_equal("yalda")
	var opened: Array[String] = []
	var menu: HomeMenu = auto_free(HOME.instantiate())
	menu.save_path = SAVE
	menu.settings_path = "user://festival_settings.json"
	menu.now = YALDA
	menu.on_open = func(path: String) -> void: opened.append(path)
	scene_runner(menu)
	assert_str(menu._event_label.text).is_equal(tr("FESTIVAL_YALDA"))
	menu._on_event_input(_click())
	menu._on_event_input(_click()) # لمس دوباره پنجره‌ی دوم باز نمی‌کند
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
