extends GdUnitTestSuite
## صفحه‌ی پیدا کردن حریف با کلاینت جعلی، و دکمه‌ی آنلاین منو.

const MATCHMAKING: String = "res://scenes/online/matchmaking.tscn"
const MAIN_MENU: String = "res://scenes/menu/main_menu.tscn"
const HOME_SETTINGS: String = "user://matchmaking_home_settings.cfg"

var _fake: FakeTransport
var _client: OnlineClient
var _screen: Matchmaking


func before_test() -> void:
	_fake = FakeTransport.new()
	_client = auto_free(OnlineClient.new())
	_client.transport = _fake
	_client.url = "ws://test"
	_client.device_path = "user://online_test_device"
	_client.account_path = OnlineHelper.ACCOUNT_PATH
	_screen = auto_free(load(MATCHMAKING).instantiate())
	_screen.client = _client
	scene_runner(_screen)


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HOME_SETTINGS))
	OnlineHelper.set_account({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://online_test_device"))


func _welcome() -> void:
	_client._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	_client._process(0.1)


func test_connecting_then_searching_sends_my_deck() -> void:
	assert_int(_screen.state).is_equal(Matchmaking.State.CONNECTING)
	_welcome()
	assert_int(_screen.state).is_equal(Matchmaking.State.SEARCHING)
	var q: Dictionary = _fake.last("queue")
	assert_int((q["deck"] as Array).size()).is_equal(12)
	assert_str(q["commander"]).is_not_empty()
	assert_bool(q.has("letter")).is_true()


func _label(node_name: String) -> Label:
	return _screen.find_child(node_name, true, false) as Label


func _button(node_name: String) -> Button:
	return _screen.find_child(node_name, true, false) as Button


func _status() -> String:
	return _label("StatusLabel").text


func test_queue_asks_for_server_bots() -> void:
	_welcome()
	assert_bool(_fake.last("queue")["bots"]).is_true()


func test_local_bot_offer_is_gone() -> void:
	_welcome()
	_screen._process(5.0)
	assert_object(_screen.find_child("BotButton", true, false)).is_null()
	assert_bool(_label("HintLabel").visible).is_false()


func test_friend_menu_cancels_queue_and_offers_create_and_join() -> void:
	_welcome()
	_button("FriendButton").pressed.emit()
	assert_int(_screen.state).is_equal(Matchmaking.State.FRIEND)
	assert_str(_fake.last("cancel_queue")["t"]).is_equal("cancel_queue")
	assert_bool(_button("CreateButton").visible).is_true()
	assert_bool(_button("JoinChoiceButton").visible).is_true()
	assert_bool(_label("HintLabel").visible).is_true()
	assert_str(_label("HintLabel").text).is_equal(tr("MM_FRIEND_UNRATED"))


func _create_room() -> void:
	_welcome()
	_button("FriendButton").pressed.emit()
	_button("CreateButton").pressed.emit()
	_client.handle_text('{"t":"room_created","code":"K7M2QX"}')


func test_create_room_sends_loadout_and_shows_code() -> void:
	_create_room()
	var m: Dictionary = _fake.last("create_room")
	assert_int((m["deck"] as Array).size()).is_equal(12)
	assert_str(m["commander"]).is_not_empty()
	assert_bool(m.has("letter")).is_true()
	assert_int(_screen.state).is_equal(Matchmaking.State.ROOM)
	assert_str((_screen.find_child("CodeEdit", true, false) as LineEdit).text).is_equal("K7M2QX")
	assert_bool(_button("CopyButton").visible).is_true()


func test_copy_puts_code_on_clipboard() -> void:
	_create_room()
	_button("CopyButton").pressed.emit()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		assert_str(DisplayServer.clipboard_get()).is_equal("K7M2QX")


func test_cancel_room_sends_cancel_room() -> void:
	_create_room()
	_screen._on_main_pressed()
	assert_str(_fake.last("cancel_room")["t"]).is_equal("cancel_room")
	assert_int(_screen.state).is_equal(Matchmaking.State.FRIEND)


func test_room_match_start_goes_to_the_board_as_human_match() -> void:
	_create_room()
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	msg["vs_bot"] = false
	var got: Array = []
	_client.match_started.connect(func(m: Dictionary) -> void: got.append(m))
	_client.handle_text(JSON.stringify(msg))
	assert_int(got.size()).is_equal(1)
	assert_int(_screen.state).is_equal(Matchmaking.State.FOUND)


func test_join_uppercases_and_trims_code() -> void:
	_welcome()
	_button("FriendButton").pressed.emit()
	_button("JoinChoiceButton").pressed.emit()
	assert_int(_screen.state).is_equal(Matchmaking.State.JOIN)
	var edit: LineEdit = _screen.find_child("JoinEdit", true, false)
	assert_int(edit.max_length).is_equal(6)
	edit.text = "k7m2qx"
	edit.max_length = 0 # جای خالی کناری با max_length جا نمی‌شد؛ فقط trim را می‌آزماییم
	edit.text = " k7m2qx "
	_button("JoinButton").pressed.emit()
	var m: Dictionary = _fake.last("join_room")
	assert_str(m["code"]).is_equal("K7M2QX")
	assert_int((m["deck"] as Array).size()).is_equal(12)
	assert_bool(m.has("commander") and m.has("letter")).is_true()


func test_join_with_empty_code_sends_nothing() -> void:
	_welcome()
	_button("FriendButton").pressed.emit()
	_button("JoinChoiceButton").pressed.emit()
	_button("JoinButton").pressed.emit()
	assert_dict(_fake.last("join_room")).is_empty()


func test_join_errors_show_messages_and_stay_on_join() -> void:
	_welcome()
	_button("FriendButton").pressed.emit()
	_button("JoinChoiceButton").pressed.emit()
	var cases: Dictionary = {
		"room_not_found": "MM_ERR_ROOM_NOT_FOUND", "room_full": "MM_ERR_ROOM_FULL", "room_expired": "MM_ERR_ROOM_EXPIRED",
		"bad_deck": "MM_ERR_DECK", "bad_message": "MM_ERR_BAD_MESSAGE",
	}
	for code: String in cases:
		_client.handle_text('{"t":"error","code":"%s","msg":""}' % code)
		assert_str(_status()).is_equal(tr(cases[code]))
		assert_int(_screen.state).is_equal(Matchmaking.State.JOIN)


func test_room_expired_returns_creator_to_friend_menu() -> void:
	_create_room()
	_client.handle_text('{"t":"error","code":"room_expired","msg":""}')
	assert_int(_screen.state).is_equal(Matchmaking.State.FRIEND)
	assert_str(_status()).is_equal(tr("MM_ERR_ROOM_EXPIRED"))


func test_leaving_with_open_room_cancels_it() -> void:
	_create_room()
	_screen._leave_queue()
	assert_str(_fake.last("cancel_room")["t"]).is_equal("cancel_room")


func test_without_internet_it_keeps_trying_and_then_says_so() -> void:
	_fake.state = WebSocketPeer.STATE_CLOSED
	var opens: int = _fake.opens
	_client._process(0.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.CONNECTING)
	_screen._process(Matchmaking.RETRY_SECONDS + 0.1)
	assert_int(_fake.opens).is_equal(opens + 1)
	_screen._process(Matchmaking.OFFLINE_SECONDS)
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).is_equal(tr("MM_ERR_OFFLINE"))
	assert_bool(_button("RetryButton").visible).is_true()
	_screen._process(60.0) # هیچ نبردی خودش آغاز نمی‌شود
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)


