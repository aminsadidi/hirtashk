extends GdUnitTestSuite
## نامه‌های هیرتاشک: فرمان از نامه‌ی مجهز می‌آید؛ نامه‌ی خالی = رفتار قدیمی.


func _board(letter: String, commander: String = "hirtashk") -> MatchState:
	var s: MatchState = TestFixture.plain_board(3)
	s.players[0].commander_id = commander
	s.players[0].letter_id = letter
	return s


func _acts(items: Array) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	out.assign(items)
	return out


func _farman(s: MatchState, a: PlayAction) -> MatchState:
	var r: TurnResult = RulesEngine.resolve_turn(s, _acts([a]), _acts([]))
	assert_str(r.error).is_empty()
	assert_bool(r.state.players[0].farman_used).is_true()
	return r.state


func test_empty_and_simorgh_letter_give_plus_two_to_chosen() -> void:
	for letter: String in ["", "simorgh_letter"]:
		var s: MatchState = _board(letter)
		var c: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
		assert_int(RulesEngine.board_card(_farman(s, PlayAction.make_farman(c.uid)), 0, c.uid).power()).is_equal(5)


func test_kaveh_letter_buffs_cheap_cards_only() -> void:
	var s: MatchState = _board("kaveh_letter")
	var cheap: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var dear: CardInstance = TestFixture.to_board(s, 0, "rostam", 1)
	var result: MatchState = _farman(s, PlayAction.make_farman())
	assert_int(RulesEngine.board_card(result, 0, cheap.uid).power()).is_equal(4)
	assert_int(RulesEngine.board_card(result, 0, dear.uid).power()).is_equal(10)


func test_rostam_letter_buffs_heroes_only() -> void:
	var s: MatchState = _board("rostam_letter")
	var soldier: CardInstance = TestFixture.to_board(s, 0, "javidan", 0)
	var hero: CardInstance = TestFixture.to_board(s, 0, "kaveh", 1)
	var result: MatchState = _farman(s, PlayAction.make_farman())
	assert_int(RulesEngine.board_card(result, 0, soldier.uid).power()).is_equal(3)
	assert_int(RulesEngine.board_card(result, 0, hero.uid).power()).is_equal(2)


func test_letter_is_ignored_for_other_commanders() -> void:
	var s: MatchState = _board("kaveh_letter", "zal")
	assert_str(Farman.ability(s, 0)["effect"]).is_equal("add_power")
	assert_str(Farman.ability(s, 0)["condition"]["era"]).is_equal("myth")


func test_letter_validation_follows_letter_target() -> void:
	var s: MatchState = _board("simorgh_letter")
	assert_str(RulesEngine.validate_actions(s, 0, _acts([PlayAction.make_farman(999)]))).is_equal("bad_target")
	s = _board("kaveh_letter")
	assert_str(RulesEngine.validate_actions(s, 0, _acts([PlayAction.make_farman()]))).is_empty()


func test_new_match_sets_letters_and_rejects_unknown() -> void:
	var cfg: MatchConfig = TestFixture.config()
	cfg.letters = ["kaveh_letter", ""]
	var s: MatchState = RulesEngine.new_match(cfg, 1)
	assert_str(s.players[0].letter_id).is_equal("kaveh_letter")
	assert_str(s.players[1].letter_id).is_empty()
	cfg.letters = ["nope", ""]
	assert_array(RulesEngine.validate_config(cfg)).has_size(1)
	assert_object(RulesEngine.new_match(cfg, 1)).is_null()


func test_to_dict_only_has_letter_when_set() -> void:
	var p: PlayerState = PlayerState.new()
	assert_bool(p.to_dict().has("letter_id")).is_false()
	p.letter_id = "kaveh_letter"
	assert_str(PlayerState.from_dict(p.to_dict()).letter_id).is_equal("kaveh_letter")
	assert_str(PlayerState.from_dict(PlayerState.new().to_dict()).letter_id).is_empty()
