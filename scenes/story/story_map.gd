extends SubScreen
## نقشه‌ی داستان: هفت خوانِ فصل جاری از پایین (۱) تا بالا (۷، سرانجام)؛ با دکمه‌های فصل قبل/بعد جابه‌جا می‌شود.
## فصل بعدی تا تمام شدن فصل قبل قفل است؛ خوان باز با لمس، معرفی و «نبرد».

const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const PROLOGUE_SCENE: String = "res://scenes/prologue/prologue.tscn"
const BOSS: int = 7
const TEAL: Color = Color(0.6, 1.0, 0.92)
const KHAN_ART: Shader = preload("res://assets/shaders/khan_art.gdshader")
const STORY_ART_DIR: String = "res://assets/art/story/"
const PORTRAIT_FOCUS: float = 0.36 # مرکز برش عمودی نقاشی ایستاده
const ART_TEXT: Dictionary = {"locked": Color(0.72, 0.74, 0.85), "current": Color(1.0, 0.9, 0.6), "done": Color(0.85, 1.0, 0.96)}
## جای افقی هر خوان روی مسیر مارپیچ (از ۱ تا ۶).
const ZIGZAG: Array[int] = [Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_CENTER]
const NODE_WIDTH: float = 300.0
const ROOMY: float = 1.42
const BADGE: float = 62.0
const BADGE_BOSS: float = 96.0
const INTRO_BADGE: float = 110.0
const HERE_SIZE: float = 76.0
const INTRO_ART_HEIGHT: float = 164.0
const HERE_GAP: float = 14.0
const HERE_BOB: float = 6.0
const RULE_TINTS: Dictionary = {"good": Color(0.45, 0.95, 0.8), "bad": Color(1.0, 0.55, 0.42), "both": Color(1.0, 0.82, 0.42)}
const BOSS_TITLE: Color = Color(1.0, 0.55, 0.42)

## پیشرفت بازیکن؛ اگر پیش از ورود به صحنه ست نشود از فایل ذخیره خوانده می‌شود.
var save: SaveData
var story: StoryData
## فصل نمایش‌داده‌شده (از ۰)؛ پیش‌فرض اولین فصلِ تمام‌نشده.
var chapter: int = -1
var khan_buttons: Array[Button] = []
var _selected: int = 0
var _trail: TrailLine
var _intro_badge: KhanBadge
var _intro_art: Control
var _starting: bool = false
static var _heard: Dictionary = {}
var _replay: Button
var _bar: JourneyBar
var _rule: PanelContainer
var _rule_name: Label
var _rule_text: Label

@onready var _title: Label = %Title
@onready var _age: Label = %Age
@onready var _chapter_label: Label = %ChapterLabel
@onready var _prev: Button = %PrevButton
@onready var _next: Button = %NextButton
@onready var _path: VBoxContainer = %Path
@onready var _back: Button = %BackButton
@onready var _overlay: Control = %Overlay
@onready var _panel: PanelContainer = %Panel
@onready var _intro_title: Label = %IntroTitle
@onready var _intro_text: Label = %IntroText
@onready var _stage_text: Label = %StageText
@onready var _edge_text: Label = %EdgeText
@onready var _win_text: Label = %WinText
@onready var _fight: Button = %FightButton
@onready var _close: Button = %CloseButton


