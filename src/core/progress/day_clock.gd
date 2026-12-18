class_name DayClock
extends RefCounted
## مرز روز برای بازنشانی‌های روزانه و هفتگی: نیمه‌شب به وقت تهران (UTC+3:30، ایران ساعت تابستانی ندارد)،
## نه نیمه‌شب UTC که ۰۳:۳۰ تهران می‌افتد. زمان از بیرون می‌آید (ثانیه‌ی یونیکس)؛ بدون Time/OS.

const DAY_SECONDS: int = 86400
## UTC+3:30 به ثانیه.
const TEHRAN_OFFSET: int = 12600


## شماره‌ی روز تقویمی تهران برای زمان now (یونیکس، UTC)؛ با نیمه‌شب تهران یکی بالا می‌رود.
static func day_of(now: int) -> int:
	var local: int = now + TEHRAN_OFFSET
	@warning_ignore("integer_division")
	return (local - posmod(local, DAY_SECONDS)) / DAY_SECONDS


## ثانیه‌های مانده تا نیمه‌شب بعدی تهران (۱..۸۶۴۰۰).
static func seconds_left(now: int) -> int:
	return DAY_SECONDS - posmod(now + TEHRAN_OFFSET, DAY_SECONDS)
