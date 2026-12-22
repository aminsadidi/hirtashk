extends GdUnitTestSuite
## سرعت ×۲ نبرد آفلاین: یادش می‌ماند، فقط هنگام رو شدن اثر دارد و هرگز بیرون از نبرد نمی‌ماند.

const BOARD: String = "res://scenes/board/board.tscn"
const SETTINGS: String = "user://board_speed_test.cfg"


func after_test() -> void:
	Engine.time_scale = 1.0
	if FileAccess.file_exists(SETTINGS):
		DirAccess.remove_absolute(SETTINGS)


func _speed_of(board: Board) -> SpeedButton:
	board.attach(MatchSession.start_default())
	var speed: SpeedButton = board.find_child("SpeedButton", true, false)
	speed.settings_path = SETTINGS
	speed.fast = false
	return speed


func test_toggle_is_remembered_and_only_speeds_up_the_reveal() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	var speed: SpeedButton = _speed_of(board)
	speed.pressed.emit()
	assert_bool(SettingsStore.load_from(SETTINGS).fast_battle).is_true()
	assert_float(Engine.time_scale).is_equal(1.0)
	speed.begin()
	speed.begin() # دو بار صدا زدن روی هم جمع نمی‌شود
	assert_float(Engine.time_scale).is_equal(SpeedButton.FAST)
	speed.finish()
	speed.finish()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_leaving_in_the_middle_of_a_reveal_restores_the_speed() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	var speed: SpeedButton = _speed_of(board)
	speed.fast = true
	speed.begin()
	speed.get_parent().remove_child(speed)
	assert_float(Engine.time_scale).is_equal(1.0)
	speed.free()


func test_a_whole_turn_ends_at_normal_speed() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	var speed: SpeedButton = _speed_of(board)
	speed.fast = true
	board.call("_end_turn")
	var peak: float = 1.0
	for i: int in 900:
		await await_idle_frame()
		peak = maxf(peak, Engine.time_scale)
		if not board.get("_busy"):
			break
	assert_float(peak).is_equal(SpeedButton.FAST)
	assert_float(Engine.time_scale).is_equal(1.0)


func test_untimed_board_has_no_speed_button() -> void:
	var board: Board = scene_runner(BOARD).scene() as Board
	board.timed = false
	board.attach(MatchSession.start_default())
	assert_object(board.find_child("SpeedButton", true, false)).is_null()
