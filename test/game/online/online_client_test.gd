extends GdUnitTestSuite
## OnlineClient: hello، ping، JSON خراب، resume و رها کردن بعد از ۳۰ ثانیه.

const DEVICE: String = "user://online_test_device"

var _fake: FakeTransport
var _client: OnlineClient


func before_test() -> void:
	OnlineHelper.set_account({})
	_fake = FakeTransport.new()
	_client = auto_free(OnlineHelper.connected_client(_fake))


func after_test() -> void:
	OnlineHelper.set_account({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DEVICE))


func test_hello_has_version_and_device_only() -> void:
	var hello: Dictionary = _fake.last("hello")
	assert_int(int(hello["v"])).is_equal(1)
	assert_int((hello["device"] as String).length()).is_equal(32)
	assert_array(hello.keys()).contains_exactly_in_any_order(["t", "v", "device"])
	assert_int(_client.phase).is_equal(OnlineClient.Phase.ONLINE)


func test_device_id_is_stable() -> void:
	var path: String = "user://online_test_device_b"
	var a: String = OnlineClient.device_id(path)
	assert_str(OnlineClient.device_id(path)).is_equal(a)
	assert_bool(a.is_valid_hex_number()).is_true()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_bad_json_is_ignored() -> void:
	var count: Array[int] = [0]
	_client.turn_received.connect(func(_m: Dictionary) -> void: count[0] += 1)
	for junk: String in ["", "{", "[1,2]", "42", '{"x":1}', '{"t":5}', '{"t":"nope"}', '{"t":"match_start"}']:
		_fake.inbox.append(junk)
	_fake.inbox.append('{"t":"turn","view":{}}')
	_client._process(0.1)
	assert_int(count[0]).is_equal(1)
	assert_str(_client.token).is_empty()


func test_ping_after_25_silent_seconds() -> void:
	_client._process(24.0)
	assert_dict(_fake.last("ping")).is_empty()
	_client._process(1.5)
	assert_str(_fake.last("ping")["t"]).is_equal("ping")


func test_any_sent_message_postpones_the_ping() -> void:
	_client._process(20.0)
	_client.send({"t": "leaderboard"})
	_client._process(20.0)
	assert_dict(_fake.last("ping")).is_empty()
	_client._process(5.5)
	assert_str(_fake.last("ping")["t"]).is_equal("ping")


