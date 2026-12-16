extends GdUnitTestSuite

const STARTER: Array[String] = ["kaveh", "rakhsh", "esfandiyar", "rostam", "parsi_archer", "javidan",
	"shah_abbas", "dariush", "chapar", "sattar_khan", "amir_kabir", "topchi"]

var db: ContentDb


func before_test() -> void:
	db = ContentDb.new()
	db.load_all()


func _config() -> MatchConfig:
	var c: MatchConfig = MatchConfig.new()
	c.db = db
	c.decks = [STARTER.duplicate(), STARTER.duplicate()]
	return c


func test_same_seed_identical_state() -> void:
	var a: MatchState = RulesEngine.new_match(_config(), 42)
	var b: MatchState = RulesEngine.new_match(_config(), 42)
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_different_seed_differs() -> void:
	var a: MatchState = RulesEngine.new_match(_config(), 1)
	var b: MatchState = RulesEngine.new_match(_config(), 2)
	assert_dict(a.to_dict()).is_not_equal(b.to_dict())


func test_setup_shape() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), 7)
	assert_int(s.turn).is_equal(0)
	assert_int(s.locations.size()).is_equal(3)
	var ids: Dictionary = {}
	for l: LocationState in s.locations:
		ids[l.def_id] = true
		assert_bool(l.revealed).is_false()
	assert_int(ids.size()).is_equal(3)
	for p: PlayerState in s.players:
		assert_int(p.hand.size()).is_equal(3)
		assert_int(p.deck.size()).is_equal(9)
	var uids: Dictionary = {}
	for p: PlayerState in s.players:
		for c: CardInstance in p.hand + p.deck:
			uids[c.uid] = true
	assert_int(uids.size()).is_equal(24)


func test_card_instance_power_from_def() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), 7)
	for c: CardInstance in s.players[0].hand + s.players[0].deck:
		assert_int(c.power_base).is_equal((db.cards[c.def_id] as CardDef).power)
		assert_int(c.power_mods).is_equal(0)
		assert_int(c.owner).is_equal(0)


func test_roundtrip_via_json() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), 42)
	var d: Dictionary = ContentDb.normalize(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_dict(MatchState.from_dict(d).to_dict()).is_equal(s.to_dict())


func test_roundtrip_continues_rng() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), 42)
	var copy: MatchState = MatchState.from_dict(s.to_dict())
	assert_int(copy.rng.next_u32()).is_equal(s.rng.next_u32())


func test_deck_of_11_rejected() -> void:
	var c: MatchConfig = _config()
	c.decks[0] = STARTER.slice(0, 11)
	assert_array(RulesEngine.validate_config(c)).is_not_empty()
	assert_object(RulesEngine.new_match(c, 1)).is_null()


func test_duplicate_card_rejected() -> void:
	var c: MatchConfig = _config()
	var deck: Array = STARTER.duplicate()
	deck[11] = "kaveh"
	c.decks[1] = deck
	var errs: Array[String] = RulesEngine.validate_config(c)
	assert_bool("kaveh" in errs[0]).is_true()
	assert_object(RulesEngine.new_match(c, 1)).is_null()


func test_unknown_card_and_commander_rejected() -> void:
	var c: MatchConfig = _config()
	c.decks[0][0] = "nobody"
	c.commanders[1] = "nobody"
	assert_int(RulesEngine.validate_config(c).size()).is_equal(2)


func test_location_pool_respected() -> void:
	var c: MatchConfig = _config()
	c.location_pool = ["damavand", "arg_bam", "bisotun"]
	var s: MatchState = RulesEngine.new_match(c, 3)
	var ids: Array = []
	for l: LocationState in s.locations:
		ids.append(l.def_id)
	ids.sort()
	assert_array(ids).is_equal(["arg_bam", "bisotun", "damavand"])


func test_big_seed_survives_json() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), -123456789012345678)
	var d: Dictionary = ContentDb.normalize(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_int(MatchState.from_dict(d).seed_value).is_equal(-123456789012345678)


func test_populated_state_roundtrip() -> void:
	var s: MatchState = RulesEngine.new_match(_config(), 5)
	s.turn = 3
	s.locations[0].revealed = true
	s.locations[0].extra_slots = [1, 0]
	var played: CardInstance = s.players[0].hand.pop_front()
	played.power_mods = -2
	s.locations[0].cards[0].append(played)
	s.players[1].graveyard.append(s.players[1].hand.pop_front())
	s.players[1].farman_used = true
	var d: Dictionary = ContentDb.normalize(JSON.parse_string(JSON.stringify(s.to_dict())))
	var back: MatchState = MatchState.from_dict(d)
	assert_dict(back.to_dict()).is_equal(s.to_dict())
	assert_int(back.locations[0].cards[0][0].power()).is_equal(played.power_base - 2)


func test_bad_start_hand_and_shape_rejected() -> void:
	var c: MatchConfig = _config()
	c.start_hand = 13
	assert_array(RulesEngine.validate_config(c)).is_not_empty()
	c.start_hand = -1
	assert_array(RulesEngine.validate_config(c)).is_not_empty()
	c = _config()
	c.decks = [STARTER.duplicate()]
	assert_array(RulesEngine.validate_config(c)).is_not_empty()
	c = _config()
	c.decks[0] = [5] + STARTER.slice(1)
	assert_array(RulesEngine.validate_config(c)).is_not_empty()


func test_repeated_unknown_card_reported_as_unknown_each_time() -> void:
	var c: MatchConfig = _config()
	c.decks[0][0] = "nobody"
	c.decks[0][1] = "nobody"
	for e: String in RulesEngine.validate_config(c):
		assert_bool("تکراری" in e).is_false()
