class_name Jalali
extends RefCounted
## سال و ماه شمسی از شماره‌ی روز DayClock؛ قاعده‌ی کبیسه‌ی ۳۳ ساله (برای سال‌های ۱۴۰۰ تا ۱۵۰۰ با تقویم رسمی یکی است).

## ۱ فروردین ۱۴۰۰ = ۲۱ مارس ۲۰۲۱.
const ANCHOR_YEAR: int = 1400
const ANCHOR_DAY: int = 18707


static func is_leap(year: int) -> bool:
	return posmod(year * 8 + 29, 33) < 8


static func month_length(year: int, month: int) -> int:
	if month <= 6:
		return 31
	return 30 if month < 12 or is_leap(year) else 29


## {"year", "month" (۱ تا ۱۲), "day" (۱ تا ۳۱)}؛ روزهای پیش از ۱۴۰۰ (ساعت خراب) همان روز اول ۱۴۰۰ حساب می‌شوند.
static func from_day(day: int) -> Dictionary:
	var left: int = maxi(day - ANCHOR_DAY, 0)
	var year: int = ANCHOR_YEAR
	while left >= (366 if is_leap(year) else 365):
		left -= 366 if is_leap(year) else 365
		year += 1
	var month: int = 1
	while left >= month_length(year, month):
		left -= month_length(year, month)
		month += 1
	return {"year": year, "month": month, "day": left + 1}
