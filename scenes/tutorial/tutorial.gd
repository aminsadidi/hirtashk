extends Control
## «آموزش» (خوان ۰): تخته‌ی واقعی با دسته‌ی ثابت، حریف منفعل و پنل مربی که با کنش‌های واقعی جلو می‌رود.

const BOARD_SCENE: PackedScene = preload("res://scenes/board/board.tscn")
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const SEED: int = 4
const COMMANDERS: Array[String] = ["hirtashk", "hirtashk"]
const FINAL_TEXT_SECONDS: float = 3.0

## مسیر ذخیره (تست‌ها عوض می‌کنند).
var save_path: String = StoryRun.save_path
var flow: TutorialFlow = TutorialFlow.new()
var board: Board
var session: MatchSession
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
	add_child(board)
	move_child(board, 0)
	board.match_finished.connect(func(_w: int) -> void: _coach.hide())
	_next.pressed.connect(_on_next)
	_skip.pressed.connect(_finish.bind(true))
	for b: Button in [_next, _skip]:
		UiMotion.add_press_bounce(b)
	_refresh()
	# با await روی process_frame نه: اگر صحنه پیش از این دو فریم آزاد شود، await روی نود آزادشده خطا می‌دهد.
	get_tree().process_frame.connect(_attach_first_frame, CONNECT_ONE_SHOT)


func _attach_first_frame() -> void:
	get_tree().process_frame.connect(_attach_board, CONNECT_ONE_SHOT)


func _attach_board() -> void:
	board.attach(session)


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
	UiMotion.play_intro([_text])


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
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	_text.text = flow.text()
	_step_label.text = tr("TUTORIAL_DONE")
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
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_finish(true)
