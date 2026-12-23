class_name GoogleReturn
extends RefCounted
## بازگشت از صفحه‌ی «ورود با گوگل» در مرورگر: نشانی hirtashk://google/<کد شش‌رقمی> بازی را باز می‌کند (tools/android_privacy/android_return_export.gd).
## کد فقط برای همان حسابی کار می‌کند که ورود را شروع کرده، پس اگر برنامه‌ی دیگری هم آن را ببیند به دردش نمی‌خورد.

const LINK: String = "hirtashk://google/"
const CODE_LENGTH: int = 6
## مهلت سرور برای تمام کردن ورود (ثانیه).
const WAIT_SECONDS: int = 15 * 60

## تست‌ها به‌جای اندروید نشانی را از اینجا می‌دهند.
static var source: Callable = Callable()
static var _used: String = ""


## کد تازه‌ای که مرورگر آورده؛ هر نشانی فقط یک بار. خالی = خبری نیست.
static func take() -> String:
	var link: String = _link()
	if link.is_empty() or link == _used:
		return ""
	_used = link
	return digits(link.trim_prefix(LINK)) if link.begins_with(LINK) else ""


## آیا این دستگاه همین تازگی ورود با گوگل را شروع کرده؟
static func waiting(account: AccountStore) -> bool:
	var passed: int = int(Time.get_unix_time_from_system()) - account.google_started
	return account.google_started > 0 and passed >= 0 and passed < WAIT_SECONDS


## بازی از نو با نشانی بازگشت باز شده (اندروید وقتی مرورگر جلو بود آن را بسته بود)؟
static func reopened(account_path: String) -> bool:
	return _link() != _used and _link().begins_with(LINK) and waiting(AccountStore.load_from(account_path))


## فقط شش رقم (فارسی، عربی یا انگلیسی) پذیرفته است؛ وگرنه خالی.
static func digits(text: String) -> String:
	var out: String = ""
	for ch: String in text.strip_edges():
		var c: int = ch.unicode_at(0)
		for zero: int in [0x30, 0x660, 0x6F0]:
			if c >= zero and c < zero + 10:
				out += str(c - zero)
	return out if out.length() == CODE_LENGTH else ""


static func _link() -> String:
	if source.is_valid():
		return source.call()
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var activity: Object = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var intent: Object = activity.call("getIntent") if activity != null else null
	var link: Variant = intent.call("getDataString") if intent != null else null
	return link if link is String else ""
