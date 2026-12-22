class_name GameClock
extends RefCounted
## ساعت بازی: زمان واقعی که با عوض کردن ساعت گوشی تکان نمی‌خورد. جایزه‌ها، روز تازه و قیمت جم از همین می‌خوانند.
## زمان = آخرین ساعت اینترنت + گذر شمارنده‌ی «از روشن شدن گوشی» (elapsedRealtime) که کاربر نمی‌تواند تنظیمش کند.
## بی‌اینترنت هم کار می‌کند؛ فقط اگر گوشی خاموش و روشن شده باشد، شمارش از آخرین زمان ذخیره‌شده ادامه می‌یابد
## تا دوباره یک بار به اینترنت وصل شود. ClockSync ساعت اینترنت را می‌گیرد.

const DEFAULT_PATH: String = "user://clock.json"
## زمانی پیش از ساخت این بخش یعنی پاسخ اینترنت خراب است.
const EARLIEST: int = 1790000000

static var path: String = DEFAULT_PATH
## جای شمارنده و ساعت گوشی در تست؛ خالی = واقعی. هر دو ثانیه برمی‌گردانند.
static var uptime_source: Callable
static var device_source: Callable
## false = از آخرین روشن شدن گوشی هنوز ساعت اینترنت نگرفته‌ایم.
static var confirmed: bool = false
static var _base: int = 0
static var _base_uptime: int = 0
static var _loaded: bool = false
static var _system_clock: Variant = null


static func now() -> int:
	_ensure_loaded()
	return _base + maxi(0, uptime() - _base_uptime)


## ساعت اینترنت رسید. خروجی: چند ثانیه با چیزی که فکر می‌کردیم فرق داشت؛ منفی = ساعت ما جلو بود.
static func set_true_time(unix: int) -> int:
	if unix < EARLIEST:
		return 0
	var before: int = now()
	_base = unix
	_base_uptime = uptime()
	confirmed = true
	save()
	return unix - before


## زمان جاری ثبت می‌شود تا پس از خاموش و روشن شدن گوشی از همین‌جا ادامه یابد.
static func save() -> void:
	var t: int = now()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"time": t, "uptime": uptime(), "confirmed": confirmed}))


## برای تست: وضعیت حافظه پاک می‌شود، مثل بستن و باز کردن بازی.
static func forget() -> void:
	_loaded = false
	confirmed = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_base_uptime = uptime()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var saved: Dictionary = raw if raw is Dictionary else {}
	var saved_time: int = Lenient.int_or(saved.get("time"), 0)
	if saved_time < EARLIEST: # بار اول: تنها چیزی که داریم ساعت گوشی است و فقط همین یک بار به آن تکیه می‌کنیم
		_base = int(device_source.call()) if device_source.is_valid() else int(Time.get_unix_time_from_system())
		return
	_base = saved_time
	var saved_uptime: int = Lenient.int_or(saved.get("uptime"), -1)
	# شمارنده کمتر از قبل = گوشی خاموش و روشن شده؛ مدت خاموشی معلوم نیست
	if _counts_across_runs() and saved_uptime >= 0 and saved_uptime <= _base_uptime:
		_base_uptime = saved_uptime
		confirmed = saved.get("confirmed") is bool and saved["confirmed"]


static func _counts_across_runs() -> bool:
	return uptime_source.is_valid() or OS.has_feature("android")


## ثانیه از روشن شدن گوشی، با حساب زمان خواب. بیرون از اندروید: از باز شدن بازی.
static func uptime() -> int:
	if uptime_source.is_valid():
		return int(uptime_source.call())
	if OS.has_feature("android"):
		if _system_clock == null:
			_system_clock = Engine.get_singleton("JavaClassWrapper").call("wrap", "android.os.SystemClock")
		var ms: Variant = _system_clock.call("elapsedRealtime") if _system_clock != null else null
		if ms is int or ms is float:
			@warning_ignore("integer_division")
			return int(ms) / 1000
	@warning_ignore("integer_division")
	return Time.get_ticks_msec() / 1000
