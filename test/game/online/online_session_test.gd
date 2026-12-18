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
	assert_float(_session.turn_seconds()).is_equal(25.0)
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

func test_vs_bot_flag_is_read_from_match_start() -> void:
	assert_bool(_session.vs_bot).is_false()
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(_offline.state))
	msg["vs_bot"] = true
	var bot_session: OnlineSession = OnlineSession.from_start(_client, msg)
	assert_bool(bot_session.vs_bot).is_true()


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
