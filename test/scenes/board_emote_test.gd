extends GdUnitTestSuite
## جمله‌های آماده در نبرد آنلاین: فرستادن، رسیدن، ساکت کردن و نبودنشان در بازی آفلاین.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_emote_test_save.json"
const SETTINGS: String = "user://board_emote_test.cfg"

var _old_path: String
var _fake: FakeTransport
var _client: OnlineClient


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	StoryRun.save_path = _old_path
	OnlineHelper.set_account({})
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", SETTINGS, "user://online_test_device"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _online_board() -> Board:
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	_fake = FakeTransport.new()
	_client = auto_free(OnlineHelper.connected_client(_fake))
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(OnlineSession.from_start(_client, JSON.parse_string(OnlineHelper.start_msg(offline.state))))
	var bar: EmoteBar = board.find_child("EmoteBar", true, false)
	bar.settings_path = SETTINGS
	bar.muted = false
	return board


func test_picking_a_phrase_sends_it_once_and_shows_it() -> void:
	var board: Board = _online_board()
	var bar: EmoteBar = board.find_child("EmoteBar", true, false)
	await await_millis(300) # چیدمان تخته
	bar.button.pressed.emit()
	assert_bool(bar.panel.visible).is_true()
	var screen: Rect2 = board.get_viewport_rect()
	assert_bool(screen.encloses(bar.panel.get_global_rect())).is_true()
	assert_bool(screen.encloses(bar.button.get_global_rect())).is_true()
	bar.phrases[2].pressed.emit()
	assert_int(int(_fake.last("emote")["id"])).is_equal(2)
	assert_bool(bar.panel.visible).is_false()
	assert_bool(bar.button.disabled).is_true() # تا چند ثانیه دوباره نمی‌شود
	bar.phrases[3].pressed.emit()
	assert_int(int(_fake.last("emote")["id"])).is_equal(2)
	await await_millis(400)
	assert_bool((board.find_child("MyBubble", true, false) as Control).visible).is_true()


func test_opponent_phrase_appears_unless_muted_or_unknown() -> void:
	var board: Board = _online_board()
	var bubble: TauntBubble = board.get_node("%TauntBubble")
	var label: Label = board.get_node("%TauntLabel")
	var bar: EmoteBar = board.find_child("EmoteBar", true, false)
	_client.emote_received.emit(99)
	await await_millis(100)
	assert_bool(bubble.visible).is_false()
	bar.mute_button.pressed.emit()
	assert_bool(SettingsStore.load_from(SETTINGS).emotes).is_false()
	_client.emote_received.emit(0)
	await await_millis(100)
	assert_bool(bubble.visible).is_false()
	bar.mute_button.pressed.emit()
	_client.emote_received.emit(0)
	await await_millis(100)
	assert_bool(bubble.visible).is_true()
	assert_str(label.text).is_equal(EmoteBar.text_of(0))


func test_offline_board_has_no_phrases() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(MatchSession.start_default())
	assert_object(board.find_child("EmoteBar", true, false)).is_null()


func test_own_pile_shows_the_count_sent_by_the_server() -> void:
	var board: Board = _online_board()
	var session: OnlineSession = board.session
	assert_int(session.deck_counts[0]).is_greater(0)
	assert_int((board.find_child("DeckPile", true, false) as DeckPile).count).is_equal(session.deck_counts[0])
