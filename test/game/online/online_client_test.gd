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
