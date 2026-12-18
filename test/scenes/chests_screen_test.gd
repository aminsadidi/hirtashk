extends GdUnitTestSuite
## صفحه‌ی صندوق‌ها: وضعیت جایگاه‌ها برای یک now ثابت، شروع باز کردن و جایزه.

const SCREEN: String = "res://scenes/chests/chests_screen.tscn"
const PATH: String = "user://chests_screen_test.json"
const NOW: int = 1000000


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _screen(unlocking: bool = true) -> GdUnitSceneRunner:
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(7, PlayerData.content())
	var chests: ChestSlots = save.player.chests
	chests.add("wood")
	chests.add("silver")
	chests.add("gold")
	if unlocking:
		chests.slots[0] = {"type": "wood", "state": "unlocking", "ready_at": NOW + 9250}
	chests.slots[2] = {"type": "gold", "state": "unlocking", "ready_at": NOW - 5}
	var screen: Control = auto_free(load(SCREEN).instantiate())
	screen.set("save", save)
	screen.set("save_path", PATH)
	screen.set("now", NOW)
	return scene_runner(screen)


func _row(runner: GdUnitSceneRunner, i: int) -> Dictionary:
	return (runner.scene().get("rows") as Array)[i]


func test_slot_states_render() -> void:
	var runner: GdUnitSceneRunner = _screen()
	assert_int((runner.scene().get("rows") as Array).size()).is_equal(4)
	assert_str((_row(runner, 0)["type"] as Label).text).is_equal("صندوق چوبی")
	assert_str((_row(runner, 0)["state"] as Label).text).is_equal("در حال باز شدن ۰۲:۳۴:۱۰")
	assert_bool((_row(runner, 0)["button"] as Button).disabled).is_true()
	assert_bool((_row(runner, 0)["button"] as Button).visible).is_false() # زمان و نوار جای دکمه‌ی بی‌کار
	assert_str((_row(runner, 1)["type"] as Label).text).is_equal("صندوق نقره‌ای")
	assert_str((_row(runner, 1)["state"] as Label).text).is_equal("قفل، پس از صندوقِ در حال باز شدن")
	assert_str((_row(runner, 1)["button"] as Button).text).is_equal("شروع باز کردن")
	assert_bool((_row(runner, 1)["button"] as Button).disabled).is_true() # دیگری در حال باز شدن است
	assert_bool((_row(runner, 1)["button"] as Button).visible).is_false()
	assert_str((_row(runner, 2)["type"] as Label).text).is_equal("صندوق طلایی")
	assert_str((_row(runner, 2)["state"] as Label).text).is_equal("آماده")
	assert_bool((_row(runner, 2)["button"] as Button).disabled).is_false()
	assert_bool((_row(runner, 3)["button"] as Button).visible).is_false()


func test_start_unlock_when_nothing_is_busy() -> void:
	var runner: GdUnitSceneRunner = _screen(false)
	var button: Button = _row(runner, 1)["button"]
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_str((_row(runner, 1)["state"] as Label).text).is_equal("در حال باز شدن ۰۳:۰۰:۰۰")
	assert_bool(FileAccess.file_exists(PATH)).is_true()


func test_opening_ready_chest_shows_rewards() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var overlay: Control = runner.find_child("Overlay")
	assert_bool(overlay.visible).is_false()
	(_row(runner, 2)["button"] as Button).pressed.emit()
	assert_bool(overlay.visible).is_true()
	var rewards: Dictionary = runner.scene().get("last_rewards")
	assert_int(rewards["coins"]).is_between(80, 150)
	assert_int((rewards["cards"] as Array).size()).is_equal(3)
	assert_int((runner.find_child("Lines") as Control).get_child_count()).is_equal(1) # کیف سکه؛ کارت‌ها با برچسب تعداد بالای آن
	assert_int((runner.scene().get("_reward_cards") as Control).get_child_count()).is_equal(3)
	assert_bool((_row(runner, 2)["button"] as Button).visible).is_false()
	runner.scene().call("go_back") # ابتدا فقط جایزه‌ها بسته می‌شود
	assert_bool(overlay.visible).is_false()


func test_format_time_uses_persian_digits() -> void:
	var script: GDScript = load("res://scenes/chests/chests_screen.gd")
	assert_str(script.format_time(900)).is_equal("۰۰:۱۵:۰۰")
