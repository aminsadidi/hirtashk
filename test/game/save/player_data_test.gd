extends GdUnitTestSuite
## ذخیره‌ی پروفایل و دسته، مهاجرت ذخیره‌ی قدیمی، اعتبار دسته و دراپ صندوق.

const PATH: String = "user://player_data_test.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = PATH


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp", PATH + ".corrupt"]:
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
	assert_str(PlayerData.on_match_end(true)).is_equal("pack_s")
	var d: SaveData = PlayerData.load()
	assert_str(d.player.chests.slots[0]["type"]).is_equal("pack_s")
	assert_int(d.player.welcome).is_equal(1)
	assert_int(d.player.cycle_pos).is_equal(0)


## چهار جای بسته پر است: برد بی‌جایزه نمی‌ماند.
func test_win_with_full_slots_gives_coins() -> void:
	for i: int in ChestSlots.SIZE:
		assert_str(PlayerData.on_match_end(true)).is_not_empty()
	var before: int = PlayerData.load().player.collection.coins
	assert_str(PlayerData.on_match_end(true)).is_empty()
	assert_int(PlayerData.load().player.collection.coins).is_equal(before + PlayerData.FULL_SLOTS_COINS)


func _fresh_profile_dict() -> Dictionary:
	return Profile.new_profile(5, PlayerData.content()).to_dict()


func _write_save(profile: Dictionary, deck: Array = []) -> void:
	var d: Dictionary = {"version": 2, "profile": profile}
	if not deck.is_empty():
		d["deck"] = deck
	_write(JSON.stringify(d))


func test_newer_version_save_is_never_overwritten() -> void:
	var text: String = '{"version": 99, "story_khan": 7, "future": {"x": 1}}'
	_write(text)
	var d: SaveData = PlayerData.load()
	assert_int(d.story_khan).is_equal(0) # بازی با پیش‌فرض در حافظه
	assert_int(PlayerData.save(d)).is_equal(ERR_LOCKED)
	PlayerData.on_match_end(true) # نوشتن رد می‌شود، فایل همان می‌ماند
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(text)
	assert_bool(FileAccess.file_exists(PATH + ".bak")).is_false()
	assert_bool(FileAccess.file_exists(PATH + ".corrupt")).is_false()


func test_malformed_collection_entries_do_not_crash() -> void:
	var prof: Dictionary = _fresh_profile_dict()
	prof["collection"]["cards"]["kaveh"] = {}
	prof["collection"]["cards"]["rostam"] = {"level": 99, "copies": -4}
	prof["collection"]["cards"]["rakhsh"] = 5
	prof["collection"]["cards"]["esfandiyar"] = {"level": "x", "copies": 3.0}
	prof["cycle_pos"] = 99
	_write_save(prof)
	var cards: Dictionary = PlayerData.load().player.collection.cards
	assert_dict(cards["kaveh"]).is_equal({"level": 1, "copies": 0})
	assert_dict(cards["rostam"]).is_equal({"level": Collection.MAX_LEVEL, "copies": 0})
	assert_bool(cards.has("rakhsh")).is_false()
	assert_dict(cards["esfandiyar"]).is_equal({"level": 1, "copies": 3})
	assert_int(PlayerData.load().player.cycle_pos).is_between(0, Profile.CYCLE.size() - 1)


func test_malformed_chest_slots_are_skipped_or_clamped() -> void:
	var prof: Dictionary = _fresh_profile_dict()
	prof["chests"]["slots"] = [{"type": "platinum", "state": "locked", "ready_at": 0}, {"type": "gold"},
		{"type": "wood", "state": "weird", "ready_at": -5}, 7]
	_write_save(prof)
	var slots: Array = PlayerData.load().player.chests.slots
	assert_object(slots[0]).is_null()
	assert_dict(slots[1]).is_equal({"type": "pack_l", "state": "locked", "ready_at": 0})
	assert_dict(slots[2]).is_equal({"type": "pack_s", "state": "locked", "ready_at": 0})
	assert_object(slots[3]).is_null()


## ذخیره‌ی پیش از جدا شدن کارت و سکه: صندوقِ در حال باز شدن با همان زمان بسته‌ی کارت می‌شود و هیچ جایزه‌ای گم نمی‌شود.
func test_old_chests_become_card_packs() -> void:
	var prof: Dictionary = _fresh_profile_dict()
	prof["chests"]["slots"] = [{"type": "wood", "state": "locked", "ready_at": 0}, {"type": "silver", "state": "unlocking", "ready_at": 5000}, null, {"type": "gold", "state": "locked", "ready_at": 0}]
	_write_save(prof)
	var slots: Array = PlayerData.load().player.chests.slots
	assert_dict(slots[0]).is_equal({"type": "pack_s", "state": "locked", "ready_at": 0})
	assert_dict(slots[1]).is_equal({"type": "pack_m", "state": "unlocking", "ready_at": 5000})
	assert_object(slots[2]).is_null()
	assert_str(slots[3]["type"]).is_equal("pack_l")


func test_card_removed_from_data_is_ignored_and_deck_falls_back() -> void:
	var prof: Dictionary = _fresh_profile_dict()
	prof["collection"]["cards"]["old_removed_card"] = {"level": 3, "copies": 9}
	var deck: Array = Profile.STARTER.duplicate()
	deck[0] = "old_removed_card"
	_write_save(prof, deck)
	var d: SaveData = PlayerData.load()
	assert_bool(d.player.collection.owns("old_removed_card")).is_false()
	assert_bool(PlayerData.deck_valid(d.deck, d.player.collection)).is_false()
	assert_array(PlayerData.player_deck()).is_equal(BotSim.DECK)
	assert_object(MatchSession.start_default()).is_not_null()


func test_unreadable_profile_keeps_a_copy_and_uses_good_backup() -> void:
	var good: Dictionary = _fresh_profile_dict()
	good["collection"]["coins"] = 123
	_write('{"version": 2, "profile": ' + JSON.stringify(good) + "}")
	var d: SaveData = PlayerData.load()
	assert_int(PlayerData.save(d)).is_equal(OK)
	assert_int(PlayerData.save(d)).is_equal(OK) # دومی main را به .bak می‌چرخاند
	var bad: String = '{"version": 2, "profile": {"collection": 5}}'
	_write(bad)
	var back: SaveData = PlayerData.load()
	assert_int(back.player.collection.coins).is_equal(123) # از .bak سالم
	assert_str(FileAccess.get_file_as_string(PATH + ".corrupt")).is_equal(bad)


func test_unreadable_profile_without_backup_keeps_corrupt_copy_before_overwrite() -> void:
	var bad: String = '{"version": 2, "wins": 4, "profile": {"collection": 5}}'
	_write(bad)
	var d: SaveData = PlayerData.load()
	PlayerData.save(d)
	assert_str(FileAccess.get_file_as_string(PATH + ".corrupt")).is_equal(bad)
