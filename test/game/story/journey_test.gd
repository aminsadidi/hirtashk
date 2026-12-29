extends GdUnitTestSuite
## هفت‌خوان: جان، منزل، توشه، قانون خوان‌ها (Journey و KhanRules).


func _save(khan: int) -> SaveData:
	var s: SaveData = SaveData.new()
	s.story_khan = khan
	Journey.state(s)["owed"] = 0
	return s


func _state(ops: Array, turns: int = 1) -> MatchSession:
	var story: StoryData = StoryData.load_index(0)
	var foe: Array[String] = []
	foe.assign(story.khans[0]["deck"])
	var m: MatchSession = MatchSession.start(7, SaveData.new().deck, foe, [Unlocks.DEFAULT_COMMANDER, "hirtashk"], RandomBot.new(3))
	m.join_journey(ops)
	for i: int in turns - 1:
		m.end_turn()
	return m



func test_the_second_fall_softens_the_road_but_never_an_old_khan() -> void:
	var save: SaveData = SaveData.new()
	save.story_khan = 21
	var khan: int = 22
	assert_int(Journey.mercy(save, khan)).is_equal(0)
	Journey.state(save)["falls"] = 1
	assert_int(Journey.mercy(save, khan)).is_equal(0)
	Journey.state(save)["falls"] = 3
	assert_int(Journey.mercy(save, khan)).is_equal(2)
	Journey.state(save)["falls"] = 40
	assert_int(Journey.mercy(save, khan)).is_equal(3)
	assert_int(Journey.mercy(save, 3)).is_equal(0)


func test_data_is_valid() -> void:
	assert_array(Journey.check(Journey.data(), ContentDb.shared())).is_empty()


func test_check_finds_mistakes() -> void:
	var db: ContentDb = ContentDb.shared()
	assert_array(KhanRules.check({"op": "fly"}, db)).is_not_empty()
	assert_array(KhanRules.check({"op": "guard", "who": "foe", "card": "nobody", "loc": 1}, db)).is_not_empty()
	assert_array(KhanRules.check({"op": "slots", "loc": 9}, db)).is_not_empty()
	assert_array(KhanRules.check({"op": "farr", "turns": [7]}, db)).is_not_empty()


func test_every_talisman_picture_exists() -> void:
	for t: Dictionary in Journey.data()["talismans"]:
		assert_object(BoonRow.art_of(str(t["id"]))).override_failure_message(str(t["id"])).is_not_null()


func test_loss_costs_a_life_and_the_last_one_leads_to_the_rest() -> void:
	var s: SaveData = _save(5) # خوان ۶؛ آخرین منزل خوان ۴ است
	var full: int = Journey.lives(s)
	for i: int in full - 1:
		assert_str(Journey.lost(s, 6)).is_equal("life")
	assert_int(Journey.lives(s)).is_equal(1)
	s.story_stage = 2
	assert_str(Journey.lost(s, 6)).is_equal("fall")
	assert_int(Journey.front(s)).is_equal(4)
	assert_int(s.story_khan).is_equal(5) # باز شدن‌ها هیچ‌وقت پس گرفته نمی‌شود
	assert_int(s.story_stage).is_equal(0)
	assert_int(Journey.lives(s)).is_equal(full + 1)
	assert_array(Journey.offer(s)).has_size(3)


func test_walking_back_up_gives_no_second_reward() -> void:
	var s: SaveData = _save(5)
	Journey.state(s)["back"] = 2
	assert_bool(StoryData.is_unlocked(6, s)).is_false()
	assert_int(StoryRun.apply_result(s, 4, true, 3, true, 1)).is_equal(0)
	assert_int(Journey.front(s)).is_equal(5)
	assert_int(s.story_khan).is_equal(5)
	assert_array(Journey.offer(s)).is_empty()
	StoryRun.apply_result(s, 5, true, 3, false, 1)
	assert_int(Journey.front(s)).is_equal(6)
	assert_bool(StoryData.is_unlocked(6, s)).is_true()


func test_new_khan_owes_a_boon_and_rest_refills() -> void:
	var s: SaveData = _save(2)
	Journey.state(s)["lives"] = 1
	StoryRun.apply_result(s, 3, true, 3, false, 1) # به منزل خوان ۴ رسید
	assert_int(Journey.lives(s)).is_equal(Journey.full_lives(0, 0))
	var three: Array = Journey.offer(s)
	assert_array(three).has_size(3)
	assert_array(Journey.offer(s)).is_equal(three) # تا انتخاب عوض نمی‌شود
	assert_bool(Journey.take(s, "nothing")).is_false()
	assert_bool(Journey.take(s, str(three[0]))).is_true()
	assert_array(Journey.offer(s)).is_empty()
	assert_array(Journey.boons(s)).contains([three[0]])


func test_offer_never_repeats_and_never_joins_a_deck_card() -> void:
	var s: SaveData = _save(3)
	Journey.state(s)["owed"] = 9
	while not Journey.offer(s).is_empty():
		for id: Variant in Journey.offer(s):
			assert_bool(Journey.boons(s).has(id)).is_false()
			if str(id).begins_with(Journey.JOIN):
				assert_bool(s.deck.has(Journey.card_of(str(id)))).is_false()
			else:
				assert_str(BoonRow.text_of(str(id))).is_not_empty()
		Journey.take(s, str(Journey.offer(s)[Journey.boons(s).size() % Journey.offer(s).size()]))
	assert_int(Journey.boons(s).size()).is_equal(9)


