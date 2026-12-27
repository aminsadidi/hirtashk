extends GdUnitTestSuite
## FramePace: نمایشگر تند فقط وقتی انگشت روی صفحه است با نرخ کامل کار می‌کند.

const PACE: GDScript = preload("res://src/platform/frame_pace.gd")


func after_test() -> void:
	Engine.max_fps = 0


func test_the_calm_rate_divides_the_screen_evenly() -> void:
	assert_int(PACE.calm_rate(120.0)).is_equal(60)
	assert_int(PACE.calm_rate(119.9)).is_equal(60)
	assert_int(PACE.calm_rate(144.0)).is_equal(72)
	assert_int(PACE.calm_rate(90.0)).is_equal(0)
	assert_int(PACE.calm_rate(60.0)).is_equal(0)
	assert_int(PACE.calm_rate(-1.0)).is_equal(0)


func test_a_finger_brings_the_full_rate_back_for_a_while() -> void:
	var pace: Node = auto_free(PACE.new())
	add_child(pace)
	pace.call("watch", 60)
	assert_int(Engine.max_fps).is_equal(60)
	pace.call("_input", InputEventScreenTouch.new())
	assert_int(Engine.max_fps).is_equal(0)
	pace.call("_process", 1.0)
	assert_int(Engine.max_fps).is_equal(0)
	pace.call("_process", 1.0)
	assert_int(Engine.max_fps).is_equal(60)
