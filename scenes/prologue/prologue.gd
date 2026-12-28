class_name Prologue
extends Control
## مقدمه‌ی داستان: همان داستان فیلم معرفی: دیوِ فراموشی خاطره‌ها را گرفت، رستم کودک را به سیمرغ سپرد، و آن کودک خودِ بازیکن است؛ دوازده نما. هیچ‌چیز خودش عوض نمی‌شود؛ هر خط می‌ماند تا بازیکن لمس کند.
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
const HITS: Array[float] = [11.5, 40.0, 42.0, 44.0, 58.0, 64.1, 102.0, 105.2, 116.35]
const ACCOUNT_SCENE: String = "res://scenes/menu/account_screen.tscn"
const ACCOUNT_LINES: int = 3
## هر خط: [نما، گوینده (خالی = راوی)، ثانیه‌ی آغاز و ثانیه‌ی آرام گرفتن در آن نما، آغاز و پایان موسیقی (۱- = ادامه‌ی همان)].
## هر لمس باید تصویر را عوض کند؛ حرکت هر خط هم‌اندازه‌ی خواندنش است و نرم می‌ایستد، پس مکث شبیه گیر کردن بازی نیست.
## متن خط iام PROLOGUE_{i+1} است.
const LINES: Array[Array] = [
	[PrologueStage.Shot.SORROW, "simorgh", 0.0, 4.4, 0.0, 6.4],
	[PrologueStage.Shot.SORROW, "simorgh", 4.6, 9.2, -1.0, 6.4],
	[PrologueStage.Shot.THIEF, "simorgh", 0.0, 4.0, 12.5, 19.4],
	[PrologueStage.Shot.THIEF, "thief", 4.0, 5.5, -1.0, 19.4],
	[PrologueStage.Shot.THIEF, "simorgh", 5.6, 9.6, -1.0, 19.4],
	[PrologueStage.Shot.GREY, "simorgh", 0.0, 4.4, 19.5, 24.9],
	[PrologueStage.Shot.GREY, "simorgh", 5.0, 9.6, -1.0, 24.9],
	[PrologueStage.Shot.HEROES, "simorgh", 0.0, 1.95, 6.5, 8.45],
	[PrologueStage.Shot.HEROES, "simorgh", 2.0, 3.95, 8.5, 10.45],
	[PrologueStage.Shot.HEROES, "simorgh", 4.0, 5.95, 10.5, 12.4],
	[PrologueStage.Shot.FORGOTTEN, "simorgh", 0.0, 6.0, 19.5, 24.9],
	[PrologueStage.Shot.FEATHER, "simorgh", 0.0, 3.8, 25.0, 27.4],
	[PrologueStage.Shot.FEATHER, "simorgh", 4.0, 8.6, 27.5, 31.4],
	[PrologueStage.Shot.SIMORGH, "simorgh", 0.0, 4.5, 4.0, 6.4],
	[PrologueStage.Shot.ENTRUST, "rostam", 0.0, 5.4, 19.5, 24.9],
	[PrologueStage.Shot.ENTRUST, "rostam", 6.0, 11.0, -1.0, 24.9],
	[PrologueStage.Shot.CAVE, "simorgh", 0.0, 3.5, 0.0, 6.4],
	[PrologueStage.Shot.CAVE, "simorgh", 3.6, 9.0, -1.0, 6.4],
	[PrologueStage.Shot.TAKEN, "simorgh", 0.0, 6.0, 14.0, 19.4],
	[PrologueStage.Shot.BORN, "simorgh", 0.0, 5.0, 31.5, 37.9],
	[PrologueStage.Shot.BORN, "simorgh", 5.05, 5.15, -1.0, 37.9],
	[PrologueStage.Shot.BORN, "hirtashk", 5.2, 6.8, -1.0, 37.9],
	[PrologueStage.Shot.BORN, "simorgh", 7.0, 11.0, -1.0, 37.9],
	[PrologueStage.Shot.TITLE, "simorgh", 0.0, 1000.0, 38.0, 48.0],
]
## حرکت در این چند ثانیه‌ی آخر نرم کند می‌شود تا بایستد.
const EASE_SECONDS: float = 0.9
## کسی که زودتر لمس کند باقی‌مانده‌ی حرکت را تند می‌بیند، نه بریده.
const HURRY: float = 5.0

var save_path: String = StoryRun.save_path
var settings_path: String = SettingsStore.DEFAULT_PATH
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
## «حساب دارم»: کسی که بازی را دوباره نصب کرده همان اول واردش می‌شود. فقط روی خط‌های اول.
var _have_account: Button
var _art: Dictionary = {}

@onready var _panel: PanelContainer = %Panel
@onready var _name: Label = %SpeakerName
@onready var _caption: Label = %Caption
@onready var _hint: Label = %Hint
@onready var _title: TextureRect = %GameTitle
@onready var _start: Button = %StartButton
@onready var _skip: Button = %SkipButton
@onready var _bars: Control = %Bars


