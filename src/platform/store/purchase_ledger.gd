class_name PurchaseLedger
extends RefCounted
## دفتر خریدهای پردازش‌شده در user://purchases.json: هر توکن فقط یک‌بار جایزه می‌دهد؛
## پرچم بسته‌ی شروع هم اینجاست (جدا از فایل ذخیره‌ی بازی).

const DEFAULT_PATH: String = "user://purchases.json"

var processed: Array[String] = []
var starter_pack: bool = false
## skuهایی که پیش از پرداخت نشانه خورده‌اند و هنوز جایزه‌شان ثبت نشده (برای بازیابی پس از خرابی).
var pending: Array[String] = []


func has(token: String) -> bool:
	return processed.has(token)


func add(token: String) -> void:
	if token != "" and not processed.has(token):
		processed.append(token)


func is_pending(sku: String) -> bool:
	return pending.has(sku)


func add_pending(sku: String) -> void:
	if not pending.has(sku):
		pending.append(sku)


## درست اگر نشانه‌ای بود و برداشته شد.
func clear_pending(sku: String) -> bool:
	if not pending.has(sku):
		return false
	pending.erase(sku)
	return true


static func load_from(path: String = DEFAULT_PATH) -> PurchaseLedger:
	var ledger: PurchaseLedger = PurchaseLedger.new()
	if not FileAccess.file_exists(path):
		return ledger
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return ledger
	var d: Dictionary = json.data
	if d.get("processed") is Array:
		for token: Variant in d["processed"]:
			if token is String:
				ledger.add(token)
	if d.get("pending") is Array:
		for sku: Variant in d["pending"]:
			if sku is String:
				ledger.add_pending(sku)
	ledger.starter_pack = d.get("starter_pack") is bool and d["starter_pack"]
	return ledger


## نوشتن اتمی: فایل موقت، سپس تغییر نام.
func save(path: String = DEFAULT_PATH) -> Error:
	var tmp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"processed": processed, "starter_pack": starter_pack, "pending": pending}))
	file.close()
	return DirAccess.rename_absolute(tmp, path)
