class_name Store
extends RefCounted
## فروشگاه: فهرست محصول‌ها، انتخاب درگاه، خرید، ثبت بدون تکرار، مصرف و بازیابی.
## خرید فقط از راه مایکت (MyketBackend)؛ در ادیتور FakeBackend. وضعیت‌ها با status_changed می‌آیند:
## purchasing | success | cancelled | failed | full | owned | unavailable | restored | nothing_to_restore

signal status_changed(code: String)
signal prices_changed

const COINS_SMALL: String = "coins_small"
const COINS_LARGE: String = "coins_large"
const GOLD_CHEST: String = "gold_chest"
const STARTER_PACK: String = "starter_pack"
const ORDER: Array[String] = [STARTER_PACK, COINS_SMALL, COINS_LARGE, GOLD_CHEST]
const ALREADY_OWNED_CODE: int = 7

## نام (کلید متن)، سکه، نوع صندوق و مصرفی بودن هر محصول. عددها داده‌اند، نه منطق.
const PRODUCTS: Dictionary = {
	COINS_SMALL: {"name": "SHOP_NAME_COINS_SMALL", "coins": 100, "chest": "", "consumable": true},
	COINS_LARGE: {"name": "SHOP_NAME_COINS_LARGE", "coins": 600, "chest": "", "consumable": true},
	GOLD_CHEST: {"name": "SHOP_NAME_GOLD_CHEST", "coins": 0, "chest": "gold", "consumable": true},
	STARTER_PACK: {"name": "SHOP_NAME_STARTER_PACK", "coins": 300, "chest": "silver", "consumable": false},
}

var backend: StoreBackend
var save_path: String = ""
var ledger_path: String = PurchaseLedger.DEFAULT_PATH
var prices: Dictionary = {}  # sku -> String
var ready: bool = false

var _busy: String = ""  # "" | "buy" | "restore" | "recover"
var _buying: String = ""
var _restored_any: bool = false


func _init(p_backend: StoreBackend = null, p_save_path: String = "", p_ledger_path: String = PurchaseLedger.DEFAULT_PATH) -> void:
	backend = p_backend if p_backend != null else pick_backend()
	save_path = p_save_path
	ledger_path = p_ledger_path
	backend.connected.connect(_on_connected)
	backend.products_loaded.connect(_on_products)
	backend.purchase_finished.connect(_on_purchase_finished)
	backend.owned_loaded.connect(_on_owned)


## مایکت اگر هست، در ادیتور درگاه آزمایشی، وگرنه مایکتِ در دسترس‌نشده.
static func pick_backend() -> StoreBackend:
	var myket: MyketBackend = MyketBackend.new()
	if not myket.is_available() and OS.has_feature("editor"):
		return FakeBackend.new()
	return myket


## تکی بودن (بسته‌ی شروع) و جای خالی صندوق را نمی‌بیند؛ فقط جایزه را اعمال می‌کند.
## جایزه‌ی اعمال‌شده {"coins": int, "chest": String} یا {} اگر شناخته‌نشده یا جای صندوق نیست (بدون تغییر).
static func grant(sku: String, profile: Profile) -> Dictionary:
	if not PRODUCTS.has(sku) or not fits(sku, profile):
		return {}
	var product: Dictionary = PRODUCTS[sku]
	profile.collection.coins += int(product["coins"])
	if product["chest"] != "":
		profile.chests.add(product["chest"])
	return {"coins": int(product["coins"]), "chest": product["chest"]}


## آیا جایزه‌ی sku جا می‌شود (صندوق به جایگاه خالی نیاز دارد).
static func fits(sku: String, profile: Profile) -> bool:
	return PRODUCTS.has(sku) and (PRODUCTS[sku]["chest"] == "" or not profile.chests.is_full())


func skus() -> Array[String]:
	return ORDER.duplicate()


## قیمت از درگاه یا "" وقتی در دسترس نیست.
func price_of(sku: String) -> String:
	return str(prices.get(sku, ""))


func is_busy() -> bool:
	return _busy == "buy" or _busy == "restore"


