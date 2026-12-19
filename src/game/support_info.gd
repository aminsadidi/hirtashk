class_name SupportInfo
extends RefCounted
## راه‌های تماس با پشتیبانی که در صفحه‌ی «تماس با ما» نشان داده می‌شوند (قانون مایکت).
## تا پیش از انتشار در مایکت باید پر شوند.

const EMAIL: String = "support@botikamin.ir"
const PHONE: String = ""
const PENDING_KEY: String = "CONTACT_PENDING"


## متن قابل نمایش: اگر مقدار خالی بود «به‌زودی»، وگرنه خود مقدار با رقم فارسی.
static func display(value: String) -> String:
	return String(TranslationServer.translate(PENDING_KEY)) if value.is_empty() else Fa.digits(value)


## نشانی‌ای که با زدن روی راه تماس باز می‌شود (mailto:/tel:)؛ برای مقدار خالی رشته‌ی خالی.
static func link(scheme: String, value: String) -> String:
	return "" if value.is_empty() else scheme + value.replace(" ", "")
