class_name MatchSession
extends RefCounted
## جلسه‌ی یک مسابقه‌ی بازیکن (۰) در برابر بات (۱)؛ بدون نود، فقط روی API موتور.

var state: MatchState
var bot: Bot
## حرکت‌های بازیکن ۰ در این نوبت، به ترتیب گذاشتن.
var pending: Array[PlayAction] = []
## بازیکن در این مسابقه دست‌کم یک بار رجز خوانده (برای مأموریت‌ها).
var rajaz_called: bool = false

const BOT_RAJAZ_LEAD: int = 5

static var _db: ContentDb


## مسابقه‌ی تازه می‌سازد و نوبت ۱ را شروع می‌کند؛ اگر پیکربندی نامعتبر باشد null.
static func start(seed_value: int, deck: Array[String], bot_deck: Array[String], commanders: Array[String], opponent: Bot = null, location_pool: Array[String] = [], letters: Array[String] = ["", ""]) -> MatchSession:
	if _db == null:
		_db = ContentDb.new()
		_db.load_all()
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = _db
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


## بازی پیش‌فرض: دسته‌ی ذخیره‌شده‌ی بازیکن (یا دسته‌ی شروع) در برابر GreedyBot با بذر تصادفی.
static func start_default() -> MatchSession:
	var seed_value: int = int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec()
	var pool: Array[String] = WeeklyEvent.event_pool(int(Time.get_unix_time_from_system()), PlayerData.content())
	var save: SaveData = SaveStore.load_from(StoryRun.save_path)
	return start(seed_value, PlayerData.player_deck(), BotSim.DECK, [Unlocks.effective_commander(save), "hirtashk"], null, pool, [Unlocks.effective_letter(save), ""])


func can_play(uid: int, loc: int) -> bool:
	var trial: Array[PlayAction] = pending.duplicate()
	trial.append(PlayAction.make(uid, loc))
	return RulesEngine.validate_actions(state, 0, trial).is_empty()


func play(uid: int, loc: int) -> bool:
	if not can_play(uid, loc):
		return false
	pending.append(PlayAction.make(uid, loc))
	return true


## بازگرداندن کارت به دست؛ false اگر در حرکت‌های این نوبت نبود.
func unplay(uid: int) -> bool:
	for i: int in pending.size():
		if pending[i].card_uid == uid:
			pending.remove_at(i)
			return true
	return false


## فرّ باقی‌مانده‌ی بازیکن در این نوبت پس از حرکت‌های pending.
func farr_left() -> int:
	var left: int = state.players[0].farr
	for a: PlayAction in pending:
		var c: CardInstance = RulesEngine.find_in(state.players[0].hand, a.card_uid)
		if c != null:
			left -= RulesEngine.card_cost(state, c)
	return maxi(0, left)


## قدرت پیش‌بینی‌شده‌ی هر سنگر [من، حریف] اگر حرکت‌های pending رو شوند (حریف را بدون حرکت فرض می‌کند).
func preview() -> Array:
	var r: TurnResult = RulesEngine.resolve_turn(state, pending, [])
	var s: MatchState = r.state if r.ok() else state
	var pairs: Array = []
	for loc: int in s.locations.size():
		pairs.append([RulesEngine.location_power(s, loc, 0), RulesEngine.location_power(s, loc, 1)])
	return pairs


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


## بات وقتی حداقل ۵ امتیاز در قدرت کل جلو است رجز می‌خواند.
func _bot_rajaz() -> Array[GameEvent]:
	if RulesEngine.total_power(state, 1) - RulesEngine.total_power(state, 0) < BOT_RAJAZ_LEAD:
		return []
	var r: TurnResult = RulesEngine.rajaz(state, 1)
	if not r.ok():
		return []
	state = r.state
	return r.events


## بات انتخاب می‌کند، نوبت حل می‌شود و (اگر مسابقه تمام نشده) نوبت بعد شروع می‌شود؛ رویدادهای هر دو برمی‌گردند.
func end_turn() -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	if state.phase != MatchState.PHASE_ACTION:
		return events
	events.append_array(_bot_rajaz())
	var bot_actions: Array[PlayAction] = bot.choose(state, 1)
	if not RulesEngine.validate_actions(state, 1, bot_actions).is_empty():
		bot_actions = []
	var r: TurnResult = RulesEngine.resolve_turn(state, pending, bot_actions)
	if not r.ok():
		return events
	pending = []
	state = r.state
	events.append_array(r.events)
	if state.phase != MatchState.PHASE_ENDED:
		var b: TurnResult = RulesEngine.begin_turn(state)
		if b.ok():
			state = b.state
			events.append_array(b.events)
	return events
