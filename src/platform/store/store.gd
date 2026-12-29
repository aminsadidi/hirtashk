class_name Store
extends RefCounted
## فروشگاه: فهرست محصول‌ها، انتخاب درگاه، خرید، ثبت بدون تکرار، مصرف و بازیابی.
## خرید فقط از راه مایکت (MyketBackend)؛ در ادیتور FakeBackend. وضعیت‌ها با status_changed می‌آیند:
## purchasing | success | cancelled | failed | full | owned | unavailable | restored | nothing_to_restore | rejected | ended
## پیش از جایزه‌ی هر توکنِ تازه، verifier (سرور بازی) می‌پرسد؛ فقط «نامعتبر» جایزه را رد می‌کند (rejected).

signal status_changed(code: String)
signal prices_changed

const COINS_SMALL: String = "coins_small"
const COINS_MEDIUM: String = "coins_medium"
const COINS_LARGE: String = "coins_large"
const COINS_HUGE: String = "coins_huge"
const GOLD_CHEST: String = "gold_chest"
const STARTER_PACK: String = "starter_pack"
const GEMS_SMALL: String = "gems_small"
const GEMS_MEDIUM: String = "gems_medium"
const GEMS_LARGE: String = "gems_large"
const GEMS_HUGE: String = "gems_huge"
const MONTH_CARD: String = "month_card"
const ORDER: Array[String] = [STARTER_PACK, MONTH_CARD, GEMS_SMALL, GEMS_MEDIUM, GEMS_LARGE, GEMS_HUGE,
	COINS_SMALL, COINS_MEDIUM, COINS_LARGE, COINS_HUGE, GOLD_CHEST, Occasion.PACK_BIG, Occasion.PACK, SeasonPass.SKU]
## خرید اول هر بسته‌ی سکه و زمرد چند برابر داده می‌شود.
const FIRST_BUY: int = 2
const ALREADY_OWNED_CODE: int = 7

## نام (کلید متن)، سکه، جم، نوع صندوق و مصرفی بودن هر محصول. عددها داده‌اند، نه منطق.
const PRODUCTS: Dictionary = {
	GEMS_SMALL: {"name": "SHOP_NAME_GEMS_SMALL", "coins": 0, "gems": 60, "chest": "", "consumable": true, "first": true},
	GEMS_MEDIUM: {"name": "SHOP_NAME_GEMS_MEDIUM", "coins": 0, "gems": 130, "chest": "", "consumable": true, "first": true},
	GEMS_LARGE: {"name": "SHOP_NAME_GEMS_LARGE", "coins": 0, "gems": 270, "chest": "", "consumable": true, "first": true},
	GEMS_HUGE: {"name": "SHOP_NAME_GEMS_HUGE", "coins": 0, "gems": 700, "chest": "", "consumable": true, "first": true},
	MONTH_CARD: {"name": "SHOP_NAME_MONTH_CARD", "coins": 0, "gems": 50, "chest": "", "consumable": true, "month": true},
	COINS_SMALL: {"name": "SHOP_NAME_COINS_SMALL", "coins": 150, "gems": 0, "chest": "", "consumable": true, "first": true},
	COINS_MEDIUM: {"name": "SHOP_NAME_COINS_MEDIUM", "coins": 330, "gems": 0, "chest": "", "consumable": true, "first": true},
	COINS_LARGE: {"name": "SHOP_NAME_COINS_LARGE", "coins": 720, "gems": 0, "chest": "", "consumable": true, "first": true},
	COINS_HUGE: {"name": "SHOP_NAME_COINS_HUGE", "coins": 2000, "gems": 0, "chest": "", "consumable": true, "first": true},
	GOLD_CHEST: {"name": "SHOP_NAME_GOLD_CHEST", "coins": 0, "gems": 0, "chest": "pack_l", "consumable": true},
	STARTER_PACK: {"name": "SHOP_NAME_STARTER_PACK", "coins": 300, "gems": 0, "chest": "pack_m", "consumable": false},
	SeasonPass.SKU: {"name": "SHOP_NAME_SEASON_PASS", "coins": 0, "gems": 0, "chest": "", "consumable": true, "pass": true},
	Occasion.PACK: {"name": "SHOP_NAME_EVENT_PACK", "coins": 300, "gems": 200, "chest": "", "consumable": true, "occasion": true},
	Occasion.PACK_BIG: {"name": "SHOP_NAME_EVENT_PACK_BIG", "coins": 800, "gems": 400, "chest": "pack_l", "consumable": true, "occasion": true},
}

var backend: StoreBackend
var verifier: PurchaseVerifier
var save_path: String = ""
var ledger_path: String = PurchaseLedger.DEFAULT_PATH
var prices: Dictionary = {}  # sku -> String
var ready: bool = false
var now: int = -1  # زمان ثابت برای تست؛ منفی = ساعت بازی

