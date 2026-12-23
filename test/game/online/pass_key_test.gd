extends GdUnitTestSuite


## برابر با pbkdf2Sync در Node؛ اگر عوض شود همه‌ی رمزها از کار می‌افتند.
func test_key_is_standard_pbkdf2() -> void:
	assert_str(PassKey.make("abcdefgh", 20000, "salt")).is_equal("dcbf0bf7591de7b8a6f264debb724056a1d2bd7739ff79145d329bfeed2b2809")


func test_every_keyboard_gives_the_same_key() -> void:
	assert_str(PassKey.make("كيان۱۲۳۴", 5)).is_equal(PassKey.make(" کیان1234", 5))
	assert_str(PassKey.make("Kian1234", 5)).is_not_equal(PassKey.make("kian1234", 5))


func test_weak_passwords_are_refused() -> void:
	for p: String in ["", "abc123", "کوتاه۱"]:
		assert_str(PassKey.weakness(p, "kaveh")).is_equal("ACCOUNT_ERR_PASS_SHORT")
	for p: String in ["09121234567", "۱۳۷۰۰۱۰۱", "onlyletters"]:
		assert_str(PassKey.weakness(p, "kaveh")).is_equal("ACCOUNT_ERR_PASS_MIX")
	for p: String in ["password123", "aaaaaaa1", "abcd1234", "kaveh1234", "رستم۱۲۳۴۵", "qwerty123", "ali12345678"]:
		assert_str(PassKey.weakness(p, "kaveh")).override_failure_message(p).is_equal("ACCOUNT_ERR_PASS_EASY")
	for p: String in ["blue-horse-7", "کوه۴۷دریا", "m9Tz2qLw"]:
		assert_str(PassKey.weakness(p, "kaveh")).override_failure_message(p).is_empty()
