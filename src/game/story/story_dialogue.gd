class_name StoryDialogue
extends Control
## گفت‌وگوی شخصیت‌ها پیش یا پس از خوان‌های مهم، روی منظره‌ی همان خوان.
## لمس اول متن را کامل می‌کند و لمس بعدی خط بعد را می‌آورد؛ متن‌ها در data/story/dialogues.json است.
## خطی که عضو سوم دارد «قصه» است: گوینده دیده نمی‌شود و همان نقاشی، روشن و بزرگ، صفحه را می‌گیرد.

signal finished

const PATH: String = "res://data/story/dialogues.json"
const ART_DIR: String = "res://assets/art/"
const BEFORE: String = "before"
const AFTER: String = "after"
const HERO: String = "hirtashk"
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const THEME: Theme = preload("res://assets/theme/game_theme.tres")
const GOLD: Color = Color(1.0, 0.86, 0.5)
const CREAM: Color = Color(1.0, 0.97, 0.9)
const INK: Color = Color(0.03, 0.02, 0.08)
const LETTERS_PER_SECOND: float = 38.0
const SIDE_X: Dictionary = {1: 0.7, -1: 0.3} # هیرتاشک راست، دیگران چپ
## لبه‌ی پایین کادر؛ متن بلندتر کادر را رو به بالا بزرگ می‌کند و از صفحه‌ی گوشی کوتاه بیرون نمی‌زند.
const PANEL_BOTTOM: float = 0.906
const PANEL_HEIGHT: float = 330.0
const SCENE_WIDTH: float = 1.14
const SCENE_TOP: float = 24.0 # بیرون از لبه، تا با حرکت دوربین لبه‌ی بالا پیدا نشود
const SCENE_MIN_HEIGHT: float = 0.7 # نقاشی افقی هم دست‌کم تا پشت کادر متن می‌رسد

var index: int = -1
var _lines: Array = []
var _characters: Dictionary = {}
var _sides: Dictionary = {}
var _right: Array = [] # کسانی که در این خوان سمت راست می‌ایستند
var _figures: Dictionary = {} # شناسه → CinemaLayer
var _on_side: Dictionary = {} # سمت → شناسه‌ی حاضر
var _back: CinemaLayer
var _scenes: Dictionary = {} # مسیر نقاشی → CinemaLayer
var _scene: String = "" # نقاشی قصه‌ای که الان دیده می‌شود
var _scene_clock: float = 0.0
var _name_label: Label
var _text: Label
var _panel: PanelContainer
var _hint: Label
var _typing: Tween
var _clock: float = 0.0
var _done: bool = false


static func table() -> Dictionary:
	var parsed: Variant = JSON.parse_string(ContentFiles.read(PATH)) if ContentFiles.exists(PATH) else null
	return parsed if parsed is Dictionary else {}


## خط‌های [شناسه‌ی گوینده، متن] خوان کلِ khan؛ خالی یعنی گفت‌وگو ندارد.
static func lines_for(khan: int, moment: String) -> Array:
	var khans: Dictionary = table().get("khans", {})
	return (khans.get(str(khan), {}) as Dictionary).get(moment, [])


static func current(host: Node) -> StoryDialogue:
	for c: Node in host.get_children():
		if c is StoryDialogue and not (c as StoryDialogue)._done:
			return c as StoryDialogue
	return null


## گفت‌وگو را روی host باز می‌کند؛ null اگر این خوان گفت‌وگویی نداشته باشد.
static func open(host: Control, khan: int, moment: String) -> StoryDialogue:
	var lines: Array = lines_for(khan, moment)
	if lines.is_empty():
		return null
	var d: StoryDialogue = StoryDialogue.new()
	d.layout_direction = Control.LAYOUT_DIRECTION_LTR
	d.theme = THEME
	d.z_index = 50
	d._lines = lines
	d._characters = table()["characters"]
	d._right = ((table()["khans"] as Dictionary)[str(khan)] as Dictionary).get("right", [])
	host.add_child(d)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.size = host.size
	d._build(khan)
	d.next()
	return d