var _busy: String = ""  # "" | "buy" | "restore" | "recover"؛ در حال تأیید خرید هم همان حالت قبلی می‌ماند
var _buying: String = ""
var _query_mode: String = ""  # حالتی که پرس‌وجوی در جریان را شروع کرده (_busy باید همین باشد تا پاک شود)
var _restore_wanted: bool = false  # restore() هنگام بازیابی فشرده شد: پایانش باید وضعیت بدهد
var _restored_any: bool = false


func _init(p_backend: StoreBackend = null, p_save_path: String = "", p_ledger_path: String = PurchaseLedger.DEFAULT_PATH, p_verifier: PurchaseVerifier = null) -> void:
	backend = p_backend if p_backend != null else pick_backend()
	verifier = p_verifier if p_verifier != null else pick_verifier()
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


## با آدرس سرور تنظیم‌شده، تأیید سرور؛ وگرنه verifier بی‌سرور (همیشه «نامعلوم»).
static func pick_verifier() -> PurchaseVerifier:
	if OnlineClient.server_url() != "":
		return ServerPurchaseVerifier.new()
	return PurchaseVerifier.new()


## تکی بودن (بسته‌ی شروع) و جای خالی صندوق را نمی‌بیند؛ فقط جایزه را اعمال می‌کند.
## جایزه‌ی اعمال‌شده {"coins": int, "gems": int, "chest": String} یا {} اگر شناخته‌نشده یا جای صندوق نیست (بدون تغییر).
static func grant(sku: String, profile: Profile, now: int = -1) -> Dictionary:
	if not PRODUCTS.has(sku) or not fits(sku, profile):
		return {}
	var product: Dictionary = PRODUCTS[sku]
	var times: int = first_times(sku, profile)
	if times > 1:
		profile.first_buys.append(sku)
	var coins: int = int(product["coins"]) * times
	var gems: int = int(product["gems"]) * times
	profile.collection.coins += coins
	profile.gems += gems
	if product.get("month", false):
		MonthCard.add(profile, now if now >= 0 else GameClock.now())
	if product.get("pass", false):
		SeasonPass.add(profile, now if now >= 0 else GameClock.now())
	if product.get("occasion", false):
		Occasion.grant(profile, sku, now if now >= 0 else GameClock.now())
	if product["chest"] != "":
		profile.chests.add(product["chest"])
	return {"coins": coins, "gems": gems, "chest": product["chest"]}


## خرید بعدیِ sku چند برابر داده می‌شود: FIRST_BUY بار اول بسته‌های سکه و زمرد، وگرنه ۱.
static func first_times(sku: String, profile: Profile) -> int:
	return FIRST_BUY if PRODUCTS[sku].get("first", false) and not profile.first_buys.has(sku) else 1


## آیا جایزه‌ی sku جا می‌شود (صندوق به جایگاه خالی نیاز دارد).
static func fits(sku: String, profile: Profile) -> bool:
	return PRODUCTS.has(sku) and (PRODUCTS[sku]["chest"] == "" or not profile.chests.is_full())


func clock() -> int:
	return now if now >= 0 else GameClock.now()


func skus() -> Array[String]:
	return ORDER.duplicate()


## قیمت از درگاه یا "" وقتی در دسترس نیست.
func price_of(sku: String) -> String:
	return str(prices.get(sku, ""))


## عدد داخل قیمت (رقم فارسی، عربی یا لاتین با جداکننده)؛ ۰ اگر عددی نباشد.
static func amount_of(price: String) -> int:
	var digits: String = ""
	for c: String in price:
		var at: int = maxi("۰۱۲۳۴۵۶۷۸۹".find(c), maxi("٠١٢٣٤٥٦٧٨٩".find(c), "0123456789".find(c)))
		if at >= 0:
			digits += str(at)
	return digits.to_int()


## بسته‌ی بزرگ نسبت به خرید همان مقدار با بسته‌ی کوچک چند درصد ارزان‌تر است؛ از قیمت‌های واقعی مایکت، ۰ اگر نباشد.
func saving_percent(sku: String) -> int:
	if PRODUCTS[sku].get("occasion", false):
		return _occasion_saving(sku)
	if not PRODUCTS[sku].get("first", false) or sku in [GEMS_SMALL, COINS_SMALL]:
		return 0
	var unit: String = "gems" if int(PRODUCTS[sku]["gems"]) > 0 else "coins"
	var small: String = GEMS_SMALL if unit == "gems" else COINS_SMALL
	var full: float = float(amount_of(price_of(small))) * float(PRODUCTS[sku][unit]) / float(PRODUCTS[small][unit])
	var paid: int = amount_of(price_of(sku))
	return maxi(floori((1.0 - paid / full) * 100.0 + 0.001), 0) if full > 0.0 and paid > 0 else 0


