extends GdUnitTestSuite
## صفحه‌ی صندوق‌ها: وضعیت جایگاه‌ها برای یک now ثابت، شروع باز کردن و جایزه.

const SCREEN: String = "res://scenes/chests/chests_screen.tscn"
const PATH: String = "user://chests_screen_test.json"
const NOW: int = 1000000


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _screen(unlocking: bool = true, reward: String = "pack_l") -> GdUnitSceneRunner:
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(7, PlayerData.content())
	var chests: ChestSlots = save.player.chests
	chests.add("pack_s")
	chests.add("pouch_m")
	chests.add("pack_l")
	if unlocking:
		chests.slots[0] = {"type": "pack_s", "state": "unlocking", "ready_at": NOW + 850}
	chests.slots[2] = {"type": reward, "state": "unlocking", "ready_at": NOW - 5}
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
	assert_str((_row(runner, 0)["type"] as Label).text).is_equal("بسته‌ی فیروزه")
	assert_str((_row(runner, 0)["state"] as Label).text).is_equal("در حال باز شدن ۰۰:۱۴:۱۰")
	assert_str((_row(runner, 0)["button"] as Button).text).is_equal("زودتر") # با جم
	assert_str((_row(runner, 1)["type"] as Label).text).is_equal("کیسه‌ی زر")
	assert_str((_row(runner, 1)["state"] as Label).text).is_equal("قفل، پس از جایزه‌ی در حال باز شدن")
	assert_str((_row(runner, 1)["button"] as Button).text).is_equal("بازگشایی")
	assert_bool((_row(runner, 1)["button"] as Button).disabled).is_true() # دیگری در حال باز شدن است
	assert_bool((_row(runner, 1)["button"] as Button).visible).is_false()
	assert_str((_row(runner, 2)["type"] as Label).text).is_equal("بسته‌ی یاقوت")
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
	# پیام کوتاهی نشان می‌دهد که شمارش معکوس شروع شد (بدون آن بازیکن فکر می‌کرد دکمه کار نکرده)
	var toast: Label = null
	for pill: Node in runner.scene().get_children():
		if pill is PanelContainer and pill.get_child(0) is Label:
			toast = pill.get_child(0) as Label
	assert_object(toast).is_not_null()
	assert_str(toast.text).is_equal("در حال باز شدن ۰۳:۰۰:۰۰")


## چرخه‌ی کامل: قفل → در حال باز شدن → آماده (با گذشت زمان) → باز شدن و نمایش جایزه.
func test_full_lifecycle_locked_to_rewards() -> void:
	var runner: GdUnitSceneRunner = _screen(false)
	var button: Button = _row(runner, 0)["button"]
	button.pressed.emit()
	assert_str((_row(runner, 0)["state"] as Label).text).is_equal("در حال باز شدن ۰۰:۱۵:۰۰") # چوبی ۱۵ دقیقه
	runner.scene().set("now", NOW + 900)
	runner.scene().call("_refresh")
	assert_str((_row(runner, 0)["state"] as Label).text).is_equal("آماده")
	(_row(runner, 0)["button"] as Button).pressed.emit()
	(runner.find_child("PackOpening") as PackOpening).skip()
	assert_bool((runner.find_child("Overlay") as Control).visible).is_true()
	assert_int(((runner.scene().get("last_rewards") as Dictionary)["cards"] as Array).size()).is_greater(0)
	assert_int((runner.scene().get("_reward_cards") as Control).get_child_count()).is_greater(0)


func test_opening_ready_chest_shows_rewards() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var overlay: Control = runner.find_child("Overlay")
	assert_bool(overlay.visible).is_false()
	(_row(runner, 2)["button"] as Button).pressed.emit()
	assert_bool((runner.find_child("PackOpening") as Control).visible).is_true()
	runner.scene().call("go_back") # برگشت وسط پاره کردن بسته، جایزه‌ها را یک‌جا نشان می‌دهد
	assert_bool(overlay.visible).is_true()
	var rewards: Dictionary = runner.scene().get("last_rewards")
	assert_int(rewards["coins"]).is_equal(0)
	assert_int((rewards["cards"] as Array).size()).is_equal(5)
	assert_int((runner.find_child("Lines") as Control).get_child_count()).is_equal(0) # بسته سکه ندارد
	assert_int((runner.scene().get("_reward_cards") as Control).get_child_count()).is_equal(5)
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
	(runner.find_child("PackOpening") as PackOpening).skip()
	await await_millis(1200)
	for holder: Node in (runner.scene().get("_reward_cards") as Control).get_children():
		var card: BoardCard = holder.get_child(0) as BoardCard
		assert_bool(card.show_front).is_true()
		assert_float(card.rotation).is_equal_approx(0.0, 0.001)
		assert_float(card.scale.x).is_equal_approx(runner.scene().get("_card_scale"), 0.001)
		assert_float(card.modulate.a).is_equal(1.0)


