class_name CloudSave
extends Node
## ذخیره‌ی خودکار پیشرفت در ابر. از وقتی بازیکن کد بازیابی گرفته (یا با کد وارد شده)، هر بار که به خانه برمی‌گردد و
## پیشرفتش عوض شده، بی‌صدا وصل می‌شود، پشتیبان تازه می‌فرستد و قطع می‌شود. بی‌اینترنت هیچ اتفاقی نمی‌افتد.

## سقف پشتیبان (بایت UTF-8) طبق docs/online-protocol.md.
const MAX_BYTES: int = 65536
## کمترین فاصله‌ی دو تلاش خودکار (میلی‌ثانیه)؛ پیشرفت روی خود گوشی همیشه همان لحظه ذخیره است و خرید منتظر نمی‌ماند.
const EVERY_MSEC: int = 10 * 60 * 1000
## خانه هر چند ثانیه می‌پرسد آیا چیزی برای ذخیره مانده است.
const CHECK_SECONDS: float = 20.0
const GIVE_UP_SECONDS: float = 15.0

static var _last_try: int = -EVERY_MSEC
## چیزی که نباید منتظر بماند (خرید با پول واقعی) تازه به ذخیره اضافه شده است.
static var urgent: bool = false

## تست‌ها کلاینت با انتقال جعلی می‌دهند.
var client: OnlineClient
var save_path: String = ""


## متن کامل ذخیره‌ی فعلی (همان چیزی که SaveStore می‌نویسد).
static func blob(path: String) -> String:
	var data: SaveData = PlayerData.load(path)
	data.profile = data.player.to_dict()
	return JSON.stringify(data.to_dict())


## متن پشتیبان را با همان مهاجرت و اعتبارسنجی SaveStore/PlayerData می‌خواند؛ null اگر معتبر نباشد.
static func parse(text: String) -> SaveData:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary:
		return null
	var migrated: Dictionary = SaveStore.migrate(d)
	if migrated.is_empty():
		return null
	var data: SaveData = SaveData.from_dict(migrated)
	return data if PlayerData.profile_ok(data.profile) else null


## آیا این حساب پشتیبان خودکار می‌خواهد و این متن هنوز در ابر نیست؟
## تا پیشرفتِ حسابِ بازیابی‌شده روی این دستگاه ننشسته، چیزی رویش نوشته نمی‌شود.
static func due(account: AccountStore, text: String) -> bool:
	return account.auto_backup and not account.restore_pending and account.has_credentials() \
		and account.backup_hash != text.md5_text() and text.to_utf8_buffer().size() <= MAX_BYTES


## آیا وقت تلاش بعدی رسیده؟ خرید منتظر فاصله نمی‌ماند.
static func time_to_try(now_msec: int) -> bool:
	return urgent or now_msec - _last_try >= EVERY_MSEC


## تا وقتی host (خانه) باز است، هر تغییری که هنوز در ابر نیست حداکثر چند دقیقه بعد فرستاده می‌شود.
static func watch(host: Node, path: String) -> void:
	start(host, path)
	var timer: Timer = Timer.new()
	timer.name = "CloudSaveTimer"
	timer.wait_time = CHECK_SECONDS
	timer.autostart = true
	timer.timeout.connect(func() -> void: start(host, path))
	host.add_child(timer)


## null = کاری نبود.
static func start(host: Node, path: String) -> CloudSave:
	var now: int = Time.get_ticks_msec()
	if GameNews.is_off("cloud") or OnlineClient.server_url().is_empty() or not time_to_try(now) or not FileAccess.file_exists(path):
		return null
	var account: AccountStore = AccountStore.load_from()
	if not account.auto_backup or not due(account, blob(path)):
		return null
	_last_try = now
	urgent = false
	var sync: CloudSave = CloudSave.new()
	sync.save_path = path
	host.add_child(sync)
	return sync


func _ready() -> void:
	if client == null:
		client = OnlineClient.new()
	if client.get_parent() == null:
		add_child(client)
	client.welcomed.connect(_on_welcomed)
	client.backup_saved.connect(func(_at: int) -> void: queue_free())
	client.error_received.connect(func(_code: String, _text: String) -> void: queue_free())
	client.connection_failed.connect(queue_free)
	client.connection_lost.connect(queue_free)
	get_tree().create_timer(GIVE_UP_SECONDS).timeout.connect(queue_free)
	client.connect_to_server()


func _on_welcomed() -> void:
	var text: String = blob(save_path)
	if not due(client.account, text) or not client.back_up(text): # شاید سرور حساب تازه داده باشد
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()
