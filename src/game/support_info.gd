class_name SupportInfo
extends RefCounted
## راه‌های تماس با پشتیبانی که در صفحه‌ی «تماس با ما» نشان داده می‌شوند (قانون مایکت).
## تا پیش از انتشار در مایکت باید پر شوند.

const EMAIL: String = ""
const PHONE: String = ""
const PENDING_TEXT: String = "به‌زودی"


## متن قابل نمایش: اگر مقدار خالی بود «به‌زودی»، وگرنه خود مقدار با رقم فارسی.
static func display(value: String) -> String:
	return PENDING_TEXT if value.is_empty() else Fa.digits(value)
