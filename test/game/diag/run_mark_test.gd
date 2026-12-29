extends GdUnitTestSuite
## بسته شدن ناگهانی، پرسیدن اجازه و فرستادن گزارش و نظر.

const MARK: String = "user://run_mark_test"
const SETTINGS: String = "user://run_mark_test.cfg"
const QUEUE: String = "user://run_mark_queue.json"

var _fake: FakeTransport


func before_test() -> void:
	_fake = FakeTransport.new()
	_clean()


func after_test() -> void:
	_clean()


func _clean() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "")
	OnlineHelper.set_account({})
	for p: String in [MARK, SETTINGS, QUEUE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _mark() -> RunMark:
	var m: RunMark = RunMark.new()
	m.path = MARK
	return m


func test_crash_is_found_once_and_a_normal_close_is_not_a_crash() -> void:
	assert_dict(_mark().take_crash()).is_empty()
	_mark().at("res://scenes/board/board.tscn") # بازی اینجا کشته شد
	assert_str(_mark().take_crash()["where"]).is_equal("res://scenes/board/board.tscn")
	assert_dict(_mark().take_crash()).is_empty()
	var ok: RunMark = _mark()
	ok.at("res://scenes/menu/main_menu.tscn")
	ok.clear()
	assert_dict(_mark().take_crash()).is_empty()


func test_update_over_the_running_game_is_not_a_crash() -> void:
	var old: RunMark = _mark()
	old.version = "0.9.0"
	old.at("res://scenes/board/board.tscn")
	assert_dict(_mark().take_crash()).is_empty()
	assert_bool(FileAccess.file_exists(MARK)).is_false()


func test_reporter_keeps_no_mark_in_background() -> void:
	var r: Node = auto_free(load("res://src/game/diag/error_reporter.gd").new())
	r.set("queue_path", QUEUE)
	r.set("marking", true)
	(r.get("run_mark") as RunMark).path = MARK
	_mark().at("res://scenes/x.tscn")
	add_child(r)
	assert_bool(ErrorReportQueue.load_from(QUEUE).serious()).is_true()
	(r.get("run_mark") as RunMark).at("res://scenes/y.tscn")
	assert_bool(FileAccess.file_exists(MARK)).is_true()
	r.notification(NOTIFICATION_APPLICATION_PAUSED)
	r._process(10.0)
	assert_bool(FileAccess.file_exists(MARK)).is_false()


func test_asks_once_and_only_for_a_real_problem() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "ws://test") # در سورس خالی است و هنگام ساخت فایل نصبی پر می‌شود
	var s: SettingsStore = SettingsStore.new()
	var q: ErrorReportQueue = ErrorReportQueue.new()
	assert_bool(ErrorOffer.due(s, q)).is_false()
	q.merge([{"msg": "tiny", "where": "load"}])
	assert_bool(ErrorOffer.due(s, q)).is_false()
	q.merge([{"msg": RunMark.CLOSED, "where": "res://a.tscn"}])
	assert_bool(ErrorOffer.due(s, q)).is_true()
	for wants: bool in [false, true]:
		DirAccess.remove_absolute(SETTINGS)
		var offer: ErrorOffer = ErrorOffer.new()
		offer.settings_path = SETTINGS
		add_child(offer)
		(offer.yes if wants else offer.no).pressed.emit()
		var after: SettingsStore = SettingsStore.load_from(SETTINGS)
		assert_bool(after.error_reports).is_equal(wants)
		assert_bool(ErrorOffer.due(after, q)).is_false()
		await get_tree().process_frame


func _client() -> OnlineClient:
	var c: OnlineClient = OnlineClient.new()
	c.transport = _fake
	c.url = "ws://test"
	c.device_path = "user://online_test_device"
	c.account_path = OnlineHelper.ACCOUNT_PATH
	c.settings_path = SETTINGS
	c.report_path = QUEUE
	return c


func _welcome(c: OnlineClient) -> void:
	c._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	c._process(0.1)


func test_sender_delivers_and_leaves() -> void:
	var s: SettingsStore = SettingsStore.new()
	s.error_reports = true
	s.save_to(SETTINGS)
	var q: ErrorReportQueue = ErrorReportQueue.new()
	q.merge([{"msg": "a", "where": "res://a.gd:1"}])
	q.save_to(QUEUE)
	assert_bool(ReportSender.due(SettingsStore.new(), q)).is_false()
	assert_bool(ReportSender.due(s, q)).is_true()
	var sender: ReportSender = ReportSender.new()
	sender.client = _client()
	add_child(sender)
	_welcome(sender.client)
	assert_bool(_fake.last("report").has("model")).is_true()
	sender.client.handle_text('{"t":"report_ok"}')
	assert_bool(sender.is_queued_for_deletion()).is_true()
	assert_array(ErrorReportQueue.load_from(QUEUE).items).is_empty()


func test_feedback_keeps_the_text_when_it_does_not_arrive() -> void:
	var card: FeedbackCard = auto_free(FeedbackCard.new())
	card.client = _client()
	add_child(card)
	card.submit()
	assert_str(card.status.text).is_equal("FEEDBACK_EMPTY")
	card.edit.text = "نبرد خیلی طولانی بود"
	(card.find_child("Mood1", true, false) as Button).button_pressed = true
	card.submit()
	card.client.connection_failed.emit()
	assert_str(card.status.text).is_equal("FEEDBACK_FAILED")
	assert_bool(card.send_button.disabled).is_false()
	assert_str(card.edit.text).is_equal("نبرد خیلی طولانی بود")
	card.submit()
	_welcome(card.client)
	var sent: Dictionary = _fake.last("feedback")
	assert_int(int(sent["mood"])).is_equal(1)
	assert_str(sent["text"]).is_equal("نبرد خیلی طولانی بود")
	assert_bool(sent.has("pid") or sent.has("name") or sent.has("device")).is_false()
	card.client.handle_text('{"t":"feedback_ok"}')
	assert_str(card.status.text).is_equal("FEEDBACK_THANKS")


func test_contact_page_has_the_feedback_button_and_back_closes_the_card_first() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "ws://test")
	var screen: Control = auto_free(load("res://scenes/menu/contact_screen.tscn").instantiate())
	add_child(screen)
	(screen.find_child("FeedbackButton", true, false) as Button).pressed.emit()
	var card: FeedbackCard = screen.get("feedback")
	screen.call("go_back")
	assert_bool(card.is_queued_for_deletion()).is_true()
