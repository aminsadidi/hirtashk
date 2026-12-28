extends GdUnitTestSuite
## یک فشار دکمه‌ی بازگشت = یک کار، حتی اگر گوشی آن را دو بار برساند.


func before_test() -> void:
	BackGuard.reset()


func after_test() -> void:
	BackGuard.reset()


func test_the_repeat_of_one_press_is_dropped() -> void:
	assert_bool(BackGuard.accept(1, 1000, 60)).is_true()
	assert_bool(BackGuard.accept(1, 1000, 60)).is_false() # در همان فریم
	assert_bool(BackGuard.accept(1, 1020, 61)).is_false() # فریم بعد
	assert_bool(BackGuard.accept(2, 1020, 61)).is_false() # صفحه‌ی تازه هم تکرار را نمی‌گیرد
	assert_bool(BackGuard.accept(1, 1700, 62)).is_false() # فریم کند


func test_every_node_hears_the_same_press_once() -> void:
	assert_bool(BackGuard.accept(1, 1000, 60)).is_true()
	assert_bool(BackGuard.accept(2, 1000, 60)).is_true()


func test_the_next_real_press_counts() -> void:
	assert_bool(BackGuard.accept(1, 1000, 60)).is_true()
	assert_bool(BackGuard.accept(1, 1300, 78)).is_true()


func test_a_doubled_back_closes_the_leave_question_and_keeps_it_closed() -> void:
	var menu: Control = auto_free((load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate())
	menu.set("save_path", "user://back_guard_test.json")
	add_child(menu)
	await await_idle_frame()
	(menu.get("_daily_overlay") as Control).hide()
	var ask: Control = menu.get("_quit_popup")
	ask.show()
	menu.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	menu.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool(ask.visible).is_false()
