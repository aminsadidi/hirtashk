class_name Fa
extends RefCounted
## ابزارهای متن فارسی برای رابط کاربری.

const _FA_DIGITS: String = "۰۱۲۳۴۵۶۷۸۹"


## رقم‌های انگلیسی متن را به رقم فارسی تبدیل می‌کند؛ بقیه‌ی نویسه‌ها دست نمی‌خورند.
static func digits(value: Variant) -> String:
	var result: String = ""
	for ch: String in str(value):
		var code: int = ch.unicode_at(0)
		if code >= 48 and code <= 57:
			result += _FA_DIGITS[code - 48]
		else:
			result += ch
	return result


## زمان مثل «۰۲:۳۴:۱۰».
static func clock(seconds: int) -> String:
	@warning_ignore("integer_division")
	return digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])