func _ready() -> void:
	if save == null:
		save = SaveStore.load_from(StoryRun.save_path)
	var settled: String = Journey.settle_open(save)
	if not settled.is_empty(): # دفعه‌ی پیش وسط نبرد بسته شده بود
		SaveStore.save(save, StoryRun.save_path)
	_age.text = tr("STORY_AGE_FMT") % tr(HirtashkAge.key(save.wins, save.story_khan))
	if chapter < 0:
		chapter = mini(StoryData.chapter_of(_front()), _chapter_count() - 1)
	_trail = TrailLine.new()
	_trail.source = _path
	add_child(_trail)
	move_child(_trail, 1)
	_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_path.add_theme_constant_override("separation", roundi(remap(_roomy(), 1.0, ROOMY, 11.0, 20.0)))
	_add_replay()
	_add_bar()
	_add_rule()
	_show_chapter(chapter)
	_back.pressed.connect(go_back)
	_prev.pressed.connect(_show_chapter.bind(-1, true))
	_next.pressed.connect(_show_chapter.bind(1, true))
	_fight.pressed.connect(_start_khan)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_back, _fight, _close, _prev, _next]:
		UiMotion.add_press_bounce(b)
	var items: Array[Control] = [_title]
	items.append_array(khan_buttons)
	items.append(_back)
	UiMotion.play_intro(items)
	var won: int = StoryRun.just_won
	StoryRun.just_won = 0
	var stage: int = StoryRun.just_stage
	StoryRun.just_stage = 0
	var loss: String = StoryRun.last_loss if settled.is_empty() else settled
	StoryRun.last_loss = ""
	if loss == "fall":
		_offer_boon.call_deferred(true)
	elif won > 0 and won == save.story_khan:
		_after_win.call_deferred(won)
	elif not Journey.offer(save).is_empty():
		_offer_boon.call_deferred(false)
	elif settled == "pardon" or settled == "life":
		Juice.toast.call_deferred(self, tr("JOURNEY_LEFT_" + settled.to_upper()), Color(1.0, 0.84, 0.45), 0.1)
	elif stage > 0 and stage == _front(): # میدان بعدیِ همین خوان، بی‌لمس اضافه
		_open_intro.call_deferred(StoryData.local_khan(stage))


## خوانی که نوبت بازی‌اش است: خوان بعدیِ داستان، و پس از پایان داستان خوان بعدیِ دورِ زرین.
func _front() -> int:
	return save.story_gold + 1 if save.story_khan >= SaveData.MAX_KHAN else Journey.front(save)


## نوار جان و توشه زیر ردیف فصل؛ فقط در فصل جاری داستان.
func _add_bar() -> void:
	_bar = JourneyBar.new()
	var ornament: Control = %Path.get_parent().get_node("Ornament")
	ornament.add_sibling(_bar)
	UiMotion.add_press_bounce(_bar)
	_bar.pressed.connect(func() -> void: add_child(BoonOffer.backpack(save)))


func _bar_shown() -> bool:
	return save.story_khan < SaveData.MAX_KHAN and chapter == StoryData.chapter_of(save.story_khan + 1)


func _refresh_bar() -> void:
	var road: bool = _bar_shown()
	_bar.visible = road
	(%Path.get_parent().get_node("Ornament") as Control).visible = not road
	if road:
		_bar.show_journey(save)


