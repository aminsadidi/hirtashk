extends GdUnitTestSuite
## FarmanTargeting: ماشین حالت انتخاب هدف فرمان (بدون صحنه).

const Mode: Variant = FarmanTargeting.Mode


func _session(commander: String) -> MatchSession:
	return MatchSession.start(7, BotSim.DECK, BotSim.DECK, [commander, "hirtashk"])


func _play_card(s: MatchSession) -> int:
	for c: CardInstance in s.state.players[0].hand:
		if RulesEngine.card_cost(s.state, c) <= s.state.players[0].farr:
			s.play(c.uid, 0)
			return c.uid
	return 0


func test_no_target_commander_queues_immediately_and_toggles() -> void:
	var s: MatchSession = _session("pourya_vali")
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	assert_int(t.mode).is_equal(Mode.IDLE) # هنوز کارتی روی زمین نیست
	_play_card(s)
	t.press_button()
	assert_int(t.mode).is_equal(Mode.QUEUED)
	assert_bool(s.farman_pending()).is_true()
	t.press_button()
	assert_int(t.mode).is_equal(Mode.IDLE)
	assert_bool(s.farman_pending()).is_false()


func test_card_target_flow() -> void:
	var s: MatchSession = _session("hirtashk")
	var uid: int = _play_card(s)
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	assert_int(t.mode).is_equal(Mode.PICK_CARD)
	assert_array(t.cards()).contains_exactly([uid])
	assert_bool(t.pick_card(uid + 1000)).is_false()
	assert_int(t.mode).is_equal(Mode.PICK_CARD)
	assert_bool(t.pick_card(uid)).is_true()
	assert_int(t.mode).is_equal(Mode.QUEUED)
	assert_bool(s.farman_pending()).is_true()


func test_cancel_by_button_or_cancel() -> void:
	var s: MatchSession = _session("hirtashk")
	_play_card(s)
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	t.press_button()
	assert_int(t.mode).is_equal(Mode.IDLE)
	t.press_button()
	t.cancel()
	assert_int(t.mode).is_equal(Mode.IDLE)
	assert_array(t.cards()).is_empty()
	assert_bool(s.farman_pending()).is_false()


func test_artemisia_picks_card_then_location() -> void:
	var s: MatchSession = _session("artemisia")
	var uid: int = _play_card(s)
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	assert_bool(t.pick_card(uid)).is_true()
	assert_int(t.mode).is_equal(Mode.PICK_LOCATION)
	assert_array(t.locations()).not_contains([0])
	assert_bool(t.pick_location(0)).is_false()
	assert_bool(t.pick_location(1)).is_true()
	assert_int(t.mode).is_equal(Mode.QUEUED)
	assert_bool(s.farman_pending()).is_true()


func test_button_does_nothing_without_targets_or_after_use() -> void:
	var s: MatchSession = _session("hirtashk")
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	assert_int(t.mode).is_equal(Mode.IDLE) # هدفی روی تخته نیست
	var uid: int = _play_card(s)
	s.set_farman(uid, 0)
	s.end_turn()
	t.sync()
	t.press_button()
	assert_int(t.mode).is_equal(Mode.IDLE)


func test_sync_returns_to_idle_when_pending_cleared() -> void:
	var s: MatchSession = _session("pourya_vali")
	var t: FarmanTargeting = FarmanTargeting.new(s)
	t.press_button()
	s.clear_farman()
	t.sync()
	assert_int(t.mode).is_equal(Mode.IDLE)