func test_next_chapter_starts_fresh() -> void:
	var s: SaveData = _save(6)
	Journey.state(s)["boons"] = ["jam"]
	StoryRun.apply_result(s, 7, true, 3, true, 1)
	assert_array(Journey.boons(s)).is_empty()
	assert_array(Journey.offer(s)).is_empty()
	assert_int(Journey.front(s)).is_equal(8)


func test_old_player_in_the_middle_gets_catch_up_boons() -> void:
	var s: SaveData = SaveData.from_dict({"version": 3, "story_khan": 12})
	assert_int(Journey.front(s)).is_equal(13)
	assert_int(int(Journey.state(s)["owed"])).is_equal(Journey.CATCH_UP)


func test_feather_saves_one_life_between_rests() -> void:
	var s: SaveData = _save(1)
	Journey.boons(s).append("feather")
	var full: int = Journey.lives(s)
	assert_str(Journey.lost(s, 2)).is_equal("feather")
	assert_int(Journey.lives(s)).is_equal(full)
	assert_str(Journey.lost(s, 2)).is_equal("life")


func test_quitting_mid_battle_is_forgiven_once() -> void:
	var s: SaveData = _save(1)
	assert_str(Journey.settle_open(s)).is_equal("")
	Journey.open_battle(s, 2)
	assert_str(Journey.settle_open(s)).is_equal("pardon")
	Journey.open_battle(s, 2)
	assert_str(Journey.settle_open(s)).is_equal("life")


func test_survives_saving_and_damage() -> void:
	var s: SaveData = _save(4)
	Journey.boons(s).append("jam")
	Journey.lost(s, 5)
	var again: SaveData = SaveData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_int(Journey.lives(again)).is_equal(Journey.lives(s))
	assert_array(Journey.boons(again)).is_equal(["jam"])
	for junk: Variant in [null, [], "x", {"boons": 3}, {"chapter": 0, "boons": [], "lives": "a", "back": 99}]:
		var d: Dictionary = s.to_dict()
		d["journey"] = junk
		var broken: SaveData = SaveData.from_dict(d)
		assert_int(Journey.lives(broken)).is_greater(0)
		assert_int(Journey.front(broken)).is_between(1, 5)


func test_gold_round_keeps_rules_but_not_boons() -> void:
	var s: SaveData = _save(SaveData.MAX_KHAN)
	assert_bool(Journey.on_road(s, 4)).is_false()
	assert_array(Journey.ops_for(s, 4)).is_equal(Journey.rule(4)["ops"])
	StoryRun.apply_result(s, 1, false, 10, false, 1)
	assert_str(StoryRun.last_loss).is_equal("")


func test_shield_covers_only_the_player() -> void:
	var out: Array = KhanRules.shielded([{"op": "wound", "who": "both", "n": 2}, {"op": "tire", "who": "me"}, {"op": "farr", "who": "me"}], ["no_wounds"])
	assert_array(out).is_equal([{"op": "wound", "who": "foe", "n": 2}, {"op": "farr", "who": "me"}])


func test_first_turn_rules() -> void:
	var plain: MatchSession = _state([])
	var m: MatchSession = _state([{"op": "guard", "who": "foe", "card": "rakhsh", "loc": 1, "n": 1}, {"op": "draw", "n": 1},
		{"op": "lock_farman"}, {"op": "slots", "loc": 2, "n": -1}, {"op": "farr", "n": 1}, {"op": "join", "card": "simorgh", "at": 0}])
	assert_int(m.state.locations[1].cards[1].size()).is_equal(1)
	assert_int(m.state.players[0].hand.size()).is_equal(plain.state.players[0].hand.size() + 1)
	assert_bool(m.state.players[0].farman_used).is_true()
	assert_int(m.state.locations[2].extra_slots[0]).is_equal(-1)
	assert_int(m.state.players[0].farr).is_equal(plain.state.players[0].farr + 1)
	assert_str(m.state.players[0].deck[0].def_id).is_equal("simorgh")
	var uids: Dictionary = {}
	for c: CardInstance in m.state.players[0].hand + m.state.players[0].deck + m.state.players[1].hand + m.state.players[1].deck + m.state.locations[1].cards[1]:
		assert_bool(uids.has(c.uid)).is_false()
		uids[c.uid] = true


func test_later_turn_rules_wait_for_their_turn() -> void:
	var ops: Array = [{"op": "forget", "turns": [2], "n": 1}, {"op": "late", "turns": [2]}]
	var plain: MatchSession = _state([], 2)
	var m: MatchSession = _state(ops, 1)
	var before: int = m.state.players[0].deck.size()
	m.end_turn()
	assert_int(plain.state.players[0].deck.size()).is_equal(before - 1)
	assert_int(m.state.players[0].deck.size()).is_equal(before - 1) # یکی کشیده شد، یکی فراموش شد، یکی به ته رفت
	assert_int(m.state.players[0].hand.size()).is_equal(plain.state.players[0].hand.size() - 1)


func test_every_khan_can_be_played_to_the_end() -> void:
	for khan: int in range(1, SaveData.MAX_KHAN + 1):
		var m: MatchSession = _state(Journey.rule(khan)["ops"], 6)
		m.end_turn()
		assert_str(m.state.phase).is_equal(MatchState.PHASE_ENDED)
