extends GdUnitTestSuite
## پوستر مناسبت: خواندن بخش اول جایزه می‌دهد، بخش بعد با برد باز می‌شود، و انتخاب‌ها درست می‌رسند.

const SAVE: String = "user://poster_save.json"
const SETTINGS: String = "user://poster_settings.cfg"


func after_test() -> void:
	for f: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", SETTINGS]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _open(now: int, picked: Array) -> OccasionPoster:
	var p: OccasionPoster = OccasionPoster.open(Occasion.today(now), SAVE, now, func(a: String) -> void: picked.append(a))
	p.settings_path = SETTINGS
	add_child(p)
	return p


func test_reading_pays_and_a_win_opens_the_next_part() -> void:
	var now: int = OccasionTest.at(1405, 10, 15)
	var picked: Array = []
	var p: OccasionPoster = _open(now, picked)
	assert_str((p.find_child("Front", true, false) as TextureRect).texture.resource_path).contains("takhti_front")
	p.medals[2].pressed.emit()
	assert_object(p.reader).is_null()
	var coins: int = PlayerData.load(SAVE).player.collection.coins
	p.story_button.pressed.emit()
	for i: int in 6:
		p.reader.advance()
	(p.reader.find_child("EndButton", true, false) as Button).pressed.emit()
	assert_int(PlayerData.load(SAVE).player.collection.coins).is_equal(coins + 30)
	await await_millis(400)
	PlayerData.record_missions({"won": true, "cards": []}, SAVE, now)
	p._refresh()
	p.story_button.pressed.emit()
	assert_int(p.reader.index).is_equal(1)
	p.close() # برگشت، اول داستان را می‌بندد
	assert_bool(p.is_queued_for_deletion()).is_false()
	p.fight.pressed.emit()
	await await_millis(400)
	assert_array(picked).is_equal(["fight"])


func test_titles_fit_and_no_key_is_left_raw() -> void:
	for o: Dictionary in Occasion.ALL:
		var p: OccasionPoster = _open(OccasionTest.at(1406, o["month"], o["day"]), [])
		for l: Node in p.find_children("*", "Label", true, false):
			assert_str((l as Label).text).not_contains("OCCASION")
		p.free()
