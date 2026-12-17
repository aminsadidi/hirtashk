class_name Matchmaking
extends SubScreen
## صفحه‌ی پیدا کردن حریف آنلاین: اتصال، جست‌وجو، خطا با تلاش دوباره و پیشنهاد بازی با ربات بعد از ۲۰ ثانیه.

enum State { CONNECTING, SEARCHING, FOUND, ERROR }

const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const BOT_OFFER_SECONDS: float = 20.0
const ERROR_KEYS: Dictionary = {
	"bad_version": "MM_ERR_VERSION", "server_full": "MM_ERR_FULL", "bad_deck": "MM_ERR_DECK",
}

@onready var _status: Label = %StatusLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _hint: Label = %HintLabel
@onready var _main_button: Button = %MainButton
@onready var _bot_button: Button = %BotButton

## تست‌ها قبل از add_child یک کلاینت با انتقال جعلی می‌دهند.
var client: OnlineClient
var state: State = State.CONNECTING
var searched: float = 0.0


func _ready() -> void:
	_main_button.pressed.connect(_on_main_pressed)
	_bot_button.pressed.connect(_play_bot)
	UiMotion.add_press_bounce(_main_button)
	UiMotion.add_press_bounce(_bot_button)
	if client == null:
		client = OnlineClient.new()
		add_child(client)
	client.welcomed.connect(_on_welcomed)
	client.match_started.connect(_on_match)
	client.connection_failed.connect(_fail.bind("MM_ERR_UNREACHABLE"))
	client.connection_lost.connect(_fail.bind("MM_ERR_LOST"))
	client.error_received.connect(_on_error)
	_connect()


func _process(delta: float) -> void:
	if state != State.SEARCHING:
		return
	searched += delta
	_timer_label.text = tr("MM_WAITED_FMT") % Fa.digits(int(searched))
	var offer: bool = searched >= BOT_OFFER_SECONDS
	_bot_button.visible = offer
	_hint.visible = offer


func _connect() -> void:
	_show(State.CONNECTING, "MM_CONNECTING", "MM_CANCEL")
	searched = 0.0
	client.connect_to_server()


func _on_welcomed() -> void:
	var save: SaveData = SaveStore.load_from(StoryRun.save_path)
	client.send({"t": "queue", "deck": PlayerData.player_deck(), "commander": Unlocks.effective_commander(save), "letter": Unlocks.effective_letter(save)})
	_show(State.SEARCHING, "MM_SEARCHING", "MM_CANCEL")


func _on_match(msg: Dictionary) -> void:
	var session: OnlineSession = OnlineSession.from_start(client, msg)
	if session == null:
		_fail("MM_ERR_GENERIC")
		return
	_show(State.FOUND, "MM_FOUND", "")
	StoryRun.current_khan = -1
	client.reparent(get_tree().root) # با تخته زنده می‌ماند؛ session.close() آزادش می‌کند
	var board: Board = (load(BOARD_SCENE) as PackedScene).instantiate() as Board
	board.session = session
	var tree: SceneTree = get_tree()
	tree.root.add_child(board)
	tree.current_scene = board
	tree.root.remove_child(self)
	await tree.process_frame
	await tree.process_frame
	board.attach(session)
	free()


func _on_error(code: String, _text: String) -> void:
	if state == State.CONNECTING or state == State.SEARCHING:
		_fail(ERROR_KEYS.get(code, "MM_ERR_GENERIC"))


func _fail(key: String) -> void:
	client.disconnect_from_server()
	_show(State.ERROR, key, "MM_RETRY")


func _show(new_state: State, status_key: String, button_key: String) -> void:
	state = new_state
	_status.text = tr(status_key)
	_main_button.visible = not button_key.is_empty()
	_main_button.text = tr(button_key) if not button_key.is_empty() else ""
	_timer_label.visible = new_state == State.SEARCHING
	_bot_button.visible = false
	_hint.visible = false


func _on_main_pressed() -> void:
	if state == State.ERROR:
		_connect()
	else:
		go_back()


## بازی با ربات: همان مسابقه‌ی سریع آفلاین.
func _play_bot() -> void:
	_leave_queue()
	StoryRun.current_khan = -1
	get_tree().change_scene_to_file(BOARD_SCENE)


func _leave_queue() -> void:
	if is_instance_valid(client):
		if state == State.SEARCHING:
			client.send({"t": "cancel_queue"})
		client.disconnect_from_server()


func go_back() -> void:
	_leave_queue()
	super.go_back()
