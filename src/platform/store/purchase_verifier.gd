class_name PurchaseVerifier
extends RefCounted
## بررسی خرید پیش از دادن جایزه. این کلاس پایه (بدون سرور) همیشه UNKNOWN می‌دهد: بازی بدون سرور و آفلاین کار می‌کند.
## نتیجه: VALID | INVALID | UNKNOWN. فقط INVALID جایزه را مسدود می‌کند.

const VALID: String = "valid"
const INVALID: String = "invalid"
const UNKNOWN: String = "unknown"


## sku و توکن مایکت را می‌سنجد؛ ممکن است ناهمگام باشد (await).
func verify(_sku: String, _token: String) -> String:
	return UNKNOWN