## بسته‌ی مناسبت نسبت به خرید جدای همان زمرد، سکه و بسته (کارت قهرمان حساب نمی‌شود)؛ ۰ اگر قیمتی کم باشد.
func _occasion_saving(sku: String) -> int:
	var product: Dictionary = PRODUCTS[sku]
	var paid: int = amount_of(price_of(sku))
	var gem: float = float(amount_of(price_of(GEMS_SMALL))) / float(PRODUCTS[GEMS_SMALL]["gems"])
	var coin: float = float(amount_of(price_of(COINS_SMALL))) / float(PRODUCTS[COINS_SMALL]["coins"])
	var pack: int = amount_of(price_of(GOLD_CHEST)) if product["chest"] != "" else 0
	if paid <= 0 or gem <= 0.0 or coin <= 0.0 or (product["chest"] != "" and pack <= 0):
		return 0
	return maxi(floori((1.0 - paid / (gem * int(product["gems"]) + coin * int(product["coins"]) + pack)) * 100.0), 0)


## در حال خرید، بازیابی دستی یا بازیابی خودکارِ شروع برنامه (رابط باید منتظر بماند).
func is_busy() -> bool:
	return _busy != ""


func is_available() -> bool:
	return backend.is_available()


func start() -> void:
	backend.init(skus())


## "" یا دلیل نخریدن: unavailable | ended | owned | full.
func block_reason(sku: String) -> String:
	if not PRODUCTS.has(sku) or not backend.is_available():
		return "unavailable"
	if sku == STARTER_PACK and PurchaseLedger.load_from(ledger_path).starter_pack:
		return "owned"
	var player: Profile = PlayerData.load(save_path).player
	if PRODUCTS[sku].get("occasion", false):
		if Occasion.today(clock()).is_empty():
			return "ended"
		if Occasion.bought(player, sku, clock()):
			return "owned"
	if PRODUCTS[sku].get("pass", false) and SeasonPass.active(player, MonthPath.month_of(clock())):
		return "owned"
	if not fits(sku, player):
		return "full"
	return ""


## خرید؛ پیش از پرداخت جای صندوق و تکراری نبودن را می‌سنجد.
func buy(sku: String) -> void:
	if is_busy():
		if _busy == "recover" or _busy == "verify":
			status_changed.emit("purchasing")  # رابط «منتظر بمان» نشان می‌دهد؛ خرید همزمان با بازیابی شروع نمی‌شود
		return
	var reason: String = block_reason(sku)
	if reason != "":
		status_changed.emit(reason)
		return
	var ledger: PurchaseLedger = PurchaseLedger.load_from(ledger_path)
	ledger.add_pending(sku)  # نشانه‌ی پیش از پرداخت: اگر برنامه بعد از پرداخت و پیش از جایزه بمیرد، بازیابی جایزه می‌دهد
	if ledger.save(ledger_path) != OK:
		status_changed.emit("failed")
		return
	_busy = "buy"
	_buying = sku
	status_changed.emit("purchasing")
	backend.purchase(sku)


## بازیابی خریدها: بسته‌ی شروعِ خریداری‌شده را دوباره فعال می‌کند.
func restore() -> void:
	if _busy == "recover":
		_restore_wanted = true  # پایان بازیابی جاری نتیجه را اعلام می‌کند
		return
	if is_busy():
		return
	if not backend.is_available():
		status_changed.emit("unavailable")
		return
	_query("restore")


func _query(mode: String) -> void:
	_busy = mode
	_query_mode = mode
	backend.query_owned()


## جایزه را یک‌بار می‌دهد و مصرفی را مصرف می‌کند. "success" | "duplicate" | "full" | "unknown" | "rejected".
## توکن تازه پیش از جایزه با verifier سنجیده می‌شود (await)؛ "rejected" = سرور خرید را نامعتبر دانست:
## جایزه نیست، توکن ثبت نمی‌شود و مایکت هم دست نمی‌خورد (مصرف نمی‌شود).
func process(sku: String, token: String, grant_rewards: bool = true) -> String:
	if not PRODUCTS.has(sku) or token == "":
		return "unknown"
	var ledger: PurchaseLedger = PurchaseLedger.load_from(ledger_path)
	var result: String = "duplicate"
	if not ledger.has(token):
		if grant_rewards and not _is_granted(token):
			@warning_ignore("redundant_await")  # verifier پایه ناهمگام نیست؛ سرور هست
			var verdict: String = await verifier.verify(sku, token)
			if verdict == PurchaseVerifier.INVALID:
				_clear_pending(sku)
				return "rejected"
			ledger = PurchaseLedger.load_from(ledger_path)  # در انتظار سرور ممکن است عوض شده باشد
		result = _apply(sku, token, ledger, grant_rewards)
		if result != "success":
			return result
	if PRODUCTS[sku]["consumable"]:
		backend.consume(sku, token)
	return result


