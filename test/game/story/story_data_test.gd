extends GdUnitTestSuite
## فصل ۱ داستان: بارگذاری، اعتبار شناسه‌ها، سختی و پیشرفت.


func test_chapter_loads_without_errors() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_array(story.errors).is_empty()
	assert_int(story.khans.size()).is_equal(7)
	assert_str(story.title_fa).is_not_empty()


func test_boss_is_strongest_and_early_khans_weakest() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_str(story.khans[6]["bot"]).is_equal("hard")
	for i: int in 3:
		assert_str(story.khans[i]["bot"]).is_equal("random")
		assert_int(story.base_level(i + 1)).is_less(story.base_level(7))
	assert_object(story.make_bot(1, 5)).is_instanceof(ExpertBot)
	assert_int((story.make_bot(7, 5) as ExpertBot).profile.level).is_equal(story.base_level(7))


func test_every_khan_makes_a_valid_session() -> void:
	var story: StoryData = StoryData.load_chapter()
	for n: int in range(1, 8):
		var k: Dictionary = story.khans[n - 1]
		var deck: Array[String] = []
		deck.assign(k["deck"])
		var pool: Array[String] = []
		pool.assign(k["locations"])
		var s: MatchSession = MatchSession.start(n, BotSim.DECK, deck, ["hirtashk", k["commander"]], story.make_bot(n, n), pool)
		assert_object(s).is_not_null()
		for loc: LocationState in s.state.locations:
			assert_bool(pool.has(loc.def_id)).is_true()


func test_late_khans_have_taunts() -> void:
	var story: StoryData = StoryData.load_chapter()
	for n: int in range(StoryData.FIRST_TAUNT_KHAN, 8):
		for key: String in StoryData.TAUNT_KEYS:
			assert_str(story.taunt(n, key)).is_not_empty()
	assert_str(story.taunt(1, "start")).is_equal("")


func test_missing_or_partial_taunts_are_errors() -> void:
	assert_array(StoryData._check_taunts(5, {})).has_size(1)
	assert_array(StoryData._check_taunts(2, {})).is_empty()
	assert_array(StoryData._check_taunts(2, {"taunts": {"start": "الف"}})).has_size(2)
	assert_array(StoryData._check_taunts(6, {"taunts": {"start": "الف", "losing": "ب", "winning": "ج"}})).is_empty()


func test_boss_always_fights_in_the_cave() -> void:
	var story: StoryData = StoryData.load_chapter()
	var pool: Array = story.khans[6]["locations"]
	assert_int(pool.size()).is_equal(3)
	assert_bool(pool.has("white_div_cave")).is_true()


func test_bad_file_reports_readable_errors() -> void:
	var path: String = "user://story_bad_test.json"
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"id":"x","title_fa":"t","khans":[{"id":"a","bot":"magic","commander":"nobody","deck":["kaveh"],"locations":["nowhere"]}]}')
	f.close()
	var story: StoryData = StoryData.load_chapter(path)
	assert_array(story.errors).is_not_empty()
	assert_array(StoryData.load_chapter("user://missing_story.json").errors).is_not_empty()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_unlock_rule() -> void:
	var save: SaveData = SaveData.new()
	assert_bool(StoryData.is_unlocked(1, save)).is_true()
	assert_bool(StoryData.is_unlocked(2, save)).is_false()
	save.story_khan = 7
	assert_bool(StoryData.is_unlocked(7, save)).is_true()


func test_win_unlocks_next_khan() -> void:
	var save: SaveData = SaveData.new()
	StoryRun.apply_result(save, 1, true)
	assert_int(save.story_khan).is_equal(1)
	assert_int(save.wins).is_equal(1)
	StoryRun.apply_result(save, 3, true) # هنوز قفل است
	assert_int(save.story_khan).is_equal(1)
	StoryRun.apply_result(save, 2, false)
	assert_int(save.story_khan).is_equal(1)
	assert_int(save.losses).is_equal(1)


func test_replaying_old_khan_keeps_progress() -> void:
	var save: SaveData = SaveData.new()
	save.story_khan = 4
	StoryRun.apply_result(save, 2, true)
	assert_int(save.story_khan).is_equal(4)
	StoryRun.apply_result(save, 7, true)
	assert_int(save.story_khan).is_equal(4)
	save.story_khan = 6
	StoryRun.apply_result(save, 7, true)
	StoryRun.apply_result(save, 7, true)
	assert_int(save.story_khan).is_equal(7)


