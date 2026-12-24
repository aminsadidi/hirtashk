extends GdUnitTestSuite
## برچسب حریف در تخته‌ی آنلاین: نام و امتیاز، برچسب ربات، و بازگشت به متن ساده بدون اطلاعات.

const BOARD: String = "res://scenes/board/board.tscn"
const SAVE: String = "user://board_opponent_test_save.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	StoryRun.save_path = _old_path
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _session(vs_bot: bool, opponent: Variant) -> OnlineSession:
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	msg["vs_bot"] = vs_bot
	if opponent != null:
		msg["opponent"] = opponent
	return OnlineSession.from_start(auto_free(OnlineClient.new()), msg)


func _label(board: Board) -> Label:
	return board.find_child("OpponentLabel", true, false)


func test_human_opponent_shows_name_and_rating() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(_session(false, {"name": "پهلوان ۱۲۳۴", "rating": 1040}))
	assert_str(_label(board).text).is_equal("پهلوان ۱۲۳۴، امتیاز ۱۰۴۰")


func test_bot_opponent_looks_like_a_human() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(_session(true, {"name": "پهلوان ۵۵۵۵", "rating": 1010}))  # even if an old server says vs_bot
	assert_str(_label(board).text).is_equal("پهلوان ۵۵۵۵، امتیاز ۱۰۱۰")
	assert_str(_label(board).text).not_contains("ربات")


func test_missing_opponent_info_falls_back() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(_session(true, null))
	assert_str(_label(board).text).is_equal(tr("BOARD_OPPONENT"))
	board.attach(_session(false, null))
	assert_str(_label(board).text).is_equal(tr("BOARD_OPPONENT"))


func test_opponent_disconnect_notice_and_return() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	var session: OnlineSession = _session(false, {"name": "پهلوان ۱۲۳۴", "rating": 1040})
	board.attach(session)
	session._on_opponent_status(false, 30000)
	assert_str(_label(board).text).starts_with(tr("BOARD_OPPONENT_DOWN").trim_suffix("…"))
	assert_str(_label(board).text).contains("۳۰")
	session._on_opponent_status(true, 0)
	assert_str(_label(board).text).is_equal("پهلوان ۱۲۳۴، امتیاز ۱۰۴۰")


func test_attach_with_opponent_already_down_shows_notice() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	var session: OnlineSession = _session(false, null)
	session.opponent_connected = false
	board.attach(session)
	assert_str(_label(board).text).starts_with("حریف قطع شد")


## شبیه‌ساز اندروید: پیام بلند حریف نوار بالا را پهن می‌کرد و دکمه‌ها از صفحه بیرون می‌رفتند.
func test_a_long_opponent_text_never_widens_the_board() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	await await_millis(100)
	var row: Control = _label(board).get_parent()
	for text: String in ["گردآفرید", "پهلوان ۹۰۲۷، امتیاز ۱۰۰۰", "حریف قطع شد؛ منتظر برگشتنش… (۲۸ ثانیه)", "شانزده‌نویسه‌ای‌ترین نام جهان برای یک پهلوان، امتیاز ۱۰۰۰"]:
		board._show_opponent(text)
		assert_float(row.get_combined_minimum_size().x).is_less_equal(720.0)
		assert_float(_label(board).get_combined_minimum_size().x).is_less_equal(Board.OPPONENT_WIDTH)
