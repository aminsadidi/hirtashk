class_name MatchSession
extends RefCounted
## جلسه‌ی یک مسابقه‌ی بازیکن (۰) در برابر بات (۱)؛ بدون نود، فقط روی API موتور.

## پیش‌بینی با چند بذر شانس سنجیده می‌شود.
const LUCK_TRIES: int = 6

var state: MatchState
var bot: Bot
## حرکت‌های بازیکن ۰ در این نوبت، به ترتیب گذاشتن.
var pending: Array[PlayAction] = []
## بازیکن در این مسابقه دست‌کم یک بار رجز خوانده (برای مأموریت‌ها).
var rajaz_called: bool = false
## فقط جلسه‌ی ساخته‌شده از StoryRun.make_session داستانی است (نتیجه‌اش ثبت می‌شود و تخته به نقشه برمی‌گردد).
var story: bool = false
## شناسه‌ی جشن (Festival) اگر این نبرد قانون جشن دارد.
var festival: String = ""
## در چند نوبت آخر، حریف یک فر بیشتر دارد (خوان‌های سخت داستان، StoryData.edge_for)؛ ۰ = برابر.
var foe_edge: int = 0
## اثرهای قانون خوان و توشه‌ها (KhanRules) در نبرد داستانی؛ [] = هیچ.
var khan_ops: Array = []
## جمله‌ی کوتاه قانون این خوان؛ در شروع و در نوبت‌هایی که قانون دست به کار می‌شود گفته می‌شود.
var khan_note: String = ""
## نوبت‌هایی که قانون خوان (نه توشه‌ی بازیکن) کاری می‌کند.
var khan_turns: Array[int] = []

## وضعیت از بیرون عوض شد (فقط آنلاین)؛ تخته دوباره نمایش می‌دهد.
@warning_ignore("unused_signal")
signal updated
## حریف نوبتش را قفل کرد (فقط آنلاین).
@warning_ignore("unused_signal")
signal opponent_ready

## تحلیل ناهمگام بات در جریان است (end_turn_async)؛ تا پایانش حرکت و نوبت دوباره پذیرفته نمی‌شود.
var _thinking: bool = false


## مسابقه‌ی تازه می‌سازد و نوبت ۱ را شروع می‌کند؛ اگر پیکربندی نامعتبر باشد null.
static func start(seed_value: int, deck: Array[String], bot_deck: Array[String], commanders: Array[String], opponent: Bot = null, location_pool: Array[String] = [], letters: Array[String] = ["", ""]) -> MatchSession:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = ContentDb.shared()
	cfg.decks = [deck.duplicate(), bot_deck.duplicate()]
	cfg.commanders = commanders.duplicate()
	cfg.location_pool = location_pool.duplicate()
	cfg.letters = letters.duplicate()
	var s: MatchState = RulesEngine.new_match(cfg, seed_value)
	if s == null:
		return null
	var b: TurnResult = RulesEngine.begin_turn(s)
	if not b.ok():
		return null
	var session: MatchSession = MatchSession.new()
	session.state = b.state
	session.bot = opponent if opponent != null else GreedyBot.new()
	return session


## پیش از شروع نوبت بعد: اگر آن نوبت جزو edge نوبت آخر است، بازیکن ۱ یک فر بیشتر می‌گیرد.
static func give_edge(s: MatchState, edge: int) -> void:
	if s.turn + 1 > RulesEngine.LAST_TURN - edge:
		s.players[1].farr_next += 1


## جلسه‌ی تازه (نوبت ۱) را به نبرد جشن تبدیل می‌کند.
func join_festival(id: String) -> void:
	festival = id
	var extra: Array[GameEvent] = []
	Festival.bless(state, id, extra)


## جلسه‌ی تازه (نوبت ۱) را زیر قانون خوان و توشه‌ها می‌برد.
func join_journey(ops: Array) -> void:
	khan_ops = ops
	var extra: Array[GameEvent] = []
	KhanRules.bless(state, ops, extra)


