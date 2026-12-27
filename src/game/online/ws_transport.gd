class_name WsTransport
extends OnlineTransport
## انتقال واقعی روی WebSocketPeer. خود سوکت در رشته‌ی جدا کار می‌کند: اگر اتصال، رمزنگاری یا بستن روی گوشی یا شبکه‌ای گیر کند،
## فقط همان رشته می‌ماند و بازی (دکمه‌ها، «برگشت»، نبرد با ربات) یخ نمی‌زند. رشته‌ی اصلی هیچ‌وقت برای آن صبر نمی‌کند.

const STEP_MSEC: int = 10
## بازی پشت برنامه‌های دیگر است: رشته فقط اتصال را زنده نگه می‌دارد و گوشی را بیدار نمی‌کند.
const AWAY_STEP_MSEC: int = 250
## پس از close این‌قدر برای رساندن آخرین پیام‌ها و خداحافظی فرصت دارد.
const GOODBYE_MSEC: int = 1500
## هنگام بسته شدن بازی حداکثر این‌قدر برای رشته‌ها صبر می‌شود.
const QUIT_MSEC: int = 400


## حالت مشترک یک اتصال؛ هر دسترسی با قفل.
class Link extends RefCounted:
	var url: String = ""
	var lock: Mutex = Mutex.new()
	var state: int = WebSocketPeer.STATE_CONNECTING
	var inbox: Array[String] = []
	var outbox: Array[String] = []
	var closing: bool = false

	func run() -> void:
		var peer: WebSocketPeer = WebSocketPeer.new()
		if peer.connect_to_url(url) != OK:
			_set_state(WebSocketPeer.STATE_CLOSED)
			return
		var closed_at: int = -1
		var said_bye: bool = false
		while true:
			peer.poll()
			var now_state: int = peer.get_ready_state()
			var texts: Array[String] = []
			while peer.get_available_packet_count() > 0:
				texts.append(peer.get_packet().get_string_from_utf8())
			lock.lock()
			inbox.append_array(texts)
			state = now_state # پس از پیام‌ها: «بسته شد» همیشه بعد از آخرین پیام سرور دیده می‌شود
			var send: Array[String] = []
			if now_state == WebSocketPeer.STATE_OPEN:
				send = outbox.duplicate()
				outbox.clear()
			var leave: bool = closing
			lock.unlock()
			for text: String in send:
				peer.send_text(text)
			if now_state == WebSocketPeer.STATE_CLOSED:
				return
			if leave:
				if closed_at < 0:
					closed_at = Time.get_ticks_msec()
					if now_state != WebSocketPeer.STATE_OPEN:
						return
					peer.poll() # پیام‌های آخر (مثل retreat) بیرون می‌روند؛ خداحافظی یک گام بعد، تا با هم نرسند
				elif not said_bye:
					said_bye = true
					peer.close()
				elif Time.get_ticks_msec() - closed_at > GOODBYE_MSEC:
					return
			OS.delay_msec(AWAY_STEP_MSEC if WsTransport.away and not leave else STEP_MSEC)

	func _set_state(to: int) -> void:
		lock.lock()
		state = to
		lock.unlock()


## رشته‌های اتصال‌های قبلی تا وقتی تمام شوند نگه داشته می‌شوند (رها کردن رشته‌ی زنده خطاست).
static var _threads: Array[Thread] = []
## اتصال هر رشته، هم‌ردیف با _threads.
static var _links: Array[Link] = []

## خانه یا نبرد پشت برنامه‌ی دیگری است (OnlineClient می‌گوید).
static var away: bool = false

var _link: Link


func status() -> int:
	if _link == null:
		return WebSocketPeer.STATE_CLOSED
	_link.lock.lock()
	var now_state: int = _link.state
	_link.lock.unlock()
	return now_state


func open(url: String) -> Error:
	close()
	_reap()
	var link: Link = Link.new()
	link.url = url
	var thread: Thread = Thread.new()
	var err: Error = thread.start(link.run)
	if err != OK:
		return err
	_threads.append(thread)
	_links.append(link)
	_link = link
	return OK


func send_text(text: String) -> void:
	if _link == null:
		return
	_link.lock.lock()
	_link.outbox.append(text)
	_link.lock.unlock()


func next_text() -> Variant:
	if _link == null:
		return null
	_link.lock.lock()
	var text: Variant = _link.inbox.pop_front() # بعد از قطع هم، پیام آخر سرور خوانده می‌شود
	_link.lock.unlock()
	return text


## بی‌درنگ برمی‌گردد؛ پیام‌های در صف (مثل retreat) را همان رشته پیش از بستن می‌فرستد.
func close() -> void:
	if _link == null:
		return
	_link.lock.lock()
	_link.closing = true
	_link.lock.unlock()
	_link = null
	_reap()


static func _reap() -> void:
	for i: int in range(_threads.size() - 1, -1, -1):
		if not _threads[i].is_alive():
			_threads[i].wait_to_finish()
			_threads.remove_at(i)
			_links.remove_at(i)


## بازی دارد بسته می‌شود: همه‌ی اتصال‌ها خداحافظی می‌کنند و رشته‌ی تمام‌شده جمع می‌شود.
static func shutdown() -> void:
	for link: Link in _links:
		link.lock.lock()
		link.closing = true
		link.lock.unlock()
	var until: int = Time.get_ticks_msec() + QUIT_MSEC
	_reap()
	while not _threads.is_empty() and Time.get_ticks_msec() < until:
		OS.delay_msec(STEP_MSEC)
		_reap()
