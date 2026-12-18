extends GdUnitTestSuite
## حساب مهمان: ذخیره‌ی pid/secret از welcome، فرستادن در hello، recovered، پروفایل برای نمایش آفلاین و پیام‌های حساب.

const NEW_WELCOME: String = '{"t":"welcome","v":1,"secret":"aabbccddaabbccddaabbccddaabbccdd","profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1000,"wins":0,"losses":0,"draws":0}}'

var _fake: FakeTransport
var _client: OnlineClient


func before_test() -> void:
	OnlineHelper.set_account({})
	_fake = FakeTransport.new()


func after_test() -> void:
	OnlineHelper.set_account({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://online_test_device"))


func _connect(welcome: String = NEW_WELCOME) -> OnlineClient:
	_client = auto_free(OnlineHelper.connected_client(_fake, welcome))
	return _client


func test_new_welcome_saves_credentials_and_profile() -> void:
	_connect()
	assert_array(_fake.last("hello").keys()).contains_exactly_in_any_order(["t", "v", "device"]) # بدون حساب: pid/secret نمی‌فرستد
	var stored: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_str(stored.pid).is_equal("abc123def456")
	assert_str(stored.secret).is_equal("aabbccddaabbccddaabbccddaabbccdd")
	assert_str(stored.profile["name"]).is_equal("پهلوان ۱۲۳۴")
	assert_int(stored.profile["rating"]).is_equal(1000)


func test_next_hello_sends_pid_and_secret() -> void:
	_connect()
	var second: FakeTransport = FakeTransport.new()
	var c: OnlineClient = auto_free(OnlineHelper.connected_client(second))
	var hello: Dictionary = second.last("hello")
	assert_str(hello["pid"]).is_equal("abc123def456")
	assert_str(hello["secret"]).is_equal("aabbccddaabbccddaabbccddaabbccdd")
	assert_str(c.account.pid).is_equal("abc123def456")


func test_welcome_without_secret_updates_profile_only() -> void:
	_connect()
	var again: FakeTransport = FakeTransport.new()
	var c: OnlineClient = auto_free(OnlineHelper.connected_client(again, '{"t":"welcome","v":1,"profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1016,"wins":1,"losses":0,"draws":0}}'))
	assert_str(c.account.secret).is_equal("aabbccddaabbccddaabbccddaabbccdd")
	var stored: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_int(stored.profile["rating"]).is_equal(1016)
	assert_str(stored.secret).is_equal("aabbccddaabbccddaabbccddaabbccdd")


func test_new_secret_replaces_wrong_credentials() -> void:
	OnlineHelper.set_account({"pid": "oldoldoldold", "secret": "00", "profile": {"name": "قدیمی", "rating": 1200, "wins": 3, "losses": 1, "draws": 0}, "backup_at": 99})
	var c: OnlineClient = _connect()
	assert_str(c.account.pid).is_equal("abc123def456")
	assert_int(c.account.backup_at).is_equal(0)
	assert_str(c.account.profile["name"]).is_equal("پهلوان ۱۲۳۴")


func test_recovered_replaces_credentials() -> void:
	var c: OnlineClient = _connect()
	var seen: Array[int] = [0]
	c.recovered.connect(func() -> void: seen[0] += 1)
	_fake.inbox.append('{"t":"recovered","pid":"zzz999yyy888","secret":"11112222111122221111222211112222","profile":{"name":"پهلوان ۹۹۹۹","rating":1234,"wins":5,"losses":2,"draws":1}}')
	c._process(0.1)
	assert_int(seen[0]).is_equal(1)
	var stored: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_str(stored.pid).is_equal("zzz999yyy888")
	assert_str(stored.secret).is_equal("11112222111122221111222211112222")
	assert_int(stored.profile["rating"]).is_equal(1234)
	assert_int(stored.profile["draws"]).is_equal(1)


func test_account_messages_emit_signals() -> void:
	var c: OnlineClient = _connect()
	var got: Dictionary = {}
	c.recovery_received.connect(func(code: String) -> void: got["code"] = code)
	c.backup_saved.connect(func(at: int) -> void: got["at"] = at)
	c.restore_received.connect(func(blob: Variant, at: int) -> void: got["blob"] = blob; got["rat"] = at)
	c.leaderboard_received.connect(func(m: Dictionary) -> void: got["week"] = m["week"])
	_fake.inbox.append('{"t":"recovery","code":"ABCD-EFGH-JKMN"}')
	_fake.inbox.append('{"t":"backup_ok","at":1700000000}')
	_fake.inbox.append('{"t":"restore_data","blob":"{}","at":5}')
	_fake.inbox.append('{"t":"leaderboard","week":"2026-W51","top":[],"me":null}')
	c._process(0.1)
	assert_str(got["code"]).is_equal("ABCD-EFGH-JKMN")
	assert_int(got["at"]).is_equal(1700000000)
	assert_str(got["blob"]).is_equal("{}")
	assert_str(got["week"]).is_equal("2026-W51")
	assert_int(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).backup_at).is_equal(1700000000)
	_fake.inbox.append('{"t":"restore_data","blob":null}')
	c._process(0.1)
	assert_object(got["blob"]).is_null()


func test_garbage_account_file_is_ignored() -> void:
	FileAccess.open(OnlineHelper.ACCOUNT_PATH, FileAccess.WRITE).store_string("{nope")
	var a: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_bool(a.has_credentials()).is_false()
	assert_dict(a.profile).is_empty()
	OnlineHelper.set_account({"pid": 5, "secret": [], "profile": {"name": 3}})
	a = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_bool(a.has_credentials()).is_false()
	assert_dict(a.profile).is_empty()


func test_resume_after_reconnect_still_works_with_credentials() -> void:
	var c: OnlineClient = _connect()
	c.token = "tok"
	_fake.state = WebSocketPeer.STATE_CLOSED
	c._process(0.1)
	assert_int(c.phase).is_equal(OnlineClient.Phase.RECONNECTING)
	c._process(OnlineClient.RETRY_SECONDS + 0.1)
	c._process(0.1)
	assert_str(_fake.last("hello")["pid"]).is_equal("abc123def456")
	_fake.inbox.append('{"t":"welcome","v":1,"profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1000,"wins":0,"losses":0,"draws":0}}')
	c._process(0.1)
	assert_str(_fake.last("resume")["token"]).is_equal("tok")


func test_replaced_profile_keeps_old_credentials_and_says_so() -> void:
	OnlineHelper.set_account({"pid": "oldoldoldold", "secret": "00112233445566778899aabbccddeeff", "profile": {"name": "قدیمی", "rating": 1200, "wins": 3, "losses": 1, "draws": 0}})
	var replaced: Array[int] = [0]
	_fake = FakeTransport.new()
	var c: OnlineClient = auto_free(OnlineClient.new())
	c.transport = _fake
	c.device_path = "user://online_test_device"
	c.account_path = OnlineHelper.ACCOUNT_PATH
	c.url = "ws://test"
	c.profile_replaced.connect(func() -> void: replaced[0] += 1)
	c.connect_to_server()
	c._process(0.1)
	_fake.inbox.append(NEW_WELCOME)
	c._process(0.1)
	assert_int(replaced[0]).is_equal(1)
	assert_str(c.account.pid).is_equal("abc123def456")
	var stored: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_str(stored.prev_pid).is_equal("oldoldoldold")
	assert_str(stored.prev_secret).is_equal("00112233445566778899aabbccddeeff")


func test_first_profile_is_not_a_replacement() -> void:
	var replaced: Array[int] = [0]
	_fake = FakeTransport.new()
	var c: OnlineClient = auto_free(OnlineClient.new())
	c.transport = _fake
	c.device_path = "user://online_test_device"
	c.account_path = OnlineHelper.ACCOUNT_PATH
	c.url = "ws://test"
	c.profile_replaced.connect(func() -> void: replaced[0] += 1)
	c.connect_to_server()
	c._process(0.1)
	_fake.inbox.append(NEW_WELCOME)
	c._process(0.1)
	assert_int(replaced[0]).is_equal(0)
	assert_str(c.account.prev_pid).is_empty()


func test_save_is_atomic_and_leaves_no_temp_file() -> void:
	var a: AccountStore = AccountStore.new()
	a.path = OnlineHelper.ACCOUNT_PATH
	a.set_credentials("abc123def456", "aabbccddaabbccddaabbccddaabbccdd")
	assert_int(a.save()).is_equal(OK)
	assert_bool(FileAccess.file_exists(OnlineHelper.ACCOUNT_PATH + ".tmp")).is_false()
	a.set_credentials("zzz123def456", "00112233445566778899aabbccddeeff")
	assert_int(a.save()).is_equal(OK)
	var back: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_str(back.pid).is_equal("zzz123def456")
	assert_str(back.prev_pid).is_equal("abc123def456")
