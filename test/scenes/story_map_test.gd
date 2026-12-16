extends GdUnitTestSuite
## نقشه‌ی داستان: هفت گره، قفل بودن بر اساس پیشرفت، معرفی و برگشت.

const MAP: String = "res://scenes/story/story_map.tscn"


func _map(khan: int) -> GdUnitSceneRunner:
	var screen: Control = auto_free(load(MAP).instantiate())
	var save: SaveData = SaveData.new()
	save.story_khan = khan
	screen.set("save", save)
	return scene_runner(screen)


func test_map_is_rtl() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	assert_int((runner.scene() as Control).layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_seven_nodes_with_lock_state() -> void:
	var runner: GdUnitSceneRunner = _map(2)
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_int(buttons.size()).is_equal(7)
	for i: int in 7:
		assert_bool((buttons[i] as Button).disabled).is_equal(i > 2) # خوان ۳ بعدی است
	assert_str((buttons[2] as Button).theme_type_variation).is_equal("PrimaryButton")
	assert_str((buttons[0] as Button).theme_type_variation).is_not_equal("PrimaryButton")


func test_boss_is_bigger_and_top() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_float((buttons[6] as Button).custom_minimum_size.y).is_greater((buttons[0] as Button).custom_minimum_size.y)
	assert_int((buttons[6] as Button).get_index()).is_equal(0)


func test_tapping_unlocked_khan_opens_intro() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	var overlay: Control = runner.find_child("Overlay")
	assert_bool(overlay.visible).is_false()
	(runner.scene().get("khan_buttons")[0] as Button).pressed.emit()
	assert_bool(overlay.visible).is_true()
	assert_str((runner.find_child("IntroText") as Label).text).is_not_empty()
	runner.scene().call("go_back") # ابتدا فقط معرفی بسته می‌شود
	assert_bool(overlay.visible).is_false()


func test_age_label_follows_progress() -> void:
	assert_str((_map(0).find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوزاد")
	assert_str((_map(3).find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوجوان")
	assert_str((_map(7).find_child("Age") as Label).text).is_equal("سن هیرتاشک: جوان")
