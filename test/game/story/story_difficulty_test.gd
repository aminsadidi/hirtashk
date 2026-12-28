extends GdUnitTestSuite
## سختی تطبیقی داستان: ریاضی انتخاب سطح، به‌روزرسانی مهارت/رشته، ذخیره و ساخت بات.

var _d: StoryDifficulty


func before_test() -> void:
	_d = StoryDifficulty.load_default()


func test_config_loads_and_a_new_player_starts_at_the_start_level() -> void:
	assert_object(_d).is_not_null()
	assert_int(_d.effective_skill(0)).is_equal(_d.elo_of(_d.start_level))
	assert_int(_d.elo_of(10)).is_greater(_d.elo_of(1))


func test_invalid_config_is_rejected() -> void:
	var bad: Dictionary = {"start_level": 0}
	assert_array(StoryDifficulty.validate(bad, [])).is_not_empty()


func test_normal_level_follows_skill_and_streak() -> void:
	var mid: int = _d.normal_level(5, _d.elo_of(5), 0)
	assert_int(mid).is_equal(5)
	assert_int(_d.normal_level(5, _d.elo_of(5), _d.streak_cap)).is_greater(mid)
	assert_int(_d.normal_level(5, _d.elo_of(5), -_d.streak_cap)).is_less(mid)


func test_normal_level_is_clamped_to_band_and_range() -> void:
	assert_int(_d.normal_level(2, _d.skill_max, _d.streak_cap)).is_equal(5)
	assert_int(_d.normal_level(8, _d.skill_min, -_d.streak_cap)).is_equal(5)
	assert_int(_d.normal_level(1, _d.skill_min, -_d.streak_cap)).is_equal(1)
	assert_int(_d.normal_level(9, _d.skill_max, _d.streak_cap)).is_equal(10)


func test_boss_is_slow_with_floor_and_cap() -> void:
	var mid: int = _d.elo_of(3)
	assert_int(_d.boss_level(6, mid, 0)).is_equal(6)
	assert_int(_d.boss_level(6, mid, 1)).is_equal(6)
	assert_int(_d.boss_level(6, mid, 2)).is_equal(5)
	assert_int(_d.boss_level(6, mid, 4)).is_equal(4)
	assert_int(_d.boss_level(6, mid, 50)).is_equal(6 - _d.boss_max_drop) # هیچ‌کس پشت باس گیر نمی‌کند
	assert_int(_d.boss_level(6, _d.skill_max, 0)).is_equal(7)
	assert_int(_d.boss_level(10, _d.skill_max, 0)).is_equal(10)
	assert_int(_d.boss_level(1, mid, 50)).is_equal(1)
	# مهارت بالا فقط وقتی باس تازه است بالا می‌برد و هیچ‌وقت بیش از +۱.
	assert_int(_d.boss_level(6, _d.skill_max, 2)).is_equal(5)


func test_skill_update_uses_bigger_k_for_normal_than_boss() -> void:
	var skill: int = _d.elo_of(3)
	var normal_gain: int = _d.updated_skill(skill, 3, true, false) - skill
	var boss_gain: int = _d.updated_skill(skill, 3, true, true) - skill
	assert_int(normal_gain).is_greater(boss_gain)
	assert_int(boss_gain).is_greater(0)
	assert_int(_d.updated_skill(skill, 3, false, false)).is_less(skill)
	# بردن از سطح بالاتر بیشتر می‌دهد.
	assert_int(_d.updated_skill(skill, 9, true, false)).is_greater(_d.updated_skill(skill, 1, true, false))
	assert_int(_d.updated_skill(_d.skill_max, 10, true, false)).is_equal(_d.skill_max)
	assert_int(_d.updated_skill(_d.skill_min, 1, false, false)).is_equal(_d.skill_min)


func test_streak_update() -> void:
	assert_int(_d.updated_streak(0, true)).is_equal(1)
	assert_int(_d.updated_streak(2, true)).is_equal(3)
	assert_int(_d.updated_streak(2, false)).is_equal(-1)
	assert_int(_d.updated_streak(-3, true)).is_equal(1)
	assert_int(_d.updated_streak(-3, false)).is_equal(-4)
	assert_int(_d.updated_streak(_d.streak_cap, true)).is_equal(_d.streak_cap)
	assert_int(_d.updated_streak(-_d.streak_cap, false)).is_equal(-_d.streak_cap)


