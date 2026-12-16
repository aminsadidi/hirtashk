class_name Board
extends Control
## تخته‌ی بازی (عمودی): نمایش وضعیت MatchSession، رها کردن کارت، پایان نوبت و انیمیشن رویدادها.

## وقتی بازیکن دکمه‌ی پایان نوبت را زد.
signal end_turn_pressed
## وقتی مسابقه تمام شد؛ winner = ۰ (بازیکن)، ۱ (بات) یا MatchState.DRAW.
signal match_finished(winner: int)

const MAX_TURNS: int = 6
const TURN_SECONDS: float = 30.0
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const RESULT_SCENE: PackedScene = preload("res://scenes/match/result_screen.tscn")
const HIDDEN_NAME: String = "؟"

@onready var card_manager: CardManager = %CardManager
@onready var hand: Hand = %Hand
@onready var locations: Array[Node] = %Locations.get_children()
@onready var _farr_label: Label = %FarrLabel
@onready var _turn_label: Label = %TurnLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _stake_bar: StakeBar = %StakeBar
@onready var _end_turn_button: Button = %EndTurnButton

var session: MatchSession
var _cards: Dictionary = {} ## uid -> BoardCard
var _busy: bool = false
var _time_left: float = TURN_SECONDS


func _ready() -> void:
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
		attach(story_session if story_session != null else MatchSession.start_default())


## جلسه را وصل و وضعیتش را کامل نمایش می‌دهد.
func attach(new_session: MatchSession) -> void:
	session = new_session
	_render()


func set_farr(current: int, maximum: int) -> void:
	_farr_label.text = "فرّ: %s/%s" % [Fa.digits(current), Fa.digits(maximum)]


func set_turn(turn: int) -> void:
	_turn_label.text = "نوبت %s از %s" % [Fa.digits(turn), Fa.digits(MAX_TURNS)]


func _process(delta: float) -> void:
	if session == null or _busy or session.state.phase != MatchState.PHASE_ACTION:
		return
	_time_left -= delta
	_timer_label.text = "زمان: " + Fa.digits(maxi(0, ceili(_time_left)))
	if _time_left <= 0.0:
		_end_turn()


func _can_drop(card: Card, loc: int) -> bool:
	return not _busy and session != null and session.can_play(int(card.card_info["uid"]), loc)


func _on_card_played(card: Card, loc: int) -> void:
	var uid: int = int(card.card_info["uid"])
	if session.play(uid, loc):
		_cards[uid] = card
		_show_farr()
		PowerPreview.show(locations, session.preview())
	else:
		_render()


func _end_turn() -> void:
	if _busy or session == null or session.state.phase != MatchState.PHASE_ACTION:
		return
	_set_busy(true)
	var events: Array[GameEvent] = session.end_turn()
	_stage_opponent_cards(events)
	await EventAnimator.play(self, _cards, events)
	_render()
	_set_busy(false)
	_time_left = TURN_SECONDS
	if session.state.phase == MatchState.PHASE_ENDED:
		_show_result()


func _set_busy(busy: bool) -> void:
	_busy = busy
	_end_turn_button.disabled = busy
	if session != null:
		_stake_bar.refresh(session, busy)


func _on_rajaz() -> void:
	if not _busy and session.rajaz():
		_stake_bar.refresh(session, _busy)


func _on_retreat() -> void:
	if _busy or session.state.phase != MatchState.PHASE_ACTION:
		return
	session.retreat()
	_show_result()


## کارت‌هایی که حریف این نوبت رو کرد، شفاف و کوچک کنار سنگر می‌آیند تا انیمیشن ظاهرشان کند.
func _stage_opponent_cards(events: Array[GameEvent]) -> void:
	var state: MatchState = session.state
	for e: GameEvent in events:
		if e.type != "card_revealed" or int(e.data["player"]) != 1:
			continue
		var ci: CardInstance = RulesEngine.board_card(state, 1, int(e.data["uid"]))
		var loc: int = RulesEngine.location_of_uid(state, 1, int(e.data["uid"]))
		if ci == null or loc < 0:
			continue
		var card: BoardCard = _make_card(ci, (locations[loc] as LocationColumn).opponent_side)
		if card != null:
			card.modulate.a = 0.0
			card.scale = Vector2(0.6, 0.6)
			card.pivot_offset = card.size / 2.0


func _render() -> void:
	var state: MatchState = session.state
	hand.clear_cards()
	for i: int in locations.size():
		var column: LocationColumn = locations[i]
		column.player_side.clear_cards()
		column.opponent_side.clear_cards()
	_cards.clear()
	for ci: CardInstance in state.players[0].hand:
		_make_card(ci, hand)
	for i: int in locations.size():
		var column: LocationColumn = locations[i]
		var loc: LocationState = state.locations[i]
		column.set_location_name((state.db.locations[loc.def_id] as LocationDef).name_fa if loc.revealed else HIDDEN_NAME)
		for ci: CardInstance in loc.cards[0]:
			_make_card(ci, column.player_side)
		for ci: CardInstance in loc.cards[1]:
			_make_card(ci, column.opponent_side)
		column.show_totals(RulesEngine.location_power(state, i, 0), RulesEngine.location_power(state, i, 1))
	set_turn(state.turn)
	_show_farr()
	_stake_bar.refresh(session, _busy)


func _show_farr() -> void:
	set_farr(session.farr_left(), session.state.players[0].farr)


func _make_card(ci: CardInstance, target: CardContainer) -> BoardCard:
	var card: BoardCard = card_manager.card_factory.create_card(ci.def_id, target) as BoardCard
	if card == null:
		return null
	card.card_info["uid"] = ci.uid
	card.card_info["cost"] = RulesEngine.card_cost(session.state, ci)
	card.card_info["power"] = ci.power()
	card.show_info()
	target.update_card_ui() # مجموع قدرت سمت با اطلاعات نهایی
	_cards[ci.uid] = card
	return card


func _show_result() -> void:
	_set_busy(true)
	var screen: ResultScreen = RESULT_SCENE.instantiate() as ResultScreen
	add_child(screen)
	screen.show_result(session.state)
	screen.again_pressed.connect(_play_again)
	if StoryRun.active():
		StoryRun.record(session.state.winner)
		screen.set_menu_label("نقشه")
	screen.menu_pressed.connect(_leave)
	match_finished.emit(session.state.winner)


## بازی داستانی به نقشه برمی‌گردد، بازی سریع به منو.
func _leave() -> void:
	get_tree().change_scene_to_file(StoryRun.MAP_SCENE if StoryRun.active() else MENU_SCENE)


func _play_again() -> void:
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()
