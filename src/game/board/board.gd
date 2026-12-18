class_name Board
extends Control
## تخته‌ی بازی (عمودی): نمایش وضعیت MatchSession، رها کردن کارت، پایان نوبت و انیمیشن رویدادها.

## وقتی بازیکن دکمه‌ی پایان نوبت را زد.
signal end_turn_pressed
## وقتی مسابقه تمام شد؛ winner = ۰ (بازیکن)، ۱ (بات) یا MatchState.DRAW.
signal match_finished(winner: int)

const MAX_TURNS: int = 6
const TURN_SECONDS: float = 30.0
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const RESULT_SCENE: PackedScene = preload("res://scenes/match/result_screen.tscn")
const HIDDEN_NAME_KEY: String = "COMMON_HIDDEN_NAME"
const MATCH_END_BUZZ_MS: int = 80
const OFFLINE_RETRY_SECONDS: float = 2.0

@onready var card_manager: CardManager = %CardManager
@onready var hand: Hand = %Hand
@onready var locations: Array[Node] = %Locations.get_children()
@onready var _farr_label: Label = %FarrLabel
@onready var _turn_label: Label = %TurnLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _stake_bar: StakeBar = %StakeBar
@onready var _farman_button: FarmanBar = %FarmanButton
@onready var _end_turn_button: Button = %EndTurnButton
@onready var _top_bar: Control = %TopBar
@onready var _bubble: TauntBubble = %TauntBubble
@onready var _opponent_label: Label = %OpponentLabel

var session: MatchSession
var _renderer: BoardRenderer
var _farman: FarmanUi
var _taunts: TauntTracker
var _busy: bool = false
var _left: bool = false
var _time_left: float = TURN_SECONDS


func _ready() -> void:
	_renderer = BoardRenderer.new(card_manager, hand, locations)
	_farman = FarmanUi.new()
	add_child(_farman)
	_farman.setup(_farman_button, _renderer, locations)
	_end_turn_button.pressed.connect(end_turn_pressed.emit)
	_end_turn_button.pressed.connect(_end_turn)
	_stake_bar.rajaz_pressed.connect(_on_rajaz)
	_stake_bar.retreat_confirmed.connect(_on_retreat)
	for i: int in locations.size():
		var side: LocationSide = (locations[i] as LocationColumn).player_side
		side.can_drop = _can_drop.bind(i)
		side.card_played.connect(_on_card_played.bind(i))
	set_turn(1)
	set_farr(0, 0)
	await get_tree().process_frame # صبر برای چیدمان کامل ظرف‌ها
	if session == null:
		var story_session: MatchSession = StoryRun.make_session()
		attach(story_session if story_session != null else MatchSession.start_default(), StoryRun.taunts if story_session != null else {})


## جلسه را وصل و وضعیتش را کامل نمایش می‌دهد؛ taunts (اختیاری) تیکه‌های حریف در بازی داستانی.
func attach(new_session: MatchSession, taunts: Dictionary = {}) -> void:
	if new_session == null:  # جلسه ساخته نشد (داده‌ی ناسازگار): به منو برمی‌گردیم نه کرش
		push_error("Board.attach: session is null")
		_leave()
		return
	session = new_session
	if not session.updated.is_connected(_on_session_updated):
		session.updated.connect(_on_session_updated)
		session.opponent_ready.connect(_say.bind(tr("BOARD_OPPONENT_READY")))
	_opponent_label.text = _opponent_text()
	_time_left = session.turn_seconds()
	_renderer.clear()
	_render()
	_taunts = TauntTracker.new(taunts) if not taunts.is_empty() else null
	_say(_taunts.start_line() if _taunts != null else "")


## «پهلوان ۱۲۳۴، امتیاز ۱۰۴۰»؛ برای ربات سرور «… (ربات)»؛ بدون اطلاعات حریف همان «حریف» / «حریف: ربات».
func _opponent_text() -> String:
	var online: OnlineSession = session as OnlineSession
	if online == null:
		return tr("BOARD_OPPONENT")
	if online.opponent_name.is_empty():
		return tr("BOARD_OPPONENT_BOT" if online.vs_bot else "BOARD_OPPONENT")
	var text: String = online.opponent_name
	if online.opponent_rating >= 0:
		text = tr("BOARD_OPPONENT_RATED_FMT") % [online.opponent_name, Fa.digits(online.opponent_rating)]
	return tr("BOARD_OPPONENT_BOT_TAG_FMT") % text if online.vs_bot else text


## نمایش دوباره‌ی افزایشی: کارت‌های بدون تغییر همان گره‌ها می‌مانند.
func refresh() -> void:
	_render()


func _say(line: String) -> void:
	_bubble.say(line, _top_bar)


func set_farr(current: int, maximum: int) -> void:
	_farr_label.text = tr("BOARD_FARR_FMT") % [Fa.digits(current), Fa.digits(maximum)]