func test_record_writes_to_temp_save() -> void:
	var path: String = "user://story_run_test.json"
	StoryRun.save_path = path
	StoryRun.current_khan = 1
	StoryRun.record(0)
	StoryRun.record(MatchState.DRAW)
	var save: SaveData = SaveStore.load_from(path)
	assert_int(save.story_khan).is_equal(1)
	assert_int(save.wins).is_equal(1)
	assert_int(save.losses).is_equal(0)
	StoryRun.current_khan = -1
	StoryRun.save_path = SaveStore.DEFAULT_PATH
	for p: String in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_story_session_exposes_taunts() -> void:
	var old_khan: int = StoryRun.current_khan
	var old_path: String = StoryRun.save_path
	StoryRun.save_path = "user://story_taunt_test.json"
	StoryRun.current_khan = 7
	assert_object(StoryRun.make_session()).is_not_null()
	assert_str(str(StoryRun.taunts.get("start", ""))).is_not_empty()
	StoryRun.current_khan = old_khan
	StoryRun.save_path = old_path


func test_chapter_list_loads_in_order() -> void:
	var paths: Array[String] = StoryData.chapter_paths()
	assert_int(paths.size()).is_equal(6)
	assert_str(paths[0]).is_equal(StoryData.CHAPTER_1)
	assert_int(SaveData.MAX_KHAN).is_equal(paths.size() * StoryData.KHAN_COUNT)
	assert_array(StoryData.load_index(6).errors).is_not_empty()


func test_chapter_2_validates_against_content_db() -> void:
	var story: StoryData = StoryData.load_index(1)
	assert_array(story.errors).is_empty()
	assert_int(story.khans.size()).is_equal(7)
	assert_str(story.title_fa).is_equal("کاوه و فریدون")
	for n: int in range(StoryData.FIRST_TAUNT_KHAN, 8):
		for key: String in StoryData.TAUNT_KEYS:
			assert_str(story.taunt(n, key)).is_not_empty()


func test_chapter_2_difficulty_and_boss_location() -> void:
	var story: StoryData = StoryData.load_index(1)
	for i: int in 5:
		assert_str(story.khans[i]["bot"]).is_equal("greedy")
	assert_str(story.khans[5]["bot"]).is_equal("hard")
	assert_str(story.khans[6]["bot"]).is_equal("hard")
	assert_array(story.khans[6]["locations"]).contains(["damavand"])
	assert_int((story.khans[6]["locations"] as Array).size()).is_equal(3)


func test_khan_numbers_map_to_chapters() -> void:
	assert_int(StoryData.chapter_of(1)).is_equal(0)
	assert_int(StoryData.chapter_of(7)).is_equal(0)
	assert_int(StoryData.chapter_of(8)).is_equal(1)
	assert_int(StoryData.local_khan(8)).is_equal(1)
	assert_int(StoryData.local_khan(14)).is_equal(7)


func test_khan_7_opens_chapter_2_and_14_finishes_it() -> void:
	var save: SaveData = SaveData.new()
	assert_bool(StoryData.chapter_open(0, save)).is_true()
	assert_bool(StoryData.chapter_open(1, save)).is_false()
	save.story_khan = 6
	assert_bool(StoryData.chapter_open(1, save)).is_false()
	StoryRun.apply_result(save, 7, true)
	assert_int(save.story_khan).is_equal(7)
	assert_bool(StoryData.chapter_open(1, save)).is_true()
	assert_bool(StoryData.is_unlocked(8, save)).is_true()
	assert_bool(StoryData.is_unlocked(9, save)).is_false()
	save.story_khan = 13
	StoryRun.apply_result(save, 14, true)
	assert_int(save.story_khan).is_equal(14)
	StoryRun.apply_result(save, 14, true)
	assert_int(save.story_khan).is_equal(14)


func test_chapter_3_validates_against_content_db() -> void:
	var story: StoryData = StoryData.load_index(2)
	assert_array(story.errors).is_empty()
	assert_int(story.khans.size()).is_equal(7)
	assert_str(story.title_fa).is_equal("سهراب و گردآفرید")
	for n: int in range(StoryData.FIRST_TAUNT_KHAN, 8):
		for key: String in StoryData.TAUNT_KEYS:
			assert_str(story.taunt(n, key)).is_not_empty()


