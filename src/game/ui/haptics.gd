class_name Haptics
extends RefCounted
## لرزش کوتاه گوشی؛ فقط روی اندروید و وقتی تنظیم «لرزش» روشن است.


## آیا باید لرزید؟ (خالص، برای تست)
static func allowed(os_name: String, store: SettingsStore) -> bool:
	return os_name == "Android" and store.vibration


## ms میلی‌ثانیه می‌لرزد؛ روی دسکتاپ یا با تنظیم خاموش کاری نمی‌کند.
static func buzz(ms: int) -> void:
	if allowed(OS.get_name(), SettingsStore.load_from()):
		Input.vibrate_handheld(ms)
