extends GdUnitTestSuite


func test_press_bounce_connects_and_scales() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	UiMotion.add_press_bounce(button)
	assert_int(button.button_down.get_connections().size()).is_equal(1)
	assert_int(button.button_up.get_connections().size()).is_equal(1)
	button.button_down.emit()
	await await_millis(150)
	assert_vector(button.scale).is_equal_approx(UiMotion.PRESS_SCALE, Vector2(0.01, 0.01))
	button.button_up.emit()
	await await_millis(400)
	assert_vector(button.scale).is_equal_approx(Vector2.ONE, Vector2(0.01, 0.01))


func test_intro_ends_fully_visible() -> void:
	var label: Label = auto_free(Label.new())
	add_child(label)
	UiMotion.play_intro([label])
	assert_float(label.modulate.a).is_equal(0.0)
	await await_millis(600)
	assert_float(label.modulate.a).is_equal_approx(1.0, 0.01)
	assert_vector(label.scale).is_equal_approx(Vector2.ONE, Vector2(0.01, 0.01))
