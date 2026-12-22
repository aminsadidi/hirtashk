extends GdUnitTestSuite
## پیشنهاد دسته پس از باخت: چه وقت می‌آید و چه چیزی را عوض می‌کند.

const PATH: String = "user://stronger_deck_test.json"
const NEW: Array[String] = ["shapur", "takhti", "sohrab", "ayyar", "fereydun"]


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _player(extra: Array) -> SaveData:
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(1, PlayerData.content())
	save.deck.assign(Profile.STARTER)
	for id: String in extra:
		save.player.collection.add_card(id)
	PlayerData.save(save, PATH)
	return save


func test_new_player_without_new_cards_gets_no_offer() -> void:
	_player([])
	assert_bool(StrongerDeck.available(PATH)).is_false()
	_player(NEW.slice(0, 4))
	assert_bool(StrongerDeck.available(PATH)).is_false()


func test_taking_it_keeps_the_old_deck_and_ends_the_offer() -> void:
	_player(NEW)
	assert_bool(StrongerDeck.available(PATH)).is_true()
	StrongerDeck.take(PATH)
	var save: SaveData = PlayerData.load(PATH)
	assert_int(save.deck_slot).is_equal(1)
	assert_array(save.deck).contains(["shapur"])
	assert_bool(PlayerData.deck_valid(save.deck, save.player.collection)).is_true()
	assert_array(save.deck_slots[0]).contains_exactly_in_any_order(Profile.STARTER)
	assert_bool(StrongerDeck.available(PATH)).is_false()


func test_own_deck_or_full_slots_are_left_alone() -> void:
	var save: SaveData = _player(NEW)
	save.deck[0] = "shapur"
	PlayerData.save(save, PATH)
	assert_bool(StrongerDeck.available(PATH)).is_false()
	save = _player(NEW)
	save.deck_slots[1] = Profile.STARTER.duplicate()
	save.deck_slots[2] = Profile.STARTER.duplicate()
	PlayerData.save(save, PATH)
	assert_bool(StrongerDeck.available(PATH)).is_false()
	StrongerDeck.take(PATH)
	assert_int(PlayerData.load(PATH).deck_slot).is_equal(0)