func test_resume_after_drop() -> void:
	_fake.inbox.append(OnlineHelper.start_msg(MatchSession.start(1, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"]).state))
	_client._process(0.1)
	assert_str(_client.token).is_equal("tok")
	var events: Array[String] = []
	_client.reconnecting.connect(func() -> void: events.append("reconnecting"))
	_client.resumed.connect(func() -> void: events.append("resumed"))
	_fake.state = WebSocketPeer.STATE_CLOSED
	_client._process(0.1)
	assert_int(_client.phase).is_equal(OnlineClient.Phase.RECONNECTING)
	_client._process(2.1) # دوباره باز می‌کند
	assert_int(_fake.opens).is_equal(2)
	_client._process(0.1) # hello
	_fake.inbox.append('{"t":"welcome","v":1}')
	_client._process(0.1)
	assert_str(_fake.last("resume")["token"]).is_equal("tok")
	assert_array(events).is_equal(["reconnecting", "resumed"])


func test_gives_up_after_30_seconds() -> void:
	_fake.inbox.append(OnlineHelper.start_msg(MatchSession.start(1, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"]).state))
	_client._process(0.1)
	var gave: Array[int] = [0]
	_client.gave_up.connect(func() -> void: gave[0] += 1)
	_fake.open_result = ERR_CANT_CONNECT
	_fake.state = WebSocketPeer.STATE_CLOSED
	for i: int in 40:
		_client._process(1.0)
	assert_int(gave[0]).is_equal(1)
	assert_str(_client.token).is_empty()
	assert_int(_client.phase).is_equal(OnlineClient.Phase.IDLE)


func test_failed_connect_without_match() -> void:
	var f2: FakeTransport = FakeTransport.new()
	f2.open_result = ERR_CANT_CONNECT
	var c: OnlineClient = auto_free(OnlineClient.new())
	c.transport = f2
	var failed: Array[int] = [0]
	c.connection_failed.connect(func() -> void: failed[0] += 1)
	c.connect_to_server()
	assert_int(failed[0]).is_equal(1)


func test_room_created_signal_carries_code() -> void:
	var codes: Array[String] = []
	var c: OnlineClient = auto_free(OnlineHelper.connected_client(FakeTransport.new()))
	c.room_created.connect(func(code: String) -> void: codes.append(code))
	c.handle_text('{"t":"room_created","code":"AB23CD"}')
	assert_array(codes).is_equal(["AB23CD"])


func test_silent_server_after_ping_is_a_dead_connection() -> void:
	var lost: Array[int] = [0]
	_client.connection_lost.connect(func() -> void: lost[0] += 1)
	_client._process(25.5) # پینگ رفت
	assert_str(_fake.last("ping")["t"]).is_equal("ping")
	_client._process(7.0)
	assert_int(lost[0]).is_equal(0)
	_client._process(1.5) # بیش از ۸ ثانیه بی‌پاسخ، با وجود باز بودن سوکت
	assert_int(lost[0]).is_equal(1)
	assert_int(_client.phase).is_equal(OnlineClient.Phase.IDLE)


func test_pong_keeps_the_connection() -> void:
	var lost: Array[int] = [0]
	_client.connection_lost.connect(func() -> void: lost[0] += 1)
	_client._process(25.5)
	_fake.inbox.append('{"t":"pong"}')
	_client._process(1.0)
	_client._process(20.0)
	assert_int(lost[0]).is_equal(0)


func test_dead_connection_in_a_match_reconnects_and_resumes() -> void:
	_fake.inbox.append(OnlineHelper.start_msg(MatchSession.start(1, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"]).state))
	_client._process(0.1)
	var events: Array[String] = []
	_client.reconnecting.connect(func() -> void: events.append("reconnecting"))
	_client.resumed.connect(func() -> void: events.append("resumed"))
	_client._process(25.5)
	_client._process(8.5) # مرده
	assert_array(events).is_equal(["reconnecting"])
	_client._process(2.1) # تلاش دوباره
	_client._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	_client._process(0.1)
	assert_str(_fake.last("resume")["token"]).is_equal("tok")
	assert_array(events).is_equal(["reconnecting", "resumed"])


func test_app_resume_probes_the_connection_at_once() -> void:
	_client._process(3.0)
	assert_dict(_fake.last("ping")).is_empty()
	_client._notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_str(_fake.last("ping")["t"]).is_equal("ping")
	var lost: Array[int] = [0]
	_client.connection_lost.connect(func() -> void: lost[0] += 1)
	_client._process(8.5)
	assert_int(lost[0]).is_equal(1)


func test_bad_version_stops_cleanly_without_a_second_failure_signal() -> void:
	var seen: Array[String] = []
	_client.error_received.connect(func(code: String, _t: String) -> void: seen.append(code))
	_client.connection_failed.connect(func() -> void: seen.append("failed"))
	_client.connection_lost.connect(func() -> void: seen.append("lost"))
	_fake.inbox.append('{"t":"error","code":"bad_version","msg":"server speaks v2"}')
	_client._process(0.1)
	_client._process(1.0) # سرور هم سوکت را می‌بندد
	_client._process(3.0)
	assert_array(seen).is_equal(["bad_version"])
	assert_int(_client.phase).is_equal(OnlineClient.Phase.IDLE)


func test_opponent_status_signal() -> void:
	var seen: Array[bool] = []
	_client.opponent_status.connect(func(connected: bool, _grace_ms: int) -> void: seen.append(connected))
	_client.handle_text('{"t":"opponent_status","connected":false,"grace_ms":30000}')
	_client.handle_text('{"t":"opponent_status","connected":"x"}')
	_client.handle_text('{"t":"opponent_status","connected":true}')
	assert_array(seen).is_equal([false, true])


func test_disconnect_cancels_a_pending_retry() -> void:
	_fake.inbox.append(OnlineHelper.start_msg(MatchSession.start(1, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"]).state))
	_client._process(0.1)
	_fake.state = WebSocketPeer.STATE_CLOSED
	_client._process(0.1) # قطع شد و منتظر تلاش بعدی است
	_client.disconnect_from_server()
	_client.connect_to_server()
	var opens: int = _fake.opens
	_client._process(2.5) # تلاش قدیمی نباید دوباره باز کند
	assert_int(_fake.opens).is_equal(opens)


func _silent_client() -> OnlineClient:
	var f: FakeTransport = FakeTransport.new()
	_fake = f
	var c: OnlineClient = auto_free(OnlineClient.new())
	c.transport = f
	c.device_path = DEVICE
	c.account_path = OnlineHelper.ACCOUNT_PATH
	c.url = "ws://test"
	return c


func test_no_welcome_after_open_fails_initial_connect() -> void:
	var c: OnlineClient = _silent_client()
	var failed: Array[int] = [0]
	c.connection_failed.connect(func() -> void: failed[0] += 1)
	c.connect_to_server()
	for _i: int in 18:
		c._process(0.5)
	assert_int(failed[0]).is_equal(0)
	for _i: int in 6:
		c._process(0.5)
	assert_int(failed[0]).is_equal(1)
	assert_int(c.phase).is_equal(OnlineClient.Phase.IDLE)


func test_no_welcome_during_reconnect_gives_up() -> void:
	var c: OnlineClient = _silent_client()
	var gave: Array[int] = [0]
	c.gave_up.connect(func() -> void: gave[0] += 1)
	c.token = "tok"
	c.connect_to_server()
	c.token = "tok"
	for _i: int in 200:
		c._process(0.5)
		if c.phase == OnlineClient.Phase.IDLE:
			break
	assert_int(gave[0]).is_equal(1)
	assert_str(c.token).is_empty()
	assert_int(_fake.opens).is_greater(1)
