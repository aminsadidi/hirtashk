extends GdUnitTestSuite
## VersusSplash: نام دو طرف را نشان می‌دهد، لمس را رد نمی‌کند و خودش می‌رود.


func test_shows_names_and_frees_itself() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	host.size = Vector2(720, 1280)
	var splash: VersusSplash = VersusSplash.play(host, "تو", "حریف")
	var texts: Array = splash.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_array(texts).contains_exactly(["تو", "حریف"])
	assert_int(splash.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	await await_millis(int((VersusSplash.IN_SECONDS + 0.25 + VersusSplash.HOLD_SECONDS + VersusSplash.OUT_SECONDS + 0.3) * 1000.0))
	assert_bool(is_instance_valid(splash)).is_false()