## بازی پیش‌فرض: دسته‌ی ذخیره‌شده‌ی بازیکن (یا دسته‌ی شروع) در برابر GreedyBot با بذر تصادفی.
static func start_default() -> MatchSession:
	var seed_value: int = int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec()
	var pool: Array[String] = WeeklyEvent.event_pool(GameClock.now(), PlayerData.content())
	var save: SaveData = SaveStore.load_from(StoryRun.save_path)
	var session: MatchSession = start(seed_value, PlayerData.player_deck(), BotSim.DECK, [Unlocks.effective_commander(save), "hirtashk"], null, pool, [Unlocks.effective_letter(save), ""])
	if session == null:  # ذخیره‌ای با فرمانده/نامه/سنگر ناشناخته: بازی پیش‌فرض
		session = start(seed_value, BotSim.DECK, BotSim.DECK, [Unlocks.DEFAULT_COMMANDER, "hirtashk"])
	return session


func can_play(uid: int, loc: int) -> bool:
	var trial: Array[PlayAction] = pending.duplicate()
	trial.append(PlayAction.make(uid, loc))
	return RulesEngine.validate_actions(state, 0, trial).is_empty()


func play(uid: int, loc: int) -> bool:
	if _thinking or not can_play(uid, loc):
		return false
	pending.append(PlayAction.make(uid, loc))
	return true


## بازگرداندن کارت به دست؛ false اگر در حرکت‌های این نوبت نبود.
## کارتی که جا یا ارزانی‌اش را از این کارت داشت هم برمی‌گردد (آخری اول).
func unplay(uid: int) -> bool:
	if _thinking:
		return false
	var i: int = _pending_index(uid)
	if i < 0:
		return false
	pending.remove_at(i)
	_drop_invalid()
	return true


## کارت uid در این نوبت گذاشته شده و هنوز رو نشده (هنوز می‌شود جابه‌جا یا پس گرفت)؟
func is_pending(uid: int) -> bool:
	return _pending_index(uid) >= 0


## سنگری که کارت uid در این نوبت روی آن گذاشته شده؛ -۱ اگر در حرکت‌های این نوبت نیست.
func pending_location(uid: int) -> int:
	var i: int = _pending_index(uid)
	return pending[i].location if i >= 0 else -1


## آیا کارت گذاشته‌شده‌ی این نوبت را می‌شود به سنگر دیگری برد؟ (کل حرکت‌ها دوباره اعتبارسنجی می‌شوند)
func can_move(uid: int, loc: int) -> bool:
	if _thinking:
		return false
	var i: int = _pending_index(uid)
	if i < 0 or pending[i].location == loc:
		return false
	return RulesEngine.validate_actions(state, 0, _with_location(i, loc)).is_empty()


## کارت گذاشته‌شده‌ی این نوبت را به سنگر دیگر می‌برد؛ جای آن در ترتیب رو شدن عوض نمی‌شود.
## اگر نامعتبر بود هیچ تغییری نمی‌کند و false برمی‌گردد.
func move_pending(uid: int, loc: int) -> bool:
	if not can_move(uid, loc):
		return false
	pending = _with_location(_pending_index(uid), loc)
	return true


func _pending_index(uid: int) -> int:
	for i: int in pending.size():
		if pending[i].card_uid == uid and not pending[i].farman:
			return i
	return -1


func _with_location(index: int, loc: int) -> Array[PlayAction]:
	var trial: Array[PlayAction] = pending.duplicate()
	trial[index] = PlayAction.make(pending[index].card_uid, loc)
	return trial


## فرمان بازیکن در pending هست؟
func farman_pending() -> bool:
	return pending.any(func(a: PlayAction) -> bool: return a.farman)


## شناسه‌ی فرمانده‌ی بازیکن.
func farman_commander() -> String:
	return state.players[0].commander_id


## نوع هدف فرمان: "" (بی‌هدف)، "chosen_card_mine"، "chosen_card_enemy" یا "chosen_destroyed_card_mine".
func farman_target_kind() -> String:
	var target: String = String(Farman.ability(state, 0).get("target", ""))
	return target if target.begins_with("chosen_") else ""


## آیا فرمان یک سنگر مقصد هم می‌خواهد (جابه‌جایی)؟
func farman_needs_location() -> bool:
	return farman_target_kind() == "chosen_card_mine" and Farman.ability(state, 0).get("effect", "") == "move"


