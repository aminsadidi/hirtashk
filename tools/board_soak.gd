extends SceneTree
## نبردهای کامل روی تخته‌ی واقعی با کشیدن و لمس واقعی: دسته، فرمانده، نامه و سنگرِ تصادفی. بعد از هر حرکت و هر نوبت
## چیزی که بازیکن می‌بیند (جای کارت، قدرت، هزینه، فرّ، جمع سنگر، جای خالی) با وضعیت موتور سنجیده می‌شود؛ هر فرق با بذرش چاپ می‌شود.
## XDG_DATA_HOME=/tmp/b godot --headless --path . -s res://tools/board_soak.gd -- SEED SECONDS

const BOARD: String = "res://scenes/board/board.tscn"
const SPEED: float = 12.0
const NEAR: float = 6.0

var _rng: Pcg32
var _seed: int = 0
var _bad: int = 0
var _checks: int = 0
var _drags: int = 0
var _farmans: int = 0
var _board: Board
var _s: MatchSession


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	root.size = Vector2i(720, 1600)
	ProjectSettings.set_setting("hirtashk/server_url", "")
	var data: SaveData = PlayerData.load()
	data.tutorial_done = true
	PlayerData.save(data)
	Engine.time_scale = SPEED
	var until: int = Time.get_ticks_msec() + int(args[1]) * 1000
	var games: int = 0
	while Time.get_ticks_msec() < until and _bad < 20:
		_seed = int(args[0]) + games
		_rng = Pcg32.new(_seed)
		await _game(until)
		games += 1
	print("BOARDSOAK from %s games %d drags %d farmans %d checks %d bad %d nodes %d" % [args[0], games, _drags, _farmans, _checks, _bad,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	quit(1 if _bad > 0 else 0)


func _fail(what: String) -> void:
	_bad += 1
	print("BAD seed %d turn %d: %s" % [_seed, _s.state.turn, what])


func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


func _pick(from: Array) -> Variant:
	return from[_rng.range_int(0, from.size() - 1)]


func _deck(db: ContentDb) -> Array[String]:
	var pool: Array = _sorted(db.cards)
	_rng.shuffle(pool)
	var deck: Array[String] = []
	deck.assign(pool.slice(0, MatchConfig.DECK_SIZE))
	return deck


func _game(until: int) -> void:
	var db: ContentDb = ContentDb.shared()
	StoryRun.reset()
	change_scene_to_file(BOARD)
	await process_frame
	await process_frame
	await _wait(0.5)
	_board = current_scene as Board
	var locs: Array = _sorted(db.locations)
	_rng.shuffle(locs)
	var pool: Array[String] = []
	pool.assign(locs.slice(0, 3))
	var letters: Array = _sorted(db.letters) + [""]
	var cmds: Array[String] = [_pick(_sorted(db.commanders)), _pick(_sorted(db.commanders))]
	var let: Array[String] = [_pick(letters), _pick(letters)]
	_s = MatchSession.start(_seed, _deck(db), _deck(db), cmds, SoakBot.new(_seed), pool, let)
	_board.timed = false
	_board.attach(_s)
	await _wait(3.0)
	while _s.state.phase == MatchState.PHASE_ACTION and Time.get_ticks_msec() < until and _bad < 20:
		_check("turn start")
		for i: int in _rng.range_int(1, 5):
			await _move()
			_check("after a drag")
		if _rng.range_int(0, 1) == 0:
			await _farman()
			_check("after the farman")
		var turn: int = _s.state.turn
		var promised: Array = _s.preview()
		_board._end_turn_button.pressed.emit()
		var guard: int = 0
		while (_board._busy or _s.state.turn == turn) and _s.state.phase != MatchState.PHASE_ENDED and guard < 4000:
			guard += 1
			await process_frame
		if guard >= 4000:
			_fail("the turn never ended")
			return
		await _wait(2.5)
		if promised.size() != 3:
			_fail("preview %s" % [promised])
	if _s.state.phase == MatchState.PHASE_ENDED:
		var tries: int = 0
		while not is_instance_valid(_board._result_screen) and tries < 2000:
			tries += 1
			await process_frame
		if not is_instance_valid(_board._result_screen):
			_fail("no result screen")
		_check("end")


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _button(at: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _motion(at: Vector2, by: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
	root.warp_mouse(at)


func _drag(from: Vector2, to: Vector2) -> void:
	_drags += 1
	_motion(from, Vector2.ZERO)
	await process_frame
	_button(from, true)
	await process_frame
	for i: int in 5:
		_motion(from.lerp(to, (i + 1) / 5.0), (to - from) / 5.0)
		await process_frame
	_button(to, false)
	await process_frame
	await _wait(1.6)


## کارت دست به سنگر، کارت همین نوبت به سنگر دیگر، یا پس گرفتنش؛ نتیجه با حکم خود موتور مقایسه می‌شود.
func _move() -> void:
	var uids: Array = []
	for c: CardInstance in _s.state.players[0].hand:
		uids.append(c.uid)
	if uids.is_empty():
		return
	var uid: int = _pick(uids)
	var card: BoardCard = _board._renderer.cards.get(uid) as BoardCard
	if card == null:
		_fail("no node for hand card %d" % uid)
		return
	var was: int = _s.pending_location(uid)
	# بخش پیدای کارت: در دست گوشه‌ی راست، در ردیف فشرده‌ی سنگر گوشه‌ی چپ
	var from: Vector2 = card.get_global_transform_with_canvas() * Vector2(card.size.x * (0.72 if was < 0 else 0.25), card.size.y * 0.2)
	var loc: int = _rng.range_int(-1, 2)
	var to: Vector2 = Vector2(660, 1560) if loc < 0 else (_board.locations[loc] as LocationColumn).player_side.get_global_rect().get_center()
	var allowed: bool = loc >= 0 and (_s.can_move(uid, loc) if was >= 0 else _s.can_play(uid, loc))
	var want: int = loc if allowed else (-1 if loc < 0 else was)
	await _drag(from, to)
	if _s.pending_location(uid) != want:
		_fail("card %d dragged to %d: is at %d, should be at %d (was %d)" % [uid, loc, _s.pending_location(uid), want, was])


func _farman() -> void:
	var button: FarmanBar = _board._farman_button
	if button.disabled:
		return
	button.activated.emit()
	await _wait(0.3)
	var ui: FarmanUi = _board._farman
	for step: int in 2:
		var spots: Array = ui.get_children().filter(func(n: Node) -> bool: return n is Button and not n.is_queued_for_deletion())
		if spots.is_empty():
			break
		var spot: Button = _pick(spots)
		if not root.get_visible_rect().encloses(spot.get_global_rect()):
			_fail("farman target outside the screen %s" % spot.get_global_rect())
		spot.pressed.emit()
		await _wait(0.3)
	if ui.targeting.is_targeting():
		_fail("the farman never found a target")
	if _s.farman_pending():
		_farmans += 1


func _check(when: String) -> void:
	_checks += 1
	var seen: Array = []
	for loc: int in 3:
		var column: LocationColumn = _board.locations[loc]
		for p: int in 2:
			var side: LocationSide = column.player_side if p == 0 else column.opponent_side
			var want: Array = _s.state.locations[loc].cards[p].duplicate()
			if p == 0:
				for a: PlayAction in _s.pending:
					if not a.farman and a.location == loc:
						want.append(RulesEngine.find_in(_s.state.players[0].hand, a.card_uid))
			var held: Array = side._held_cards.map(func(c: Card) -> int: return int(c.card_info.get("uid", -1)))
			var ids: Array = want.map(func(c: CardInstance) -> int: return c.uid)
			seen.append_array(ids)
			var sorted_held: Array = held.duplicate()
			var sorted_ids: Array = ids.duplicate()
			sorted_held.sort()
			sorted_ids.sort()
			if sorted_held != sorted_ids:
				_fail("%s: location %d side %d shows %s, really %s" % [when, loc, p, held, ids])
				continue
			for c: CardInstance in want:
				_check_card(when, side, c)
			var free: int = RulesEngine.location_capacity(_s.state, loc, p) if p == 1 else _s.slots_in(loc)
			var slots: int = side.get_node("Slots").get_children().filter(func(n: Control) -> bool: return n.visible).size()
			if slots != maxi(free, want.size()):
				_fail("%s: location %d side %d draws %d slots, really %d" % [when, loc, p, slots, free])
		var shown: Array = [column.player_power.text, column.opponent_power.text]
		var pair: Array = _s.preview()[loc] if not _s.pending.is_empty() else [RulesEngine.location_power(_s.state, loc, 0), RulesEngine.location_power(_s.state, loc, 1)]
		if shown != [Fa.digits(pair[0]), Fa.digits(pair[1])]:
			_fail("%s: location %d totals %s, really %s" % [when, loc, shown, pair])
		if _s.state.locations[loc].revealed != (column._tile_art.get_meta("shown_id", "") != ""):
			_fail("%s: location %d tile is wrong" % [when, loc])
	var hand: Array = []
	for c: CardInstance in _s.state.players[0].hand:
		if not _s.is_pending(c.uid):
			hand.append(c.uid)
			var node: BoardCard = _board._renderer.cards.get(c.uid) as BoardCard
			if node == null or not _board.hand.has_card(node):
				_fail("%s: hand card %d is not in the hand" % [when, c.uid])
			elif _s.state.phase == MatchState.PHASE_ACTION and node._cost_label.text != Fa.digits(_s.next_cost(c.uid)):
				_fail("%s: %s costs %s, shows %s" % [when, c.def_id, _s.next_cost(c.uid), node._cost_label.text])
	if _board.hand.get_card_count() != hand.size():
		_fail("%s: hand shows %d cards, really %d" % [when, _board.hand.get_card_count(), hand.size()])
	seen.append_array(hand)
	if _board._renderer.cards.size() != seen.size():
		_fail("%s: %d card nodes for %d cards" % [when, _board._renderer.cards.size(), seen.size()])
	if _board._farr_label.text != Fa.digits(_s.farr_left()):
		_fail("%s: farr shows %s, really %d" % [when, _board._farr_label.text, _s.farr_left()])
	if Card.holding_card_count != 0:
		_fail("%s: a card is still held" % when)


func _check_card(when: String, side: LocationSide, c: CardInstance) -> void:
	var node: BoardCard = _board._renderer.cards.get(c.uid) as BoardCard
	if node == null:
		_fail("%s: no node for %s" % [when, c.def_id])
		return
	var hidden: bool = c.owner == 1 and c.is_hidden(_s.state.turn)
	var text: String = "" if hidden else Fa.digits(c.power())
	if node._power_label.text != text:
		_fail("%s: %s has power %s, shows %s" % [when, c.def_id, text, node._power_label.text])
	if node.modulate.a < 0.99 or not node.scale.is_equal_approx(Vector2.ONE) or absf(node.rotation) > 0.02:
		_fail("%s: %s is drawn alpha %.2f scale %s turn %.2f" % [when, c.def_id, node.modulate.a, node.scale, node.rotation])
	var number: Rect2 = node._power_label.get_global_rect()
	if not root.get_visible_rect().encloses(number):
		_fail("%s: the power of %s is cut by the screen edge %s" % [when, c.def_id, number])
	var spot: Vector2 = side.get_target_pose_for(node)["position"]
	if node.global_position.distance_to(spot) > NEAR:
		_fail("%s: %s is %.0f px away from its slot" % [when, c.def_id, node.global_position.distance_to(spot)])


## حریف تصادفی که فرمان هم می‌دهد، تا همه‌ی اثرها روی تخته دیده شوند.
class SoakBot extends Bot:
	var _r: Pcg32

	func _init(seed_value: int) -> void:
		_r = Pcg32.new(seed_value + 5)

	func choose(s: MatchState, p: int) -> Array[PlayAction]:
		var out: Array[PlayAction] = RandomBot.new(_r.range_int(0, 1000000)).choose(s, p)
		if s.players[p].farman_used or _r.range_int(0, 2) > 0:
			return out
		var uids: Array[int] = [0]
		for l: LocationState in s.locations:
			for c: CardInstance in l.cards[0] + l.cards[1]:
				uids.append(c.uid)
		for i: int in 10:
			var trial: Array[PlayAction] = out.duplicate()
			trial.append(PlayAction.make_farman(uids[_r.range_int(0, uids.size() - 1)], _r.range_int(0, 2)))
			if RulesEngine.validate_actions(s, p, trial).is_empty():
				return trial
		return out
