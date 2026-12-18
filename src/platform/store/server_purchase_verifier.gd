class_name ServerPurchaseVerifier
extends PurchaseVerifier
## تأیید خرید با سرور بازی: اتصال کوتاه‌مدت (همان هویت مهمان بازی آنلاین)، verify_purchase، انتظار برای پاسخ و قطع.
## هر خطا، قطعی، نبودن سرور، زمان‌گذشتن و دلیل‌های نامطمئن = UNKNOWN (بازیکن آفلاین هم جایزه‌اش را می‌گیرد).

const TIMEOUT_SECONDS: float = 10.0

var url: String = OnlineClient.server_url()
var timeout_seconds: float = TIMEOUT_SECONDS
## تست‌ها کلاینت با انتقال جعلی می‌دهند؛ خالی = OnlineClient واقعی.
var client_factory: Callable = Callable()


## نگه‌دارنده‌ی نتیجه‌ی یک بررسی؛ اولین نتیجه برنده است.
class Pending extends RefCounted:
	signal done
	var result: String = ""

	func finish(value: String) -> void:
		if result == "":
			result = value
			done.emit()


## پاسخ purchase_verified را به نتیجه تبدیل می‌کند. token_used برای مصرفی مشکوک است (توکن مصرف‌شده)،
## ولی بسته‌ی شروعِ دائمی را مالکِ قانونیِ نصب دوباره (با شناسه‌ی مهمان تازه) هم دارد: UNKNOWN.
static func result_for(msg: Dictionary, sku: String) -> String:
	if msg.get("valid") == true:
		return VALID
	match str(msg.get("reason", "")):
		"not_found", "not_purchased":
			return INVALID
		"token_used":
			return UNKNOWN if sku == Store.STARTER_PACK else INVALID
	return UNKNOWN


func verify(sku: String, token: String) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if url == "" or tree == null:
		return UNKNOWN
	var client: OnlineClient = _make_client()
	var pending: Pending = Pending.new()
	client.welcomed.connect(func() -> void:
		if not client.send({"t": "verify_purchase", "sku": sku, "token": token}):
			pending.finish(UNKNOWN))
	client.purchase_verified.connect(func(msg: Dictionary) -> void:
		if str(msg.get("sku", "")) == sku and str(msg.get("token", "")) == token:
			pending.finish(result_for(msg, sku)))
	for failure: Signal in [client.connection_failed, client.connection_lost]:
		failure.connect(func() -> void: pending.finish(UNKNOWN))
	# خطای سرور (نسخه‌ی قدیمی، محدودیت) پیش از پاسخ: ۱۰ ثانیه منتظر ماندن بی‌فایده است
	client.error_received.connect(func(_code: String, _text: String) -> void: pending.finish(UNKNOWN))
	tree.root.add_child(client)
	client.connect_to_server()
	tree.create_timer(timeout_seconds).timeout.connect(func() -> void: pending.finish(UNKNOWN))
	if pending.result == "":
		await pending.done
	client.disconnect_from_server()
	client.queue_free()
	return pending.result


func _make_client() -> OnlineClient:
	if client_factory.is_valid():
		return client_factory.call() as OnlineClient
	var client: OnlineClient = OnlineClient.new()
	client.url = url
	return client
