class_name FriendWatch
extends Node
## در خانه گاهی نگاه می‌کند آیا دوستی تو را به نبرد خوانده یا درخواست دوستی آمده است؛ وصل می‌شود، می‌پرسد و قطع می‌کند.
## فقط برای بازیکنی که نام دارد (بی‌نام را کسی نمی‌تواند پیدا کند) و با فاصله، تا سهم رایگان سرور و باتری هدر نرود.

const EVERY_MSEC: int = 2 * 60 * 1000
## هر بار که خبری نبود فاصله دو برابر می‌شود تا این سقف؛ کمتر از ۱۰ دقیقه عمر اتاقِ دعوت، تا دعوت از دست نرود.
const QUIET_MSEC: int = 6 * 60 * 1000
## کسی که هنوز دوستی ندارد فقط شاید درخواست تازه داشته باشد.
const RARELY_MSEC: int = 10 * 60 * 1000
const CHECK_SECONDS: float = 15.0
const GIVE_UP_SECONDS: float = 12.0

static var _last_try: int = -RARELY_MSEC
static var _gap: int = EVERY_MSEC
## دعوتی که یک بار نشان داده شده دوباره نمی‌پرسد.
static var seen_codes: Array[String] = []

var client: OnlineClient
## friends: پیام friends سرور
var on_news: Callable


static func due(account: AccountStore, now_msec: int) -> bool:
	if not account.has_credentials() or not account.profile.get("named", false):
		return false
	return now_msec - _last_try >= (_gap if account.has_friends else RARELY_MSEC)


static func watch(host: Node, account_path: String, news: Callable) -> void:
	if OnlineClient.server_url().is_empty():
		return
	var look: Callable = func() -> void:
		var now: int = Time.get_ticks_msec()
		if not host.is_visible_in_tree() or now - _last_try < EVERY_MSEC or not due(AccountStore.load_from(account_path), now):
			return
		_last_try = now
		var w: FriendWatch = FriendWatch.new()
		w.on_news = news
		host.add_child(w)
	var timer: Timer = Timer.new()
	timer.name = "FriendTimer"
	timer.wait_time = CHECK_SECONDS
	timer.autostart = true
	timer.timeout.connect(look)
	host.add_child(timer)
	look.call()


## دعوت تازه‌ای که هنوز نشان داده نشده: {name, code} یا {}.
static func fresh_call(msg: Dictionary) -> Dictionary:
	for f: Dictionary in FriendsScreen.entries(msg, "list"):
		var code: String = str(f.get("code", ""))
		if not code.is_empty() and not seen_codes.has(code):
			seen_codes.append(code)
			return {"name": str(f.get("name", "")), "code": code}
	return {}


## خبر بود: دوباره زود نگاه کن؛ نبود: کمی دیرتر.
static func learn(msg: Dictionary) -> void:
	var news: bool = not FriendsScreen.entries(msg, "asks").is_empty()
	for f: Dictionary in FriendsScreen.entries(msg, "list"):
		news = news or not str(f.get("code", "")).is_empty()
	_gap = EVERY_MSEC if news else mini(_gap * 2, QUIET_MSEC)


func _ready() -> void:
	if client == null:
		client = OnlineClient.new()
	if client.get_parent() == null:
		add_child(client)
	client.welcomed.connect(func() -> void: client.send({"t": "friends"}))
	client.friends_received.connect(_on_friends)
	client.error_received.connect(func(_code: String, _text: String) -> void: queue_free())
	client.connection_failed.connect(queue_free)
	client.connection_lost.connect(queue_free)
	get_tree().create_timer(GIVE_UP_SECONDS).timeout.connect(queue_free)
	client.connect_to_server()


func _on_friends(msg: Dictionary) -> void:
	learn(msg)
	queue_free()
	if on_news.is_valid():
		on_news.call(msg)


func _exit_tree() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()
