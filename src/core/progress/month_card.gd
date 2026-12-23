class_name MonthCard
extends RefCounted
## «کارت ماه»: ۳۰ روز، روزی DAILY_GEMS جم. روزی که بازیکن سر نزند نمی‌سوزد و جم‌هایش جمع می‌شود.
## دو روز (به وقت تهران) در پروفایل: card_until آخرین روز اعتبار، card_claimed آخرین روزی که جمش گرفته شده.

const DAYS: int = 30
const DAILY_GEMS: int = 10


## یک ماه اضافه می‌کند؛ خریدِ پیش از پایان به ته کارت کنونی می‌چسبد.
static func add(p: Profile, now: int) -> void:
	var today: int = DayClock.day_of(now)
	if days_left(p, now) <= 0:
		p.gems += due(p, now) # جم‌های نگرفته‌ی کارت قبلی گم نشود
		p.card_claimed = today - 1
		p.card_until = today - 1
	p.card_until += DAYS


## کارتی که با ساعتِ جلو خریده شده به امروز می‌آید و شمار روزهای پرداخت‌شده‌اش عوض نمی‌شود. true = باید ذخیره شود.
static func sync_day(p: Profile, now: int) -> bool:
	var ahead: int = p.card_claimed - DayClock.day_of(now)
	if ahead <= 0:
		return false
	p.card_claimed -= ahead
	p.card_until -= ahead
	return true


## روزهای باقی‌مانده با احتساب امروز.
static func days_left(p: Profile, now: int) -> int:
	return maxi(p.card_until - DayClock.day_of(now) + 1, 0)


## جمی که همین حالا می‌شود گرفت.
static func due(p: Profile, now: int) -> int:
	return maxi(mini(DayClock.day_of(now), p.card_until) - p.card_claimed, 0) * DAILY_GEMS


static func claim(p: Profile, now: int) -> int:
	var gems: int = due(p, now)
	if gems > 0:
		p.gems += gems
		p.card_claimed = mini(DayClock.day_of(now), p.card_until)
	return gems