## فرمان مصرف نشده و هنوز در انتظار نیست؟
func can_farman() -> bool:
	return state.phase == MatchState.PHASE_ACTION and not state.players[0].farman_used and not farman_pending()


## سنگرهای مقصد معتبر برای هدف uid (فقط فرمان جابه‌جایی).
func farman_locations(target_uid: int) -> Array[int]:
	var out: Array[int] = []
	if not can_farman():
		return out
	for loc: int in state.locations.size():
		if _farman_valid(target_uid, loc):
			out.append(loc)
	return out


## uid هدف‌هایی که با pending فعلی معتبرند.
func farman_candidates() -> Array[int]:
	var out: Array[int] = []
	if not can_farman():
		return out
	var kind: String = farman_target_kind()
	if kind.is_empty():
		return out
	for uid: int in _farman_pool(kind):
		var ok: bool = not farman_locations(uid).is_empty() if farman_needs_location() else _farman_valid(uid, 0)
		if ok:
			out.append(uid)
	return out


## فرمان همین حالا دست‌کم یک هدف دارد؟ (با اولین هدف معتبر می‌ایستد؛ این پرسش بعد از هر حرکت می‌آید)
func farman_startable() -> bool:
	if not can_farman():
		return false
	var kind: String = farman_target_kind()
	if kind.is_empty():
		return true
	for uid: int in _farman_pool(kind):
		if not farman_locations(uid).is_empty() if farman_needs_location() else _farman_valid(uid, 0):
			return true
	return false


## فرمان را (با هدف و سنگر مقصد) به pending اضافه می‌کند؛ false اگر نامعتبر بود.
func set_farman(target_uid: int, to_location: int) -> bool:
	clear_farman()
	if not can_farman() or not _farman_valid(target_uid, to_location):
		return false
	pending.append(PlayAction.make_farman(target_uid, to_location))
	return true


func clear_farman() -> void:
	for i: int in range(pending.size() - 1, -1, -1):
		if pending[i].farman:
			pending.remove_at(i)


func _farman_valid(target_uid: int, to_location: int) -> bool:
	var trial: Array[PlayAction] = pending.duplicate()
	trial.append(PlayAction.make_farman(target_uid, to_location))
	if not RulesEngine.validate_actions(state, 0, trial).is_empty():
		return false
	return farman_needs_location() or _farman_works(trial)


## فرمان یک‌بارمصرف نباید هدر برود: اگر الان روی هیچ کارتی اثر ندارد (قدرتش قفل است یا کارت مناسبی نیست) پذیرفته نمی‌شود.
func _farman_works(trial: Array[PlayAction]) -> bool:
	var r: TurnResult = RulesEngine.resolve_turn(state, trial, [])
	return r.ok() and not r.events.any(func(e: GameEvent) -> bool: return e.type == "farman_fizzled")


func _farman_pool(kind: String) -> Array[int]:
	var uids: Array[int] = []
	var me: PlayerState = state.players[0]
	match kind:
		"chosen_card_mine":
			for loc: LocationState in state.locations:
				for c: CardInstance in loc.cards[0]:
					uids.append(c.uid)
			for a: PlayAction in pending:
				if not a.farman:
					uids.append(a.card_uid)
		"chosen_card_enemy":
			for loc: LocationState in state.locations:
				for c: CardInstance in loc.cards[1]:
					uids.append(c.uid)
		"chosen_destroyed_card_mine":
			for c: CardInstance in me.graveyard:
				uids.append(c.uid)
	return uids


## اگر برداشتن کارت حرکت‌های دیگر را بی‌اعتبار کرد، اول فرمان و بعد کارت‌های آخر برداشته می‌شوند.
func _drop_invalid() -> void:
	if RulesEngine.validate_actions(state, 0, pending).is_empty():
		return
	clear_farman()
	while not pending.is_empty() and not RulesEngine.validate_actions(state, 0, pending).is_empty():
		pending.pop_back()


## فرّ باقی‌مانده‌ی بازیکن در این نوبت پس از حرکت‌های pending.
func farr_left() -> int:
	return maxi(0, state.players[0].farr - RulesEngine.total_cost(state, 0, pending))


