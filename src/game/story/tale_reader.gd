class_name TaleReader
extends Control
## خواندن یک شب از قصه: نقاشی تمام‌صفحه با دوربین آرام، متن صفحه‌به‌صفحه و بیت‌های خود شاهنامه.
## لمس اول متن را کامل می‌کند و لمس بعدی صفحه‌ی بعد را می‌آورد. شب در اوج تمام می‌شود و کارت «شب بعد» می‌آید.

signal finished(completed: bool)
signal next_wanted

const ART_DIR: String = "res://assets/art/"
const INK: Color = Color(0.03, 0.02, 0.08)
const GOLD: Color = Color(1.0, 0.86, 0.5)
const CREAM: Color = Color(1.0, 0.97, 0.9)
const TEAL: Color = Color(0.62, 0.85, 0.95)
const LETTERS_PER_SECOND: float = 42.0
const PANEL_BOTTOM: float = 0.955
const PANEL_HEIGHT: float = 330.0
const TEXT_SIZE: int = 40
const TOP: float = 66.0
const SCENE_WIDTH: float = 1.14
const SCENE_TOP: float = 20.0 # بیرون از لبه، تا با حرکت دوربین لبه‌ی بالا پیدا نشود

var index: int = 0
var page: int = -1
## شب بعد همین حالا باز است؟ و متنی که می‌گوید چطور باز می‌شود.
var next_open: bool = false
var next_hint: String = ""
var _info: Dictionary = {}
var _after: Dictionary = {}
## پیشوند نوشته‌ها: شب‌های قصه «TALES»، بخش‌های داستان قهرمان «PART».
var _words: String = "TALES"
var _alone: bool = false
var _pages: Array = []
var _stage: Control
var _backs: Array[CinemaLayer] = []
var _figure: CinemaLayer
var _back_path: String = ""
var _who: String = ""
var _panel: PanelContainer
var _column: VBoxContainer
var _name: Label
var _text: Label
var _hint: Label
var _bars: Control
var _typing: Tween
var _clock: float = 0.0
var _shot_clock: float = 0.0
var _done: bool = false


static func open(host: Control, night: int, can_go_on: bool, hint: String) -> TaleReader:
	var r: TaleReader = TaleReader.new()
	r.name = "TaleReader"
	r.index = night
	r.next_open = can_go_on
	r.next_hint = hint
	r._info = TaleBook.at(night)
	r._after = TaleBook.at(night + 1)
	r._start(host)
	return r


## بخش part از داستان قهرمان مناسبت؛ همان خواندن، با عنوان و پایان خودش.
static func open_chapter(host: Control, title: String, chapters: Array, part: int, can_go_on: bool, hint: String) -> TaleReader:
	var r: TaleReader = TaleReader.new()
	r.name = "TaleReader"
	r.index = part
	r.next_open = can_go_on
	r.next_hint = hint
	r._words = "PART"
	r._info = {"tale": {"title": title}, "tale_index": 0, "number": part + 1, "night": chapters[part]}
	if part + 1 < chapters.size():
		r._after = {"tale": {"title": title}, "tale_index": 0, "night": chapters[part + 1]}
	r._start(host)
	return r


## یک قصه‌ی تک، بیرون از دنباله (رمز شاهد)؛ پایانش hint را نشان می‌دهد.
static func open_alone(host: Control, night: Dictionary, number: int, hint: String, words: String) -> TaleReader:
	var r: TaleReader = TaleReader.new()
	r.name = "TaleReader"
	r.next_hint = hint
	r._words = words
	r._alone = true
	r._info = {"tale": {"title": night["title"]}, "tale_index": 0, "number": number, "night": night}
	r._start(host)
	return r


func _start(host: Control) -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	theme = StoryDialogue.THEME
	z_index = 50
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = host.size
	_build()
	advance()


func _build() -> void:
	_pages = _info["night"]["pages"]
	var ink: ColorRect = ColorRect.new()
	ink.color = INK
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.size = size
	_build_shade()
	_build_header()
	_build_panel()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