## قانون خوان در پنجره‌ی معرفی: قابی به رنگ حالش (یار، بلا، هر دو سو).
func _add_rule() -> void:
	_rule = PanelContainer.new()
	_rule.name = "RulePanel"
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	_rule.add_child(box)
	_rule_name = Label.new()
	_rule_text = Label.new()
	for l: Label in [_rule_name, _rule_text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	_rule_name.add_theme_font_size_override("font_size", 30)
	_rule_text.add_theme_font_size_override("font_size", 26)
	_edge_text.add_sibling(_rule)


func _show_rule(g: int) -> void:
	var rule: Dictionary = Journey.rule(g)
	_rule.visible = not rule.is_empty()
	if rule.is_empty():
		return
	var tint: Color = RULE_TINTS.get(str(rule.get("mood")), RULE_TINTS["bad"])
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(tint.darkened(0.78), 0.9)
	style.border_color = Color(tint, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 8
	style.content_margin_bottom = 12
	_rule.add_theme_stylebox_override("panel", style)
	_rule_name.text = tr("JOURNEY_RULE_FMT") % str(rule["name_fa"])
	_rule_name.add_theme_color_override("font_color", tint)
	_rule_text.text = str(rule["text_fa"])


## توشه‌های طلب‌شده یکی پس از دیگری؛ after_fall فقط متن اولی را عوض می‌کند.
func _offer_boon(after_fall: bool) -> void:
	if Journey.offer(save).is_empty():
		if after_fall:
			Juice.toast(self, tr("JOURNEY_FALL_TITLE"), Color(1.0, 0.84, 0.45), 0.1)
		return
	var had: int = Journey.boons(save).size()
	var ask: BoonOffer = BoonOffer.offer(save, StoryRun.save_path, after_fall)
	ask.closed.connect(func() -> void:
		_refresh_bar()
		_bar.beat()
		if Journey.boons(save).size() > had: # کنار گذاشتن یعنی بعداً
			_offer_boon.call_deferred(false))
	add_child(ask)


func _after_win(won: int) -> void:
	if _talk(won, StoryDialogue.AFTER, _offer_boon.bind(false)):
		return
	_offer_boon(false)


## «تماشای داستان»: مقدمه را دوباره پخش می‌کند؛ در فصل اول جای «فصل قبل» می‌نشیند تا ردیف قرینه بماند.
func _add_replay() -> void:
	_replay = Button.new()
	_replay.name = "ReplayButton"
	_replay.text = "PROLOGUE_REPLAY"
	_replay.pressed.connect(func() -> void: ScreenTransition.go(get_tree(), PROLOGUE_SCENE))
	UiMotion.add_press_bounce(_replay)
	_prev.add_sibling(_replay)
	for b: Button in [_prev, _replay, _next]:
		b.custom_minimum_size = Vector2(176, 76)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 28)


## روی گوشی بلند پلاک‌ها بزرگ‌تر می‌شوند تا نقاشی خوان‌ها دیده شود و جای خالی نماند.
func _roomy() -> float:
	return clampf(remap(size.y, 1280.0, 1600.0, 1.0, ROOMY), 1.0, ROOMY)


func _chapter_count() -> int:
	return StoryData.chapter_paths().size()


## فصل index را نشان می‌دهد؛ با relative فقط به اندازه‌ی گام جابه‌جا می‌شود.
func _show_chapter(index: int, relative: bool = false) -> void:
	if relative:
		index = clampi(chapter + index, 0, _chapter_count() - 1)
	chapter = index
	story = StoryData.load_index(chapter)
	_title.text = story.title_fa
	var open: bool = StoryData.chapter_open(chapter, save)
	_replay.visible = chapter == 0
	_chapter_label.text = tr("STORY_CHAPTER_FMT") % [Fa.digits(chapter + 1), Fa.digits(_chapter_count())]
	if not open:
		_chapter_label.text = tr("STORY_CHAPTER_LOCKED")
	_prev.disabled = chapter <= 0
	_prev.visible = not _replay.visible
	_next.disabled = chapter >= _chapter_count() - 1
	for b: Button in [_prev, _next]:
		b.modulate.a = 0.0 if b.disabled else 1.0 # دکمه‌ی خاکستری بی‌کار شکسته به نظر می‌آمد؛ جایش می‌ماند تا برچسب فصل نلغزد
	for c: Node in _path.get_children():
		_path.remove_child(c)
		c.queue_free()
	_build_path()
	_refresh_bar()


## خوان ۷ بالاتر است، پس بچه‌ها به ترتیب معکوس اضافه می‌شوند. n شماره‌ی خوان در فصل است.
func _build_path() -> void:
	for n: int in range(BOSS, 0, -1):
		var b: Button = Button.new()
		b.name = "Khan%d" % n
		b.custom_minimum_size = Vector2(0, roundf((132.0 if n == BOSS else 84.0) * _roomy()))
		b.size_flags_horizontal = ZIGZAG[n - 1] if n != BOSS else Control.SIZE_FILL
		if n != BOSS:
			b.custom_minimum_size.x = roundf(NODE_WIDTH * (1.0 + (_roomy() - 1.0) * 0.8))
			b.add_theme_font_size_override("font_size", 34)
		else:
			b.theme_type_variation = &"BossButton"
		_style(b, n)
		b.pressed.connect(_open_intro.bind(n))
		UiMotion.add_press_bounce(b)
		_path.add_child(b)
	if _trail != null:
		_trail.done_count = clampi(mini(save.story_khan, _front() - 1) - chapter * StoryData.KHAN_COUNT + 1, 0, BOSS)
	khan_buttons.clear()
	for n: int in range(1, BOSS + 1):
		khan_buttons.append(_path.get_node("Khan%d" % n) as Button)


## شماره‌ی کلِ خوان n از فصل نمایش‌داده‌شده.
func _global(n: int) -> int:
	return chapter * StoryData.KHAN_COUNT + n


func _style(b: Button, n: int) -> void:
	var title: String = str(story.khans[n - 1]["title_fa"]) if story.khans.size() >= n else ""
	var g: int = _global(n)
	b.text = title
	if n == BOSS:
		b.add_theme_font_size_override("font_size", 56)
	b.disabled = not StoryData.is_unlocked(g, save)
	var state: String = "locked"
	if g <= save.story_khan and g != _front():
		b.modulate = TEAL.lerp(Color.WHITE, 0.5)
		state = "done"
	elif g == _front():
		b.theme_type_variation = &"PrimaryButton"
		UiMotion.nudge.call_deferred(b, true)
		state = "current"
		if n != BOSS:
			_add_here_marker.call_deferred(b)
	_add_badge.call_deferred(b, n, state)
	if n > 1 and _bar_shown() and Journey.is_rest(n):
		_add_rest.call_deferred(b, state)
	_add_art.call_deferred(b, n, state)


## دکمه‌ی فصلِ قبلی که هنگام جابه‌جایی فصل برداشته شده، تزئین دیرهنگام نمی‌گیرد.
func _is_live(b: Button) -> bool:
	return is_instance_valid(b) and b.get_parent() == _path


## نشان «منزل» روی لبه‌ی پایین خوانی که رسیدن به آن همه‌ی چراغ‌ها را روشن می‌کند.
func _add_rest(b: Button, state: String) -> void:
	if not _is_live(b):
		return
	var tag: PanelContainer = PanelContainer.new()
	tag.name = "RestTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.2, 0.96)
	style.border_color = Color(1.0, 0.78, 0.32, 0.55 if state == "locked" else 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.content_margin_left = 14
	style.content_margin_right = 14
	tag.add_theme_stylebox_override("panel", style)
	var l: Label = Label.new()
	l.text = "JOURNEY_REST"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	tag.add_child(l)
	b.add_child(tag)
	var fit: Callable = func() -> void: tag.position = Vector2(18.0, b.size.y - tag.size.y * 0.62)
	tag.resized.connect(fit)
	b.resized.connect(fit)
	fit.call()


## «اینجایی»: مدال هیرتاشک کنار خوانِ جاری، در سمت خالی مسیر زیگزاگ، آرام بالا و پایین می‌رود.
func _add_here_marker(b: Button) -> void:
	if not _is_live(b):
		return
	var marker: CommanderMedallion = CommanderMedallion.make(HERE_SIZE)
	marker.name = "HereMarker"
	marker.set_commander("hirtashk")
	marker.set_state(true, false)
	b.add_child(marker)
	var on_right: bool = b.position.x + b.size.x * 0.5 < _path.size.x * 0.5 # دکمه در نیمه‌ی چپ: مدال سمت راستش
	var x: float = b.size.x + HERE_GAP if on_right else -HERE_SIZE - HERE_GAP
	var y: float = (b.size.y - HERE_SIZE) * 0.5
	marker.position = Vector2(x, y)
	if SettingsStore.light():
		return
	var bob: Tween = marker.create_tween().set_loops()
	bob.tween_property(marker, "position:y", y - HERE_BOB, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(marker, "position:y", y, 0.9).set_trans(Tween.TRANS_SINE)


## نقاشی خودِ خوان (assets/art/story/c<فصل>_khan_<n>)؛ اگر نباشد، نقاشی اولین سنگرش.
func khan_art(n: int) -> Texture2D:
	for ext: String in CardLook.ART_EXTENSIONS:
		var path: String = STORY_ART_DIR + "c%d_khan_%d%s" % [chapter + 1, n, ext]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	var locs: Array = story.khans[n - 1].get("locations", []) if story.khans.size() >= n else []
	return LocationLook.art_for(str(locs[0]), "") if not locs.is_empty() else null


## برش پرکننده؛ نقاشی ایستاده‌ی خوان از نوار یک‌سومِ بالایش (جای چهره‌ها) دیده می‌شود، نه از آسمان.
static func _art_rect(art: Texture2D, box: Vector2) -> Vector4:
	var r: Vector4 = CardLook.cover_rect(art.get_size(), box)
	if art.get_height() > art.get_width():
		r.y = clampf(PORTRAIT_FOCUS - r.w * 0.5, 0.0, 1.0 - r.w)
	return r


## نقاشی خوان پشت دکمه (بسته: سنگی تیره، جاری: برق طلایی، گذشته: فیروزه‌ای).
func _add_art(b: Button, n: int, state: String) -> void:
	if not _is_live(b) or story.khans.size() < n:
		return
	var art: Texture2D = khan_art(n)
	if art == null:
		return
	var rect: ColorRect = ColorRect.new()
	rect.name = "KhanArt"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.show_behind_parent = false
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = KHAN_ART
	mat.set_shader_parameter("still", SettingsStore.light())
	mat.set_shader_parameter("art", art)
	mat.set_shader_parameter("state", ["locked", "current", "done"].find(state))
	rect.material = mat
	b.add_child(rect)
	b.move_child(rect, 0)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit: Callable = func() -> void:
		mat.set_shader_parameter("box", b.size)
		mat.set_shader_parameter("art_rect", _art_rect(art, b.size))
	b.resized.connect(fit)
	fit.call()
	# متن دکمه زیر نقاشی می‌افتد؛ برچسبی هم‌متن روی آن و رنگ متن خود دکمه شفاف
	var label: Label = Label.new()
	label.text = b.text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font: Font = b.get_theme_font("font", &"Button")
	var font_size: int = b.get_theme_font_size("font_size")
	var room: float = b.size.x - (BADGE_BOSS if n == BOSS else BADGE) - 44.0
	if room > 0.0: # نام بلند کوچک‌تر می‌شود تا زیر ستاره‌ی شماره نرود
		while font_size > 22 and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
			font_size -= 2
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ART_TEXT[state])
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", 10)
	# قاب تمام‌اندازه‌ی چپ‌به‌راست تا جای برچسب (بین لبه‌ی چپ و ستاره‌ی شماره در راست) آینه نشود
	var frame: Control = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.text_direction = Control.TEXT_DIRECTION_RTL
	frame.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 14.0
	label.offset_right = -((BADGE_BOSS if n == BOSS else BADGE) + 22.0)
	if state == "current":
		_add_stage_line(frame, label, n)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)


## زیر نام خوان جاری: «میدان ۲ از ۳» یا «دورِ زرین».
func _add_stage_line(frame: Control, title: Label, n: int) -> void:
	var text: String = _stage_line(n)
	if text.is_empty():
		return
	var line: Label = title.duplicate()
	line.name = "StageLine"
	line.text = text
	line.add_theme_font_size_override("font_size", 26)
	line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	frame.add_child(line)
	line.offset_bottom = -8.0
	title.offset_bottom = -30.0


func _stage_line(n: int) -> String:
	var g: int = _global(n)
	if StoryRun.is_gold(save, g):
		return tr("STORY_GOLD")
	if g != _front() or story.stages(n) < 2:
		return ""
	return tr("STORY_STAGE_FMT") % [Fa.digits(StoryRun.stage_of(save, g, story.stages(n)) + 1), Fa.digits(story.stages(n))]


## ستاره‌ی شماره در ابتدای دکمه (سمت راست)؛ متن از آن فاصله می‌گیرد.
func _add_badge(b: Button, n: int, state: String) -> void:
	if not _is_live(b):
		return
	var side: float = BADGE_BOSS if n == BOSS else BADGE
	var badge: KhanBadge = KhanBadge.new(n, state, side)
	b.add_child(badge)
	b.resized.connect(func() -> void: badge.position = Vector2(b.size.x - side - 8.0, (b.size.y - side) * 0.5))
	badge.position = Vector2(b.size.x - side - 8.0, (b.size.y - side) * 0.5)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style: StyleBox = b.get_theme_stylebox(st).duplicate()
		style.content_margin_right = side + 12.0
		b.add_theme_stylebox_override(st, style)


func _open_intro(n: int) -> void:
	if story.khans.size() < n: # فصل خراب یا ناقص
		return
	_selected = n
	var k: Dictionary = story.khans[n - 1]
	_intro_title.text = tr("STORY_KHAN_FMT") % [Fa.digits(n), str(k["title_fa"])]
	_intro_text.text = str(k["intro_fa"])
	_win_text.text = str(k["win_fa"]) if _global(n) <= save.story_khan else ""
	_win_text.visible = _global(n) <= save.story_khan
	var stage: int = StoryRun.stage_of(save, _global(n), story.stages(n))
	var last: bool = stage == story.stages(n) - 1
	var gold: bool = StoryRun.is_gold(save, _global(n))
	_stage_text.text = _stage_line(n)
	if gold:
		_stage_text.text = tr("STORY_GOLD_FMT") % Fa.digits(StoryRun.BOSS_GEMS if story.is_boss(n) else StoryRun.GOLD_GEMS)
	elif not _stage_text.text.is_empty():
		_stage_text.text += "، " + tr("STORY_FOE_FMT") % StoryRun.foe_title(story, n, stage)
	_stage_text.visible = not _stage_text.text.is_empty()
	var edge: int = story.edge_for(n, _global(n), save, last, gold)
	_edge_text.visible = edge > 0
	_edge_text.text = tr("STORY_EDGE_ONE") if edge == 1 else tr("STORY_EDGE_FMT") % Fa.digits(edge)
	_show_rule(_global(n))
	_show_intro_art(n)
	_show_intro_badge(n)
	_style_boss_intro(n == BOSS)
	_overlay.show()
	UiMotion.play_intro([_panel])


## خوان رئیس: قاب و عنوان شنگرفی با درخشش سرخ، تا نبرد بزرگ از بقیه جدا باشد.
func _style_boss_intro(boss: bool) -> void:
	_panel.remove_theme_stylebox_override("panel")
	_intro_title.remove_theme_color_override("font_color")
	if not boss:
		return
	_panel.add_theme_stylebox_override("panel", PlaqueBox.panel("panel_boss", _panel.get_theme_stylebox("panel")))
	_intro_title.add_theme_color_override("font_color", BOSS_TITLE)


## نقاشی خوان بالای پنجره‌ی معرفی (بسته: تیره و سنگی، باز: روشن با برق طلایی) و ستاره‌ی شماره روی لبه‌ی پایینش؛
## بی‌نقاشی، هیچ.
func _show_intro_art(n: int) -> void:
	if _intro_art != null:
		_intro_art.queue_free()
		_intro_art = null
	var art: Texture2D = khan_art(n)
	if art == null:
		return
	var side: float = INTRO_BADGE * (1.25 if n == BOSS else 1.0)
	_intro_art = Control.new() # جای نقاشی و نیمه‌ی بیرونی ستاره، تا ستاره روی عنوان نیفتد
	_intro_art.name = "IntroArt"
	_intro_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_art.custom_minimum_size = Vector2(0, INTRO_ART_HEIGHT + side * 0.45)
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = KHAN_ART
	mat.set_shader_parameter("still", SettingsStore.light())
	mat.set_shader_parameter("art", art)
	mat.set_shader_parameter("skew", 0.0)
	mat.set_shader_parameter("radius", 18.0)
	mat.set_shader_parameter("state", 0 if _global(n) > save.story_khan + 1 else 1)
	rect.material = mat
	_intro_art.add_child(rect)
	rect.anchor_right = 1.0
	rect.offset_bottom = INTRO_ART_HEIGHT
	var column: Node = _intro_title.get_parent()
	column.add_child(_intro_art)
	column.move_child(_intro_art, _intro_title.get_index())
	var fit: Callable = func() -> void:
		mat.set_shader_parameter("box", rect.size)
		mat.set_shader_parameter("art_rect", _art_rect(art, rect.size))
		if _intro_badge != null and _intro_badge.get_parent() == _intro_art:
			_intro_badge.position = Vector2((_intro_art.size.x - side) * 0.5, INTRO_ART_HEIGHT - side * 0.55)
	rect.resized.connect(fit)
	fit.call()


## ستاره‌ی بزرگ شماره‌ی خوان بالای عنوان پنجره‌ی معرفی، که با فنر کوچک فرود می‌آید.
func _show_intro_badge(n: int) -> void:
	if _intro_badge != null:
		_intro_badge.queue_free()
	var g: int = _global(n)
	var state: String = "current" if g == _front() else ("done" if g <= save.story_khan else "locked")
	var side: float = INTRO_BADGE * (1.25 if n == BOSS else 1.0)
	_intro_badge = KhanBadge.new(n, state, side)
	if _intro_art != null:
		# ستاره روی لبه‌ی پایین نقاشی می‌نشیند، نیمی روی تصویر و نیمی بیرون
		_intro_art.add_child(_intro_badge)
		_intro_badge.position = Vector2((_intro_art.size.x - side) * 0.5, INTRO_ART_HEIGHT - side * 0.55)
	else:
		_intro_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var column: Node = _intro_title.get_parent()
		column.add_child(_intro_badge)
		column.move_child(_intro_badge, _intro_title.get_index())
	_intro_badge.pivot_offset = _intro_badge.size * 0.5
	_intro_badge.scale = Vector2.ZERO
	_intro_badge.rotation = -0.6
	var pop: Tween = _intro_badge.create_tween().set_parallel()
	pop.tween_property(_intro_badge, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
	pop.tween_property(_intro_badge, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)


func _start_khan() -> void:
	if _starting or _selected < 1 or not StoryData.is_unlocked(_global(_selected), save):
		return
	_starting = true # دابل‌کلیک «نبرد» دو بار صحنه را عوض نکند
	var g: int = _global(_selected)
	StoryRun.current_khan = g
	var fight: Callable = func() -> void: ScreenTransition.go(get_tree(), BOARD_SCENE)
	# گفت‌وگو فقط پیش از نخستین برد، و در هر اجرای بازی یک بار (تلاش دوباره مستقیم به نبرد می‌رود)
	if g > save.story_khan and save.story_stage == 0 and not _heard.has(g) and _talk(g, StoryDialogue.BEFORE, fight):
		_heard[g] = true
	else:
		fight.call()


## گفت‌وگوی خوان g را روی نقشه باز می‌کند؛ false یعنی این خوان گفت‌وگو ندارد.
func _talk(g: int, moment: String, then: Callable = Callable()) -> bool:
	var talk: StoryDialogue = StoryDialogue.open(self, g, moment)
	if talk == null:
		return false
	if then.is_valid():
		talk.finished.connect(then)
	return true


## وقتی گفت‌وگو یا معرفی باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	var talk: StoryDialogue = StoryDialogue.current(self)
	var pack: BoonOffer = get_node_or_null("BoonOffer") as BoonOffer
	if pack != null:
		pack.close()
	elif talk != null:
		if _starting: # گفت‌وگوی پیش از نبرد: برگشت یعنی نمی‌خواهم بجنگم، نه «رد کن و برو نبرد»
			for c: Dictionary in talk.finished.get_connections():
				talk.finished.disconnect(c["callable"])
			_heard.erase(StoryRun.current_khan)
			StoryRun.reset()
			_starting = false
		talk.finish()
	elif _overlay.visible:
		_overlay.hide()
	else:
		super()
