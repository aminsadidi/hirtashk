extends GdUnitTestSuite
## کاتالوگ بات‌ها: سطح‌ها، شخصیت‌ها، دسته‌ها و برآکت‌ها سالم و قانونی‌اند.

var _db: ContentDb
var _cat: BotCatalog


func before_test() -> void:
	_db = TestFixture.db()
	_cat = BotCatalog.new()


func test_catalog_loads_without_errors() -> void:
	assert_array(_cat.load_all(_db)).is_empty()
	assert_int(_cat.levels.size()).is_equal(10)
	assert_int(_cat.personalities.size()).is_greater_equal(4)
	assert_int(_cat.decks.size()).is_greater_equal(10)


func test_every_deck_is_legal() -> void:
	_cat.load_all(_db)
	for d: Dictionary in _cat.decks:
		var cfg: MatchConfig = TestFixture.config()
		cfg.decks = [_cat.deck_cards(String(d["id"])), _cat.deck_cards(String(d["id"]))]
		assert_array(RulesEngine.validate_config(cfg)).override_failure_message("deck %s" % d["id"]).is_empty()
	for t: int in range(1, 6):
		assert_int(_cat.pick_deck(t, Pcg32.new(t)).size()).is_equal(12)


func test_profiles_for_every_level_and_personality() -> void:
	_cat.load_all(_db)
	for lvl: int in range(1, 11):
		for pe: Dictionary in _cat.personalities:
			var p: BotProfile = _cat.profile(lvl, String(pe["id"]))
			assert_object(p).is_not_null()
			assert_int(p.level).is_equal(lvl)
			assert_int(p.sim_budget).is_greater_equal(BotProfile.MIN_BUDGET)
	assert_object(_cat.profile(11)).is_null()
	assert_object(_cat.profile(1, "nope")).is_null()


func test_profile_validation_rejects_bad_input() -> void:
	_cat.load_all(_db)
	var bad: Dictionary = _cat.levels[0].duplicate()
	bad["beam"] = 0
	assert_array(BotProfile.validate_level(bad)).is_not_empty()
	bad = _cat.levels[0].duplicate()
	bad.erase("samples")
	assert_array(BotProfile.validate_level(bad)).is_not_empty()
	assert_object(BotProfile.from_dict(bad, _cat.personalities[0])).is_null()


func test_trickster_bluffs_more_than_defensive() -> void:
	_cat.load_all(_db)
	assert_int(_cat.profile(8, "trickster").bluff_permille).is_greater(_cat.profile(8, "defensive").bluff_permille)


func test_levels_elo_strictly_increasing() -> void:
	_cat.load_all(_db)
	for i: int in range(1, 10):
		assert_int(int(_cat.levels[i]["elo"])).is_greater(int(_cat.levels[i - 1]["elo"]))


func test_brackets_sorted_and_first_is_new_player() -> void:
	_cat.load_all(_db)
	assert_int(int(_cat.bracket_for(0)["max_story_khan"])).is_equal(0)
	for i: int in range(1, _cat.brackets.size()):
		assert_int(int(_cat.brackets[i]["min_matches"])).is_greater(int(_cat.brackets[i - 1]["min_matches"]))
		assert_int(int(_cat.brackets[i]["max_story_khan"])).is_greater_equal(int(_cat.brackets[i - 1]["max_story_khan"]))
