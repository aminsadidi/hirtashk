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
		chests.slots[0] = {"type": "wood", "state": "unlocking", "ready_at": NOW + 850}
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
	assert_str((_row(runner, 0)["state"] as Label).text).is_equal("در حال باز شدن ۰۰:۱۴:۱۰")
	assert_bool((_row(runner, 0)["button"] as Button).disabled).is_true()
	assert_bool((_row(runner, 0)["button"] as Button).visible).is_false() # زمان و نوار جای دکمه‌ی بی‌کار
	assert_str((_row(runner, 1)["type"] as Label).text).is_equal("صندوق نقره‌ای")
	assert_str((_row(runner, 1)["state"] as Label).text).is_equal("قفل، پس از صندوقِ در حال باز شدن")
	assert_str((_row(runner, 1)["button"] as Button).text).is_equal("بازگشایی")
	assert_bool((_row(runner, 1)["button"] as Button).disabled).is_true() # دیگری در حال باز شدن است
	assert_bool((_row(runner, 1)["button"] as Button).visible).is_false()
	assert_str((_row(runner, 2)["type"] as Label).text).is_equal("صندوق طلایی")
	assert_str((_row(runner, 2)["state"] as Label).text).is_equal("آماده")
	assert_bool((_row(runner, 2)["button"] as Button).disabled).is_false()
	assert_bool((_row(runner, 3)["button"] as Button).visible).is_false()


func test_rows_stay_inside_the_column() -> void:
	var runner: GdUnitSceneRunner = _screen()
	await await_millis(1300) # پس از یک تیک ساعت که برچسب‌ها عوض می‌شوند
	var slots: Control = runner.find_child("Slots")
	for i: int in 4:
		var panel: Control = _row(runner, i)["panel"]
		assert_float(panel.size.x).is_equal_approx(slots.size.x, 0.5)
		assert_float(panel.position.x).is_equal_approx(0.0, 0.5)


func test_locked_rows_with_start_button_fit_a_720_screen() -> void:
	var runner: GdUnitSceneRunner = _screen(false) # جایگاه‌های چوبی و نقره‌ای دکمه‌ی «بازگشایی» دارند
	await await_idle_frame()
	var column: Control = runner.find_child("Column")
	var available: float = 720.0 - column.offset_left + column.offset_right # ستون تمام‌عرض با حاشیه
	assert_float(column.get_combined_minimum_size().x).is_less_equal(available)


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


func test_reveal_order_saves_the_rarest_for_last() -> void:
	var db: ContentDb = PlayerData.content()
	var ids: Dictionary = {}
	for id: String in db.cards:
		ids[(db.cards[id] as CardDef).rarity] = id
	var cards: Array = [{"id": ids["legendary"]}, {"id": ids["common"]}, {"id": ids["epic"]}, {"id": ids["rare"]}]
	var script: GDScript = load("res://scenes/chests/chests_screen.gd")
	var order: Array = script.reveal_order(cards, db)
	var rarities: Array = order.map(func(c: Dictionary) -> String: return (db.cards[c["id"]] as CardDef).rarity)
	assert_array(rarities).is_equal(["common", "rare", "epic", "legendary"])


func test_reward_cards_end_face_up_at_rest() -> void:
	var runner: GdUnitSceneRunner = _screen()
	(_row(runner, 2)["button"] as Button).pressed.emit()
	await await_millis(5500)
	for holder: Node in (runner.scene().get("_reward_cards") as Control).get_children():
		var card: BoardCard = holder.get_child(0) as BoardCard
		assert_bool(card.show_front).is_true()
		assert_float(card.rotation).is_equal_approx(0.0, 0.001)
		assert_float(card.scale.x).is_equal_approx(1.3, 0.001)
		assert_float(card.modulate.a).is_equal(1.0)


func test_chest_slots_sit_centred_on_tall_screens() -> void:
	var root: Control = auto_free(load(SCREEN).instantiate())
	var slots: VBoxContainer = root.find_child("Slots")
	assert_int(slots.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
	assert_bool(slots.size_flags_vertical & Control.SIZE_EXPAND != 0).is_true()