func _ready() -> void:
	_warm()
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
	_add_account_button()
	for b: Button in [_skip, _start, _have_account]:
		UiMotion.add_press_bounce(b)
	_player = _track(TRACK, 0.0)
	_bed = _track(BED, Music.SILENT_DB)
	_go_to(0)


## نقاشی‌های نماهای بعد را روی نخ دیگر بار می‌کند و تا پایان مقدمه نگه می‌دارد.
func _warm() -> void:
	for path: String in PrologueStage.art_paths():
		ResourceLoader.load_threaded_request(path)
		_art[path] = null


func _collect_art() -> void:
	for path: String in _art:
		if _art[path] == null and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_art[path] = ResourceLoader.load_threaded_get(path)
			return # هر فریم یکی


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
	_collect_art()
	_show(next_time(delta))
	_hint.self_modulate.a = 0.65 + 0.35 * sin(_clock * 3.2)
	_mix(delta)


## زمان بعدی صحنه: تا آغاز این خط تند، بعد با سرعت خودش، و پیش از ایستادن نرم.
func next_time(delta: float) -> float:
	var begin: float = PrologueStage.STARTS[LINES[line][0]] + float(LINES[line][2])
	if time < begin:
		return minf(time + delta * HURRY, begin)
	return minf(time + delta * clampf((hold_time() - time) / EASE_SECONDS, 0.0, 1.0), hold_time())


## لحظه‌ای که خط کنونی آنجا منتظر لمس می‌ماند.
func hold_time() -> float:
	return PrologueStage.STARTS[LINES[line][0]] + float(LINES[line][3])


## موسیقی نما تا پایان بخش خودش می‌زند؛ اگر بازیکن هنوز می‌خواند، آرام به آهنگ زمینه می‌رود.
func _mix(delta: float) -> void:
	var over: bool = not _player.playing or _player.get_playback_position() > float(LINES[line][5]) - FADE_SECONDS * 0.5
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
	elif shot == PrologueStage.Shot.HEROES:
		time = from + float(LINES[i][2]) # هر پهلوان با ضربه‌ی خودش می‌آید
	if float(LINES[i][4]) >= 0.0:
		if not _player.playing:
			_player.play()
		_player.seek(float(LINES[i][4]))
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
	if line >= ACCOUNT_LINES:
		_have_account.visible = false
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


func _add_account_button() -> void:
	_have_account = Button.new()
	_have_account.name = "HaveAccountButton"
	_have_account.text = "PROLOGUE_HAVE_ACCOUNT"
	_have_account.theme_type_variation = &"GhostButton"
	_have_account.add_theme_font_size_override("font_size", 28)
	add_child(_have_account)
	_have_account.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_have_account.offset_left = -244.0
	_have_account.offset_right = -24.0
	_have_account.offset_top = 62.0
	_have_account.offset_bottom = 122.0
	_have_account.visible = not SaveStore.load_from(save_path).tutorial_done
	_have_account.pressed.connect(_open_account)


## اگر بدون ورود برگردد، مقدمه دوباره از اول می‌آید؛ با ورود، پیشرفتش می‌گوید آموزش را دیده است.
func _open_account() -> void:
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	settings.tutorial_offered = false
	settings.save_to(settings_path)
	leave(ACCOUNT_SCENE)


func leave(to: String = "") -> void:
	if _leaving:
		return
	_leaving = true
	for p: AudioStreamPlayer in [_player, _bed]:
		create_tween().tween_property(p, "volume_db", Music.SILENT_DB, 0.5)
	ScreenTransition.go(get_tree(), to if not to.is_empty() else next_scene())


func next_scene() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and BackGuard.fresh(self):
		leave()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED] and _bed != null:
		for p: AudioStreamPlayer in [_player, _bed]:
			p.stream_paused = what == NOTIFICATION_APPLICATION_PAUSED


## یک خانه برای هر نما، از راست به چپ؛ خانه‌ی این نما خط به خط پر می‌شود.
func _draw_bars() -> void:
	var n: int = PrologueStage.Shot.TITLE
	var shot: int = LINES[line][0]
	if shot >= n:
		return
	var first: int = line
	while first > 0 and LINES[first - 1][0] == shot:
		first -= 1
	var count: int = LINES.filter(func(l: Array) -> bool: return l[0] == shot).size()
	var gap: float = 8.0
	var w: float = (_bars.size.x - gap * (n - 1)) / n
	for i: int in n:
		var full: float = 1.0 if i < shot else (float(line - first + 1) / count if i == shot else 0.0)
		var right: float = _bars.size.x - i * (w + gap)
		_bars.draw_rect(Rect2(right - w, 0, w, 5), Color(1, 1, 1, 0.28))
		_bars.draw_rect(Rect2(right - w * full, 0, w * full, 5), PrologueStage.GOLD)
