class_name Prologue
extends Control
## مقدمه‌ی داستان: هفت نما و بیست‌ویک خط کوتاه. هیچ‌چیز خودش عوض نمی‌شود؛ هر خط می‌ماند تا بازیکن لمس کند.
## بار اول به آموزش می‌رود؛ اگر بازیکن آن را از نقشه‌ی داستان باز کرده باشد به همان‌جا برمی‌گردد.

const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const TRACK: String = "prologue"
## وقتی بازیکن روی خطی می‌ماند و موسیقیِ آن نما تمام می‌شود، این آهنگ آرام زیرش می‌آید.
const BED: String = "menu"
const BED_DB: float = -13.0
const FADE_SECONDS: float = 0.9
const LETTERS_PER_SECOND: float = 34.0
const TITLE_AT: float = 0.35
const BUTTON_AT: float = 1.2
## اوج هر نما برای لرزش گوشی (ثانیه).
const HITS: Array[float] = [6.5, 8.5, 10.5, 14.0, 27.5, 33.5, 38.35]
## هر خط: [نما، گوینده (خالی = راوی)، ثانیه‌ای از نما که با لمس به آن می‌پریم (۱- = پرش لازم نیست)، ثانیه‌ای که نما آنجا منتظر می‌ماند].
## متن خط iام PROLOGUE_{i+1} است.
const LINES: Array[Array] = [
	[PrologueStage.Shot.BOOK, "", -1.0, 2.4],
	[PrologueStage.Shot.BOOK, "", -1.0, 4.4],
	[PrologueStage.Shot.BOOK, "", -1.0, 6.1],
	[PrologueStage.Shot.HEROES, "", 0.0, 1.95],
	[PrologueStage.Shot.HEROES, "", 2.0, 3.95],
	[PrologueStage.Shot.HEROES, "", 4.0, 5.9],
	[PrologueStage.Shot.THIEF, "", -1.0, 2.35],
	[PrologueStage.Shot.THIEF, "thief", -1.0, 4.2],
	[PrologueStage.Shot.THIEF, "thief", -1.0, 5.8],
	[PrologueStage.Shot.THIEF, "", -1.0, 6.9],
	[PrologueStage.Shot.FORGOTTEN, "rostam", -1.0, 1.6],
	[PrologueStage.Shot.FORGOTTEN, "", -1.0, 3.6],
	[PrologueStage.Shot.FORGOTTEN, "", -1.0, 5.2],
	[PrologueStage.Shot.SIMORGH, "", -1.0, 1.6],
	[PrologueStage.Shot.SIMORGH, "simorgh", -1.0, 2.4],
	[PrologueStage.Shot.SIMORGH, "simorgh", 2.4, 5.8],
	[PrologueStage.Shot.BORN, "", -1.0, 2.2],
	[PrologueStage.Shot.BORN, "", -1.0, 3.6],
	[PrologueStage.Shot.BORN, "hirtashk", -1.0, 4.8],
	[PrologueStage.Shot.BORN, "", -1.0, 6.1],
	[PrologueStage.Shot.TITLE, "", -1.0, 1000.0],
]

var save_path: String = StoryRun.save_path
## ثانیه‌ی داستان (می‌ایستد تا لمس شود) و ساعت جنبش‌های محیطی (هیچ‌وقت نمی‌ایستد).
var time: float = 0.0
var stage: PrologueStage
var line: int = -1
var _clock: float = 0.0
var _characters: Dictionary = {}
var _leaving: bool = false
var _player: AudioStreamPlayer
var _bed: AudioStreamPlayer
var _calm: float = 0.0
var _next_hit: int = 0
var _typing: Tween

@onready var _panel: PanelContainer = %Panel
@onready var _name: Label = %SpeakerName
@onready var _caption: Label = %Caption
@onready var _hint: Label = %Hint
@onready var _title: TextureRect = %GameTitle
@onready var _start: Button = %StartButton
@onready var _skip: Button = %SkipButton
@onready var _bars: Control = %Bars


func _ready() -> void:
	_characters = StoryDialogue.table().get("characters", {})
	stage = PrologueStage.new()
	stage.light = SettingsStore.light()
	add_child(stage)
	move_child(stage, 0)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.size = size
	_caption.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING # حروف فارسی هنگام تایپ از هم جدا نشوند
	_bars.draw.connect(_draw_bars)
	_skip.pressed.connect(leave)
	_start.pressed.connect(leave)
	for b: Button in [_skip, _start]:
		UiMotion.add_press_bounce(b)
	_player = _track(TRACK, 0.0)
	_bed = _track(BED, Music.SILENT_DB)
	_go_to(0)


func _track(id: String, db: float) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = Music.BUS if AudioServer.get_bus_index(Music.BUS) >= 0 else &"Master"
	p.stream = load(Music.path_for(id)) as AudioStream
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func _process(delta: float) -> void:
	if _leaving:
		return
	_clock += delta
	_show(minf(time + delta, hold_time()))
	_mix(delta)


