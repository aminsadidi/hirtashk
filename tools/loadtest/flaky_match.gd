extends SceneTree
## دو گوشی واقعی (OnlineClient + OnlineSession) روی سرور محلی، پشت شبکه‌ی خراب flaky_net.mjs؛ چند جفت هم‌زمان.
## هر مسابقه باید تمام شود و دو طرف یک نتیجه ببینند. اجرا: tools/loadtest/flaky_match.sh SERVER_REPO [SECONDS]
## godot --headless --path . -s res://tools/loadtest/flaky_match.gd -- URL SECONDS PAIRS

const STUCK_SECONDS: float = 250.0

var _stop: bool = false
var _busy: int = 0
var _count: Dictionary = {"matches": 0, "gave_up": 0, "resumes": 0, "bad": 0, "lobby_drops": 0}
var _errors: Dictionary = {}
var _reasons: Dictionary = {}


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in int(args[2]):
		_pair(args[0], i)
	await create_timer(float(args[1])).timeout
	_stop = true
	while _busy > 0:
		await create_timer(0.5).timeout
	print("FLAKYMATCH %s errors %s reasons %s" % [_count, _errors, _reasons])
	quit(1 if _count["bad"] > 0 else 0)


func _client(url: String, id: String) -> OnlineClient:
	var c: OnlineClient = OnlineClient.new()
	c.url = url
	c.device_path = "user://flaky_%s_device" % id
	c.account_path = "user://flaky_%s_account" % id
	c.error_received.connect(func(code: String, _t: String) -> void: _errors[code] = int(_errors.get(code, 0)) + 1)
	c.resumed.connect(func() -> void: _count["resumes"] += 1)
	root.add_child(c)
	c.connect_to_server()
	return c


func _until(cond: Callable, seconds: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _loadout(t: String, code: String = "") -> Dictionary:
	var pool: Array = PlayerData.content().cards.keys()
	pool.shuffle()
	return {"t": t, "code": code, "deck": pool.slice(0, MatchConfig.DECK_SIZE), "commander": "hirtashk", "letter": ""}


func _pair(url: String, i: int) -> void:
	while not _stop:
		_busy += 1
		await _match(url, i)
		_busy -= 1


func _match(url: String, i: int) -> void:
	var cs: Array[OnlineClient] = [_client(url, "%d_a" % i), _client(url, "%d_b" % i)]
	var got: Dictionary = {}
	cs[0].room_created.connect(func(code: String) -> void: got["code"] = code)
	for k: int in 2:
		cs[k].match_started.connect(func(msg: Dictionary) -> void:
			if not got.has(k):
				got[k] = OnlineSession.from_start(cs[k], msg))
		cs[k].gave_up.connect(func() -> void: got["gave_up"] = true)
	var ok: bool = await _until(func() -> bool: return cs[0].can_send() and cs[1].can_send(), 4.0)
	if ok:
		cs[0].send(_loadout("create_room"))
		ok = await _until(func() -> bool: return got.has("code"), 3.0)
	if ok:
		cs[1].send(_loadout("join_room", got.get("code", "")))
		ok = await _until(func() -> bool: return got.has(0) and got.has(1), 3.0)
	if not ok: # پیش از مسابقه قطع شد؛ بازیکن هم در این حالت دوباره می‌زند
		_count["lobby_drops"] += 1
	else:
		for k: int in 2:
			_play(got[k])
		var ended: Callable = func() -> bool: return (got[0] as OnlineSession).state.phase == MatchState.PHASE_ENDED and (got[1] as OnlineSession).state.phase == MatchState.PHASE_ENDED
		var done: bool = await _until(ended, STUCK_SECONDS)
		await create_timer(0.3).timeout
		_judge(got[0], got[1], done, got.has("gave_up"))
	for c: OnlineClient in cs:
		c.disconnect_from_server()
		c.queue_free()


func _judge(a: OnlineSession, b: OnlineSession, done: bool, gave_up: bool) -> void:
	_count["matches"] += 1
	if not done:
		_bad("stuck: turns %d/%d phases %s/%s tokens %s/%s" % [a.state.turn, b.state.turn, a.state.phase, b.state.phase, a.client.token != "", b.client.token != ""])
		return
	_reasons[a.state.end_reason] = int(_reasons.get(a.state.end_reason, 0)) + 1
	if gave_up:
		_count["gave_up"] += 1
		return
	var mirrored: int = 1 - b.state.winner if b.state.winner in [0, 1] else b.state.winner
	if a.state.winner != mirrored:
		_bad("result differs: %d %s / %d %s" % [a.state.winner, a.state.end_reason, b.state.winner, b.state.end_reason])
	for loc: int in a.state.locations.size():
		if RulesEngine.location_power(a.state, loc, 0) != RulesEngine.location_power(b.state, loc, 1):
			_bad("power differs at lane %d" % loc)


func _bad(text: String) -> void:
	_count["bad"] += 1
	print("BAD ", text)


## مثل بازیکن: کمی فکر، گاهی رجز، چند کارت، پایان نوبت.
func _play(s: OnlineSession) -> void:
	while s.state.phase != MatchState.PHASE_ENDED:
		await create_timer(randf_range(0.1, 1.2)).timeout
		if s.state.phase == MatchState.PHASE_ENDED:
			return
		if randf() < 0.05:
			s.rajaz()
		if randf() < 0.01:
			s.retreat()
			return
		var hand: Array = (s.state.players[0] as PlayerState).hand.duplicate()
		hand.shuffle()
		for card: CardInstance in hand:
			s.play(card.uid, randi() % 3)
		await s.end_turn_async()
