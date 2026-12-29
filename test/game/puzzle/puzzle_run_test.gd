extends GdUnitTestSuite
## معمای روز: هر معما با موتور حل‌شدنی است، جایزه روزی یک بار است و راهنما پس از شکست می‌آید.

const SAVE: String = "user://puzzle_run_test_save.json"
const NOW: int = 1800000000
const DAY: int = 86400
const BOARD: String = "res://scenes/board/board.tscn"


func before_test() -> void:
	PuzzleRun.save_path = SAVE
	_clean()


func after_test() -> void:
	PuzzleRun.leave()
	PuzzleRun.save_path = ""
	_clean()


func _clean() -> void:
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_every_puzzle_is_solvable_and_not_won_by_waiting() -> void:
	assert_int(PuzzleRun.puzzles().size()).is_greater(0)
	for i: int in PuzzleRun.puzzles().size():
		var puzzle: Dictionary = PuzzleRun.puzzles()[i]
		var state: MatchState = PuzzleRun.session_of(puzzle).state
		assert_int(state.turn).is_equal(RulesEngine.LAST_TURN)
		assert_bool(PuzzleSolver.wins(state, PuzzleRun.solution_of(puzzle))).override_failure_message("معمای %d حل نمی‌شود" % i).is_true()
		assert_bool(PuzzleSolver.wins(state, [])).override_failure_message("معمای %d بی‌زحمت برده است" % i).is_false()


func test_a_day_has_one_puzzle_and_the_next_day_another() -> void:
	PuzzleRun.begin(NOW)
	var first: Dictionary = PuzzleRun.today()
	PuzzleRun.begin(NOW)
	assert_dict(PuzzleRun.today()).is_equal(first)
	PuzzleRun.begin(NOW + DAY)
	assert_dict(PuzzleRun.today()).is_not_equal(first)


func test_reward_is_paid_once_a_day_and_every_seventh_brings_a_pack() -> void:
	for i: int in PuzzleRun.CYCLE:
		PuzzleRun.begin(NOW + i * DAY)
		var got: Dictionary = PuzzleRun.record(0)
		assert_int(got["coins"]).is_equal(PuzzleRun.COINS)
		assert_str(got["chest"]).is_equal(PuzzleRun.PACK if i == PuzzleRun.CYCLE - 1 else "")
		assert_int(PuzzleRun.record(0)["coins"]).is_equal(0)
	var save: SaveData = PlayerData.load(SAVE)
	assert_int(save.puzzles_solved).is_equal(PuzzleRun.CYCLE)
	assert_bool(PuzzleRun.solved_today(save, NOW + 6 * DAY)).is_true()
	assert_bool(PuzzleRun.solved_today(save, NOW + 7 * DAY)).is_false()


func test_hint_comes_only_after_two_fails() -> void:
	PuzzleRun.begin(NOW)
	PuzzleRun.record(1)
	assert_str(PuzzleRun.hint()).is_empty()
	PuzzleRun.record(1)
	var puzzle: Dictionary = PuzzleRun.today()
	var first: int = PuzzleRun.solution_of(puzzle)[0].card_uid
	var named: Array = PuzzleRun.make_session().state.players[0].hand.filter(func(c: CardInstance) -> bool: return c.uid == first)
	assert_str(PuzzleRun.hint()).contains((PlayerData.content().cards[named[0].def_id] as CardDef).name_fa)


func test_preview_does_not_give_the_answer_away() -> void:
	PuzzleRun.begin(NOW)
	var session: MatchSession = PuzzleRun.make_session()
	var before: Array = session.preview()
	for a: PlayAction in PuzzleRun.solution_of(PuzzleRun.today()):
		assert_bool(session.play(a.card_uid, a.location)).is_true()
	assert_array(session.preview()).is_equal(before)


func test_solving_on_the_board_shows_the_reward_and_gives_no_match_chest() -> void:
	PuzzleRun.begin(NOW)
	var board: Board = auto_free(load(BOARD).instantiate())
	var runner: GdUnitSceneRunner = scene_runner(board)
	await await_millis(300)
	assert_bool(board.session is PuzzleSession).is_true()
	assert_bool(board.timed).is_false()
	for a: PlayAction in PuzzleRun.solution_of(PuzzleRun.today()):
		board.session.play(a.card_uid, a.location)
	board.session.end_turn()
	assert_int(board.session.state.winner).is_equal(0)
	board._show_result()
	await await_millis(5000)
	assert_str((runner.find_child("ReasonLabel", true, false) as Label).text).contains("معما حل شد")
	assert_str((runner.find_child("AgainButton", true, false) as Button).text).is_equal(tr("RESULT_MENU"))
	assert_int(PlayerData.load(SAVE).puzzles_solved).is_equal(1)
