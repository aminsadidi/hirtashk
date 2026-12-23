extends GdUnitTestSuite
## در صفحه‌های پیمایشی هیچ دکمه یا قابی نباید کشیدن انگشت را بگیرد؛ وگرنه روی گوشی صفحه پایین نمی‌آید.

const SCREENS: Array[String] = ["shop/shop_screen", "book/book_screen", "path/path_screen", "menu/about_screen", "menu/account_screen", "menu/leaderboard_screen", "story/tales_screen", "menu/friends_screen", "hall/hall_screen"]


func test_nothing_inside_a_scroll_swallows_the_drag() -> void:
	for path: String in SCREENS:
		var screen: Node = auto_free((load("res://scenes/%s.tscn" % path) as PackedScene).instantiate())
		add_child(screen)
		await await_idle_frame()
		await await_idle_frame()
		var scrolls: Array[Node] = screen.find_children("*", "ScrollContainer", true, false)
		assert_array(scrolls).is_not_empty()
		for scroll: Node in scrolls:
			for n: Node in scroll.find_children("*", "Control", true, false):
				if n is Slider or n is ScrollBar or n is LineEdit:
					continue
				assert_int((n as Control).mouse_filter).override_failure_message("%s: %s" % [path, n.name]).is_not_equal(Control.MOUSE_FILTER_STOP)
