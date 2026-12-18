extends GdUnitTestSuite
## کلکسیون محتمل بات و دسته/فرمانده/نامه‌ی سازگار با تجربه‌ی بازیکن.

var _db: ContentDb
var _cat: BotCatalog


func before_test() -> void:
	_db = TestFixture.db()
	_cat = BotCatalog.new()
	_cat.load_all(_db)


func test_new_player_owns_only_starter() -> void:
	var owned: Array[String] = BotCollection.simulate(0, 7, _db)
	var starter: Array[String] = Profile.STARTER.duplicate()
	starter.sort()
	assert_array(owned).is_equal(starter)


func test_collection_grows_and_is_deterministic() -> void:
	var a: Array[String] = BotCollection.simulate(120, 3, _db)
	assert_array(a).is_equal(BotCollection.simulate(120, 3, _db))
	assert_int(a.size()).is_greater(12)
	assert_int(BotCollection.simulate(300, 3, _db).size()).is_greater_equal(a.size())


func test_deck_is_legal_subset_of_collection_and_deterministic() -> void:
	for matches: int in [0, 5, 25, 60, 120, 300]:
		for tier: int in range(1, 6):
			for seed_value: int in 4:
				var owned: Array[String] = BotCollection.simulate(matches, seed_value, _db)
				var deck: Array[String] = _cat.deck_for(tier, owned, Pcg32.new(seed_value))
				assert_array(deck).is_equal(_cat.deck_for(tier, owned, Pcg32.new(seed_value)))
				assert_int(deck.size()).is_equal(12)
				for c: String in deck:
					assert_bool(owned.has(c)).override_failure_message("%s not owned (m=%d t=%d)" % [c, matches, tier]).is_true()
				var cfg: MatchConfig = TestFixture.config()
				cfg.decks = [deck, deck]
				assert_array(RulesEngine.validate_config(cfg)).is_empty()


func test_starter_only_gives_starter_deck() -> void:
	var owned: Array[String] = BotCollection.simulate(0, 1, _db)
	var starter: Array[String] = Profile.STARTER.duplicate()
	starter.sort()
	for tier: int in range(1, 6):
		var deck: Array[String] = _cat.deck_for(tier, owned, Pcg32.new(tier))
		deck.sort()
		assert_array(deck).is_equal(starter)


func test_deck_for_too_small_collection_is_empty() -> void:
	var few: Array[String] = ["kaveh", "rakhsh"]
	assert_array(_cat.deck_for(3, few, Pcg32.new(1))).is_empty()


func test_commander_and_letter_respect_khan() -> void:
	for khan: int in range(0, 9):
		for seed_value: int in 10:
			var rng: Pcg32 = Pcg32.new(seed_value)
			assert_bool(Unlocks.commander_unlocked(_cat.commander_for(khan, rng), khan)).is_true()
			assert_bool(Unlocks.letter_unlocked(_cat.letter_for(khan, rng), khan)).is_true()
	assert_str(_cat.commander_for(0, Pcg32.new(5))).is_equal("hirtashk")
	assert_str(_cat.letter_for(0, Pcg32.new(5))).is_equal("simorgh_letter")