func set_turn(turn: int) -> void:
	_turn_label.text = tr("BOARD_TURN_FMT") % [Fa.digits(turn), Fa.digits(MAX_TURNS)]


func _process(delta: float) -> void:
	if session == null or _busy or session.state.phase != MatchState.PHASE_ACTION:
		return
	_time_left -= delta
	_timer_label.text = tr("BOARD_TIME_FMT") % Fa.digits(maxi(0, ceili(_time_left)))
	if _time_left <= 0.0:
		_end_turn()


func _can_drop(card: Card, loc: int) -> bool:
	return not _busy and session != null and session.can_play(int(card.card_info["uid"]), loc)


func _on_card_played(card: Card, loc: int) -> void:
	var uid: int = int(card.card_info["uid"])
	if session.play(uid, loc):
		Sfx.play("card_place")
		_show_farr()
		PowerPreview.show(locations, session.preview())
		_farman.refresh(session, _busy)
	else:
		_render()


func _end_turn() -> void:
	if _busy or session == null or session.state.phase != MatchState.PHASE_ACTION:
		return
	if not session.can_submit():
		_say(tr("BOARD_RECONNECTING"))
		_time_left = OFFLINE_RETRY_SECONDS
		return
	_set_busy(true)
	if session.is_online():
		_say(tr("BOARD_WAITING_OPPONENT"))
	@warning_ignore("redundant_await")
	var events: Array[GameEvent] = await session.end_turn_async()
	if not _alive():
		return
	_renderer.stage_opponent(session, events)
	await EventAnimator.play(self, _renderer.cards, events, session.state.db)
	if not _alive():
		return
	_render()
	_say(_taunts.check(session.state) if _taunts != null else "")
	_set_busy(false)
	_time_left = session.turn_seconds()
	if session.state.phase == MatchState.PHASE_ENDED:
		_show_result()


## تغییر از سرور بیرون از نوبت خودمان (رجز حریف، پایان مسابقه با قطع یا عقب‌نشینی حریف).
func _on_session_updated() -> void:
	if _busy:
		return
	_render()
	if session.state.phase == MatchState.PHASE_ENDED:
		_show_result()


func _set_busy(busy: bool) -> void:
	_busy = busy
	_end_turn_button.disabled = busy
	if session != null:
		_stake_bar.refresh(session, busy)
		_farman.refresh(session, busy)


## بعد از هر await: تخته هنوز زنده و در درخت است (مثلاً با بازگشت اندروید نرفته باشد).
func _alive() -> bool:
	return is_instance_valid(self) and is_inside_tree() and not _left


func _on_rajaz() -> void:
	if _busy:
		return
	if session.rajaz():
		Sfx.play("rajaz")
		Haptics.buzz(EventAnimator.BUZZ_RAJAZ_MS)
		_stake_bar.refresh(session, _busy)
	elif not session.can_submit():
		_say(tr("BOARD_RECONNECTING"))


func _on_retreat() -> void:
	if _busy or session.state.phase != MatchState.PHASE_ACTION:
		return
	session.retreat()
	_show_result()


func _render() -> void:
	_renderer.render(session)
	set_turn(session.state.turn)
	_show_farr()
	_stake_bar.refresh(session, _busy)
	_farman.refresh(session, _busy)
	_settle()


## یک فریم بعد، وقتی چیدمان نهایی شد، کارت‌ها را روی خانه‌ها می‌نشاند.
func _settle() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_renderer.relayout()


func _show_farr() -> void:
	set_farr(session.farr_left(), session.state.players[0].farr)


func _show_result() -> void:
	_set_busy(true)
	var screen: ResultScreen = RESULT_SCENE.instantiate() as ResultScreen
	add_child(screen)
	screen.show_result(session.state)
	screen.show_chest(MatchRewards.apply(session, StoryRun.active()))
	Sfx.play("win" if session.state.winner == 0 else "lose")
	Haptics.buzz(MATCH_END_BUZZ_MS)
	screen.again_pressed.connect(_play_again)
	if StoryRun.active():
		StoryRun.record(session.state.winner)
		screen.set_menu_label(tr("BOARD_MAP"))
	screen.menu_pressed.connect(_leave)
	match_finished.emit(session.state.winner)


## بازی داستانی به نقشه برمی‌گردد، بازی سریع به منو.
func _leave() -> void:
	if _left:
		return
	_left = true
	if session != null:
		session.close()  # آنلاین: اگر مسابقه تمام نشده retreat می‌فرستد
	get_tree().change_scene_to_file(StoryRun.MAP_SCENE if StoryRun.active() else MENU_SCENE)


func _play_again() -> void:
	if session.is_online():
		session.close()
		get_tree().change_scene_to_file(MATCHMAKING_SCENE)
	else:
		get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _farman.cancel_targeting():
		_leave()
