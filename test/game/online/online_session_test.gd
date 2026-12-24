extends GdUnitTestSuite
## OnlineSession: نمای ردشده، hidden، submit، turn، match_end، رجز و عقب‌نشینی.

var _fake: FakeTransport
var _client: OnlineClient
var _offline: MatchSession
var _session: OnlineSession


func before_test() -> void:
	_offline = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	_fake = FakeTransport.new()
	_client = auto_free(OnlineHelper.connected_client(_fake))
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	_session = OnlineSession.from_start(_client, msg)


func after_test() -> void:
	OnlineHelper.set_account({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://online_test_device"))


func _playable() -> CardInstance:
	for c: CardInstance in _session.state.players[0].hand:
		if RulesEngine.card_cost(_session.state, c) <= _session.state.players[0].farr:
			return c
	return null


func test_view_loads_with_hidden_locations_and_empty_opponent_hand() -> void:
	assert_object(_session).is_not_null()
	assert_bool(_session.state.locations[0].revealed).is_true()
	assert_str(_session.state.locations[1].def_id).is_equal("hidden")
	assert_array(_session.state.players[1].hand).is_empty()
	assert_int(_session.opponent_hand_count).is_equal(_offline.state.players[1].hand.size())
	assert_int(_session.state.players[0].hand.size()).is_equal(_offline.state.players[0].hand.size())
	assert_int(_session.deadline_ms).is_equal(40000)
	assert_float(_session.turn_seconds()).is_equal(30.0)


func test_helpers_work_on_hidden_locations() -> void:
	var c: CardInstance = _playable()
	assert_bool(_session.can_play(c.uid, 1)).is_true() # سنگر پنهان
	assert_bool(_session.play(c.uid, 1)).is_true()
	assert_int(_session.preview().size()).is_equal(3)
	assert_bool(_session.unplay(c.uid)).is_true()


func test_submit_turn_and_match_end() -> void:
	var c: CardInstance = _playable()
	_session.play(c.uid, 0)
	var result: Array = []
	var run: Callable = func() -> void: result.assign(await _session.end_turn_async())
	run.call()
	var sub: Dictionary = _fake.last("submit")
	assert_int(int(sub["turn"])).is_equal(1)
	assert_int((sub["actions"] as Array).size()).is_equal(1)
	assert_int(int(sub["actions"][0]["card_uid"])).is_equal(c.uid)
	assert_int(int(sub["actions"][0]["location"])).is_equal(0)
	# سرور نوبت ۲ را می‌فرستد
	var next: MatchState = _offline.state.copy()
	next.turn = 2
	var events: Array = [{"type": "card_revealed", "data": {"uid": c.uid, "player": 0.0}}]
	_client.handle_text(JSON.stringify({"t": "turn", "view": OnlineHelper.view_of(next), "events": events, "deadline_ms": 25000}))
	assert_int(_session.state.turn).is_equal(2)
	assert_int(result.size()).is_equal(1)
	assert_str((result[0] as GameEvent).type).is_equal("card_revealed")
	assert_int(int((result[0] as GameEvent).data["player"])).is_equal(0)
	assert_array(_session.pending).is_empty()
	assert_float(_session.turn_seconds()).is_between(23.5, 24.0) # مهلت سرور منهای یک ثانیه حاشیه
	# پایان مسابقه
	var done: Array = []
	var run2: Callable = func() -> void: done.assign(await _session.end_turn_async())
	run2.call()
	var last: MatchState = next.copy()
	last.phase = MatchState.PHASE_ENDED
	_client.handle_text(JSON.stringify({"t": "match_end", "view": OnlineHelper.view_of(last), "events": [], "winner": 1, "reason": "locations"}))
	assert_str(_session.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_int(_session.state.winner).is_equal(1)
	assert_str(_session.state.end_reason).is_equal("locations")
	assert_int(done.size()).is_equal(0)
	assert_str(_client.token).is_empty()


func test_opponent_locked_signal() -> void:
	var n: Array[int] = [0]
	_session.opponent_ready.connect(func() -> void: n[0] += 1)
	_client.handle_text('{"t":"opponent_locked","turn":1}')
	assert_int(n[0]).is_equal(1)


func test_rajaz_sends_and_view_update_keeps_pending() -> void:
	var c: CardInstance = _playable()
	_session.play(c.uid, 0)
	assert_bool(_session.rajaz()).is_true()
	assert_int(int(_fake.last("rajaz")["turn"])).is_equal(1)
	var updates: Array[int] = [0]
	_session.updated.connect(func() -> void: updates[0] += 1)
	var s: MatchState = _offline.state.copy()
	s.stake_doubles = 1
	s.rajaz_used = [true, true]
	_client.handle_text(JSON.stringify({"t": "rajaz", "view": OnlineHelper.view_of(s), "events": []}))
	assert_int(updates[0]).is_equal(1)
	assert_bool(_session.state.rajaz_used[1]).is_true()
	assert_int(_session.pending.size()).is_equal(1)


func test_retreat_sends_and_ends() -> void:
	_session.retreat()
	assert_str(_fake.last("retreat")["t"]).is_equal("retreat")
	assert_int(_session.state.winner).is_equal(1)
	assert_str(_session.state.end_reason).is_equal("retreat")


func test_bad_actions_releases_the_wait() -> void:
	var result: Array = [null]
	var run: Callable = func() -> void: result[0] = await _session.end_turn_async()
	run.call()
	_client.handle_text('{"t":"error","code":"bad_actions","msg":"x"}')
	assert_array(result[0]).is_empty()
	assert_bool(_session._submitted).is_false()


func test_gave_up_counts_as_retreat() -> void:
	_client.gave_up.emit()
	assert_int(_session.state.winner).is_equal(1)


func test_event_from_dict_normalizes_numbers() -> void:
	var e: GameEvent = GameEvent.from_dict({"type": "x", "data": {"a": 2.0, "b": "s", "c": 1.5}})
	assert_bool(e.data["a"] is int).is_true()
	assert_str(e.data["b"]).is_equal("s")
	assert_float(e.data["c"]).is_equal(1.5)


## نمای سرور rng صفر دارد؛ پیش‌نمایش و انتخاب بات روی آن نباید گیر کند.
func test_zero_rng_view_does_not_hang_local_sim() -> void:
	var r: Pcg32 = Pcg32.from_dict({"state": "0000000000000000", "inc": "0000000000000000"})
	for i: int in 20:
		assert_int(r.range_int(0, 2)).is_between(0, 2)


func _drop() -> void:
	_fake.state = WebSocketPeer.STATE_CLOSED
	_client.token = "tok"
	_client._dropped()


func _resume_with(extra: Dictionary) -> void:
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	msg.merge(extra)
	_client.handle_text(JSON.stringify(msg))


func test_rajaz_refused_without_state_change_while_reconnecting() -> void:
	_drop()
	var stake_before: int = _session.state.stake_doubles
	assert_bool(_session.rajaz()).is_false()
	assert_bool(_session.rajaz_called).is_false()
	assert_bool(_session.state.rajaz_used[0]).is_false()
	assert_int(_session.state.stake_doubles).is_equal(stake_before)
	assert_dict(_fake.last("rajaz")).is_empty()


func test_submit_refused_while_reconnecting_keeps_pending() -> void:
	var c: CardInstance = _playable()
	_session.play(c.uid, 0)
	_drop()
	assert_bool(_session.can_submit()).is_false()
	var events: Array[GameEvent] = await _session.end_turn_async()
	assert_array(events).is_empty()
	assert_bool(_session._submitted).is_false()
	assert_int(_session.pending.size()).is_equal(1)
	assert_dict(_fake.last("submit")).is_empty()


func test_resume_locked_keeps_waiting_for_turn() -> void:
	var c: CardInstance = _playable()
	_session.play(c.uid, 0)
	var result: Array = [null]
	var run: Callable = func() -> void: result[0] = await _session.end_turn_async()
	run.call()
	var opp: Array[int] = [0]
	_session.opponent_ready.connect(func() -> void: opp[0] += 1)
	_resume_with({"locked": true, "opponent_locked": true})
	assert_object(result[0]).is_null() # هنوز منتظر
	assert_bool(_session._submitted).is_true()
	assert_int(_session.pending.size()).is_equal(1)
	assert_int(opp[0]).is_equal(1)
	_client.handle_text('{"t":"error","code":"already_submitted","msg":"x"}')
	assert_object(result[0]).is_null()
	assert_bool(_session._submitted).is_true()
	var next: MatchState = _offline.state.copy()
	next.turn = 2
	_client.handle_text(JSON.stringify({"t": "turn", "view": OnlineHelper.view_of(next), "events": [], "deadline_ms": 25000}))
	assert_array(result[0]).is_empty()
	assert_int(_session.state.turn).is_equal(2)


func test_resume_not_locked_resends_lost_submit() -> void:
	var c: CardInstance = _playable()
	_session.play(c.uid, 0)
	var run: Callable = func() -> void: await _session.end_turn_async()
	run.call()
	_fake.sent.clear()
	_resume_with({"locked": false})
	assert_bool(_session._submitted).is_true()
	assert_int(int(_fake.last("submit")["turn"])).is_equal(1)
	assert_int((_fake.last("submit")["actions"] as Array).size()).is_equal(1)


func test_close_sends_retreat_when_match_not_ended() -> void:
	_client.handle_text(OnlineHelper.start_msg(_offline.state)) # token = tok
	_session.close()
	assert_str(_fake.last("retreat").get("t", "")).is_equal("retreat")


func test_close_after_match_end_does_not_retreat() -> void:
	_client.handle_text(OnlineHelper.start_msg(_offline.state))
	var last: MatchState = _offline.state.copy()
	last.phase = MatchState.PHASE_ENDED
	_client.handle_text(JSON.stringify({"t": "match_end", "view": OnlineHelper.view_of(last), "events": [], "winner": 0, "reason": "locations"}))
	_session.close()
	assert_dict(_fake.last("retreat")).is_empty()

func test_match_start_opponent_name_and_rating() -> void:
	assert_str(_session.opponent_name).is_empty()
	assert_int(_session.opponent_rating).is_equal(-1)
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	msg["opponent"] = {"name": "پهلوان ۱۲۳۴", "rating": 1040}
	assert_bool(_session.load_view(msg)).is_true()
	assert_str(_session.opponent_name).is_equal("پهلوان ۱۲۳۴")
	assert_int(_session.opponent_rating).is_equal(1040)
	var junk: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	junk["opponent"] = {"name": 5, "rating": "x"}
	assert_bool(_session.load_view(junk)).is_true()
	assert_str(_session.opponent_name).is_equal("پهلوان ۱۲۳۴")


func test_turn_seconds_shrinks_with_time_spent_before_the_board_asks() -> void:
	assert_float(_session.turn_seconds()).is_equal(30.0)
	_session._deadline_at_msec = Time.get_ticks_msec() + 10500 # انیمیشن طولانی: از ۴۰ ثانیه ۲۹.۵ رفته
	assert_float(_session.turn_seconds()).is_between(9.0, 9.6)
	_session._deadline_at_msec = Time.get_ticks_msec() - 5000 # از مهلت گذشته: حداقل یک ثانیه، نه صفر یا منفی
	assert_float(_session.turn_seconds()).is_equal(1.0)


func test_opponent_status_updates_and_resume_flag_is_read() -> void:
	var seen: Array[int] = [0]
	_session.updated.connect(func() -> void: seen[0] += 1)
	assert_bool(_session.opponent_connected).is_true()
	_client.handle_text('{"t":"opponent_status","connected":false,"grace_ms":30000}')
	assert_bool(_session.opponent_connected).is_false()
	assert_int(seen[0]).is_equal(1)
	_client.handle_text('{"t":"opponent_status","connected":false}')
	assert_int(seen[0]).is_equal(1) # تکراری
	_client.handle_text('{"t":"opponent_status","connected":true}')
	assert_bool(_session.opponent_connected).is_true()
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	msg["opponent_connected"] = false
	_session.load_view(msg)
	assert_bool(_session.opponent_connected).is_false()


func test_opponent_presence_signal_and_grace_seconds() -> void:
	var seen: Array[int] = [0]
	_session.opponent_presence_changed.connect(func() -> void: seen[0] += 1)
	assert_int(_session.opponent_grace_seconds()).is_equal(0)
	_client.handle_text('{"t":"opponent_status","connected":false,"grace_ms":30000}')
	assert_int(seen[0]).is_equal(1)
	assert_int(_session.opponent_grace_seconds()).is_between(29, 30)
	_client.handle_text('{"t":"opponent_status","connected":true}')
	assert_int(seen[0]).is_equal(2)
	assert_int(_session.opponent_grace_seconds()).is_equal(0)


func test_retreat_while_offline_is_queued_and_sent_once_after_resume() -> void:
	_fake.state = WebSocketPeer.STATE_CLOSED
	_session.retreat()
	assert_dict(_fake.last("retreat")).is_empty()
	assert_int(_session.state.winner).is_equal(1)
	_fake.state = WebSocketPeer.STATE_OPEN
	_client.handle_text(OnlineHelper.start_msg(_offline.state)) # resume: match still running
	assert_str(_fake.last("retreat").get("t", "")).is_equal("retreat")
	assert_int(_session.state.winner).is_equal(1)
	assert_str(_session.state.end_reason).is_equal("retreat")
	_fake.sent.clear()
	_client.handle_text(OnlineHelper.start_msg(_offline.state)) # a second resume must not repeat it
	assert_dict(_fake.last("retreat")).is_empty()


func test_queued_retreat_is_dropped_when_match_already_ended() -> void:
	_fake.state = WebSocketPeer.STATE_CLOSED
	_session.retreat()
	_fake.state = WebSocketPeer.STATE_OPEN
	var last: MatchState = _offline.state.copy()
	last.phase = MatchState.PHASE_ENDED
	_client.handle_text(JSON.stringify({"t": "match_end", "view": OnlineHelper.view_of(last), "events": [], "winner": 1, "reason": "grace"}))
	_client.handle_text(OnlineHelper.start_msg(_offline.state))
	assert_dict(_fake.last("retreat")).is_empty()


func test_match_end_with_broken_view_still_ends_the_match() -> void:
	var done: Array[bool] = [false]
	var run: Callable = func() -> void:
		await _session.end_turn_async()
		done[0] = true
	run.call()
	_client.handle_text('{"t":"match_end","view":{},"events":[],"winner":0,"reason":"retreat"}')
	assert_str(_session.state.phase).is_equal(MatchState.PHASE_ENDED)
	assert_int(_session.state.winner).is_equal(0)
	assert_bool(done[0]).is_true()


func test_messages_after_close_are_ignored() -> void:
	_session.close()
	var next: MatchState = _offline.state.copy()
	next.turn = 3
	_client.handle_text(JSON.stringify({"t": "turn", "view": OnlineHelper.view_of(next), "events": [], "deadline_ms": 25000}))
	assert_int(_session.state.turn).is_equal(1)


func test_rated_match_reports_the_new_rating() -> void:
	var before: Dictionary = {"name": "x", "rating": 1000}
	_client.account.profile = before
	var s: OnlineSession = OnlineSession.from_start(_client, JSON.parse_string(OnlineHelper.start_msg(_offline.state)))
	var hits: Array[int] = [0]
	s.rating_changed.connect(func() -> void: hits[0] += 1)
	_client.handle_text('{"t":"profile","profile":{"pid":"abc123def456","name":"x","rating":1016,"wins":1,"losses":0,"draws":0}}')
	assert_array([s.rating_before, s.rating_after, hits[0]]).is_equal([1000, 1016, 1])


func test_cards_placed_before_a_drop_stay_on_the_board() -> void:
	var fake: FakeTransport = FakeTransport.new()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var c: OnlineClient = auto_free(OnlineHelper.connected_client(fake))
	var s: OnlineSession = OnlineSession.from_start(c, JSON.parse_string(OnlineHelper.start_msg(offline.state)))
	for card: CardInstance in s.state.players[0].hand:
		if s.play(card.uid, 0):
			break
	assert_int(s.pending.size()).is_equal(1)
	var again: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	again.merge({"locked": false, "opponent_locked": false})
	s._on_restart(again)
	assert_int(s.pending.size()).is_equal(1)
	again["view"]["turn"] = 2 # نوبت بی ما گذشته است
	s._on_restart(again)
	assert_array(s.pending).is_empty()
