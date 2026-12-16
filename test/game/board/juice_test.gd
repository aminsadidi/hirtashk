extends GdUnitTestSuite
## جلوه‌های کوتاه: متن عدد شناور، لرزش و برگشت به جای اول.


func test_delta_text_uses_persian_digits_and_real_minus() -> void:
	assert_str(Juice.delta_text(2)).is_equal("+۲")
	assert_str(Juice.delta_text(-3)).is_equal("−۳")


func test_float_number_colors_and_zero() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	var card: Control = auto_free(Control.new())
	host.add_child(card)
	assert_object(Juice.float_number(host, card, 0)).is_null()
	var up: Label = Juice.float_number(host, card, 2)
	var down: Label = Juice.float_number(host, card, -3)
	assert_str(up.text).is_equal("+۲")
	assert_str(down.text).is_equal("−۳")
	assert_object(up.get_theme_color("font_color")).is_equal(Juice.UP_COLOR)
	assert_object(down.get_theme_color("font_color")).is_equal(Juice.DOWN_COLOR)
	assert_int(host.get_child_count()).is_equal(3)


func test_shake_returns_home() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	host.position = Vector2(5, 7)
	Juice.shake(host)
	Juice.shake(host) # هم‌پوشان
	await await_millis(int(Juice.SHAKE_SECONDS * 1000) + 250)
	assert_object(host.position).is_equal(Vector2(5, 7))