## لحظه‌ای که خط کنونی آنجا منتظر لمس می‌ماند.
func hold_time() -> float:
	return PrologueStage.STARTS[LINES[line][0]] + float(LINES[line][3])


## موسیقی نما تا پایان بخش خودش می‌زند؛ اگر بازیکن هنوز می‌خواند، آرام به آهنگ زمینه می‌رود.
func _mix(delta: float) -> void:
	var shot: int = LINES[line][0]
	var section_end: float = PrologueStage.STARTS[shot + 1] if shot + 1 < PrologueStage.STARTS.size() else PrologueStage.ENDS
	var over: bool = not _player.playing or _player.get_playback_position() > section_end - FADE_SECONDS
	_calm = move_toward(_calm, 1.0 if over else 0.0, delta / FADE_SECONDS)
	_player.volume_db = linear_to_db(maxf(1.0 - _calm, 0.001))
	_bed.volume_db = BED_DB + linear_to_db(maxf(_calm, 0.001))


## خط i را می‌آورد و اگر لازم باشد صحنه و موسیقی را به جای خودش می‌برد.
func _go_to(i: int) -> void:
	var before: int = LINES[line][0] if line >= 0 else -1
	line = i
	var shot: int = LINES[i][0]
	var from: float = PrologueStage.STARTS[shot]
	if shot != before:
		time = from
	elif float(LINES[i][2]) >= 0.0:
		time = maxf(time, from + float(LINES[i][2]))
	if shot != before or _player.get_playback_position() < time - 0.3:
		if not _player.playing:
			_player.play()
		_player.seek(time)
		_calm = 0.0
	var who: String = LINES[i][1]
	_name.visible = who != ""
	if who != "":
		_name.text = str(_characters[who]["name_fa"])
	_caption.text = tr("PROLOGUE_%d" % (i + 1))
	_caption.visible_ratio = 0.0
	var last: bool = shot == PrologueStage.Shot.TITLE
	_hint.visible = not last
	_hint.modulate.a = 0.0
	_panel.anchor_top = 0.89 if last else 0.965 # در نمای آخر جای دکمه‌ی «آغاز سفر» زیرش است
	_panel.anchor_bottom = _panel.anchor_top
	if _typing != null:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_caption, "visible_ratio", 1.0, _caption.text.length() / LETTERS_PER_SECOND)
	_typing.tween_property(_hint, "modulate:a", 1.0, 0.25)
	_show(time)


## صحنه و دکمه‌ها را به لحظه‌ی to می‌برد.
func _show(to: float) -> void:
	time = to
	stage.show_at(time, _clock)
	var last: bool = stage.shot == PrologueStage.Shot.TITLE
	var t: float = time - PrologueStage.STARTS[stage.shot]
	_title.visible = last
	_start.visible = last and t > BUTTON_AT
	_skip.visible = not last
	if last:
		var pop: float = 1.0 - pow(1.0 - clampf((t - TITLE_AT + 0.2) / 0.35, 0.0, 1.0), 3.0)
		_title.pivot_offset = _title.size * 0.5
		_title.scale = Vector2.ONE * lerpf(2.2, 1.0, pop) * (1.0 + sin(_clock * 1.7) * 0.008)
		_title.modulate.a = pop
		_start.modulate.a = clampf((t - BUTTON_AT) / 0.4, 0.0, 1.0)
	while _next_hit < HITS.size() and time >= HITS[_next_hit]:
		if time - HITS[_next_hit] < 0.2:
			Haptics.buzz(35)
		_next_hit += 1
	_bars.queue_redraw()


## لمس: اول متن نیمه‌کاره کامل می‌شود، لمس بعدی خط بعد را می‌آورد. خط آخر دکمه‌ی «آغاز سفر» دارد.
func advance() -> void:
	if _leaving:
		return
	if _typing != null and _typing.is_running() and _caption.visible_ratio < 1.0:
		_typing.kill()
		_caption.visible_ratio = 1.0
		_hint.modulate.a = 1.0
		return
	if line + 1 < LINES.size():
		Sfx.play("select")
		_go_to(line + 1)


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	for p: AudioStreamPlayer in [_player, _bed]:
		create_tween().tween_property(p, "volume_db", Music.SILENT_DB, 0.5)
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
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED] and _bed != null:
		for p: AudioStreamPlayer in [_player, _bed]:
			p.stream_paused = what == NOTIFICATION_APPLICATION_PAUSED


## یک خانه برای هر خط، از راست به چپ: بازیکن می‌بیند چقدر مانده.
func _draw_bars() -> void:
	var n: int = LINES.size() - 1
	if line >= n:
		return
	var gap: float = 6.0
	var w: float = (_bars.size.x - gap * (n - 1)) / n
	for i: int in n:
		var x: float = _bars.size.x - (i + 1) * w - i * gap
		_bars.draw_rect(Rect2(x, 0, w, 5), PrologueStage.GOLD if i <= line else Color(1, 1, 1, 0.28))