func test_chest_slots_sit_centred_on_tall_screens() -> void:
	var root: Control = auto_free(load(SCREEN).instantiate())
	var slots: VBoxContainer = root.find_child("Slots")
	assert_int(slots.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
	assert_bool(slots.size_flags_vertical & Control.SIZE_EXPAND != 0).is_true()


## باز کردن صندوق آماده: بعد از بیرون آمدن همه‌ی کارت‌ها جایزه (سکه، کارت‌ها، نشان «جدید» و ×تعداد) دیده و بسته‌شدنی است.
func test_opening_plays_animation_and_shows_reward_view() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var overlay: Control = runner.find_child("Overlay")
	(_row(runner, 2)["button"] as Button).pressed.emit()
	var rewards: Dictionary = runner.scene().get("last_rewards")
	var cards: Array = rewards["cards"]
	assert_bool(overlay.visible).is_false()
	var opening: PackOpening = runner.find_child("PackOpening")
	for i: int in PackOpening.TEARS + cards.size() + 1:
		opening._tween.custom_step(20.0)
		opening.tap()
	var chest: RewardArt = runner.scene().get("_big_chest")
	await await_millis(1200)
	assert_bool(overlay.visible).is_true()
	assert_float(chest.charge).is_equal_approx(1.0, 0.01)
	assert_float(chest.opening).is_equal_approx(1.0, 0.01)
	# کارت‌ها: رو، پیدا، با برچسب تعداد و برای کارت تازه نشان «جدید!»
	var holders: Array[Node] = (runner.scene().get("_reward_cards") as Control).get_children()
	assert_int(holders.size()).is_equal(cards.size())
	var new_expected: int = cards.filter(func(c: Dictionary) -> bool: return c["new"]).size()
	var new_seen: int = 0
	var copies_seen: int = 0
	for holder: Node in holders:
		var card: BoardCard = holder.get_child(0) as BoardCard
		assert_bool(card.show_front).is_true()
		assert_float(card.modulate.a).is_equal_approx(1.0, 0.01)
		assert_float(card.scale.x).is_equal_approx(runner.scene().get("_card_scale"), 0.05)
		for tag: Node in holder.get_children().slice(1):
			var text: String = ((tag as Node).get_child(0) as Label).text
			if text == "جدید!":
				new_seen += 1
			elif text.begins_with("×"):
				copies_seen += 1
	assert_int(new_seen).is_equal(new_expected)
	assert_int(copies_seen).is_equal(cards.size())
	# بستن با «عالی!»؛ جایگاه صندوق خالی مانده و جایزه به کیف رفته است
	(runner.find_child("CloseButton") as Button).pressed.emit()
	assert_bool(overlay.visible).is_false()
	assert_bool((runner.scene().get("save") as SaveData).player.chests.slots[2] == null).is_true()


## کیسه‌ی زر فقط سکه می‌دهد: عدد سکه دیده می‌شود و ردیف کارت پنهان است.
func test_opening_a_pouch_shows_only_coins() -> void:
	var runner: GdUnitSceneRunner = _screen(true, "pouch_m")
	var rng: Pcg32 = (runner.scene().get("save") as SaveData).player.rng
	while Pcg32.from_dict(rng.to_dict()).range_int(0, 999) < int(ChestRoll.POUCHES["pouch_m"]["gem_odds"]):
		rng.range_int(0, 1) # این بار کیسه‌ی سکه می‌خواهیم، نه جم
	(_row(runner, 2)["button"] as Button).pressed.emit()
	var rewards: Dictionary = runner.scene().get("last_rewards")
	assert_int(rewards["coins"]).is_between(100, 150)
	assert_array(rewards["cards"]).is_empty()
	assert_bool((runner.scene().get("_reward_cards") as Control).visible).is_false()
	var texts: Array[String] = []
	for n: Node in (runner.find_child("Lines") as Control).find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	assert_bool(texts.any(func(t: String) -> bool: return t.contains(Fa.digits(rewards["coins"])))).is_true()


func test_five_cards_of_the_big_pack_fit_the_panel() -> void:
	var runner: GdUnitSceneRunner = _screen()
	(_row(runner, 2)["button"] as Button).pressed.emit()
	(runner.find_child("PackOpening") as PackOpening).skip()
	await await_idle_frame()
	await await_idle_frame()
	var panel: Rect2 = (runner.find_child("Panel") as Control).get_global_rect()
	assert_float(panel.size.x).is_less_equal(720.0)
	assert_bool(panel.encloses((runner.scene().get("_reward_cards") as Control).get_global_rect())).is_true()
