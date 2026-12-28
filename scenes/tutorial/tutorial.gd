extends Control
## «آموزش» (خوان ۰): تخته‌ی واقعی با دسته‌ی ثابت، حریف منفعل و پنل مربی که با کنش‌های واقعی جلو می‌رود.

const BOARD_SCENE: PackedScene = preload("res://scenes/board/board.tscn")
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const GUIDE_ART: Texture2D = preload("res://assets/art/prologue/simorgh_face.webp")
const SEED: int = 4
const COMMANDERS: Array[String] = ["hirtashk", "hirtashk"]
const FINAL_TEXT_SECONDS: float = 3.0
## اشاره‌گر بعد از آمدن کارت‌ها به دست شروع می‌شود.
const COACH_TOP: float = 104.0
const RING_Z: int = 40
const COACH_GAP: float = 24.0
const ABOUT_LOCATIONS: Array[int] = [TutorialFlow.GOAL, TutorialFlow.REVEAL, TutorialFlow.LOCATIONS]
const POINTER_DELAY: float = 1.2
const PORTRAIT_SIDE: float = 104.0
const TYPE_SECONDS_PER_CHAR: float = 0.025

## مسیر ذخیره (تست‌ها عوض می‌کنند).
var save_path: String = StoryRun.save_path
var flow: TutorialFlow = TutorialFlow.new()
var board: Board
var session: MatchSession
var pointer: CoachPointer
var ring: CoachRing
var _leaving: bool = false
var _done: bool = false

@onready var _coach: PanelContainer = %Coach
@onready var _step_label: Label = %StepLabel
@onready var _text: Label = %CoachText
@onready var _next: Button = %NextButton
@onready var _skip: Button = %SkipButton


func _ready() -> void:
	StoryRun.reset()
	session = MatchSession.start(SEED, BotSim.DECK, BotSim.DECK, COMMANDERS, PassiveBot.new())
	board = BOARD_SCENE.instantiate() as Board
	board.session = session  # تا تخته جلسه‌ی خودش را نسازد
	board.timed = false
	board.hosted = true
	# بازیکن تازه بعد از آموزش یک‌راست وارد داستان می‌شود؛ کسی که آموزش را دوباره می‌بیند به خانه برمی‌گردد
	board.continue_to = MENU_SCENE if SaveStore.load_from(save_path).tutorial_done else StoryRun.MAP_SCENE
	add_child(board)
	move_child(board, 0)
	board.match_finished.connect(func(_w: int) -> void:
		_finish(false) # نبرد زودتر از گام‌ها تمام شد (مثلاً عقب‌نشینی): آموزش باز هم دیده شده
		_coach.hide()
		ring.stop()
		pointer.stop())
	_next.pressed.connect(_on_next)
	_skip.pressed.connect(_finish.bind(true))
	for b: Button in [_next, _skip]:
		UiMotion.add_press_bounce(b)
	ring = CoachRing.new()
	add_child(ring)
	ring.z_index = RING_Z # کارت‌های دست z بالاتری از تخته دارند
	_coach.z_index = RING_Z + 1
	move_child(ring, _coach.get_index()) # روی تخته، زیر پنل مربی
	pointer = CoachPointer.new()
	add_child(pointer)
	_add_coach_portrait()
	_refresh()
	# با await روی process_frame نه: اگر صحنه پیش از این دو فریم آزاد شود، await روی نود آزادشده خطا می‌دهد.
	get_tree().process_frame.connect(_attach_first_frame, CONNECT_ONE_SHOT)


## مدال سیمرغ با نامش کنار متن مربی: بازیکن هیرتاشک است و سیمرغ راهنمای او.
func _add_coach_portrait() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var box: Control = _text.get_parent()
	box.add_child(row)
	box.move_child(row, _text.get_index())
	var who: VBoxContainer = VBoxContainer.new()
	who.add_theme_constant_override("separation", -4)
	row.add_child(who)
	var medal: CommanderMedallion = CommanderMedallion.make(PORTRAIT_SIDE)
	medal.set_portrait(GUIDE_ART)
	who.add_child(medal)
	var name_label: Label = Label.new()
	name_label.text = tr("TUTORIAL_GUIDE")
	name_label.theme_type_variation = &"AccentLabel"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.add_child(name_label)
	_text.reparent(row)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _attach_first_frame() -> void:
	if not is_inside_tree(): # همان لحظه صفحه عوض شد
		return
	get_tree().process_frame.connect(_attach_board, CONNECT_ONE_SHOT)


