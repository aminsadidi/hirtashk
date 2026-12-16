extends GdUnitTestSuite


func test_digits_converts_int() -> void:
	assert_str(Fa.digits(1234567890)).is_equal("۱۲۳۴۵۶۷۸۹۰")


func test_digits_keeps_other_characters() -> void:
	assert_str(Fa.digits("نسخه 0.1")).is_equal("نسخه ۰.۱")


func test_digits_empty() -> void:
	assert_str(Fa.digits("")).is_equal("")
