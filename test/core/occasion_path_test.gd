extends GdUnitTestSuite
## داستان قهرمان مناسبت: هر برد یک بخش، هر بخش یک جایزه، و هر مناسبت از نو.



func test_each_win_opens_a_part_and_each_part_pays_once() -> void:
	var now: int = OccasionTest.at(1405, 10, 15)
	var data: SaveData = PlayerData.load("user://no_such_occasion_save.json")
	var m: Dictionary = data.missions
	var coins: int = data.player.collection.coins
	assert_bool(OccasionPath.has_unread(m, now)).is_true()
	assert_dict(OccasionPath.read(m, data.player, 1, now)).is_empty() # هنوز بسته است
	assert_dict(OccasionPath.read(m, data.player, 0, now)).is_equal({"coins": 30})
	assert_dict(OccasionPath.read(m, data.player, 0, now)).is_empty()
	assert_int(data.player.collection.coins).is_equal(coins + 30)
	assert_bool(OccasionPath.has_unread(m, now)).is_false()
	for i: int in 9:
		OccasionPath.win(m, now)
	assert_int(OccasionPath.open_parts(OccasionPath.state(m, now))).is_equal(OccasionPath.PARTS)
	for part: int in range(1, OccasionPath.PARTS):
		assert_dict(OccasionPath.read(m, data.player, part, now)).is_not_empty()
	assert_bool(data.player.collection.cards.has("takhti")).is_true()


func test_next_occasion_starts_again_and_bad_saves_are_safe() -> void:
	var m: Dictionary = {}
	OccasionPath.win(m, OccasionTest.at(1405, 10, 15))
	assert_int(OccasionPath.open_parts(OccasionPath.state(m, OccasionTest.at(1405, 11, 1)))).is_equal(1)
	assert_dict(OccasionPath.state(m, OccasionTest.at(1405, 10, 25))).is_empty()
	OccasionPath.win(m, OccasionTest.at(1405, 10, 25)) # بیرون از مناسبت چیزی نمی‌شمارد
	for bad: Variant in [3, "x", {"key": 5}, {"key": "takhti-1405", "wins": "a", "read": 99}]:
		var s: Dictionary = OccasionPath.state({"occasion": bad}, OccasionTest.at(1405, 10, 15))
		assert_int(int(s["wins"])).is_equal(0)
		assert_int(int(s["read"])).is_less_equal(1)


func test_every_occasion_has_a_look_and_a_whole_story() -> void:
	for o: Dictionary in Occasion.ALL:
		var id: String = o["id"]
		assert_array(OccasionLook.colors(id)).has_size(SkyLook.PARAMS.size())
		assert_float((OccasionLook.colors(id)[0] as Color).get_luminance()).is_less(0.15)
		assert_float((OccasionLook.colors(id)[1] as Color).get_luminance()).is_less(0.3)
		assert_object(OccasionLook.figure(id, o["card"])).is_not_null()
		for part: String in ["back", "front", "token"]: # هر مناسبت پوستر خودش را دارد
			assert_object(OccasionLook.layer(id, part)).is_not_null()
		assert_float(OccasionLook.ground(id).get_luminance()).is_less(0.15)
		var story: Array = OccasionLook.story(id)
		assert_array(story).has_size(OccasionPath.PARTS)
		for part: Dictionary in story:
			assert_str(part["title"]).is_not_empty()
			for page: Dictionary in part["pages"]:
				assert_str(page["text"]).is_not_empty()
				assert_bool(ResourceLoader.exists(TaleReader.ART_DIR + String(page["back"]))).is_true()
				if page.has("who"):
					assert_bool(ResourceLoader.exists(TaleReader.ART_DIR + String(page["who"]))).is_true()
