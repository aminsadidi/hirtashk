class_name Prologue
extends Control
## مقدمه‌ی داستان: هفت نما با موسیقی هم‌زمان. لمس = نمای بعد، «رد کردن» = پایان.
## بار اول به آموزش می‌رود؛ اگر بازیکن آن را از نقشه‌ی داستان باز کرده باشد به همان‌جا برمی‌گردد.

const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const TRACK: String = "prologue"
const CAPTION_DELAY: float = 0.35
## اوج هر نما برای لرزش گوشی (ثانیه).
const HITS: Array[float] = [6.5, 8.5, 10.5, 14.0, 27.5, 33.5, 38.35]
const TITLE_AT: float = 0.35
const BUTTON_AT: float = 1.8

var save_path: String = StoryRun.save_path
var time: float = 0.0
var stage: PrologueStage
var _shot: int = -1
var _leaving: bool = false
var _player: AudioStreamPlayer
var _next_hit: int = 0

@onready var _caption: Label = %Caption
@onready var _title: Label = %GameTitle
@onready var _start: Button = %StartButton
@onready var _skip: Button = %SkipButton
@onready var _bars: Control = %Bars


func _ready() -> void:
	stage = PrologueStage.new()
	stage.light = SettingsStore.light()
	add_child(stage)
	move_child(stage, 0)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.size = size
	_bars.draw.connect(_draw_bars)
	_skip.pressed.connect(leave)
	_start.pressed.connect(leave)
	for b: Button in [_skip, _start]:
		UiMotion.add_press_bounce(b)
	_player = AudioStreamPlayer.new()
	_player.bus = Music.BUS if AudioServer.get_bus_index(Music.BUS) >= 0 else &"Master"
	_player.stream = load(Music.path_for(TRACK)) as AudioStream
	add_child(_player)
	_player.play()
	_show(0.0)


func _process(delta: float) -> void:
	if _leaving:
		return
	_show(time + delta)
	# ساعت صحنه از موسیقی عقب یا جلو نیفتد (گوشی کند، فریم‌های بلند)
	if _player.playing and time < PrologueStage.ENDS - 2.0:
		var heard: float = _player.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(heard - time) > 0.12:
			_player.seek(time)


## صحنه، متن و دکمه‌ها را به لحظه‌ی to می‌برد.
func _show(to: float) -> void:
	time = to
	stage.show_at(time)
	var shot: int = stage.shot
	var t: float = time - PrologueStage.STARTS[shot]
	if shot != _shot:
		_shot = shot
		_caption.text = tr("PROLOGUE_%d" % (shot + 1))
		_caption.pivot_offset = _caption.size * 0.5
	var last: bool = shot == PrologueStage.Shot.TITLE
	var k: float = smoothstep(0.0, 1.0, (t - CAPTION_DELAY - (0.9 if last else 0.0)) / 0.5)
	var length: float = PrologueStage.STARTS[shot + 1] - PrologueStage.STARTS[shot] if not last else 1000.0
	_caption.modulate.a = k * (1.0 - smoothstep(length - 0.35, length - 0.05, t))
	_title.visible = last
	_start.visible = last and t > BUTTON_AT
	_skip.visible = not last
	if last:
		var pop: float = 1.0 - pow(1.0 - clampf((t - TITLE_AT + 0.2) / 0.35, 0.0, 1.0), 3.0)
		_title.pivot_offset = _title.size * 0.5
		_title.scale = Vector2.ONE * lerpf(2.2, 1.0, pop)
		_title.modulate.a = pop
		_start.modulate.a = clampf((t - BUTTON_AT) / 0.4, 0.0, 1.0)
	while _next_hit < HITS.size() and time >= HITS[_next_hit]:
		if time - HITS[_next_hit] < 0.2:
			Haptics.buzz(35)
		_next_hit += 1
	_bars.queue_redraw()


## نمای بعد؛ در نمای آخر کاری نمی‌کند (دکمه‌ی «آغاز سفر» هست).
func advance() -> void:
	if _leaving or stage.shot >= PrologueStage.Shot.TITLE:
		return
	_show(PrologueStage.STARTS[stage.shot + 1])
	if _player.playing:
		_player.seek(time)


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	create_tween().tween_property(_player, "volume_db", Music.SILENT_DB, 0.5)
	ScreenTransition.go(get_tree(), next_scene())


func next_scene() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		leave()
	elif what == NOTIFICATION_APPLICATION_PAUSED and _player != null:
		_player.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED and _player != null:
		_player.stream_paused = false


## نوار پیشرفت نماها از راست به چپ، مثل داستان‌های شبکه‌های اجتماعی.
func _draw_bars() -> void:
	var n: int = PrologueStage.STARTS.size() - 1
	if _shot >= n:
		return
	var gap: float = 8.0
	var w: float = (_bars.size.x - gap * (n - 1)) / n
	for i: int in n:
		var x: float = _bars.size.x - (i + 1) * w - i * gap
		var fill: float = clampf((time - PrologueStage.STARTS[i]) / (PrologueStage.STARTS[i + 1] - PrologueStage.STARTS[i]), 0.0, 1.0)
		_bars.draw_rect(Rect2(x, 0, w, 5), Color(1, 1, 1, 0.28))
		if fill > 0.0:
			_bars.draw_rect(Rect2(x + w * (1.0 - fill), 0, w * fill, 5), PrologueStage.GOLD)
