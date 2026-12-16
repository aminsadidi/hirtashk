extends GdUnitTestSuite
## فصل ۱ داستان: بارگذاری، اعتبار شناسه‌ها، سختی و پیشرفت.


func test_chapter_loads_without_errors() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_array(story.errors).is_empty()
	assert_int(story.khans.size()).is_equal(7)
	assert_str(story.title_fa).is_not_empty()


func test_boss_is_greedy_and_early_khans_random() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_str(story.khans[6]["bot"]).is_equal("greedy")
	for i: int in 3:
		assert_str(story.khans[i]["bot"]).is_equal("random")
	assert_object(story.make_bot(1, 5)).is_instanceof(RandomBot)
	assert_object(story.make_bot(7, 5)).is_instanceof(GreedyBot)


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