func test_internet_works_but_the_server_is_silent() -> void:
	_screen._fail("MM_ERR_OFFLINE")
	_screen._show_code(HTTPRequest.RESULT_SUCCESS)
	assert_str(_status()).is_equal(tr("MM_ERR_UNREACHABLE"))


func test_nobody_found_ends_with_a_message_not_a_bot() -> void:
	_welcome()
	for i: int in 24:
		_screen._process(1.0)
	assert_int(_screen.state).is_equal(Matchmaking.State.SEARCHING)
	_screen._process(1.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).is_equal(tr("MM_ERR_NOBODY"))


func test_newer_server_data_is_fetched_before_queueing() -> void:
	_client._process(0.1)
	_fake.inbox.append(JSON.stringify({"t": "welcome", "v": 1, "content": {"rev": ContentFiles.rev() + 1, "sha": "x", "size": 10}}))
	_client._process(0.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.UPDATING)
	assert_str(_status()).is_equal(tr("MM_UPDATING"))
	assert_dict(_fake.last("queue")).is_empty()
	_screen._on_content("")
	assert_int(_screen.state).is_equal(Matchmaking.State.SEARCHING)
	assert_dict(_fake.last("queue")).is_not_empty()


func test_failed_data_download_offers_a_retry() -> void:
	_client._process(0.1)
	_fake.inbox.append(JSON.stringify({"t": "welcome", "v": 1, "content": {"rev": ContentFiles.rev() + 1, "sha": "x", "size": 10}}))
	_client._process(0.1)
	_screen._on_content("MM_ERR_CONTENT")
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).is_equal(tr("MM_ERR_CONTENT"))


