class_name OnlineSession
extends MatchSession
## مسابقه‌ی آنلاین: وضعیت از نمای سرور (بازیکن من همیشه ۰) بارگذاری می‌شود؛ بقیه‌ی API همان MatchSession است.

signal _resolved(events: Array[GameEvent])

const ZERO_HEX: String = "0000000000000000"

var client: OnlineClient
var match_id: String = ""
var opponent_hand_count: int = 0
## [من، حریف]
var deck_counts: Array[int] = [0, 0]
var deadline_ms: int = 0
## حریف ربات سرور است (باید به بازیکن گفته شود).
var vs_bot: bool = false
var _submitted: bool = false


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
	online_client.gave_up.connect(s._on_gave_up)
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
	deadline_ms = int(msg.get("deadline_ms", deadline_ms))
	vs_bot = bool(msg.get("vs_bot", vs_bot))
	return true


func is_online() -> bool:
	return true


func turn_seconds() -> float:
	return minf(Board.TURN_SECONDS, deadline_ms / 1000.0) if deadline_ms > 0 else Board.TURN_SECONDS


func close() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()
		client.queue_free()


func rajaz() -> bool:
	if not super.rajaz():
		return false
	client.send({"t": "rajaz", "turn": state.turn})
	return true


func retreat() -> void:
	super.retreat()
	client.send({"t": "retreat"})


## بازی‌ها را می‌فرستد و تا پیام turn / match_end سرور صبر می‌کند؛ رویدادهای آن نوبت برمی‌گردند.
func end_turn_async() -> Array[GameEvent]:
	if state.phase != MatchState.PHASE_ACTION or _submitted:
		return []
	_submitted = true
	var actions: Array = []
	for a: PlayAction in pending:
		actions.append(a.to_dict())
	client.send({"t": "submit", "turn": state.turn, "actions": actions})
	var events: Array[GameEvent] = await _resolved
	return events


func _on_turn(msg: Dictionary) -> void:
	if not load_view(msg):
		return
	_finish_turn(GameEvent.list_from_dicts(msg.get("events")))


func _on_end(msg: Dictionary) -> void:
	if not load_view(msg):
		return
	state.phase = MatchState.PHASE_ENDED
	state.winner = int(msg.get("winner", state.winner))
	if state.end_reason.is_empty():
		state.end_reason = str(msg.get("reason", ""))
	_finish_turn(GameEvent.list_from_dicts(msg.get("events")))


## رجز (از هر دو طرف): نمای تازه جایگزین می‌شود ولی حرکت‌های در انتظار می‌مانند.
func _on_rajaz(msg: Dictionary) -> void:
	if load_view(msg):
		updated.emit()


func _on_locked(_turn: int) -> void:
	opponent_ready.emit()


## بعد از resume سرور ممکن است match_start تازه بفرستد.
func _on_restart(msg: Dictionary) -> void:
	if load_view(msg):
		_finish_turn([])


func _on_error(code: String, _text: String) -> void:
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