func _attach_board() -> void:
	if not is_inside_tree():
		return
	board.attach(session)
	await get_tree().create_timer(POINTER_DELAY).timeout
	if is_inside_tree():
		_point()


func _process(_delta: float) -> void:
	if session != null and flow.observe(session.state.turn, session.pending.size()):
		_refresh()


func _on_next() -> void:
	if flow.next():
		if flow.finished():
			_finish(false)
		else:
			_refresh()


func _refresh() -> void:
	_text.text = flow.text()
	_step_label.text = tr("TUTORIAL_STEP_FMT") % [Fa.digits(flow.step + 1), Fa.digits(TutorialFlow.DONE)]
	_next.visible = not flow.is_action()
	_next.text = flow.button_label()
	_text.visible_ratio = 0.0 # متن حرف‌به‌حرف، انگار فرمانده می‌گوید
	create_tween().tween_property(_text, "visible_ratio", 1.0, minf(TYPE_SECONDS_PER_CHAR * _text.text.length(), 1.2))
	_point()


## گام عملی را دست نشان می‌دهد (کشیدن کارت، زدن دکمه)؛ گام توضیحی را قاب نور روی همان چیز.
func _point() -> void:
	pointer.stop()
	ring.stop()
	_place_coach()
	if board == null or not board.is_inside_tree() or board.hand.get_card_count() == 0:
		return
	if TutorialFlow.PLAYS.has(flow.step):
		var card: Card = _playable_card()
		if card != null:
			var lane: Control = board.locations[0] as Control
			pointer.show_drag(card.get_global_rect().get_center(), lane.get_global_rect().get_center() + Vector2(0, lane.size.y * 0.25))
	elif TutorialFlow.ENDS.has(flow.step):
		pointer.show_tap((board.get_node("%EndTurnButton") as Control).get_global_rect().get_center())
	elif not flow.finished():
		ring.show_around(_focus())


## پنل مربی هیچ‌وقت روی چیزی که از آن می‌گوید نمی‌نشیند: وقتی حرف از سنگرهاست پایین می‌آید، وگرنه بالاست.
func _place_coach() -> void:
	var y: float = COACH_TOP
	if flow.step in ABOUT_LOCATIONS and board != null and board.is_inside_tree():
		var under: float = (board.get_node("%Locations") as Control).get_global_rect().end.y + COACH_GAP
		y = maxf(COACH_TOP, minf(under, size.y - _coach.get_combined_minimum_size().y - COACH_GAP))
	_coach.offset_top = y
	_coach.offset_bottom = y


## جایی از تخته که گام توضیحی از آن می‌گوید.
func _focus() -> Rect2:
	match flow.step:
		TutorialFlow.COST:
			var card: Card = _playable_card()
			return (card if card != null else board.hand.get_child(0) as Control).get_global_rect()
		TutorialFlow.FARR:
			return (board.get_node("%FarrOrb") as Control).get_global_rect()
		TutorialFlow.FARMAN:
			return (board.get_node("%FarmanButton") as Control).get_global_rect()
		TutorialFlow.RAJAZ:
			return (board.get_node("%StakeBar") as Control).get_global_rect()
	return (board.get_node("%Locations") as Control).get_global_rect()


## اولین کارتی از دست که با فرّ همین نوبت در سنگر اول جا می‌شود.
func _playable_card() -> Card:
	for c: Card in board.hand._held_cards:
		if session.can_play(int(c.card_info["uid"]), 0):
			return c
	return null


## ذخیره‌ی «آموزش دیده شد». رد کردن به منو برمی‌گردد؛ پایان عادی پنل را کمی نشان می‌دهد و بازی ادامه دارد.
func _finish(skipped: bool) -> void:
	if skipped:
		if _leaving:
			return
		_leaving = true
	elif _done:
		return
	_done = true
	var data: SaveData = SaveStore.load_from(save_path)
	data.tutorial_done = true
	SaveStore.save(data, save_path)
	if skipped:
		ScreenTransition.go(get_tree(), MENU_SCENE)
		return
	_text.text = flow.text()
	_step_label.text = tr("TUTORIAL_DONE")
	ring.stop()
	pointer.stop()
	_next.hide()
	_skip.hide()
	# تایمرِ فرزندِ همین نود: اگر بازیکن پیش از پایان برگردد و صحنه آزاد شود، await روی نود آزادشده نمی‌ماند.
	var timer: Timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = FINAL_TEXT_SECONDS
	timer.timeout.connect(_coach.hide)
	add_child(timer)
	timer.start()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and BackGuard.fresh(self):
		_finish(true)
