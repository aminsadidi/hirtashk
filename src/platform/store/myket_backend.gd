class_name MyketBackend
extends StoreBackend
## درگاه واقعی مایکت روی addons/MyketInAppBilling. بیرون از اندروید یا بی‌مایکت در دسترس نیست.
## کلید عمومی RSA مایکت (راز نیست) از ProjectSettings «hirtashk/myket_public_key» خوانده می‌شود.

const KEY_SETTING: String = "hirtashk/myket_public_key"
const CODE_USER_CANCELLED: int = -1005
const STATE_PURCHASED: int = 0

var _iap: MyketIAP
var _plugin: Object
var _skus: Array[String] = []
var _reason: String = "not_installed"


func _init() -> void:
	if OS.get_name() != "Android":
		return
	_iap = MyketIAP.new()
	if _iap.is_available():
		_plugin = _iap.get_plugin()
		_reason = "" if public_key() != "" else "no_key"


static func public_key() -> String:
	return str(ProjectSettings.get_setting(KEY_SETTING, "")).strip_edges()


func is_available() -> bool:
	return _plugin != null and _reason == ""


func unavailable_reason() -> String:
	return _reason


func init(skus: Array[String]) -> void:
	if not is_available():
		connected.emit(false)
		return
	_skus = skus
	_plugin.connect("connected", _on_connected)
	_plugin.connect("query_sku_details_finished", _on_products)
	_plugin.connect("purchase_finished", _on_purchase_finished)
	_plugin.connect("consume_finished", _on_consume_finished)
	_plugin.connect("purchases_query_finished", _on_owned)
	_plugin.connect("billing_error", _on_error)
	_plugin.call("setApplicationKey", public_key())
	_plugin.call("startConnection")


func purchase(sku: String) -> void:
	var r: Variant = _plugin.call("purchase", sku) if is_available() else null
	if not (r is Dictionary and r.get("successful", false)):
		purchase_finished.emit({"ok": false, "cancelled": false, "sku": sku, "token": "", "code": 0})


func consume(sku: String, _token: String) -> void:
	if is_available():
		_plugin.call("consume", sku)
	else:
		consume_finished.emit(sku, false)


func query_owned() -> void:
	if is_available():
		_plugin.call("refreshPurchases")
	else:
		owned_loaded.emit([])


func _on_connected(ok: bool, _message: String) -> void:
	if not ok:
		_reason = "connect_failed"
	connected.emit(ok)
	if ok:
		_plugin.call("querySkuDetailsForProducts", PackedStringArray(_skus))


func _on_products(items: Array) -> void:
	var products: Dictionary = {}
	for item: Variant in items:
		if item is Dictionary:
			products[str(item.get("product_id", ""))] = {"price": str(item.get("price", ""))}
	products_loaded.emit(products)


func _on_purchase_finished(result: Dictionary) -> void:
	var p: Variant = result.get("purchase", {})
	var d: Dictionary = p if p is Dictionary else {}
	var ok: bool = result.get("successful", false) and int(d.get("purchase_state", STATE_PURCHASED)) == STATE_PURCHASED
	purchase_finished.emit({"ok": ok, "cancelled": false, "sku": str(d.get("product_id", "")),
		"token": str(d.get("purchase_token", "")), "code": int(result.get("code", 0))})


func _on_consume_finished(result: Dictionary) -> void:
	var p: Variant = result.get("purchase", {})
	var d: Dictionary = p if p is Dictionary else {}
	consume_finished.emit(str(d.get("product_id", "")), result.get("successful", false))


func _on_owned(items: Array) -> void:
	var out: Array = []
	for item: Variant in items:
		if item is Dictionary and int(item.get("purchase_state", STATE_PURCHASED)) == STATE_PURCHASED:
			out.append({"sku": str(item.get("product_id", "")), "token": str(item.get("purchase_token", ""))})
	owned_loaded.emit(out)


func _on_error(error: Dictionary) -> void:
	var code: int = int(error.get("code", 0))
	match str(error.get("operation", "")):
		"purchase":
			purchase_finished.emit({"ok": false, "cancelled": code == CODE_USER_CANCELLED, "sku": "",
				"token": "", "code": code})
		"consume":
			consume_finished.emit("", false)
		"refresh_purchases":
			owned_loaded.emit([])
