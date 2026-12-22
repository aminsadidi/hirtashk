extends GdUnitTestSuite
## «جدول هفته»: ردیف‌های برتر، ردیف خود بازیکن یا نبودنش، و حالت آفلاین.

const SCREEN: String = "res://scenes/menu/leaderboard_screen.tscn"

var _fake: FakeTransport
var _client: OnlineClient
var _screen: LeaderboardScreen


func before_test() -> void:
	OnlineHelper.set_account({})
	_fake = FakeTransport.new()


func after_test() -> void:
	OnlineHelper.set_account({})


func _open(unreachable: bool = false) -> void:
	if unreachable:
		_fake.open_result = ERR_CANT_CONNECT
	_client = auto_free(OnlineClient.new())
	_client.transport = _fake
	_client.url = "ws://test"
	_client.device_path = "user://online_test_device"
	_client.account_path = OnlineHelper.ACCOUNT_PATH
	_screen = auto_free(load(SCREEN).instantiate())
	_screen.client = _client
	scene_runner(_screen)


func _board(me: String) -> String:
	return '{"t":"leaderboard","week":"2026-W51","top":[{"rank":1,"name":"پهلوان ۱۱۱۱","rating":1200,"wins":9},{"rank":2,"name":"پهلوان ۲۲۲۲","rating":1100,"wins":4},{"rank":3,"name":"پهلوان ۳۳۳۳","rating":1000,"wins":1}],"me":' + me + '}'


func _welcome_and_board(me: String) -> void:
	_client._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1}')
	_client._process(0.1)
	assert_str(_fake.last("leaderboard")["t"]).is_equal("leaderboard")
	_fake.inbox.append(_board(me))
	_client._process(0.1)


func _cells(row: Node) -> Array[String]:
	var out: Array[String] = []
	for c: Node in row.get_children():
		out.append((c as Label).text)
	return out


func test_renders_top_and_highlights_me() -> void:
	_open()
	_welcome_and_board('{"rank":2,"rating":1100,"wins":4}')
	var list: VBoxContainer = _screen.find_child("List", true, false)
	assert_int(list.get_child_count()).is_equal(3)
	assert_array(_cells(list.get_child(0))).is_equal(["۱", "پهلوان ۱۱۱۱", "۱۲۰۰", "۹"])
	assert_array(_cells(list.get_child(1))).is_equal(["۲", "پهلوان ۲۲۲۲", "۱۱۰۰", "۴"])
	var mine: Label = list.get_child(1).get_child(0)
	var other: Label = list.get_child(0).get_child(0)
	assert_bool(mine.has_theme_color_override("font_color")).is_true()
	assert_bool(other.has_theme_color_override("font_color")).is_false()
	assert_str((_screen.find_child("MeLabel", true, false) as Label).text).is_equal("رتبه‌ی تو: ۲، امتیاز ۱۱۰۰، ۴ برد")
	assert_str((_screen.find_child("WeekLabel", true, false) as Label).text).is_equal("جدول هفته‌ی ۵۱ سال ۲۰۲۶")
	assert_bool((_screen.get("_podium") as Control).visible).is_false()


func test_me_null_shows_not_played_message() -> void:
	_open()
	_welcome_and_board("null")
	assert_str((_screen.find_child("MeLabel", true, false) as Label).text).is_equal("هنوز در این هفته بازی رتبه‌دار نکرده‌ای")
	var list: VBoxContainer = _screen.find_child("List", true, false)
	for row: Node in list.get_children():
		assert_bool((row.get_child(0) as Label).has_theme_color_override("font_color")).is_false()


func test_offline_message() -> void:
	_open(true)
	assert_str((_screen.find_child("StatusLabel", true, false) as Label).text).is_equal(tr("LB_OFFLINE"))
	assert_bool((_screen.get("_podium") as Control).visible).is_true()
	assert_bool((_screen.find_child("HeaderRow", true, false) as Control).visible).is_false()


func test_offline_message_sits_mid_screen_not_at_the_top() -> void:
	_open(true)
	var podium: Control = _screen.get("_podium")
	await await_idle_frame()
	assert_int(podium.size_flags_vertical).is_equal(Control.SIZE_EXPAND | Control.SIZE_SHRINK_END)
	# سکو در نیمه‌ی بالایی جای خالی به پایین می‌چسبد، پس بالایش فاصله دارد.
	var ornament: Control = _screen.find_child("Ornament", true, false)
	assert_float(podium.position.y - ornament.get_rect().end.y).is_greater(60.0)


func test_server_error_is_shown_instead_of_a_blank_page() -> void:
	_open()
	_client._process(0.1)
	_fake.inbox.append('{"t":"error","code":"bad_version","msg":"x"}')
	_client._process(0.1)
	assert_str((_screen.find_child("StatusLabel", true, false) as Label).text).is_equal(tr("LB_ERR_VERSION"))
	assert_bool((_screen.find_child("StatusLabel", true, false) as Label).visible).is_true()


func test_offline_retry_reconnects_and_loads_the_board() -> void:
	_open(true)
	var retry: Button = _screen.find_child("RetryButton", true, false)
	assert_bool(retry.visible).is_true()
	_fake.open_result = OK
	retry.pressed.emit()
	assert_bool(retry.visible).is_false()
	assert_str((_screen.find_child("StatusLabel", true, false) as Label).text).is_equal(tr("LB_LOADING"))
	_welcome_and_board("null")
	assert_int((_screen.find_child("List", true, false) as Node).get_child_count()).is_equal(3)
	assert_bool(retry.visible).is_false()


func test_old_version_error_offers_no_retry() -> void:
	_open()
	_client._process(0.1)
	_fake.inbox.append('{"t":"error","code":"bad_version","msg":"x"}')
	_client._process(0.1)
	assert_bool((_screen.find_child("RetryButton", true, false) as Button).visible).is_false()


func test_season_prize_is_claimed_once() -> void:
	const SAVE: String = "user://league_test_save.json"
	_open()
	_screen.save_path = SAVE
	_client._process(0.1)
	_fake.inbox.append('{"t":"welcome","v":1,"secret":"aabbccddaabbccddaabbccddaabbccdd","profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1120,"peak":1180,"season":"1405-10","season_games":2,"last_season":{"season":"1405-09","league":"silver"},"wins":0,"losses":0,"draws":0}}')
	_client._process(0.1)
	var before: Profile = PlayerData.load(SAVE).player
	assert_bool(_screen.card.claim_button.visible).is_true()
	_screen.card.claim_button.pressed.emit()
	assert_bool(_screen.card.claim_button.visible).is_false()
	_screen.claim()
	var after: Profile = PlayerData.load(SAVE).player
	assert_int(after.collection.coins - before.collection.coins).is_equal(120)
	assert_int(after.gems - before.gems).is_equal(2)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
