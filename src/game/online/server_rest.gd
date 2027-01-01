class_name ServerRest
extends RefCounted
## ظرفیت آنلاینِ امروز پر شده است (سهمیه‌ی روزانه‌ی سرور): به‌جای خطا، ساعت باز شدن گفته می‌شود و تا چند دقیقه سرور بی‌خود صدا زده نمی‌شود.
## سهمیه هر شب ساعت ۰۰:۰۰ جهانی (۳:۳۰ بامداد تهران) از نو پر می‌شود.

const KEY: String = "MM_REST"
const DAY: int = 86400
## هر چند ثانیه یک بار واقعاً دوباره پرسیده می‌شود.
const ASK_AGAIN: int = 600
## شماره‌ی خطای خود کلادفلر برای درخواست‌های روزانه، و نشانی که سرور بازی برای بخش نبردها می‌گذارد.
const CLOUDFLARE_MARK: String = "1027"
const SERVER_MARK: String = "daily_rest"

static var _until: int = 0


## جواب /health می‌گوید ظرفیت امروز پر است؟
static func says(code: int, body: String) -> bool:
	return code >= 400 and body.contains(CLOUDFLARE_MARK) or code == 503 and body.contains(SERVER_MARK)


static func remember(now: int) -> void:
	_until = mini(now + ASK_AGAIN, opens_at(now))


static func active(now: int) -> bool:
	return now < _until and _until - now <= ASK_AGAIN


static func forget() -> void:
	_until = 0


@warning_ignore("integer_division")
static func opens_at(now: int) -> int:
	return (now / DAY + 1) * DAY
