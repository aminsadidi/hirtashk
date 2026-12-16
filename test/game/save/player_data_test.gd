extends GdUnitTestSuite
## ذخیره‌ی پروفایل و دسته، مهاجرت ذخیره‌ی قدیمی، اعتبار دسته و دراپ صندوق.

const PATH: String = "user://player_data_test.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = PATH


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _write(text: String) -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_new_player_gets_starter_profile_and_deck() -> void:
	var d: SaveData = PlayerData.load()
	assert_int(d.player.collection.cards.size()).is_equal(12)
	assert_array(d.deck).is_equal(Profile.STARTER)
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_round_trip_keeps_profile_deck_and_rng() -> void:
	var d: SaveData = PlayerData.load()
	d.player.collection.coins = 77
	d.player.collection.add_card("simorgh", 3)
	d.deck[0] = "simorgh"
	assert_int(PlayerData.save(d)).is_equal(OK)
	var expected_next: int = Pcg32.from_dict(d.player.rng.to_dict()).next_u32()
	var back: SaveData = PlayerData.load()
	assert_int(back.player.collection.coins).is_equal(77)
	assert_int(back.player.collection.cards["simorgh"]["copies"]).is_equal(3)
	assert_str(back.deck[0]).is_equal("simorgh")
	assert_int(back.player.rng.next_u32()).is_equal(expected_next)


func test_old_save_migrates_with_defaults() -> void:
	_write('{"version": 1, "story_khan": 3, "wins": 2}')
	var d: SaveData = PlayerData.load()
	assert_int(d.story_khan).is_equal(3)
	assert_int(d.wins).is_equal(2)
	assert_array(d.deck).is_equal(Profile.STARTER)
	assert_int(d.player.collection.cards.size()).is_equal(12)


func test_broken_profile_and_deck_fall_back() -> void:
	_write('{"version": 2, "profile": {"collection": 5}, "deck": ["a", 3]}')
	var d: SaveData = PlayerData.load()
	assert_int(d.player.collection.cards.size()).is_equal(12)
	assert_array(d.deck).is_equal(Profile.STARTER)


func test_deck_validation() -> void:
	var col: Collection = PlayerData.load().player.collection
	var deck: Array[String] = Profile.STARTER.duplicate()
	assert_bool(PlayerData.deck_valid(deck, col)).is_true()
	var short: Array[String] = deck.slice(0, 11)
	assert_bool(PlayerData.deck_valid(short, col)).is_false()
	var dup: Array[String] = deck.duplicate()
	dup[1] = dup[0]
	assert_bool(PlayerData.deck_valid(dup, col)).is_false()
	var foreign: Array[String] = deck.duplicate()
	foreign[0] = "simorgh"
	assert_bool(PlayerData.deck_valid(foreign, col)).is_false()


func test_player_deck_uses_saved_when_valid_else_default() -> void:
	var d: SaveData = PlayerData.load()
	d.player.collection.add_card("simorgh")
	d.deck[0] = "simorgh"
	PlayerData.save(d)
	assert_array(PlayerData.player_deck()).contains(["simorgh"])
	d.deck[0] = "zzz"
	PlayerData.save(d)
	assert_array(PlayerData.player_deck()).is_equal(BotSim.DECK)
	assert_object(MatchSession.start_default()).is_not_null()


func test_win_drops_a_chest_and_loss_does_not() -> void:
	assert_str(PlayerData.on_match_end(false)).is_equal("")
	assert_bool(FileAccess.file_exists(PATH)).is_false()
	assert_str(PlayerData.on_match_end(true)).is_equal("wood")
	var d: SaveData = PlayerData.load()
	assert_str(d.player.chests.slots[0]["type"]).is_equal("wood")
	assert_int(d.player.cycle_pos).is_equal(1)
