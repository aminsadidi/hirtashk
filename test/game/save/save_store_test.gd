extends GdUnitTestSuite

const PATH: String = "user://save_store_test.json"


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _make(khan: int, wins: int, losses: int) -> SaveData:
	var d: SaveData = SaveData.new()
	d.story_khan = khan
	d.wins = wins
	d.losses = losses
	return d


func test_defaults_when_no_file() -> void:
	var d: SaveData = SaveStore.load_from(PATH)
	assert_int(d.story_khan).is_equal(0)
	assert_int(d.wins).is_equal(0)
	assert_int(d.losses).is_equal(0)


func test_round_trip() -> void:
	assert_int(SaveStore.save(_make(3, 10, 4), PATH)).is_equal(OK)
	var d: SaveData = SaveStore.load_from(PATH)
	assert_int(d.story_khan).is_equal(3)
	assert_int(d.wins).is_equal(10)
	assert_int(d.losses).is_equal(4)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()


func test_second_save_creates_backup() -> void:
	SaveStore.save(_make(1, 1, 1), PATH)
	assert_bool(FileAccess.file_exists(PATH + ".bak")).is_false()
	SaveStore.save(_make(2, 2, 2), PATH)
	assert_bool(FileAccess.file_exists(PATH + ".bak")).is_true()
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(2)


func test_corrupt_main_loads_backup() -> void:
	SaveStore.save(_make(1, 5, 0), PATH)
	SaveStore.save(_make(2, 6, 0), PATH)
	_write(PATH, "{not json")
	var d: SaveData = SaveStore.load_from(PATH)
	assert_int(d.story_khan).is_equal(1)
	assert_int(d.wins).is_equal(5)


func test_corrupt_main_and_backup_gives_defaults() -> void:
	_write(PATH, "garbage")
	_write(PATH + ".bak", "more garbage")
	assert_int(SaveStore.load_from(PATH).wins).is_equal(0)
	DirAccess.remove_absolute(PATH + ".bak")
	assert_int(SaveStore.load_from(PATH).wins).is_equal(0)


func test_non_dictionary_json_gives_defaults() -> void:
	_write(PATH, "[1, 2, 3]")
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(0)


func test_wrong_types_and_clamping() -> void:
	_write(PATH, '{"version": 1, "story_khan": 99, "wins": "many", "losses": -4}')
	var d: SaveData = SaveStore.load_from(PATH)
	assert_int(d.story_khan).is_equal(SaveData.MAX_KHAN)
	assert_int(d.wins).is_equal(0)
	assert_int(d.losses).is_equal(0)


func test_clamp_allows_the_last_chapter_completion() -> void:
	_write(PATH, '{"version": 2, "story_khan": 28}')
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(28)
	assert_int(SaveData.MAX_KHAN).is_equal(28)


func test_missing_version_migrates() -> void:
	_write(PATH, '{"story_khan": 2, "wins": 3}')
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(2)
	var m: Dictionary = SaveStore.migrate({"wins": 3})
	assert_int(int(m["version"])).is_equal(SaveData.VERSION)


func test_future_version_falls_back_to_backup() -> void:
	_write(PATH + ".bak", '{"version": 1, "story_khan": 4}')
	_write(PATH, '{"version": 99, "story_khan": 6}')
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(4)
	DirAccess.remove_absolute(PATH + ".bak")
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(0)


func test_whole_floats_accepted() -> void:
	_write(PATH, '{"version": 1, "story_khan": 3.0, "wins": 2.5}')
	var d: SaveData = SaveStore.load_from(PATH)
	assert_int(d.story_khan).is_equal(3)
	assert_int(d.wins).is_equal(0)


func test_commander_and_letter_defaults_and_roundtrip() -> void:
	var d: SaveData = SaveData.from_dict({"version": 2, "story_khan": 5})
	assert_str(d.commander).is_equal("hirtashk")
	assert_str(d.letter).is_equal("simorgh_letter")
	d.commander = "gordafarid"
	d.letter = "kaveh_letter"
	assert_int(SaveStore.save(d, PATH)).is_equal(OK)
	var back: SaveData = SaveStore.load_from(PATH)
	assert_str(back.commander).is_equal("gordafarid")
	assert_str(back.letter).is_equal("kaveh_letter")


func test_old_save_without_commander_migrates_and_bad_types_default() -> void:
	_write(PATH, '{"version": 2, "story_khan": 3, "wins": 4}')
	var d: SaveData = SaveStore.load_from(PATH)
	assert_str(d.commander).is_equal("hirtashk")
	assert_str(d.letter).is_equal("simorgh_letter")
	var bad: SaveData = SaveData.from_dict({"commander": 5, "letter": ""})
	assert_str(bad.commander).is_equal("hirtashk")
	assert_str(bad.letter).is_equal("simorgh_letter")


func test_newer_version_file_is_untouched_and_not_rotated() -> void:
	var text: String = '{"version": 99, "story_khan": 5}'
	_write(PATH, text)
	assert_int(SaveStore.load_from(PATH).story_khan).is_equal(0)
	assert_int(SaveStore.save(_make(1, 1, 1), PATH)).is_equal(ERR_LOCKED)
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(text)
	assert_bool(FileAccess.file_exists(PATH + ".bak")).is_false()


func test_unreadable_main_does_not_replace_good_backup() -> void:
	SaveStore.save(_make(4, 0, 0), PATH)
	SaveStore.save(_make(4, 1, 0), PATH) # .bak = khan 4
	_write(PATH, "garbage")
	assert_int(SaveStore.save(_make(5, 0, 0), PATH)).is_equal(OK)
	assert_int(SaveStore.load_file(PATH + ".bak").story_khan).is_equal(4)


## نسخه‌ی خراب گوشی پایان آموزش را ننوشته بود: بازیکنی که نبرد کرده نباید از جایزه‌ی روزانه و معما محروم بماند.
func test_a_player_who_has_fought_counts_as_past_the_tutorial() -> void:
	assert_bool(SaveData.from_dict({"tutorial_done": false}).tutorial_done).is_false()
	assert_bool(SaveData.from_dict({"story_khan": 1.0}).tutorial_done).is_true()
	assert_bool(SaveData.from_dict({"losses": 1.0}).tutorial_done).is_true()
	assert_bool(SaveData.from_dict({"missions": {"book": {"battles": 2.0}}}).tutorial_done).is_true()
	assert_bool(SaveData.from_dict({"missions": {"book": "junk"}}).tutorial_done).is_false()
