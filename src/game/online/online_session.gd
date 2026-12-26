class_name OnlineSession
extends MatchSession
## مسابقه‌ی آنلاین: وضعیت از نمای سرور (بازیکن من همیشه ۰) بارگذاری می‌شود؛ بقیه‌ی API همان MatchSession است.

signal _resolved(events: Array[GameEvent])
## وضعیت اتصال حریف عوض شد (برای تخته؛ جدا از updated چون وسط انتظار نوبت هم باید دیده شود).
signal opponent_presence_changed
## امتیاز تازه‌ی پس از نبرد امتیازی رسید (rating_before و rating_after پر شده‌اند).
signal rating_changed

## جمله‌ی آماده‌ی حریف رسید.
signal emote_received(id: int)

const ZERO_HEX: String = "0000000000000000"
## تأخیر شبکه: شمارنده‌ی تخته کمی زودتر از مهلت سرور تمام می‌شود تا ارسال خودکار دیر نرسد.
const SERVER_MARGIN_SECONDS: float = 1.0
## مهلت پیش‌فرض بازگشت حریف قطع‌شده وقتی سرور فقط match_start می‌فرستد (همان ۳۰ ثانیه‌ی سرور).
const OPPONENT_GRACE_MS: int = 30000

var client: OnlineClient
## نبرد با دوست (اتاق)؛ from_friends یعنی از فهرست دوستان آمده است.
var friendly: bool = false
var from_friends: bool = false
var match_id: String = ""
var opponent_hand_count: int = 0
## [من، حریف]
var deck_counts: Array[int] = [0, 0]
var deadline_ms: int = 0
## نام و امتیاز حریف از match_start.opponent؛ خالی / -۱ = ناشناخته (سرور قدیمی).
var opponent_name: String = ""
var opponent_rating: int = -1
## چهره‌ی حریف (Avatars)؛ خالی = انتخاب نکرده.
var opponent_avatar: String = ""
## حریف الان وصل است (false = قطع شده و تا ۳۰ ثانیه فرصت دارد برگردد).
var opponent_connected: bool = true
## امتیاز بازیکن پیش و پس از نبرد؛ rating_after = -۱ یعنی هنوز نرسیده یا نبرد امتیازی نبود.
var rating_before: int = -1
var rating_after: int = -1
var _deadline_at_msec: int = 0
## پایان مهلت بازگشت حریف (ساعت محلی)؛ فقط وقتی حریف قطع است معنا دارد.
var _grace_until_msec: int = 0
## عقب‌نشینی‌ای که هنگام قطع بودن سوکت زده شد و پس از ازسرگیری یک بار فرستاده می‌شود.
var _retreat_queued: bool = false
var _closed: bool = false
var _submitted: bool = false
var _submitted_turn: int = 0


## از پیام match_start می‌سازد؛ null اگر نما خراب باشد.
static func from_start(online_client: OnlineClient, msg: Dictionary) -> OnlineSession:
	var s: OnlineSession = OnlineSession.new()
	s.client = online_client
	if not s.load_view(msg):
		return null
	s.match_id = str(msg.get("match_id", ""))
	online_client.match_ended.connect(s._on_end)
	online_client.turn_received.connect(s._on_turn)
	online_client.rajaz_received.connect(s._on_rajaz)
	online_client.opponent_locked.connect(s._on_locked)
	online_client.match_started.connect(s._on_restart)
	online_client.error_received.connect(s._on_error)
	online_client.opponent_status.connect(s._on_opponent_status)
	online_client.gave_up.connect(s._on_gave_up)
	online_client.rated.connect(s._on_rated)
	online_client.emote_received.connect(s._on_emote)
	s.rating_before = int(online_client.account.profile.get("rating", -1))
	return s