## کارت دست اگر همین حالا گذاشته شود چند فرّ می‌برد (با تخفیف کارت‌های قبلی، همان حساب موتور).
func next_cost(uid: int) -> int:
	var trial: Array[PlayAction] = pending.duplicate()
	trial.append(PlayAction.make(uid, 0))
	return RulesEngine.total_cost(state, 0, trial) - RulesEngine.total_cost(state, 0, pending)


## خانه‌های من در این سنگر، با خانه‌ای که کارت‌های همین نوبت اضافه می‌کنند.
func slots_in(loc: int) -> int:
	return RulesEngine.planned_capacity(state, loc, 0, pending)


## این کارت الان با فرّ می‌خواند؟
func can_afford(uid: int) -> bool:
	return next_cost(uid) <= farr_left()


## نوبت فرستاده شده و منتظر حریف یا فکر بات هستیم (نه انیمیشن).
func is_waiting() -> bool:
	return _thinking


## قدرت پیش‌بینی‌شده‌ی هر سنگر [من، حریف] اگر حرکت‌های pending رو شوند (حریف را بدون حرکت فرض می‌کند).
## اثری که هدف یا مقصدش شانسی است (نادرشاه، توپچی) قول داده نمی‌شود: عددی که به شانس بند است همان عدد حالا می‌ماند.
func preview() -> Array:
	var pairs: Array = _powers(pending, 0)
	if not pending.any(_is_chancy):
		return pairs
	var now: Array = []
	for loc: int in state.locations.size():
		now.append([RulesEngine.location_power(state, loc, 0), RulesEngine.location_power(state, loc, 1)])
	for luck: int in range(1, LUCK_TRIES):
		var other: Array = _powers(pending, luck)
		for loc: int in pairs.size():
			for side: int in 2:
				if other[loc][side] != pairs[loc][side]:
					pairs[loc][side] = now[loc][side]
	return pairs


## قدرت سنگرها پس از این حرکت‌ها؛ luck بذر شانس است تا شانس واقعی نبرد لو نرود.
func _powers(actions: Array[PlayAction], luck: int) -> Array:
	var trial: MatchState = state.copy()
	trial.rng = Pcg32.new(luck)
	var r: TurnResult = RulesEngine.resolve_turn(trial, actions, [])
	var s: MatchState = r.state if r.ok() else state
	var pairs: Array = []
	for loc: int in s.locations.size():
		pairs.append([RulesEngine.location_power(s, loc, 0), RulesEngine.location_power(s, loc, 1)])
	return pairs


func _is_chancy(a: PlayAction) -> bool:
	var c: CardInstance = RulesEngine.find_in(state.players[0].hand, a.card_uid) if not a.farman else null
	var def: CardDef = state.db.cards.get(c.def_id) as CardDef if c != null else null
	return def != null and def.abilities.any(func(ab: Dictionary) -> bool: return String(ab.get("target", "")).begins_with("random_"))


## گروی نوبت جاری.
func stake_now() -> int:
	return state.stake


## گروی نوبت بعد (با رجزهای همین نوبت).
func stake_next() -> int:
	return state.stake << state.stake_doubles


## آیا بازیکن می‌تواند الان رجز بخواند؟
func can_rajaz() -> bool:
	return state.phase == MatchState.PHASE_ACTION and state.turn < RulesEngine.LAST_TURN and not state.rajaz_used[0]


## رجز بازیکن: گرو از نوبت بعد دو برابر می‌شود.
func rajaz() -> bool:
	if not can_rajaz():
		return false
	var r: TurnResult = RulesEngine.rajaz(state, 0)
	if not r.ok():
		return false
	state = r.state
	rajaz_called = true
	return true


## عقب‌نشینی بازیکن؛ مسابقه با برد بات تمام می‌شود.
func retreat() -> void:
	var r: TurnResult = RulesEngine.retreat(state, 0)
	if r.ok():
		state = r.state
		pending = []


