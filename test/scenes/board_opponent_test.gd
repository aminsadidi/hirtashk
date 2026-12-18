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
