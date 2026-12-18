class_name FakeBackend
extends StoreBackend
## درگاه آزمایشی برای ادیتور و تست: همه‌چیز فوری و بدون شبکه.

## "success" | "cancel" | "fail" | "lost": نتیجه‌ی خرید بعدی ("lost" = پرداخت شد ولی پاسخ هرگز نرسید).
var mode: String = "success"
## اگر خالی نباشد همین توکن برای هر خرید می‌آید (برای آزمون تکرار).
var fixed_token: String = ""
var owned: Array = []  # {"sku", "token"}
var consumed: Array[String] = []
var purchase_calls: int = 0
var _counter: int = 0


func init(skus: Array[String]) -> void:
	connected.emit(true)
	var products: Dictionary = {}
	for sku: String in skus:
		products[sku] = {"price": "TEST"}
	products_loaded.emit(products)


func purchase(sku: String) -> void:
	purchase_calls += 1
	if mode == "lost":
		_counter += 1
		owned.append({"sku": sku, "token": "fake-%d" % _counter})
		return
	if mode != "success":
		purchase_finished.emit({"ok": false, "cancelled": mode == "cancel", "sku": sku, "token": "", "code": 0})
		return
	_counter += 1
	var token: String = fixed_token if fixed_token != "" else "fake-%d" % _counter
	owned.append({"sku": sku, "token": token})
	purchase_finished.emit({"ok": true, "cancelled": false, "sku": sku, "token": token, "code": 0})


func consume(sku: String, token: String) -> void:
	for i: int in owned.size():
		if owned[i]["token"] == token:
			owned.remove_at(i)
			break
	consumed.append(token)
	consume_finished.emit(sku, true)


func query_owned() -> void:
	owned_loaded.emit(owned.duplicate(true))


func is_available() -> bool:
	return true


func unavailable_reason() -> String:
	return ""