func _build(khan: int) -> void:
	var ink: ColorRect = ColorRect.new()
	ink.color = INK
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art: String = ART_DIR + str((table()["khans"][str(khan)] as Dictionary).get("back", "")) # منظره‌ی بی‌آدم
	if ResourceLoader.exists(art):
		_back = CinemaLayer.make(self, load(art) as Texture2D, 0.2)
		_back.fx("grade", Color(0.42, 0.38, 0.62)) # پس‌زمینه تاریک، تا چهره‌ها جلو بیایند
	for line: Array in _lines:
		if line.size() > 2:
			_hang(str(line[2]))
	for line: Array in _lines:
		if line.size() < 3:
			_seat(line[0])
	_build_panel()
	var skip: Button = Button.new()
	skip.text = "PROLOGUE_SKIP"
	skip.theme_type_variation = &"GhostButton"
	skip.add_theme_font_size_override("font_size", 28)
	skip.name = "SkipButton"
	add_child(skip)
	skip.position = Vector2(24, 62)
	skip.size = Vector2(150, 60)
	skip.pressed.connect(finish)
	UiMotion.add_press_bounce(skip)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


## هر شخصیت یک سمت می‌گیرد: هیرتاشک همیشه راست؛ بی او، دو نفر روبه‌روی هم. «right» خوان، حریفِ گفت‌وگو را هم راست می‌نشاند.
func _seat(id: String) -> void:
	if _figures.has(id):
		return
	var with_hero: bool = _lines.any(func(l: Array) -> bool: return l[0] == HERO)
	var side: int = -1
	if id == HERO or id in _right or (not with_hero and _figures.size() % 2 == 1):
		side = 1
	var info: Dictionary = _characters[id]
	var l: CinemaLayer = CinemaLayer.make(self, load(ART_DIR + str(info["art"])) as Texture2D, 0.6, Vector2(SIDE_X[side], 0.45), 1.12)
	l.fx("fade_bottom", 1.0)
	l.fx("sway", 0.006)
	l.fx("grey", 1.0 if info.get("grey", false) else 0.0)
	l.modulate.a = 0.0
	_figures[id] = l
	_sides[id] = side


## نقاشی یک خطِ قصه را می‌آویزد (پنهان، تا نوبتش برسد).
func _hang(art: String) -> void:
	if _scenes.has(art) or not ResourceLoader.exists(ART_DIR + art):
		return
	var tex: Texture2D = load(ART_DIR + art) as Texture2D
	var aspect: float = float(tex.get_width()) / tex.get_height()
	var width: float = maxf(SCENE_WIDTH, SCENE_MIN_HEIGHT * size.y * aspect / size.x)
	var l: CinemaLayer = CinemaLayer.make(self, tex, 0.4, Vector2(0.5, 0.5), width)
	l.at.y = (l.size.y * 0.5 - SCENE_TOP) / size.y
	l.fx("fade_bottom", 1.0)
	l.modulate.a = 0.0
	l.visible = false
	_scenes[art] = l


## نقاشی قصه را عوض می‌کند؛ "" یعنی گفت‌وگوی چهره‌ها.
func _show_scene(art: String) -> void:
	if art == _scene:
		return
	_scene = art
	_scene_clock = 0.0
	for key: String in _scenes:
		var l: CinemaLayer = _scenes[key]
		var on: bool = key == art
		if on:
			l.visible = true
		elif not l.visible:
			continue
		var t: Tween = l.create_tween()
		t.tween_property(l, "modulate:a", 1.0 if on else 0.0, 0.5)
		if not on:
			t.tween_callback(func() -> void: l.visible = _scene == key)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	add_child(_panel)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = PANEL_BOTTOM
	_panel.anchor_bottom = PANEL_BOTTOM
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 28.0
	_panel.offset_right = -28.0
	_panel.custom_minimum_size.y = PANEL_HEIGHT
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)
	_name_label = label(46, GOLD)
	column.add_child(_name_label)
	_text = label(40, Color(1.0, 0.97, 0.9))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING # حروف فارسی هنگام تایپ از هم جدا نشوند
	column.add_child(_text)
	_hint = label(26, Color(0.62, 0.85, 0.95))
	_hint.text = "DIALOGUE_TAP"
	column.add_child(_hint)


