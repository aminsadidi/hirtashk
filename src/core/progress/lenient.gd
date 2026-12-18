class_name Lenient
extends RefCounted
## خواندن مقدار از JSON ذخیره‌شده بدون کرش: نوع نادرست = مقدار پیش‌فرض.


## JSON عددها را float می‌خواند؛ int یا float صحیح پذیرفته می‌شود، بقیه fallback.
static func int_or(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float and is_finite(value) and absf(value) < 1e15 and value == floorf(value):
		return int(value)
	return fallback