## توکن در خودِ پروفایل داده‌شده ثبت است (خرابی میان ذخیره‌ی پروفایل و دفتر): دیگر به سرور نمی‌رود.
func _is_granted(token: String) -> bool:
	return PlayerData.load(save_path).granted_tokens.has(token)


func _apply(sku: String, token: String, ledger: PurchaseLedger, grant_rewards: bool) -> String:
	if grant_rewards:
		var data: SaveData = PlayerData.load(save_path)
		# رکورد «این توکن داده شد» همراه خودِ پروفایل و در همان نوشتن ذخیره می‌شود؛ پس خرابی میان
		# ذخیره‌ی پروفایل و دفتر نه جایزه‌ی دوباره می‌دهد و نه آن را گم می‌کند.
		if not data.granted_tokens.has(token):
			if grant(sku, data.player, clock()).is_empty():
				return "full"  # پول رفته ولی جا نیست: توکن ثبت نمی‌شود و با بازیابی بعداً داده می‌شود
			data.add_granted(token)
			if PlayerData.save(data, save_path) != OK:
				return "unknown"
			CloudSave.urgent = true
	if sku == STARTER_PACK:
		ledger.starter_pack = true
	ledger.add(token)
	ledger.clear_pending(sku)
	ledger.save(ledger_path)
	return "success"


func _on_connected(ok: bool) -> void:
	ready = ok
	if not ok:
		status_changed.emit("unavailable")
		return
	if _busy == "":
		_query("recover")


func _on_products(products: Dictionary) -> void:
	for sku: String in products:
		prices[sku] = str(products[sku].get("price", ""))
	prices_changed.emit()


func _on_purchase_finished(result: Dictionary) -> void:
	if _busy != "buy":
		return
	var sku: String = _buying
	if not result.get("ok", false):
		_busy = ""
		_buying = ""
		_clear_pending(sku)
		if result.get("cancelled", false):
			status_changed.emit("cancelled")
		else:
			status_changed.emit("failed")
			if int(result.get("code", 0)) == ALREADY_OWNED_CODE:
				_query("recover")
		return
	var paid: String = str(result.get("sku", ""))
	var outcome: String = await process(paid if paid != "" else sku, str(result.get("token", "")))  # _busy می‌ماند تا تأیید تمام شود
	_busy = ""
	_buying = ""
	if outcome == "rejected":
		status_changed.emit("rejected")
	else:
		status_changed.emit("failed" if outcome == "unknown" else ("full" if outcome == "full" else "success"))


func _clear_pending(sku: String) -> void:
	var ledger: PurchaseLedger = PurchaseLedger.load_from(ledger_path)
	if ledger.clear_pending(sku):
		ledger.save(ledger_path)


func _on_owned(purchases: Array) -> void:
	var mode: String = _query_mode
	_query_mode = ""
	var owns_busy: bool = _busy == mode  # تا پایانِ تأیید یکی‌یکی، _busy می‌ماند (خرید و بازیابی همزمان شروع نمی‌شود)
	var rejected_any: bool = false
	_restored_any = false
	for p: Variant in purchases:
		if not p is Dictionary:
			continue
		var sku: String = str(p.get("sku", ""))
		var token: String = str(p.get("token", ""))
		if sku == STARTER_PACK:
			# بدون نشانه و با رکورد «داده شد» = بازیابی واقعی: فقط فعال می‌ماند. وگرنه (نشانه‌ی پیش از پرداخت
			# یا توکنِ هرگز پردازش‌نشده) پرداخت بوده و جایزه نیامده است: جایزه داده می‌شود.
			var ledger: PurchaseLedger = PurchaseLedger.load_from(ledger_path)
			if not ledger.starter_pack or ledger.is_pending(sku):
				var outcome: String = await process(sku, token)
				_restored_any = outcome == "success" or _restored_any
				rejected_any = outcome == "rejected" or rejected_any
		elif PRODUCTS.has(sku):
			var outcome: String = await process(sku, token)
			_restored_any = outcome == "success" or _restored_any
			rejected_any = outcome == "rejected" or rejected_any
	if owns_busy:
		_busy = ""
	if _restore_wanted:
		_restore_wanted = false
		mode = "restore"
	if _restored_any:
		status_changed.emit("restored")
	elif rejected_any:
		status_changed.emit("rejected")
	elif mode == "restore":
		status_changed.emit("nothing_to_restore")
