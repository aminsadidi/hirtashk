extends GdUnitTestSuite
## باز شدن فرمانده‌ها و نامه‌ها از روی خوان، و سن هیرتاشک.


func test_commander_unlock_khans() -> void:
	var want: Dictionary = {"hirtashk": 0, "gordafarid": 2, "pourya_vali": 4, "artemisia": 5, "zal": 6}
	for id: String in want:
		assert_bool(Unlocks.commander_unlocked(id, want[id])).is_true()
		if want[id] > 0:
			assert_bool(Unlocks.commander_unlocked(id, want[id] - 1)).is_false()
	assert_bool(Unlocks.commander_unlocked("nobody", 7)).is_false()


func test_letter_unlock_khans() -> void:
	assert_bool(Unlocks.letter_unlocked("simorgh_letter", 0)).is_true()
	assert_bool(Unlocks.letter_unlocked("kaveh_letter", 2)).is_false()
	assert_bool(Unlocks.letter_unlocked("kaveh_letter", 3)).is_true()
	assert_bool(Unlocks.letter_unlocked("rostam_letter", 6)).is_false()
	assert_bool(Unlocks.letter_unlocked("rostam_letter", 7)).is_true()


func test_all_ids_exist_in_content() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	for row: Array in Unlocks.COMMANDERS:
		assert_bool(db.commanders.has(row[0])).is_true()
	for row: Array in Unlocks.LETTERS:
		assert_bool(db.letters.has(row[0])).is_true()
	assert_int(Unlocks.COMMANDERS.size()).is_equal(db.commanders.size())
	assert_int(Unlocks.LETTERS.size()).is_equal(db.letters.size())


func test_effective_choice_falls_back_when_locked() -> void:
	var s: SaveData = SaveData.new()
	s.commander = "zal"
	s.letter = "rostam_letter"
	assert_str(Unlocks.effective_commander(s)).is_equal("hirtashk")
	assert_str(Unlocks.effective_letter(s)).is_equal("simorgh_letter")
	s.story_khan = 7
	assert_str(Unlocks.effective_commander(s)).is_equal("zal")
	assert_str(Unlocks.effective_letter(s)).is_equal("rostam_letter")
	s.commander = "ghost"
	assert_str(Unlocks.effective_commander(s)).is_equal("hirtashk")


func test_age_stages() -> void:
	assert_int(HirtashkAge.stage(0, 0)).is_equal(HirtashkAge.NEWBORN)
	assert_int(HirtashkAge.stage(9, 2)).is_equal(HirtashkAge.NEWBORN)
	assert_int(HirtashkAge.stage(10, 0)).is_equal(HirtashkAge.TEEN)
	assert_int(HirtashkAge.stage(0, 3)).is_equal(HirtashkAge.TEEN)
	assert_int(HirtashkAge.stage(29, 6)).is_equal(HirtashkAge.TEEN)
	assert_int(HirtashkAge.stage(30, 0)).is_equal(HirtashkAge.YOUNG)
	assert_int(HirtashkAge.stage(0, 7)).is_equal(HirtashkAge.YOUNG)
	assert_int(HirtashkAge.stage(99, 7)).is_equal(HirtashkAge.YOUNG)
	assert_int(HirtashkAge.stage(100, 0)).is_equal(HirtashkAge.SAGE)
	assert_str(HirtashkAge.key(0, 0)).is_equal("HIRTASHK_AGE_NEWBORN")
	assert_str(tr(HirtashkAge.key(100, 7))).is_equal("خردمند")