## تاریکی نرم بالا و پایین، تا نوشته روی هر نقاشی خوانا بماند.
func _build_shade() -> void:
	var g: GradientTexture2D = GradientTexture2D.new()
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 256
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.16, 0.6, 1.0])
	g.gradient.colors = PackedColorArray([Color(INK, 0.85), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.95)])
	var shade: TextureRect = TextureRect.new()
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_header() -> void:
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_bars.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bars.offset_left = 24
	_bars.offset_right = -24
	_bars.offset_top = 40
	_bars.offset_bottom = 46
	var title: Label = StoryDialogue.label(34, GOLD)
	title.name = "NightTitle"
	title.text = tr(_words + "_NIGHT_TITLE_FMT") % [Fa.digits(_info["number"]), _info["night"]["title"]]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = 190
	title.offset_right = -28
	title.offset_top = TOP
	title.offset_bottom = TOP + 60
	var close: Button = Button.new()
	close.name = "CloseButton"
	close.text = "COMMON_CLOSE"
	close.theme_type_variation = &"GhostButton"
	close.add_theme_font_size_override("font_size", 28)
	add_child(close)
	close.position = Vector2(24, TOP)
	close.size = Vector2(150, 60)
	close.pressed.connect(finish.bind(false))
	UiMotion.add_press_bounce(close)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.anchor_right = 1.0
	_panel.anchor_top = PANEL_BOTTOM
	_panel.anchor_bottom = PANEL_BOTTOM
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 28.0
	_panel.offset_right = -28.0
	_panel.custom_minimum_size.y = PANEL_HEIGHT
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 6)
	_panel.add_child(_column)
	_name = StoryDialogue.label(30, TEAL)
	_name.text = "TALES_VERSE_BY"
	_column.add_child(_name)
	_text = StoryDialogue.label(TEXT_SIZE, CREAM)
	_text.name = "PageText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_column.add_child(_text)
	_hint = StoryDialogue.label(26, TEAL)
	_hint.text = "DIALOGUE_TAP"
	_column.add_child(_hint)


## یک خانه برای هر صفحه، از راست به چپ.
func _draw_bars() -> void:
	var n: int = _pages.size()
	var gap: float = 5.0
	var w: float = (_bars.size.x - gap * (n - 1)) / n
	for i: int in n:
		_bars.draw_rect(Rect2(_bars.size.x - (i + 1) * w - i * gap, 0, w, 5), GOLD if i <= page else Color(1, 1, 1, 0.28))


func advance() -> void:
	if _done or page >= _pages.size():
		return
	if _typing != null and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		_hint.modulate.a = 1.0
		return
	page += 1
	if page >= _pages.size():
		_show_end()
		return
	if page > 0:
		Sfx.play("select")
	_show_page(_pages[page])


func _show_page(p: Dictionary) -> void:
	var verse: Array = p.get("verse", [])
	_name.visible = not verse.is_empty()
	_text.text = str(p.get("text", "")) if verse.is_empty() else "\n".join(verse)
	_text.add_theme_color_override("font_color", CREAM if verse.is_empty() else GOLD)
	_text.visible_ratio = 0.0
	_hint.modulate.a = 0.0
	_set_scene(str(p["back"]), str(p.get("who", "")))
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, _text.text.length() / (LETTERS_PER_SECOND if verse.is_empty() else LETTERS_PER_SECOND * 0.6))
	_typing.tween_property(_hint, "modulate:a", 1.0, 0.2)
	_bars.queue_redraw()


