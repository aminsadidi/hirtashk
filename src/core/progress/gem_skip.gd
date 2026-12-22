class_name GemSkip
extends RefCounted
## باز کردن فوری جایزه با جم. هر بار استفاده، هزینه‌ی بار بعدِ همان روز (به وقت تهران) را دو برابر می‌کند:
## یکی دو بار ارزان است و پشت سر هم باز کردن خیلی زود نمی‌صرفد. نیمه‌شب به قیمت عادی برمی‌گردد.
## همه‌چیز روی گوشی و از دو عدد ذخیره (روز و تعداد) حساب می‌شود: نه تایمر، نه درخواست به سرور.

const SECONDS_PER_GEM: int = 600
## فقط برای سرریز نشدن عدد؛ هزینه خیلی زودتر از این دست‌نیافتنی است.
const MAX_DOUBLINGS: int = 30


## چند بار امروز استفاده شده. ساعتِ عقب‌رفته قیمت را به حالت اول برنمی‌گرداند.
static func used_today(p: Profile, now: int) -> int:
	return 0 if DayClock.day_of(now) > p.skip_day else p.skip_count


## ساعتی که اشتباهی جلو بوده و درست شده: روز ثبت‌شده در آینده به امروز می‌آید (تعداد می‌ماند) تا قیمت فردا
## عادی شود، نه وقتی به آن روز دور برسیم. true = باید ذخیره شود.
static func sync_day(p: Profile, now: int) -> bool:
	if p.skip_day <= DayClock.day_of(now):
		return false
	p.skip_day = DayClock.day_of(now)
	return true


## ضریب قیمت الان: ۱، ۲، ۴، ۸، ...
static func multiplier(p: Profile, now: int) -> int:
	return 1 << mini(used_today(p, now), MAX_DOUBLINGS)


## جم لازم برای باز شدن همین حالا؛ ۰ = این جایگاه در حال باز شدن نیست.
static func cost(p: Profile, slot: int, now: int) -> int:
	if p.chests.status(slot, now) != "unlocking":
		return 0
	return ceili(float(p.chests.seconds_left(slot, now)) / SECONDS_PER_GEM) * multiplier(p, now)


## "" یا یکی از: not_unlocking، no_gems (بدون تغییر).
static func apply(p: Profile, slot: int, now: int) -> String:
	var price: int = cost(p, slot, now)
	if price <= 0:
		return "not_unlocking"
	if p.gems < price:
		return "no_gems"
	var used: int = used_today(p, now)
	p.gems -= price
	p.skip_day = DayClock.day_of(now)
	p.skip_count = mini(used + 1, MAX_DOUBLINGS)
	p.chests.slots[slot]["ready_at"] = now
	return ""
