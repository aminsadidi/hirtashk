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


func _commander_screen(khan: int) -> GdUnitSceneRunner:
	var runner: GdUnitSceneRunner = _screen()
	(runner.scene().get("save") as SaveData).story_khan = khan
	(runner.find_child("CommanderTab") as Button).pressed.emit()
	return runner


func test_commander_tab_lists_five_with_lock_state() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(2)
	var buttons: Dictionary = runner.scene().get("commander_buttons")
	assert_int(buttons.size()).is_equal(5)
	assert_bool((buttons["hirtashk"] as Button).disabled).is_false()
	assert_bool((buttons["gordafarid"] as Button).disabled).is_false()
	assert_bool((buttons["pourya_vali"] as Button).disabled).is_true()
	assert_str((buttons["pourya_vali"] as Button).text).contains("پس از خوان ۴")
	assert_float((buttons["zal"] as Button).modulate.v).is_less(1.0) # قفل = تیره‌تر
	assert_str((buttons["hirtashk"] as Button).text).contains("مجهز")
	assert_str((buttons["gordafarid"] as Button).text).contains("گردآفرید")
	assert_bool((runner.find_child("CommanderScroll") as Control).visible).is_true()
	assert_bool((runner.find_child("Scroll") as Control).visible).is_false()


func test_commander_selection_persists() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(2)
	(runner.scene().get("commander_buttons")["gordafarid"] as Button).pressed.emit()
	assert_str(SaveStore.load_from(PATH).commander).is_equal("gordafarid")
	assert_dict(runner.scene().get("letter_buttons")).is_empty() # نامه فقط برای هیرتاشک
	runner.scene().call("_pick_commander", "zal") # قفل است
	assert_str(SaveStore.load_from(PATH).commander).is_equal("gordafarid")


func test_letters_shown_for_hirtashk_and_equip_persists() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(3)
	var letters: Dictionary = runner.scene().get("letter_buttons")
	assert_int(letters.size()).is_equal(3)
	assert_bool((letters["kaveh_letter"] as Button).disabled).is_false()
	assert_bool((letters["rostam_letter"] as Button).disabled).is_true()
	assert_str((letters["rostam_letter"] as Button).text).contains("پس از خوان ۷")
	(letters["kaveh_letter"] as Button).pressed.emit()
	assert_str(SaveStore.load_from(PATH).letter).is_equal("kaveh_letter")
	assert_str((runner.scene().get("letter_buttons")["kaveh_letter"] as Button).text).contains("مجهز")


func test_age_label_in_header() -> void:
	var runner: GdUnitSceneRunner = _screen()
	assert_str((runner.find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوزاد")


func test_cell_bar_shows_copies_and_card_follows_level() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var bars: Dictionary = runner.scene().get("cell_bars")
	var cards: Dictionary = runner.scene().get("cell_cards")
	assert_bool((bars["simorgh"] as ProgressBar).visible).is_false()
	var bar: ProgressBar = bars["kaveh"]
	assert_bool(bar.visible).is_true()
	assert_float(bar.value).is_equal(0.0)
	assert_float(bar.max_value).is_equal(2.0)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	runner.scene().call("_refresh")
	assert_float(bar.value).is_equal(2.0)
	col.level_up("kaveh")
	runner.scene().call("_refresh")
	assert_int(int((cards["kaveh"] as BoardCard).card_info["level"])).is_equal(2)


func test_ready_cell_says_upgrade_in_gold_without_tinting_card() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	runner.scene().call("_refresh")
	var cell: Button = cells["kaveh"]
	assert_str(cell.text).is_equal("ارتقا!  ·  سطح ۱")
	assert_object(cell.modulate).is_equal(Color.WHITE)


func _tier_scenes(screen: Node) -> int:
	return screen.get_children().filter(func(c: Node) -> bool: return c is TierUpScene).size()


func test_level_up_into_new_tier_announces_new_art() -> void:
	var runner: GdUnitSceneRunner = _screen(5000)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.cards["kaveh"]["level"] = 2
	col.cards["kaveh"]["copies"] = 50
	runner.scene().call("_open_detail", "kaveh")
	runner.scene().call("_do_level_up") # ۲ به ۳: هنوز همان رده
	assert_int(_tier_scenes(runner.scene())).is_equal(0)
	runner.scene().call("_do_level_up") # ۳ به ۴: رده‌ی ۲
	assert_int(col.level_of("kaveh")).is_equal(4)
	assert_int(_tier_scenes(runner.scene())).is_equal(1)


func test_saved_deck_with_unknown_card_does_not_crash() -> void:
	var screen: Control = auto_free(load(SCREEN).instantiate())
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(1, PlayerData.content())
	save.deck = Profile.STARTER.duplicate()
	save.deck[3] = "removed_card_id"
	screen.set("save", save)
	screen.set("save_path", PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	assert_int((runner.scene().get("deck") as Array).size()).is_equal(11)
	assert_bool((runner.find_child("SaveButton") as Button).disabled).is_true()


func test_detail_shows_tier_path_with_unreached_tiers_dimmed() -> void:
	var runner: GdUnitSceneRunner = _screen(5000)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.cards["kaveh"]["level"] = 5
	runner.scene().call("_open_detail", "kaveh")
	var cards: Array = runner.scene().get("_tier_cards")
	assert_int(cards.size()).is_equal(4)
	var levels: Array = cards.map(func(c: BoardCard) -> int: return int(c.card_info["level"]))
	assert_array(levels).is_equal([1, 4, 7, 10])
	var dimmed: Array = cards.map(func(c: BoardCard) -> bool: return (c.get_parent() as Control).modulate != Color.WHITE)
	assert_array(dimmed).is_equal([false, false, true, true])


func test_empty_copies_bar_has_a_visible_edge() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("_open_detail", "kaveh")
	var bar: ProgressBar = runner.scene().get("_copies_bar")
	var back: StyleBoxFlat = bar.get_theme_stylebox("background")
	assert_int(back.border_width_top).is_greater(0)
	assert_float(back.border_color.a).is_greater(0.3)


func test_detail_panel_fits_the_portrait_screen_for_the_longest_text() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var longest: String = ""
	var db: ContentDb = PlayerData.content()
	for id: String in db.cards:
		if longest == "" or (db.cards[id] as CardDef).text_fa.length() > (db.cards[longest] as CardDef).text_fa.length():
			longest = id
	runner.scene().call("_open_detail", longest)
	await await_idle_frame()
	var panel: Control = runner.scene().get_node("Overlay/Panel")
	assert_float(panel.get_combined_minimum_size().y).is_less_equal(1280.0 - 40.0)