## نقاشی یا شخصیت اگر عوض شده باشد با محو آرام جا عوض می‌کند.
func _set_scene(back: String, who: String) -> void:
	if back != _back_path:
		_back_path = back
		_shot_clock = 0.0
		var l: CinemaLayer = _make_back(load(ART_DIR + back) as Texture2D)
		_stage.move_child(l, _backs.size())
		_swap_in(l, 0.7)
		for old: CinemaLayer in _backs:
			_drop(old, 0.7, 0.7)
		_backs = [l]
	if who != _who:
		_who = who
		if _figure != null:
			_drop(_figure, 0.3)
			_figure = null
		if who != "":
			_figure = CinemaLayer.make(_stage, load(ART_DIR + who) as Texture2D, 0.9, Vector2(0.5, 0.43), 1.08)
			_figure.fx("fade_bottom", 1.0)
			_figure.fx("sway", 0.006)
			_swap_in(_figure, 0.45)
			_figure.zoom = 0.92
			_figure.create_tween().tween_property(_figure, "zoom", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## نقاشی‌های خود قصه قدشان کوتاه‌تر از صفحه است؛ به‌جای بریدن دو طرفشان، از بالا می‌نشینند و پایینشان زیر متن محو می‌شود.
func _make_back(art: Texture2D) -> CinemaLayer:
	var art_size: Vector2 = art.get_size()
	var height: float = size.x * SCENE_WIDTH * art_size.y / art_size.x
	if art_size.x > art_size.y or height >= size.y:
		return CinemaLayer.make(_stage, art, 0.5)
	var l: CinemaLayer = CinemaLayer.make(_stage, art, 0.5, Vector2(0.5, (height * 0.5 - SCENE_TOP) / size.y), SCENE_WIDTH)
	l.fx("fade_bottom", 1.0)
	return l


func _swap_in(l: CinemaLayer, seconds: float) -> void:
	l.modulate.a = 0.0
	l.create_tween().tween_property(l, "modulate:a", 1.0, seconds)


func _drop(l: CinemaLayer, seconds: float, wait: float = 0.0) -> void:
	var t: Tween = l.create_tween()
	t.tween_interval(wait) # پس‌زمینه‌ی قبلی زیر تازه می‌ماند تا وسط راه سیاه نشود
	if wait == 0.0:
		t.tween_property(l, "modulate:a", 0.0, seconds)
	t.tween_callback(l.queue_free)


## پایان شب: نام شب بعد، و راه رسیدن به آن.
func _show_end() -> void:
	Sfx.play("mission")
	_hint.visible = false
	_name.visible = true
	var after: Dictionary = _after
	var last_of_tale: bool = after.is_empty() or int(after["tale_index"]) != int(_info["tale_index"])
	_name.text = tr("TALES_END_FMT") % _info["tale"]["title"] if last_of_tale else tr("TALES_TO_BE_CONTINUED")
	_text.visible_ratio = 1.0
	_text.add_theme_color_override("font_color", GOLD)
	if after.is_empty():
		_text.text = _words + "_ALL_READ"
	else:
		_text.text = tr("TALES_NEXT_TALE_FMT" if last_of_tale else _words + "_NEXT_FMT") % (after["tale"]["title"] if last_of_tale else after["night"]["title"])
	if not next_open and (not after.is_empty() or _alone):
		var how: Label = StoryDialogue.label(30, CREAM)
		how.name = "HowLabel"
		how.text = next_hint
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_column.add_child(how)
	var button: Button = Button.new()
	button.name = "EndButton"
	button.theme_type_variation = &"PrimaryButton"
	button.custom_minimum_size = Vector2(320, 84)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var go_on: bool = next_open and not after.is_empty()
	button.text = _words + "_READ_NEXT" if go_on else "TALES_CLOSE_BOOK"
	button.pressed.connect(_on_end_pressed.bind(go_on))
	UiMotion.add_press_bounce(button)
	_column.add_child(button)


func _on_end_pressed(go_on: bool) -> void:
	finish(true)
	if go_on:
		next_wanted.emit()


func _process(delta: float) -> void:
	_clock += delta
	_shot_clock += delta
	var calm: bool = SettingsStore.light()
	var camera: Vector2 = Vector2.ZERO if calm else Vector2(sin(_clock * 0.35) * 0.014, cos(_clock * 0.27) * 0.008)
	var zoom: float = 1.0 if calm else 1.0 + minf(_shot_clock * 0.012, 0.16)
	for l: CinemaLayer in _backs:
		l.frame(size, camera, zoom, _clock)
	if _figure != null:
		_figure.frame(size, camera, 1.0 + (zoom - 1.0) * 0.4, _clock)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


## بسته شدن، یک بار. completed یعنی تا آخر شب خوانده شد.
func finish(completed: bool) -> void:
	if _done:
		return
	_done = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit(completed or page >= _pages.size()) # صفحه‌ی پایان دیده شده؛ بستن با «برگشت» هم خواندن است
	var t: Tween = create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
