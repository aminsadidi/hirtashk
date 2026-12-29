extends GdUnitTestSuite
## «داستانی بودن» ویژگی جلسه است نه استاتیک جهانی: آموزش، بازی سریع و آنلاین نتیجه‌ی داستان را ثبت نمی‌کنند.

const BOARD: String = "res://scenes/board/board.tscn"
const TUTORIAL: String = "res://scenes/tutorial/tutorial.tscn"
const SAVE: String = "user://story_flag_test_save.json"

var _old_path: String


func before_test() -> void:
	_old_path = StoryRun.save_path
	StoryRun.save_path = SAVE
	StoryRun.reset()
	var data: SaveData = SaveData.new()
	data.story_khan = 1
	data.tutorial_done = true
	SaveStore.save(data, SAVE)


func after_test() -> void:
	StoryRun.save_path = _old_path
	StoryRun.reset()
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _win(board: Board) -> void:
	board.session.state.phase = MatchState.PHASE_ENDED
	board.session.state.winner = 0
	board.session.state.end_reason = "locations"
	board._show_result()


func test_make_session_marks_story_and_plain_sessions_are_not() -> void:
	assert_object(StoryRun.make_session()).is_null()
	StoryRun.current_khan = 2
	var s: MatchSession = StoryRun.make_session()
	assert_bool(s.story).is_true()
	assert_bool(MatchSession.start_default().story).is_false()


func test_tutorial_win_with_stale_current_khan_records_nothing() -> void:
	StoryRun.current_khan = 2 # باقی‌مانده از خوانی که قبلاً بازی شده
	var tutorial: Control = auto_free(load(TUTORIAL).instantiate())
	tutorial.set("save_path", SAVE)
	var runner: GdUnitSceneRunner = scene_runner(tutorial)
	await await_millis(300)
	assert_bool(StoryRun.active()).is_false()
	var board: Board = tutorial.get("board")
	assert_bool(board.session.story).is_false()
	_win(board)
	var saved: SaveData = SaveStore.load_from(SAVE)
	assert_int(saved.story_khan).is_equal(1)
	assert_int(saved.story_streak).is_equal(0)
	assert_dict(saved.boss_losses).is_empty()
	var menu_button: Button = runner.find_child("MenuButton", true, false) as Button
	if menu_button != null:
		assert_str(menu_button.text).is_not_equal(tr("BOARD_MAP"))


func test_tutorial_end_leads_into_the_story_and_marks_it_done() -> void:
	SaveStore.save(SaveData.new(), SAVE) # آموزش هنوز دیده نشده
	var tutorial: Control = auto_free(load(TUTORIAL).instantiate())
	tutorial.set("save_path", SAVE)
	var runner: GdUnitSceneRunner = scene_runner(tutorial)
	await await_millis(300)
	var board: Board = tutorial.get("board")
	assert_str(board.continue_to).is_equal(StoryRun.MAP_SCENE)
	_win(board)
	await await_millis(5000) # حکم سنگرها پیش از صفحه‌ی نتیجه
	assert_str((runner.find_child("AgainButton", true, false) as Button).text).is_equal("شروع داستان")
	assert_bool(SaveStore.load_from(SAVE).tutorial_done).is_true()


func test_stale_current_khan_does_not_make_a_plain_board_story() -> void:
	StoryRun.current_khan = 2
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(MatchSession.start_default())
	await await_millis(100)
	_win(board)
	assert_int(SaveStore.load_from(SAVE).story_khan).is_equal(1)
	assert_int(SaveStore.load_from(SAVE).wins).is_equal(0)


func test_real_story_session_still_records_and_unlocks() -> void:
	var before: SaveData = SaveStore.load_from(SAVE)
	before.story_stage = StoryData.load_index(0).stages(2) - 1 # میدان آخرِ خوان
	SaveStore.save(before, SAVE)
	StoryRun.current_khan = 2
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(StoryRun.make_session())
	await await_millis(100)
	assert_bool(board.session.story).is_true()
	_win(board)
	var saved: SaveData = SaveStore.load_from(SAVE)
	assert_int(saved.story_khan).is_equal(2)
	assert_int(saved.wins).is_equal(1)


func test_online_session_is_never_story() -> void:
	StoryRun.current_khan = 2
	var offline: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["zal", "hirtashk"])
	var msg: Dictionary = JSON.parse_string(OnlineHelper.start_msg(offline.state))
	var online: OnlineSession = OnlineSession.from_start(auto_free(OnlineClient.new()), msg)
	assert_bool(online.story).is_false()


func test_story_board_names_the_khan_opponent_and_plain_board_does_not() -> void:
	StoryRun.current_khan = 2
	var s: MatchSession = StoryRun.make_session()
	var title: String = StoryRun.opponent_title
	assert_str(title).is_not_empty()
	var board: Board = scene_runner(BOARD).scene() as Board
	board.attach(s)
	await await_millis(100)
	assert_str((board.find_child("OpponentLabel", true, false) as Label).text).is_equal(title)
	board.attach(MatchSession.start_default()) # بازی سریع با عنوان مانده از خوان: همان «حریف»
	assert_str((board.find_child("OpponentLabel", true, false) as Label).text).is_equal(tr("BOARD_OPPONENT"))
	StoryRun.reset()
	assert_str(StoryRun.opponent_title).is_empty()


func test_every_khan_has_its_own_opponent_face() -> void:
	StoryRun.reset()
	assert_object(StoryRun.opponent_face()).is_null()
	for khan: int in range(1, SaveData.MAX_KHAN + 1):
		StoryRun.current_khan = khan
		assert_object(StoryRun.opponent_face()).is_not_null()
	StoryRun.reset()


func test_warriors_on_the_way_have_their_own_faces() -> void:
	StoryRun.reset()
	StoryRun.current_khan = 1
	var main_foe: Texture2D = StoryRun.opponent_face()
	StoryRun.current_last = false
	var seen: Array[Texture2D] = [main_foe]
	for stage: int in 3:
		StoryRun.current_stage = stage
		var face: Texture2D = StoryRun.opponent_face()
		assert_object(face).is_not_null()
		assert_bool(seen.has(face)).is_false()
		seen.append(face)
	StoryRun.reset()
