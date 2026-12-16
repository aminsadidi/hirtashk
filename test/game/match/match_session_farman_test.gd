extends GdUnitTestSuite
## MatchSession: فرمان فرمانده (هدف، نامزدها، صف و پاک کردن) برای هر پنج فرمانده.


func _session(commander: String, seed_value: int = 7) -> MatchSession:
	return MatchSession.start(seed_value, BotSim.DECK, BotSim.DECK, [commander, "hirtashk"])


func _cheap_card(s: MatchSession) -> CardInstance:
	for c: CardInstance in s.state.players[0].hand:
		if RulesEngine.card_cost(s.state, c) <= s.state.players[0].farr:
			return c
	return null


## تا وقتی حریف کارت رو‌شده دارد نوبت می‌دهد.
func _until_enemy_card(s: MatchSession) -> void:
	for i: int in 5:
		for loc: LocationState in s.state.locations:
			if not loc.cards[1].is_empty():
				return
		s.end_turn()


func test_target_kinds() -> void:
	assert_str(_session("hirtashk").farman_target_kind()).is_equal("chosen_card_mine")
	assert_str(_session("artemisia").farman_target_kind()).is_equal("chosen_card_mine")
	assert_str(_session("gordafarid").farman_target_kind()).is_equal("chosen_card_enemy")
	assert_str(_session("zal").farman_target_kind()).is_equal("chosen_destroyed_card_mine")
	assert_str(_session("pourya_vali").farman_target_kind()).is_empty()


func test_only_artemisia_needs_location() -> void:
	assert_bool(_session("artemisia").farman_needs_location()).is_true()
	assert_bool(_session("hirtashk").farman_needs_location()).is_false()
	assert_bool(_session("zal").farman_needs_location()).is_false()


func test_hirtashk_targets_own_played_card() -> void:
	var s: MatchSession = _session("hirtashk")
	assert_array(s.farman_candidates()).is_empty() # هنوز کارتی روی تخته نیست
	var c: CardInstance = _cheap_card(s)
	assert_bool(s.play(c.uid, 0)).is_true()
	assert_array(s.farman_candidates()).contains_exactly([c.uid])
	assert_bool(s.set_farman(c.uid, 0)).is_true()
	assert_bool(s.farman_pending()).is_true()
	assert_bool(s.can_farman()).is_false()
	assert_int(s.farr_left()).is_equal(1 - RulesEngine.card_cost(s.state, c)) # فرمان رایگان است
	s.end_turn()
	assert_bool(s.state.players[0].farman_used).is_true()
	assert_bool(s.can_farman()).is_false()


func test_set_farman_rejects_bad_target_and_clear_works() -> void:
	var s: MatchSession = _session("hirtashk")
	assert_bool(s.set_farman(99999, 0)).is_false()
	var c: CardInstance = _cheap_card(s)
	s.play(c.uid, 0)
	assert_bool(s.set_farman(c.uid, 0)).is_true()
	s.clear_farman()
	assert_bool(s.farman_pending()).is_false()
	assert_bool(s.can_farman()).is_true()
	assert_int(s.pending.size()).is_equal(1) # کارت می‌ماند


func test_unplay_drops_farman_on_that_card() -> void:
	var s: MatchSession = _session("hirtashk")
	var c: CardInstance = _cheap_card(s)
	s.play(c.uid, 0)
	s.set_farman(c.uid, 0)
	assert_bool(s.unplay(c.uid)).is_true()
	assert_bool(s.farman_pending()).is_false()
	assert_array(s.pending).is_empty()


func test_artemisia_needs_destination_other_than_current() -> void:
	var s: MatchSession = _session("artemisia")
	var c: CardInstance = _cheap_card(s)
	s.play(c.uid, 0)
	assert_array(s.farman_candidates()).contains_exactly([c.uid])
	assert_array(s.farman_locations(c.uid)).not_contains([0])
	assert_bool(s.set_farman(c.uid, 0)).is_false()
	assert_bool(s.set_farman(c.uid, 1)).is_true()


func test_pourya_vali_needs_no_target() -> void:
	var s: MatchSession = _session("pourya_vali")
	assert_array(s.farman_candidates()).is_empty()
	assert_bool(s.can_farman()).is_true()
	assert_bool(s.set_farman(0, 0)).is_true()
	assert_bool(s.farman_pending()).is_true()
	s.end_turn()
	assert_bool(s.state.players[0].farman_used).is_true()


func test_gordafarid_targets_enemy_cards() -> void:
	var s: MatchSession = _session("gordafarid", 5)
	assert_array(s.farman_candidates()).is_empty()
	_until_enemy_card(s)
	if s.state.phase != MatchState.PHASE_ACTION:
		return
	var enemy: Array[int] = s.farman_candidates()
	for uid: int in enemy:
		assert_object(RulesEngine.board_card(s.state, 1, uid)).is_not_null()
	if enemy.is_empty():
		return # همه‌ی کارت‌های حریف پنهان‌اند
	assert_bool(s.set_farman(enemy[0], 0)).is_true()


func test_zal_candidates_are_graveyard_cards() -> void:
	var s: MatchSession = _session("zal")
	assert_array(s.farman_candidates()).is_empty()
	var dead: CardInstance = s.state.players[0].hand.pop_back()
	s.state.players[0].graveyard.append(dead)
	assert_array(s.farman_candidates()).contains_exactly([dead.uid])
	assert_bool(s.set_farman(dead.uid, 0)).is_true()
	var events: Array[GameEvent] = s.end_turn()
	assert_bool(events.any(func(e: GameEvent) -> bool: return e.type == "card_returned")).is_true()
	assert_array(s.state.players[0].graveyard).is_empty()


func test_candidates_empty_after_use() -> void:
	var s: MatchSession = _session("hirtashk")
	var c: CardInstance = _cheap_card(s)
	s.play(c.uid, 0)
	s.set_farman(c.uid, 0)
	s.end_turn()
	assert_array(s.farman_candidates()).is_empty()
	assert_bool(s.set_farman(c.uid, 0)).is_false()