func test_same_server_data_goes_straight_to_the_queue() -> void:
	_client._process(0.1)
	_fake.inbox.append(JSON.stringify({"t": "welcome", "v": 1, "content": {"rev": ContentFiles.rev(), "sha": "x", "size": 10}}))
	_client._process(0.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.SEARCHING)


func test_cancel_is_always_the_same_button_and_always_leaves() -> void:
	var cancel: Button = _button("MainButton")
	for state: Array in [[Matchmaking.State.CONNECTING, "MM_CONNECTING"], [Matchmaking.State.SEARCHING, "MM_SEARCHING"], [Matchmaking.State.ERROR, "MM_ERR_LOST"], [Matchmaking.State.UPDATING, "MM_UPDATING"]]:
		_screen._show(state[0], state[1], "MM_CANCEL")
		_screen._leaving = false
		_screen.embedded = true # خود رفتن به منو نه، فقط تصمیمش
		cancel.pressed.emit()
		assert_bool(_screen._leaving).is_true()
	_screen._fail("MM_ERR_LOST")
	assert_str(cancel.text).is_equal(tr("MM_CANCEL"))
	assert_bool(_button("RetryButton").visible).is_true()


func test_version_error() -> void:
	_welcome()
	_client.handle_text('{"t":"error","code":"bad_version","msg":""}')
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str((_screen.find_child("StatusLabel", true, false) as Label).text).is_equal(tr("MM_ERR_VERSION"))


func test_leaving_the_queue_cancels() -> void:
	_welcome()
	_screen._leave_queue()
	assert_str(_fake.last("cancel_queue")["t"]).is_equal("cancel_queue")
	assert_int(_client.phase).is_equal(OnlineClient.Phase.IDLE)


func _home() -> Control:
	var menu: Control = auto_free(load(MAIN_MENU).instantiate())
	var settings: SettingsStore = SettingsStore.new()
	settings.tutorial_offered = true
	settings.save_to(HOME_SETTINGS)
	menu.set("settings_path", HOME_SETTINGS)
	return menu


func test_online_mode_is_unavailable_without_server_url() -> void:
	var menu: Control = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var button: Button = runner.find_child("ModeOnline")
	assert_bool(OnlineClient.server_url().is_empty()).is_true()
	button.pressed.emit() # با پیام و بدون انتخاب شدن؛ هرگز بی‌صدا نادیده نمی‌ماند
	assert_str(menu.get("mode")).is_not_equal("online")
	assert_str(button.text).is_equal("HOME_MODE_ONLINE")


func test_online_mode_is_selectable_with_server_url() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "ws://example.test")
	var menu: Control = _home()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var button: Button = runner.find_child("ModeOnline")
	button.pressed.emit()
	ProjectSettings.set_setting("hirtashk/server_url", "")
	assert_str(menu.get("mode")).is_equal("online")
	assert_str((runner.find_child("BattleButton") as Button).text).is_equal("HOME_BATTLE_ONLINE")


func test_room_code_normalizer_accepts_persian_digits_and_spaces() -> void:
	assert_str(Matchmaking.normalize_room_code(" ab۲۳ c٤٥ ")).is_equal("AB23C45")
	assert_str(Matchmaking.normalize_room_code("k7\u200cm9")).is_equal("K7M9")
	assert_str(Matchmaking.normalize_room_code("")).is_empty()


func test_join_with_persian_digits_sends_ascii_code() -> void:
	_welcome()
	_screen._show_join()
	(_screen.find_child("JoinEdit", true, false) as LineEdit).text = "ab۲۳۴۵"
	_screen._join_room()
	assert_str(_fake.last("join_room")["code"]).is_equal("AB2345")


func test_join_with_short_code_is_refused_locally() -> void:
	_welcome()
	_screen._show_join()
	(_screen.find_child("JoinEdit", true, false) as LineEdit).text = "AB2"
	_screen._join_room()
	assert_dict(_fake.last("join_room")).is_empty()
	assert_str(_status()).is_equal(tr("MM_ERR_ROOM_NOT_FOUND"))


func test_connection_lost_while_searching_requeues_without_restarting_the_wait() -> void:
	_welcome()
	_screen._process(6.0)
	var opens: int = _fake.opens
	_fake.state = WebSocketPeer.STATE_CLOSED # شبکه عوض شد / اپ از پس‌زمینه برگشت
	_client._process(0.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.CONNECTING)
	_screen._process(Matchmaking.RETRY_SECONDS + 0.1)
	assert_int(_fake.opens).is_equal(opens + 1)
	_welcome()
	assert_int(_screen.state).is_equal(Matchmaking.State.SEARCHING)
	assert_float(_screen.waited).is_greater(7.0)