func test_old_save_loads_with_defaults() -> void:
	var s: SaveData = SaveData.from_dict({"version": 3, "story_khan": 4, "wins": 2})
	assert_int(s.story_skill).is_equal(0)
	assert_int(s.story_streak).is_equal(0)
	assert_dict(s.boss_losses).is_empty()
	assert_int(_d.effective_skill(s.story_skill)).is_equal(_d.elo_of(_d.start_level))


func test_save_round_trip_and_sanitising() -> void:
	var s: SaveData = SaveData.new()
	s.story_skill = 1150
	s.story_streak = -2
	s.boss_losses = {"7": 3}
	var back: SaveData = SaveData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_int(back.story_skill).is_equal(1150)
	assert_int(back.story_streak).is_equal(-2)
	assert_int(int(back.boss_losses["7"])).is_equal(3)
	var junk: SaveData = SaveData.from_dict({"story_skill": "x", "story_streak": 99999, "boss_losses": {"a": 2, "7": -1, "8": 4}})
	assert_int(junk.story_skill).is_equal(0)
	assert_int(junk.story_streak).is_equal(SaveData.MAX_STREAK)
	assert_dict(junk.boss_losses).is_equal({"8": 4})


func test_make_bot_is_expert_with_chosen_level() -> void:
	var story: StoryData = StoryData.load_chapter()
	var save: SaveData = SaveData.new()
	var bot: Bot = story.make_bot(6, 11, story.level_for(6, 6, save))
	assert_object(bot).is_instanceof(ExpertBot)
	assert_int((bot as ExpertBot).profile.level).is_equal(story.level_for(6, 6, save))
	save.story_skill = _d.skill_max
	save.story_streak = _d.streak_cap
	assert_int(story.level_for(6, 6, save)).is_equal(mini(story.base_level(6) + 3, BotProfile.MAX_LEVEL))
	save.story_skill = _d.skill_min
	save.story_streak = -_d.streak_cap
	assert_int(story.level_for(6, 6, save)).is_equal(story.base_level(6) - 3)
	assert_int((story.make_bot(6, 11) as ExpertBot).profile.level).is_equal(story.base_level(6))


func test_boss_level_from_save_counter() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_bool(story.is_boss(7)).is_true()
	assert_bool(story.is_boss(6)).is_false()
	var save: SaveData = SaveData.new()
	var base: int = story.base_level(7)
	assert_int(story.level_for(7, 7, save)).is_equal(base)
	save.boss_losses["7"] = 2
	assert_int(story.level_for(7, 7, save)).is_equal(base - 1)


func test_personality_is_seeded_and_fixed_when_given() -> void:
	var story: StoryData = StoryData.load_chapter()
	assert_str(story.personality_for(2, 5)).is_equal(story.personality_for(2, 5))
	story.khans[1]["personality"] = "trickster"
	assert_str(story.personality_for(2, 99)).is_equal("trickster")


func test_apply_result_updates_hidden_state() -> void:
	var save: SaveData = SaveData.new()
	StoryRun.apply_result(save, 2, true, 3, false)
	assert_int(save.story_skill).is_greater(_d.elo_of(_d.start_level))
	assert_int(save.story_streak).is_equal(1)
	StoryRun.apply_result(save, 7, false, 6, true)
	StoryRun.apply_result(save, 7, false, 6, true)
	assert_int(int(save.boss_losses["7"])).is_equal(2)
	assert_int(save.story_streak).is_equal(-2)
	StoryRun.apply_result(save, 7, true, 5, true)
	assert_bool(save.boss_losses.has("7")).is_false()
	var plain: SaveData = SaveData.new()
	StoryRun.apply_result(plain, 1, true)
	assert_int(plain.story_skill).is_equal(0)


func test_story_validation_of_new_fields() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var cat: BotCatalog = BotCatalog.new()
	cat.load_all(db)
	assert_array(StoryData._check_difficulty("x", {"level": 4}, cat)).is_empty()
	assert_array(StoryData._check_difficulty("x", {}, cat)).has_size(1)
	assert_array(StoryData._check_difficulty("x", {"level": 11}, cat)).has_size(1)
	assert_array(StoryData._check_difficulty("x", {"level": 4, "boss": "yes"}, cat)).has_size(1)
	assert_array(StoryData._check_difficulty("x", {"level": 4, "personality": "nope"}, cat)).has_size(1)
	assert_array(StoryData._check_difficulty("x", {"level": 4, "personality": "trickster", "boss": true}, cat)).is_empty()
	for i: int in 3:
		var story: StoryData = StoryData.load_index(i)
		assert_array(story.errors).is_empty()
		assert_bool(story.is_boss(7)).is_true()
