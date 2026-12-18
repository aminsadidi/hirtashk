extends GdUnitTestSuite
## MatchSession: جابه‌جایی و پس‌گرفتن کارت‌های گذاشته‌شده‌ی همین نوبت.


func _session() -> MatchSession:
	var s: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	s.state.players[0].farr = 10
	return s


func _uids(s: MatchSession, n: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in n:
		out.append(s.state.players[0].hand[i].uid)
	return out


func test_is_pending_and_location() -> void:
	var s: MatchSession = _session()
	var uid: int = _uids(s, 1)[0]
	assert_bool(s.is_pending(uid)).is_false()
	assert_int(s.pending_location(uid)).is_equal(-1)
	s.play(uid, 1)
	assert_bool(s.is_pending(uid)).is_true()
	assert_int(s.pending_location(uid)).is_equal(1)


func test_move_pending_keeps_reveal_order() -> void:
	var s: MatchSession = _session()
	var u: Array[int] = _uids(s, 3)
	s.play(u[0], 0)
	s.play(u[1], 0)
	s.play(u[2], 0)
	assert_bool(s.can_move(u[0], 2)).is_true()
	assert_bool(s.move_pending(u[0], 2)).is_true()
	assert_array(s.pending.map(func(a: PlayAction) -> int: return a.card_uid)).contains_exactly(u)
	assert_int(s.pending[0].location).is_equal(2)
	assert_int(s.pending.size()).is_equal(3)


func test_move_pending_rejects_same_location_unknown_card_and_bad_location() -> void:
	var s: MatchSession = _session()
	var u: Array[int] = _uids(s, 2)
	s.play(u[0], 0)
	assert_bool(s.move_pending(u[0], 0)).is_false()
	assert_bool(s.move_pending(u[1], 1)).is_false() # هنوز در دست است
	assert_bool(s.move_pending(u[0], 7)).is_false()
	assert_int(s.pending_location(u[0])).is_equal(0)


func test_move_pending_to_full_location_changes_nothing() -> void:
	var s: MatchSession = _session()
	var u: Array[int] = _uids(s, 1)
	s.play(u[0], 0)
	for i: int in 4:
		s.state.locations[1].cards[0].append(s.state.players[0].deck[i])
	assert_bool(s.move_pending(u[0], 1)).is_false()
	assert_int(s.pending_location(u[0])).is_equal(0)


func test_unplay_restores_farr_and_ignores_unknown() -> void:
	var s: MatchSession = _session()
	var uid: int = _uids(s, 1)[0]
	var full: int = s.farr_left()
	s.play(uid, 0)
	assert_int(s.farr_left()).is_less(full)
	assert_bool(s.unplay(uid)).is_true()
	assert_int(s.farr_left()).is_equal(full)
	assert_bool(s.unplay(uid)).is_false()
	assert_bool(s.is_pending(uid)).is_false()


func test_farman_entry_is_not_a_played_card() -> void:
	var s: MatchSession = _session()
	var uid: int = _uids(s, 1)[0]
	s.play(uid, 0)
	assert_bool(s.set_farman(uid, 0)).is_true()
	assert_bool(s.is_pending(0)).is_false()
	assert_bool(s.unplay(uid)).is_true()
	assert_bool(s.farman_pending()).is_false()
