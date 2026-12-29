extends GdUnitTestSuite
## هفت‌خوان روی نقشه‌ی داستان: پیشنهاد توشه، کوله‌پشتی، برگشت به منزل و قانون خوان در معرفی.

const MAP: String = "res://scenes/story/story_map.tscn"
const SAVE: String = "user://test_journey_map.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE
	StoryRun.just_won = 0
	StoryRun.last_loss = ""


func after_test() -> void:
	StoryRun.save_path = _old_path
	StoryRun.last_loss = ""
	StoryRun.reset()
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _map(khan: int, change: Callable = Callable()) -> Control:
	var s: SaveData = SaveData.new()
	s.story_khan = khan
	Journey.state(s)["owed"] = 0
	if change.is_valid():
		change.call(s)
	SaveStore.save(s, SAVE)
	var map: Control = scene_runner(MAP).scene() as Control
	await await_millis(120)
	return map


func test_offer_waits_until_one_is_taken() -> void:
	var map: Control = await _map(2, func(s: SaveData) -> void: Journey.state(s)["owed"] = 1)
	var ask: BoonOffer = map.get_node("BoonOffer") as BoonOffer
	assert_int(ask.rows.size()).is_equal(3)
	assert_bool(ask.take.disabled).is_true()
	var shown: Array = SaveStore.load_from(SAVE).journey["offer"]
	assert_array(shown).is_equal(Journey.offer(ask.save))
	ask.rows[1].pressed.emit()
	assert_bool(ask.take.disabled).is_false()
	ask.take.pressed.emit()
	await await_millis(60)
	assert_object(map.get_node_or_null("BoonOffer")).is_null()
	assert_array(Journey.boons(SaveStore.load_from(SAVE))).is_equal([shown[1]])


func test_back_closes_the_offer_without_losing_it() -> void:
	var map: Control = await _map(2, func(s: SaveData) -> void: Journey.state(s)["owed"] = 1)
	map.go_back()
	await await_millis(60)
	assert_object(map.get_node_or_null("BoonOffer")).is_null()
	assert_array(Journey.offer(SaveStore.load_from(SAVE))).has_size(3)


func test_after_a_fall_the_rest_is_the_open_khan() -> void:
	var map: Control = await _map(5, func(s: SaveData) -> void:
		Journey.state(s)["lives"] = 1
		StoryRun.last_loss = Journey.lost(s, 6))
	assert_bool((map.get_node("BoonOffer") as BoonOffer).fallen).is_true()
	assert_bool((map.khan_buttons[5] as Button).disabled).is_true()
	assert_bool((map.khan_buttons[3] as Button).disabled).is_false()


func test_intro_tells_the_rule_and_the_backpack_opens() -> void:
	var map: Control = await _map(3)
	map._open_intro(4)
	assert_bool(map._rule.visible).is_true()
	assert_str(map._rule_text.text).is_equal(str(Journey.rule(4)["text_fa"]))
	assert_bool(map._bar.visible).is_true()
	map._bar.pressed.emit()
	assert_bool((map.get_node("BoonOffer") as BoonOffer).pack).is_true()


func test_no_bar_outside_the_current_chapter() -> void:
	var map: Control = await _map(8)
	assert_bool(map._bar.visible).is_true()
	map._show_chapter(0)
	assert_bool(map._bar.visible).is_false()