func is_available() -> bool:
	return backend.is_available()


func start() -> void:
	backend.init(skus())


## "" یا دلیل نخریدن: unavailable | owned | full.
func block_reason(sku: String) -> String:
	if not PRODUCTS.has(sku) or not backend.is_available():
		return "unavailable"
	if sku == STARTER_PACK and PurchaseLedger.load_from(ledger_path).starter_pack:
		return "owned"
	if not fits(sku, PlayerData.load(save_path).player):
		return "full"
	return ""


## خرید؛ پیش از پرداخت جای صندوق و تکراری نبودن را می‌سنجد.
func buy(sku: String) -> void:
	if is_busy():
		return
	var reason: String = block_reason(sku)
	if reason != "":
		status_changed.emit(reason)
		return
	_busy = "buy"
	_buying = sku
	status_changed.emit("purchasing")
	backend.purchase(sku)


## بازیابی خریدها: بسته‌ی شروعِ خریداری‌شده را دوباره فعال می‌کند.
func restore() -> void:
	if is_busy():
		return
	if not backend.is_available():
		status_changed.emit("unavailable")
		return
	_busy = "restore"
	backend.query_owned()


## جایزه را یک‌بار می‌دهد و مصرفی را مصرف می‌کند. "success" | "duplicate" | "full" | "unknown".
func process(sku: String, token: String, grant_rewards: bool = true) -> String:
	if not PRODUCTS.has(sku) or token == "":
		return "unknown"
	var ledger: PurchaseLedger = PurchaseLedger.load_from(ledger_path)
	var result: String = "duplicate"
	if not ledger.has(token):
		result = _apply(sku, token, ledger, grant_rewards)
		if result != "success":
			return result
	if PRODUCTS[sku]["consumable"]:
		backend.consume(sku, token)
	return result


func _apply(sku: String, token: String, ledger: PurchaseLedger, grant_rewards: bool) -> String:
	if grant_rewards:
		var data: SaveData = PlayerData.load(save_path)
		if grant(sku, data.player).is_empty():
			return "full"  # پول رفته ولی جا نیست: توکن ثبت نمی‌شود و با بازیابی بعداً داده می‌شود
		PlayerData.save(data, save_path)
	if sku == STARTER_PACK:
		ledger.starter_pack = true
	ledger.add(token)
	ledger.save(ledger_path)
	return "success"


func _on_connected(ok: bool) -> void:
	ready = ok
	if not ok:
		status_changed.emit("unavailable")
		return
	if _busy == "":
		_busy = "recover"
		backend.query_owned()


func _on_products(products: Dictionary) -> void:
	for sku: String in products:
		prices[sku] = str(products[sku].get("price", ""))
	prices_changed.emit()


func _on_purchase_finished(result: Dictionary) -> void:
	if _busy != "buy":
		return
	var sku: String = _buying
	_busy = ""
	_buying = ""
	if result.get("cancelled", false):
		status_changed.emit("cancelled")
	elif not result.get("ok", false):
		status_changed.emit("failed")
		if int(result.get("code", 0)) == ALREADY_OWNED_CODE:
			_busy = "recover"
			backend.query_owned()
	else:
		var paid: String = str(result.get("sku", ""))
		var outcome: String = process(paid if paid != "" else sku, str(result.get("token", "")))
		status_changed.emit("failed" if outcome == "unknown" else ("full" if outcome == "full" else "success"))


func _on_owned(purchases: Array) -> void:
	var mode: String = _busy
	_busy = ""
	_restored_any = false
	for p: Variant in purchases:
		if not p is Dictionary:
			continue
		var sku: String = str(p.get("sku", ""))
		var token: String = str(p.get("token", ""))
		if sku == STARTER_PACK:
			if not PurchaseLedger.load_from(ledger_path).starter_pack:
				_restored_any = process(sku, token, false) == "success" or _restored_any
		elif PRODUCTS.has(sku):
			_restored_any = process(sku, token) == "success" or _restored_any
	if _restored_any:
		status_changed.emit("restored")
	elif mode == "restore":
		status_changed.emit("nothing_to_restore")
