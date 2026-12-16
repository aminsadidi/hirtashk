extends GdUnitTestSuite
## صفحه‌ی مجموعه: ۳۹ خانه، حالت دارا/ندارا، ارتقا و ویرایش دسته.

const SCREEN: String = "res://scenes/collection/collection_screen.tscn"
const PATH: String = "user://collection_screen_test.json"


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _screen(coins: int = 120) -> GdUnitSceneRunner:
	var screen: Control = auto_free(load(SCREEN).instantiate())
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(1, PlayerData.content())
	save.player.collection.coins = coins
	screen.set("save", save)
	screen.set("save_path", PATH)
	return scene_runner(screen)


func test_grid_has_39_cells_with_owned_and_unowned_looks() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	assert_int(cells.size()).is_equal(39)
	assert_str((runner.find_child("Coins") as Label).text).is_equal("سکه: ۱۲۰")
	var owned: Button = cells["kaveh"]
	assert_str(owned.text).contains("سطح ۱").contains("۰/۲")
	assert_bool(owned.disabled).is_false()
	var unowned: Button = cells["simorgh"]
	assert_str(unowned.text).is_equal("؟")
	assert_bool(unowned.disabled).is_true()


func test_era_filter_hides_other_eras() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("_set_era", "modern")
	var cells: Dictionary = runner.scene().get("cells")
	var db: ContentDb = PlayerData.content()
	for id: String in cells:
		assert_bool((cells[id] as Button).visible).is_equal(db.cards[id].era == "modern")


func test_level_up_button_state_and_action() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	var up: Button = runner.find_child("LevelUpButton")
	(cells["kaveh"] as Button).pressed.emit()
	assert_bool(up.disabled).is_true()
	assert_str((runner.find_child("Reason") as Label).text).is_equal("کارت کافی نیست")
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	(cells["kaveh"] as Button).pressed.emit()
	assert_bool(up.disabled).is_false()
	up.pressed.emit()
	assert_int(col.level_of("kaveh")).is_equal(2)
	assert_int(col.coins).is_equal(110)
	assert_str((cells["kaveh"] as Button).text).contains("سطح ۲")
	assert_bool(FileAccess.file_exists(PATH)).is_true()


func test_not_enough_coins_reason() -> void:
	var runner: GdUnitSceneRunner = _screen(5)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("rostam", 5)
	(runner.scene().get("cells")["rostam"] as Button).pressed.emit()
	assert_bool((runner.find_child("LevelUpButton") as Button).disabled).is_true()
	assert_str((runner.find_child("Reason") as Label).text).is_equal("سکه کافی نیست")


func test_deck_editing_and_save() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("_set_mode", true)
	var count: Label = runner.find_child("DeckCount")
	var save_button: Button = runner.find_child("SaveButton")
	assert_str(count.text).is_equal("۱۲/۱۲")
	assert_bool(save_button.disabled).is_false()
	(runner.scene().get("deck_cells")[0] as Button).pressed.emit()
	assert_str(count.text).is_equal("۱۱/۱۲")
	assert_bool(save_button.disabled).is_true()
	var removed: String = Profile.STARTER[0]
	(runner.scene().get("cells")[removed] as Button).pressed.emit()
	assert_str(count.text).is_equal("۱۲/۱۲")
	assert_bool(save_button.disabled).is_false()
	(runner.scene().get("deck_cells")[3] as Button).pressed.emit() # تغییر: کارت چهارم کنار می‌رود
	(runner.scene().get("cells")[Profile.STARTER[3]] as Button).pressed.emit()
	save_button.pressed.emit()
	assert_array(PlayerData.load(PATH).deck).has_size(12)