static func label(font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	return l


## خط بعد؛ اگر متن هنوز در حال نوشته شدن است، اول کاملش می‌کند.
func next() -> void:
	if _done:
		return
	if _typing != null and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		_hint.modulate.a = 1.0
		return
	index += 1
	if index >= _lines.size():
		finish()
		return
	var id: String = _lines[index][0]
	_name_label.text = str(_characters[id]["name_fa"])
	_text.text = str(_lines[index][1])
	_text.visible_ratio = 0.0
	_hint.modulate.a = 0.0
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, _text.text.length() / LETTERS_PER_SECOND)
	_typing.tween_property(_hint, "modulate:a", 1.0, 0.2)
	var tale: String = str(_lines[index][2]) if (_lines[index] as Array).size() > 2 else ""
	_show_scene(tale)
	if not tale.is_empty():
		for other: String in _figures:
			(_figures[other] as CinemaLayer).create_tween().tween_property(_figures[other], "modulate:a", 0.0, 0.3)
		_on_side.clear()
		return
	_on_side[_sides[id]] = id
	# جلوترین چهره گوینده است
	move_child(_figures[id], _panel.get_index() - 1)
	for other: String in _figures:
		_pose(other, id)


## گوینده روشن و نزدیک، شنونده تیره و کمی عقب؛ کسی که جایش را داده محو می‌شود.
func _pose(id: String, speaker: String) -> void:
	var l: CinemaLayer = _figures[id]
	var speaking: bool = id == speaker
	var here: bool = _on_side.get(_sides[id]) == id
	var t: Tween = l.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if here and l.modulate.a < 0.05:
		l.at.x = SIDE_X[_sides[id]] + 0.25 * _sides[id] # از کنار صفحه وارد می‌شود
	t.tween_property(l, "modulate:a", 1.0 if here else 0.0, 0.3)
	t.tween_property(l, "at:x", SIDE_X[_sides[id]] + (0.0 if speaking else 0.06 * _sides[id]), 0.45)
	t.tween_property(l, "zoom", 1.0 if speaking else 0.88, 0.45)
	var from: Color = l.mat.get_shader_parameter("grade") if l.mat.get_shader_parameter("grade") != null else Color.WHITE
	t.tween_method(func(c: Color) -> void: l.fx("grade", c), from, Color.WHITE if speaking else Color(0.4, 0.38, 0.56), 0.35)


func _process(delta: float) -> void:
	_clock += delta
	var camera: Vector2 = Vector2.ZERO if SettingsStore.light() else Vector2(sin(_clock * 0.4) * 0.012, cos(_clock * 0.31) * 0.006)
	if _back != null:
		_back.frame(size, camera, 1.0 + minf(_clock * 0.004, 0.08), _clock)
	_scene_clock += delta
	for key: String in _scenes:
		var l: CinemaLayer = _scenes[key]
		if l.visible: # دوربین آرام جلو می‌رود
			l.frame(size, camera, 1.0 + (minf(_scene_clock * 0.012, 0.16) if key == _scene else 0.16), _clock)
	for id: String in _figures:
		(_figures[id] as CinemaLayer).frame(size, camera, 1.0, _clock)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		next()


## پایان یا رد کردن؛ یک بار.
func finish() -> void:
	if _done:
		return
	_done = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
	var t: Tween = create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