func test_chapter_3_difficulty_and_boss() -> void:
	var story: StoryData = StoryData.load_index(2)
	for i: int in 4:
		assert_str(story.khans[i]["bot"]).is_equal("greedy")
	for i: int in range(4, 7):
		assert_str(story.khans[i]["bot"]).is_equal("hard")
	assert_array(story.khans[6]["deck"]).contains(["rostam", "sohrab"])
	assert_int((story.khans[6]["locations"] as Array).size()).is_equal(3)


func test_khan_14_opens_chapter_3_and_21_finishes_it() -> void:
	var save: SaveData = SaveData.new()
	save.story_khan = 13
	assert_bool(StoryData.chapter_open(2, save)).is_false()
	StoryRun.apply_result(save, 14, true)
	assert_bool(StoryData.chapter_open(2, save)).is_true()
	assert_bool(StoryData.is_unlocked(15, save)).is_true()
	assert_bool(StoryData.is_unlocked(16, save)).is_false()
	assert_int(StoryData.chapter_of(15)).is_equal(2)
	assert_int(StoryData.local_khan(21)).is_equal(7)
	save.story_khan = 20
	StoryRun.apply_result(save, 21, true)
	assert_int(save.story_khan).is_equal(21)
	StoryRun.apply_result(save, 21, true)
	assert_int(save.story_khan).is_equal(21) # بردِ دوباره چیزی باز نمی‌کند


func test_last_chapter_is_valid_and_ends_with_the_farr_thief() -> void:
	var story: StoryData = StoryData.load_index(3)
	assert_array(story.errors).is_empty()
	assert_bool(story.is_boss(7)).is_true()
	assert_str(story.khans[6]["title_fa"]).is_equal("دیوِ فراموشی")
	var last: int = 0
	for n: int in range(1, 8):
		assert_int(story.base_level(n)).is_greater_equal(last)
		last = story.base_level(n)
	var save: SaveData = SaveData.new()
	save.story_khan = 27
	assert_int(StoryRun.apply_result(save, 28, true, 0, true)).is_equal(StoryRun.BOSS_GEMS)
	assert_int(save.story_khan).is_equal(28)
	StoryRun.apply_result(save, 28, true)
	assert_int(save.story_khan).is_equal(28)
	StoryRun.just_won = 0


func test_the_last_two_chapters_go_on_after_the_book_and_do_not_spoil_it() -> void:
	for i: int in [4, 5]:
		var story: StoryData = StoryData.load_index(i)
		assert_array(story.errors).is_empty()
		assert_bool(story.is_boss(7)).is_true()
		assert_str(story.title_fa).not_contains("مهیار") # نام فصل قفل هم روی نقشه پیداست
		for k: Dictionary in story.khans:
			assert_str(str(k["title_fa"])).not_contains("مهیار")
	var save: SaveData = SaveData.new()
	save.story_khan = 41
	StoryRun.apply_result(save, 42, true, 0, true)
	StoryRun.apply_result(save, 42, true)
	assert_int(save.story_khan).is_equal(SaveData.MAX_KHAN)
	StoryRun.just_won = 0


func test_chapter_3_khan_makes_story_session() -> void:
	var old_khan: int = StoryRun.current_khan
	var old_path: String = StoryRun.save_path
	StoryRun.save_path = "user://story_ch3_test.json"
	StoryRun.current_khan = 21
	assert_object(StoryRun.make_session()).is_not_null()
	assert_str(str(StoryRun.taunts.get("start", ""))).is_not_empty()
	StoryRun.current_khan = old_khan
	StoryRun.save_path = old_path


func test_chapter_2_khan_makes_story_session() -> void:
	var old_khan: int = StoryRun.current_khan
	var old_path: String = StoryRun.save_path
	var path: String = "user://story_ch2_test.json"
	StoryRun.save_path = path
	StoryRun.current_khan = 14
	var session: MatchSession = StoryRun.make_session()
	assert_object(session).is_not_null()
	assert_str(str(StoryRun.taunts.get("start", ""))).is_not_empty()
	for loc: LocationState in session.state.locations:
		assert_bool(["damavand", "bisotun", "takht_jamshid"].has(loc.def_id)).is_true()
	StoryRun.current_khan = old_khan
	StoryRun.save_path = old_path
	for p: String in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
