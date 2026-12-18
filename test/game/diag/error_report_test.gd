extends GdUnitTestSuite
## گزارش ناشناس خطا: جمع‌آوری با ErrorLog، صف روی گوشی و فرستادن فقط با رضایت بازیکن.

const QUEUE: String = "user://error_report_test.json"
const SETTINGS: String = "user://error_report_test_settings.cfg"

var _fake: FakeTransport


func before_test() -> void:
	OnlineHelper.set_account({})
	_fake = FakeTransport.new()


func after_test() -> void:
	for p: String in [QUEUE, SETTINGS]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	OnlineHelper.set_account({})


func _sigs() -> Array[ScriptBacktrace]:
	var out: Array[ScriptBacktrace] = []
	return out


func test_log_dedupes_counts_caps_and_skips_warnings() -> void:
	var log_: ErrorLog = ErrorLog.new()
	log_._log_error("_bad", "res://a.gd", 14, "Out of bounds", "", false, 2, _sigs())
	log_._log_error("_bad", "res://a.gd", 14, "Out of bounds", "", false, 2, _sigs())
	log_._log_error("push_warning", "core/x.cpp", 1, "just a warning", "", false, 1, _sigs())
	log_._log_error("load", "core/io.cpp", 99, "Cannot open", "missing.png", false, 0, _sigs())
	var items: Array = log_.take()
	assert_int(items.size()).is_equal(2)
	var script_err: Dictionary = items.filter(func(i: Dictionary) -> bool: return i["where"].begins_with("res://"))[0]
	assert_str(script_err["where"]).is_equal("res://a.gd:14 _bad")
	assert_int(script_err["count"]).is_equal(2)
	var engine_err: Dictionary = items.filter(func(i: Dictionary) -> bool: return i["where"] == "load")[0]
	assert_str(engine_err["msg"]).is_equal("Cannot open — missing.png") # مسیر C++ موتور گزارش نمی‌شود
	assert_array(log_.take()).is_empty()
	for i: int in 50:
		log_.add("e%d" % i, "w")
	log_.add("x".repeat(1000), "w")
	assert_int(log_.take().size()).is_equal(ErrorLog.MAX_ITEMS)


func test_queue_merges_saves_and_removes_file_when_empty() -> void:
	var q: ErrorReportQueue = ErrorReportQueue.new()
	q.merge([{"msg": "a", "where": "w", "count": 2}, {"msg": "a", "where": "w", "count": 3}, "junk", {"msg": "b", "where": "w"}])
	assert_int(q.items.size()).is_equal(2)
	assert_int(q.items[0]["count"]).is_equal(5)
	assert_int(q.save_to(QUEUE)).is_equal(OK)
	var back: ErrorReportQueue = ErrorReportQueue.load_from(QUEUE)
	assert_int(back.items.size()).is_equal(2)
	back.items.clear()
	back.save_to(QUEUE)
	assert_bool(FileAccess.file_exists(QUEUE)).is_false()
	var msg: Dictionary = q.to_message()
	assert_str(msg["t"]).is_equal("report")
	assert_bool(msg.has("version") and msg.has("os")).is_true()


func _queue_two() -> void:
	var q: ErrorReportQueue = ErrorReportQueue.new()
	q.merge([{"msg": "a", "where": "w1"}, {"msg": "b", "where": "w2"}])
	q.save_to(QUEUE)


func _client(allow: bool) -> OnlineClient:
	var s: SettingsStore = SettingsStore.new()
	s.error_reports = allow
	s.save_to(SETTINGS)
	var c: OnlineClient = OnlineClient.new()
	c.transport = _fake
	c.device_path = "user://online_test_device"
	c.account_path = OnlineHelper.ACCOUNT_PATH
	c.settings_path = SETTINGS
	c.report_path = QUEUE
	c.url = "ws://test"
	c.connect_to_server()
	c._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	c._process(0.1)
	return auto_free(c)


func test_not_sent_without_consent() -> void:
	_queue_two()
	_client(false)
	assert_dict(_fake.last("report")).is_empty()
	assert_int(ErrorReportQueue.load_from(QUEUE).items.size()).is_equal(2) # می‌ماند، فقط فرستاده نمی‌شود


func test_sent_with_consent_and_only_sent_items_cleared() -> void:
	_queue_two()
	var c: OnlineClient = _client(true)
	var sent: Dictionary = _fake.last("report")
	assert_int((sent["items"] as Array).size()).is_equal(2)
	assert_bool(sent.has("pid") or sent.has("device")).is_false()
	var q: ErrorReportQueue = ErrorReportQueue.load_from(QUEUE)
	q.merge([{"msg": "c", "where": "w3"}]) # خطای تازه بعد از فرستادن
	q.save_to(QUEUE)
	c.handle_text('{"t":"report_ok"}')
	var left: ErrorReportQueue = ErrorReportQueue.load_from(QUEUE)
	assert_int(left.items.size()).is_equal(1)
	assert_str(left.items[0]["msg"]).is_equal("c")


func test_nothing_sent_when_queue_empty() -> void:
	_client(true)
	assert_dict(_fake.last("report")).is_empty()


func test_failed_send_does_not_block_retry() -> void:
	_queue_two()
	var c: OnlineClient = _client(true)
	c._report_sent = []
	_fake.state = WebSocketPeer.STATE_CLOSED # سوکت وسط راه مرد: send() false می‌دهد
	c._send_report()
	assert_bool(c._report_sent.is_empty()).is_true()


func test_server_error_frees_report_and_next_welcome_retries() -> void:
	_queue_two()
	var c: OnlineClient = _client(true)
	assert_int(_fake.sent.filter(func(m: Dictionary) -> bool: return m["t"] == "report").size()).is_equal(1)
	c.handle_text('{"t":"error","code":"bad_message","msg":"x"}')
	c.handle_text('{"t":"welcome","v":1}')
	assert_int(_fake.sent.filter(func(m: Dictionary) -> bool: return m["t"] == "report").size()).is_equal(2)
	c.handle_text('{"t":"report_ok"}')
	assert_int(ErrorReportQueue.load_from(QUEUE).items.size()).is_equal(0)
	c.handle_text('{"t":"welcome","v":1}')
	assert_int(_fake.sent.filter(func(m: Dictionary) -> bool: return m["t"] == "report").size()).is_equal(2)


func test_drop_before_report_ok_retries_on_next_connection() -> void:
	_queue_two()
	var c: OnlineClient = _client(true)
	c._dropped()
	assert_bool(c._report_sent.is_empty()).is_true()
	c.connect_to_server()
	c._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	c._process(0.1)
	assert_int(_fake.sent.filter(func(m: Dictionary) -> bool: return m["t"] == "report").size()).is_equal(2)


func test_report_is_capped_dropping_oldest_items() -> void:
	var q: ErrorReportQueue = ErrorReportQueue.new()
	for i: int in 20:
		q.items.append({"msg": "m%d" % i + "x".repeat(300), "where": "w", "count": 1})
	q.save_to(QUEUE)
	var c: OnlineClient = _client(true)
	var sent: Dictionary = _fake.last("report")
	assert_int((sent["items"] as Array).size()).is_equal(20) # ۱۲ کیلوبایت: بدون حذف
	assert_int(JSON.stringify(sent).to_utf8_buffer().size()).is_less(OnlineClient.MAX_REPORT_BYTES)
	assert_int(c._report_sent.size()).is_equal(20)
