class_name StoreBackend
extends RefCounted
## رابط درگاه خرید. پیاده‌سازی‌ها: MyketBackend (گوشی)، FakeBackend (ادیتور و تست).
## همه‌ی نتیجه‌ها با سیگنال می‌آیند (ممکن است هم‌زمان، داخل خود فراخوانی، فرستاده شوند).

## اتصال برقرار شد (ok) یا نشد.
signal connected(ok: bool)
## قیمت‌ها: sku -> {"price": String}.
@warning_ignore("unused_signal")
signal products_loaded(products: Dictionary)
## نتیجه‌ی خرید: {"ok": bool, "cancelled": bool, "sku": String, "token": String, "code": int}.
@warning_ignore("unused_signal")
signal purchase_finished(result: Dictionary)
## نتیجه‌ی مصرف‌کردن (consume).
signal consume_finished(sku: String, ok: bool)
## خریدهای در اختیار کاربر: Array از {"sku": String, "token": String}.
@warning_ignore("unused_signal")
signal owned_loaded(purchases: Array)


## اتصال به فروشگاه و دریافت قیمت‌ها.
func init(_skus: Array[String]) -> void:
	connected.emit(false)


func purchase(_sku: String) -> void:
	purchase_finished.emit({"ok": false, "cancelled": false, "sku": _sku, "token": "", "code": 0})


## sku را برای مایکت و token را برای ردیابی می‌گیرد.
func consume(sku: String, _token: String) -> void:
	consume_finished.emit(sku, false)


func query_owned() -> void:
	owned_loaded.emit([])


func is_available() -> bool:
	return false


## دلیل در دسترس نبودن: "" | "not_installed" | "no_key" | "connect_failed".
func unavailable_reason() -> String:
	return "not_installed"
