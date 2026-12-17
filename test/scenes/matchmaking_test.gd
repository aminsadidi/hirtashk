extends GdUnitTestSuite
## صفحه‌ی پیدا کردن حریف با کلاینت جعلی، و دکمه‌ی آنلاین منو.

const MATCHMAKING: String = "res://scenes/online/matchmaking.tscn"
const MAIN_MENU: String = "res://scenes/menu/main_menu.tscn"

var _fake: FakeTransport
var _client: OnlineClient
var _screen: Matchmaking


func before_test() -> void:
	_fake = FakeTransport.new()
	_client = auto_free(OnlineClient.new())
	_client.transport = _fake
	_client.url = "ws://test"
	_client.device_path = "user://online_test_device"
	_screen = auto_free(load(MATCHMAKING).instantiate())
	_screen.client = _client
	scene_runner(_screen)


func after_test() -> void:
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


func test_bot_is_offered_after_20_seconds() -> void:
	_welcome()
	var bot: Button = _screen.find_child("BotButton", true, false)
	_screen._process(19.0)
	assert_bool(bot.visible).is_false()
	_screen._process(1.5)
	assert_bool(bot.visible).is_true()


func test_unreachable_server_shows_error_and_retry_reconnects() -> void:
	_fake.state = WebSocketPeer.STATE_CLOSED
	_client._process(0.1)
	assert_int(_screen.state).is_equal(Matchmaking.State.ERROR)
	var status: Label = _screen.find_child("StatusLabel", true, false)
	assert_str(status.text).is_equal(tr("MM_ERR_UNREACHABLE"))
	var opens: int = _fake.opens
	_screen._on_main_pressed()
	assert_int(_screen.state).is_equal(Matchmaking.State.CONNECTING)
	assert_int(_fake.opens).is_equal(opens + 1)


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


func test_online_button_is_disabled_without_server_url() -> void:
	var menu: Control = auto_free(load(MAIN_MENU).instantiate())
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var button: Button = runner.find_child("OnlineButton")
	assert_bool(OnlineClient.server_url().is_empty()).is_true()
	assert_bool(button.disabled).is_true()
	assert_str(button.text).is_equal(tr("MENU_ONLINE_SOON"))


func test_online_button_is_enabled_with_server_url() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "ws://example.test")
	var menu: Control = auto_free(load(MAIN_MENU).instantiate())
	var runner: GdUnitSceneRunner = scene_runner(menu)
	ProjectSettings.set_setting("hirtashk/server_url", "")
	var button: Button = runner.find_child("OnlineButton")
	assert_bool(button.disabled).is_false()
	assert_str(button.text).is_equal("MENU_ONLINE")