## نسخه‌ی صبرکردنی end_turn؛ تحلیل سنگین بات خبره روی WorkerThreadPool اجرا می‌شود تا فریم قفل نشود
## (موتور خالص است و به درخت صحنه دست نمی‌زند؛ تا پایان کار نخ، نخ اصلی به بات و state دست نمی‌زند). نتیجه با end_turn یکی است.
func end_turn_async() -> Array[GameEvent]:
	if _thinking:
		return [] # دابل‌کلیک: نوبت دوم نباید روی نوبت بعد بنشیند
	if not bot is ExpertBot or state.phase != MatchState.PHASE_ACTION:
		return end_turn()
	_thinking = true
	var box: Array[Dictionary] = [{}]
	var snapshot: MatchState = state
	var task: int = WorkerThreadPool.add_task(func() -> void: box[0] = _bot_decide(snapshot))
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	await tree.process_frame # دست‌کم یک فریم: تحلیلِ زودتمام نباید لمسِ دوم همان فریم را نوبت بعد حساب کند
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_thinking = false
	if state != snapshot:
		# بازیکن در این فاصله state را عوض کرد (مثلاً عقب‌نشینی): تصمیم کهنه است، از نو و هم‌زمان حساب کن.
		return end_turn()
	return _apply_decision(box[0])


## ثانیه‌های نوبت برای شمارنده‌ی تخته.
func turn_seconds() -> float:
	return Board.TURN_SECONDS


func is_online() -> bool:
	return false


## آیا الان می‌شود حرکت یا رجز فرستاد؟ (آنلاین: فقط وقتی اتصال برقرار است)
func can_submit() -> bool:
	return true


## کارت‌های مانده در دسته‌ی من و در دست حریف (آنلاین فقط شمارشان می‌آید).
func deck_left() -> int:
	return state.players[0].deck.size()


func opponent_hand_left() -> int:
	return state.players[1].hand.size()


## منابع جلسه را آزاد می‌کند (آنلاین: اتصال را می‌بندد).
func close() -> void:
	pass


## بات انتخاب می‌کند، نوبت حل می‌شود و (اگر مسابقه تمام نشده) نوبت بعد شروع می‌شود؛ رویدادهای هر دو برمی‌گردند.
func end_turn() -> Array[GameEvent]:
	if state.phase != MatchState.PHASE_ACTION:
		return []
	return _apply_decision(_bot_decide(state))


## تصمیم کامل بات (رجز، عقب‌نشینی، حرکت‌ها) روی نسخه‌ی خوانده‌شده‌ی state؛ state را تغییر نمی‌دهد و به صحنه دست نمی‌زند
## (برای اجرا روی نخ). ترتیب و مصرف rng عیناً همان اجرای پشت‌سرهم است.
func _bot_decide(from: MatchState) -> Dictionary:
	var out: Dictionary = {"rajaz": null, "retreat": null, "actions": [] as Array[PlayAction]}
	var cur: MatchState = from
	if bot.wants_rajaz(cur, 1):
		var r: TurnResult = RulesEngine.rajaz(cur, 1)
		if r.ok():
			out["rajaz"] = r
			cur = r.state
	if bot.wants_retreat(cur, 1):
		var give_up: TurnResult = RulesEngine.retreat(cur, 1)
		if give_up.ok():
			out["retreat"] = give_up
			return out
	var bot_actions: Array[PlayAction] = bot.choose(cur, 1)
	if not RulesEngine.validate_actions(cur, 1, bot_actions).is_empty():
		bot_actions = []
	out["actions"] = bot_actions
	return out


func _apply_decision(decision: Dictionary) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	if decision["rajaz"] != null:
		var raised: TurnResult = decision["rajaz"]
		state = raised.state
		events.append_array(raised.events)
	if decision["retreat"] != null:
		var give_up: TurnResult = decision["retreat"]
		pending = []
		state = give_up.state
		events.append_array(give_up.events)
		return events
	var bot_actions: Array[PlayAction] = []
	bot_actions.assign(decision["actions"])
	var r: TurnResult = RulesEngine.resolve_turn(state, pending, bot_actions)
	if not r.ok():
		return events
	pending = []
	state = r.state
	events.append_array(r.events)
	if state.phase != MatchState.PHASE_ENDED:
		give_edge(state, foe_edge)
		var b: TurnResult = RulesEngine.begin_turn(state)
		if b.ok():
			state = b.state
			events.append_array(b.events)
			if not festival.is_empty():
				Festival.bless(state, festival, events)
			KhanRules.bless(state, khan_ops, events)
	return events