## نمای سرور را (پس از بازگرداندن فهرست‌های حذف‌شده) در state می‌گذارد؛ false اگر نامعتبر بود.
func load_view(msg: Dictionary) -> bool:
	if not msg.get("view") is Dictionary:
		return false
	var d: Dictionary = (msg["view"] as Dictionary).duplicate(true)
	if not (d.get("players") is Array and d.get("locations") is Array and (d["players"] as Array).size() == 2):
		return false
	for p: Variant in d["players"]:
		(p as Dictionary)["deck"] = []
		(p as Dictionary)["graveyard"] = (p as Dictionary).get("graveyard", [])
		(p as Dictionary)["hand"] = (p as Dictionary).get("hand", [])
	d["seed"] = ZERO_HEX
	# سرور rng را صفر می‌فرستد؛ rng صفر (inc زوج) در range_int تا ابد می‌چرخد، پس پیش‌نمایش محلی rng تصادفی خودش را دارد.
	d["rng"] = Pcg32.new(randi() << 31 ^ randi(), randi() & 0xffff).to_dict()
	d["pending"] = []
	var fresh: MatchState = MatchState.from_dict(d)
	fresh.db = PlayerData.content()
	state = fresh
	opponent_hand_count = int(d.get("opponent_hand_count", 0))
	var counts: Array = d.get("deck_counts", [0, 0])
	deck_counts.assign([int(counts[0]), int(counts[1])] if counts.size() == 2 else [0, 0])
	if msg.get("deadline_ms") is float or msg.get("deadline_ms") is int:
		deadline_ms = int(msg["deadline_ms"])
		_deadline_at_msec = Time.get_ticks_msec() + deadline_ms
	if msg.get("opponent_connected") is bool:
		var was: bool = opponent_connected
		opponent_connected = msg["opponent_connected"]
		if opponent_connected:
			_grace_until_msec = 0
		elif was:
			_grace_until_msec = Time.get_ticks_msec() + OPPONENT_GRACE_MS
		if was != opponent_connected:
			opponent_presence_changed.emit()
	_load_opponent(msg.get("opponent"))
	return true