func test_server_busy_and_limit_errors_have_persian_messages() -> void:
	_welcome()
	_client.handle_text('{"t":"error","code":"queue_full","msg":"x"}')
	assert_str(_status()).is_equal(tr("MM_ERR_QUEUE_FULL"))
	_button("RetryButton").pressed.emit()
	_welcome()
	_client.handle_text('{"t":"error","code":"rate_limited","msg":"x"}')
	assert_str(_status()).is_equal(tr("MM_ERR_LIMIT"))


func test_dead_socket_in_the_queue_is_noticed_while_waiting() -> void:
	_welcome()
	var opens: int = _fake.opens
	for i: int in 13: # سوکت باز است ولی سرور دیگر هیچ نمی‌گوید
		_client._process(1.0)
		_screen._process(1.0)
	assert_int(_fake.opens).is_greater(opens)


## گذار گیر کرده یا نرسیده: صفحه خودش پس از چند ثانیه بی‌جلوه بیرون می‌رود، و لمس دوم زودتر.
func test_a_stuck_transition_cannot_hold_the_player() -> void:
	_screen.embedded = true
	_screen.go_back()
	assert_bool(_screen._leaving).is_true()
	assert_str(_screen._exit_to).is_equal(SubScreen.MAIN_MENU_SCENE)
	_screen._process(Matchmaking.IMPATIENT_SECONDS)
	assert_float(_screen._left_for).is_greater(0.0)
	_screen.go_back() # لمس دوم: اجبار انجام شد و شمارنده از نو
	assert_float(_screen._left_for).is_equal(0.0)
	_screen._process(Matchmaking.LEAVE_SECONDS)
	assert_float(_screen._left_for).is_equal(0.0)


## گوشی کند: موتور فقط یک‌صدم ثانیه شمرده ولی زمان واقعی بیشتر گذشته است.
func test_the_wait_follows_the_real_clock_on_a_slow_phone() -> void:
	_welcome()
	_screen._process(0.0)
	var before: float = _screen.waited
	_screen._last_msec = Time.get_ticks_msec() - 1500
	_screen._process(0.01)
	assert_float(_screen.waited - before).is_greater_equal(1.5)
	_screen._last_msec = Time.get_ticks_msec() - 600000 # برگشت از پس‌زمینه
	before = _screen.waited
	_screen._process(0.01)
	assert_float(_screen.waited - before).is_less_equal(Matchmaking.MAX_FRAME_SECONDS + 0.01)


func test_a_server_error_stays_on_the_message() -> void:
	_welcome()
	_client.handle_text('{"t":"error","code":"bad_deck","msg":""}')
	_screen._process(60.0)
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).is_equal(tr("MM_ERR_DECK"))


func test_a_full_day_tells_when_online_opens_again() -> void:
	ServerRest.forget()
	_screen._rest()
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).contains("۳:۳۰")
	assert_bool(_screen._hint.visible).is_true()
	assert_bool(_button("RetryButton").visible).is_false()
	_screen._retry() # تا چند دقیقه سرور دوباره صدا زده نمی‌شود
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	ServerRest.forget()
	_screen._retry()
	assert_int(_screen.state).is_equal(Matchmaking.State.CONNECTING)


func test_only_the_daily_limit_counts_as_rest() -> void:
	assert_bool(ServerRest.says(429, "error code: 1027")).is_true()
	assert_bool(ServerRest.says(503, "{\"error\":\"daily_rest\"}")).is_true()
	assert_bool(ServerRest.says(403, "Error 1027")).is_true()
	assert_bool(ServerRest.says(429, "slow down")).is_false()
	assert_bool(ServerRest.says(200, "{\"ok\":true,\"n\":1027}")).is_false()
	assert_bool(ServerRest.says(500, "")).is_false()
	ServerRest.remember(ServerRest.DAY - 100) # نزدیک باز شدن: درست همان ساعت دوباره می‌پرسد
	assert_bool(ServerRest.active(ServerRest.DAY - 1)).is_true()
	assert_bool(ServerRest.active(ServerRest.DAY)).is_false()
	ServerRest.forget()


func test_the_server_says_the_day_is_full() -> void:
	ServerRest.forget()
	_welcome()
	_screen._on_error("daily_rest", "")
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	assert_str(_status()).is_equal(tr("MM_REST"))
	ServerRest.forget()