func _load_opponent(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	var info: Dictionary = raw
	if info.get("name") is String:
		opponent_name = String(info["name"]).strip_edges().substr(0, 40)
	if info.get("avatar") is String:
		opponent_avatar = info["avatar"]
	if info.get("rating") is float or info.get("rating") is int:
		opponent_rating = int(info["rating"])


func deck_left() -> int:
	return deck_counts[0]


func opponent_hand_left() -> int:
	return opponent_hand_count


func is_online() -> bool:
	return true


## زمان نمایشی: حداکثر ۳۰ ثانیه، ولی از مهلت واقعی سرور (که از لحظه‌ی رسیدن پیام می‌گذرد، مثلاً در انیمیشن) کمتر نیست.
func turn_seconds() -> float:
	if deadline_ms <= 0:
		return Board.TURN_SECONDS
	var left: float = (_deadline_at_msec - Time.get_ticks_msec()) / 1000.0 - SERVER_MARGIN_SECONDS
	return clampf(left, 1.0, Board.TURN_SECONDS)


## اگر مسابقه تمام نشده، پیش از قطع retreat می‌فرستد تا حریف ۳۰ ثانیه منتظر نماند.
func close() -> void:
	_closed = true
	if is_instance_valid(client):
		if state.phase != MatchState.PHASE_ENDED and not client.token.is_empty():
			client.send({"t": "retreat"})
		client.disconnect_from_server()
		client.queue_free()


func is_waiting() -> bool:
	return _submitted


## مهلت نوبت از سرور معلوم است؟
func has_deadline() -> bool:
	return deadline_ms > 0


## وقتی اتصال برقرار نیست (مثلاً هنگام ازسرگیری) false و هیچ تغییری در وضعیت نمی‌دهد.
func can_submit() -> bool:
	return is_instance_valid(client) and client.can_send()


func rajaz() -> bool:
	if not can_submit():
		return false
	if not super.rajaz():
		return false
	client.send({"t": "rajaz", "turn": state.turn})
	return true


func send_emote(id: int) -> bool:
	return state.phase != MatchState.PHASE_ENDED and can_submit() and client.send({"t": "emote", "id": id})


func _on_emote(id: int) -> void:
	if not _closed and id >= 0 and id < EmoteBar.COUNT:
		emote_received.emit(id)


func retreat() -> void:
	super.retreat()
	if not client.send({"t": "retreat"}):
		_retreat_queued = true  # سوکت قطع است؛ بعد از ازسرگیری فرستاده می‌شود
		if _submitted:
			_finish_turn([]) # بازیکنی که رفته منتظر وصل شدن نماند


## ثانیه‌ی باقی‌مانده تا پایان مهلت بازگشت حریف قطع‌شده؛ ۰ اگر مهلت نامعلوم یا تمام شده.
func opponent_grace_seconds() -> int:
	if opponent_connected or _grace_until_msec <= 0:
		return 0
	return maxi(0, ceili((_grace_until_msec - Time.get_ticks_msec()) / 1000.0))


## بازی‌ها را می‌فرستد و تا پیام turn / match_end سرور صبر می‌کند؛ رویدادهای آن نوبت برمی‌گردند.
func end_turn_async() -> Array[GameEvent]:
	if state.phase != MatchState.PHASE_ACTION or _submitted or not can_submit():
		return []
	_submitted = true
	_submitted_turn = state.turn
	_send_submit()
	var events: Array[GameEvent] = await _resolved
	return events


func _send_submit() -> void:
	var actions: Array = []
	for a: PlayAction in pending:
		actions.append(a.to_dict())
	client.send({"t": "submit", "turn": _submitted_turn, "actions": actions})


func _on_turn(msg: Dictionary) -> void:
	if _closed or not load_view(msg):
		return
	_finish_turn(GameEvent.list_from_dicts(msg.get("events")))


func _on_end(msg: Dictionary) -> void:
	if _closed:
		return
	_retreat_queued = false  # مسابقه خودش تمام شده؛ دیگر عقب‌نشینی لازم نیست
	# نمای خراب هم نباید تخته را برای همیشه منتظر بگذارد: مسابقه با نتیجه‌ی سرور تمام می‌شود.
	load_view(msg)
	state.phase = MatchState.PHASE_ENDED
	state.winner = int(msg.get("winner", state.winner))
	if state.end_reason.is_empty():
		state.end_reason = str(msg.get("reason", ""))
	_finish_turn(GameEvent.list_from_dicts(msg.get("events")))


## رجز (از هر دو طرف): نمای تازه جایگزین می‌شود ولی حرکت‌های در انتظار می‌مانند.
func _on_rajaz(msg: Dictionary) -> void:
	if not _closed and load_view(msg):
		updated.emit()


func _on_rated(profile: Dictionary) -> void:
	if _closed or rating_before < 0 or profile.is_empty():
		return
	rating_after = int(profile["rating"])
	rating_changed.emit()


func _on_locked(_turn: int) -> void:
	opponent_ready.emit()


func _on_opponent_status(connected: bool, grace_ms: int) -> void:
	if _closed or opponent_connected == connected:
		return
	opponent_connected = connected
	_grace_until_msec = 0 if connected or grace_ms <= 0 else Time.get_ticks_msec() + grace_ms
	opponent_presence_changed.emit()
	updated.emit()


## بعد از resume سرور match_start تازه می‌فرستد: locked = پیش‌تر قفل کرده‌ام (منتظر turn می‌مانم)،
## opponent_locked = حریف قفل کرده. اگر submit من به سرور نرسیده بود و نوبت همان است، دوباره فرستاده می‌شود.
func _on_restart(msg: Dictionary) -> void:
	var turn_before: int = state.turn
	if _closed or not load_view(msg):
		return
	if _retreat_queued:
		_retreat_queued = false
		if state.phase != MatchState.PHASE_ENDED:  # مسابقه هنوز جاری است: یک بار عقب‌نشینی را می‌فرستیم
			client.send({"t": "retreat"})
			super.retreat()
		return
	if msg.get("opponent_locked") is bool and msg["opponent_locked"]:
		opponent_ready.emit()
	if _submitted and state.phase == MatchState.PHASE_ACTION and state.turn == _submitted_turn:
		if not (msg.get("locked") is bool and msg["locked"]):
			_send_submit()
		return
	if msg.get("locked") is bool and msg["locked"]:
		updated.emit()
		return
	if not _submitted and state.phase == MatchState.PHASE_ACTION and state.turn == turn_before and RulesEngine.validate_actions(state, 0, pending).is_empty():
		updated.emit() # همان نوبت است: کارت‌هایی که پیش از قطعی چیده شده سر جایشان می‌مانند
		return
	_finish_turn([])


func _on_error(code: String, _text: String) -> void:
	if code == "already_submitted":
		return  # قفل شده‌ایم؛ همچنان منتظر پیام turn
	if _submitted and (code == "bad_actions" or code == "bad_turn" or code == "not_in_match"):
		_submitted = false
		_resolved.emit([] as Array[GameEvent])


## ارتباط برای همیشه قطع شد: مثل عقب‌نشینی حساب می‌شود.
func _on_gave_up() -> void:
	super.retreat()
	if _submitted:
		_submitted = false
		_resolved.emit([] as Array[GameEvent])
	else:
		updated.emit()


func _finish_turn(events: Array[GameEvent]) -> void:
	pending = []
	if _submitted:
		_submitted = false
		_resolved.emit(events)
	else:
		updated.emit()
