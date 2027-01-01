class_name OccasionPoster
extends LightOffer
## پوستر تمام‌صفحه‌ی مناسبت: نقاشی اختصاصی همان روز (نام درون خود نقاشی است)، بارش، دلیل تاریخی و پنج بخش داستان.
## در هر مناسبت یک بار خودش باز می‌شود و بعد با کاشی خانه. پاسخ‌ها: "fight"، "shop"، "".

const GOLD: Color = Color(1.0, 0.86, 0.5)
const CREAM: Color = Color(1.0, 0.97, 0.9)
const TEAL: Color = Color(0.62, 0.92, 0.88)
const RATIO: float = 1.6 # بلندی به پهنای نقاشی
const NAME_END: float = 1.45 # جایی که نام و زیرنویس پوستر تمام می‌شود، به نسبت پهنا
const WORDS_ROOM: float = 552.0 # جای نوشته‌ها و دکمه‌های پایین
const SIDE: float = 40.0
const MEDAL: Vector2 = Vector2(104, 104)

var occasion: Dictionary = {}
var save_path: String = ""
var now: int = 0
var on_choice: Callable
var reader: TaleReader
var medals: Array[Button] = []
var fight: Button
var shop: Button
var story_button: Button
var status: Label
var _picture: Control
var _back: TextureRect
var _front: TextureRect
var _wide_now: float = 0.0
var _clock: float = 0.0
var _chapters: Array = []


static func open(today: Dictionary, path: String, time: int, choice: Callable) -> OccasionPoster:
	var p: OccasionPoster = OccasionPoster.new()
	p.occasion = today
	p.save_path = path
	p.now = time
	p.on_choice = choice
	return p


func _ready() -> void:
	name = "OccasionPoster"
	theme = StoryDialogue.THEME
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	z_index = 40
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size if size.y < 100.0 else size
	var id: String = occasion["id"]
	_chapters = OccasionLook.story(id)
	_build_picture(id)
	_build_words(id)
	_refresh()
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	settings.occasion_seen = occasion["key"]
	settings.save_to(settings_path)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	_back.scale = Vector2.ONE * 1.05
	_front.scale = Vector2.ONE * 1.14
	_front.create_tween().tween_property(_front, "scale", Vector2.ONE * 1.025, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_picture(id: String) -> void:
	var ground: Color = OccasionLook.ground(id)
	var ink: ColorRect = ColorRect.new()
	ink.color = ground
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.mouse_filter = Control.MOUSE_FILTER_STOP
	# گوشی کوتاه: پوستر کوچک‌تر می‌شود تا نامش زیر دکمه‌ها نرود.
	_wide_now = minf(size.x, (size.y - WORDS_ROOM) / NAME_END)
	_picture = Control.new()
	_picture.name = "Picture"
	_picture.clip_contents = true
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.size = Vector2(_wide_now, _wide_now * RATIO)
	_picture.position = Vector2((size.x - _wide_now) * 0.5, 0.0)
	_back = _layer(id, "back")
	var behind: CPUParticles2D = OccasionLook.rain(_picture, id, _picture.size, 0.6)
	if behind != null:
		behind.modulate = Color(0.8, 0.8, 0.85, 0.8)
	_front = _layer(id, "front")
	_front.name = "Front"
	if _front.texture == null:
		_show_plain(id)
	OccasionLook.rain(_picture, id, _picture.size, 0.4)
	var sink: TextureRect = TextureRect.new() # پایین پوستر در رنگ صفحه گم می‌شود
	var g: GradientTexture2D = GradientTexture2D.new()
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 128
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(ground, 0.0), ground])
	sink.texture = g
	sink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.add_child(sink)
	sink.size = Vector2(_wide_now, _picture.size.y * 0.12)
	sink.position.y = _picture.size.y - sink.size.y


## تا پوستر خودِ مناسبت دانلود شود (ArtPacks): همان قهرمان از نقاشی کارتش، و نام مناسبت با نوشته.
func _show_plain(id: String) -> void:
	_back.texture = CardLook.tier_art(occasion["card"], 4, "bg")
	_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_front.texture = OccasionLook.figure(id, occasion["card"])
	_front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var title: Label = _line(tr("OCCASION_" + id.to_upper()), 70, GOLD)
	title.name = "PlainTitle"
	title.theme_type_variation = &"HeadingLabel"
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08))
	title.add_theme_constant_override("outline_size", 22)
	_picture.add_child(title)
	title.position = Vector2(0.0, _wide_now * 1.2)
	title.size = Vector2(_wide_now, _wide_now * 0.25)


func _layer(id: String, part: String) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = OccasionLook.layer(id, part)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.add_child(r)
	r.size = _picture.size
	r.pivot_offset = Vector2(r.size.x * 0.5, r.size.y * 0.6)
	return r


func _build_words(id: String) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Words"
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.anchor_right = 1.0
	column.anchor_top = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = SIDE
	column.offset_right = -SIDE
	column.offset_bottom = -34
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var days: Label = _line(tr("OCCASION_LEFT_FMT") % Fa.digits(occasion["left"]) if int(occasion["left"]) > 1 else tr("OCCASION_LAST_DAY"), 28, GOLD)
	column.add_child(days)
	column.add_child(_line(tr("OCCASION_WHY_" + id.to_upper()), 30, CREAM))
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	for i: int in OccasionPath.PARTS:
		var b: Button = Button.new()
		b.name = "Part%d" % (i + 1)
		b.custom_minimum_size = MEDAL
		b.icon = OccasionLook.layer(id, "token")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = _chapters[i]["title"]
		b.pressed.connect(_on_part.bind(i))
		UiMotion.add_press_bounce(b)
		row.add_child(b)
		medals.append(b)
	column.add_child(row)
	status = _line("", 28, TEAL)
	status.name = "PosterStatus"
	column.add_child(status)
	story_button = _wide("", &"PrimaryButton")
	story_button.name = "StoryButton"
	column.add_child(story_button)
	var pair: HBoxContainer = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 16)
	fight = _wide("OCCASION_FIGHT", &"")
	fight.pressed.connect(_choose.bind("fight"))
	shop = _wide("OCCASION_SHOP", &"")
	shop.pressed.connect(_choose.bind("shop"))
	var close_button: Button = _wide("COMMON_CLOSE", &"GhostButton")
	close_button.name = "PosterClose"
	close_button.pressed.connect(_choose.bind(""))
	for b: Button in [fight, shop, close_button]:
		pair.add_child(b)
	column.add_child(pair)
	story_button.pressed.connect(_on_story)


## دکمه‌ی بزرگ: خواندن بخش تازه، یا نبرد برای باز کردن بخش بعد، یا دوباره خواندن از اول.
func _on_story() -> void:
	var s: Dictionary = _state()
	var next: int = int(s.get("read", 0))
	if next < OccasionPath.open_parts(s):
		_on_part(next)
	elif next < OccasionPath.PARTS:
		_choose("fight")
	else:
		_on_part(0)


func _state() -> Dictionary:
	return OccasionPath.state(PlayerData.load(save_path).missions, now)


func _refresh() -> void:
	var s: Dictionary = _state()
	var read: int = int(s.get("read", 0))
	var opened: int = OccasionPath.open_parts(s)
	for i: int in medals.size():
		var ready: bool = i == read and i < opened
		var edge: Color = GOLD if i < opened else Color(1, 1, 1, 0.3)
		for state: String in HomeUi.STATES:
			var box: StyleBoxFlat = HomeUi.box(Color(0.42, 0.2, 0.08) if ready else Color(0.05, 0.05, 0.14, 0.85), edge, int(MEDAL.x * 0.5), 5)
			if ready:
				box.shadow_color = Color(1.0, 0.75, 0.3, 0.5)
				box.shadow_size = 14
			box.set_content_margin_all(18)
			medals[i].add_theme_stylebox_override(state, box)
		var tone: Color = Color.WHITE if i < opened else Color(0.5, 0.5, 0.56, 0.45) # بخش بسته خاموش است
		for part: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			medals[i].add_theme_color_override(part, tone)
	if read < opened:
		status.text = tr("OCCASION_PART_FMT") % [_chapters[read]["title"], reward_text(OccasionPath.REWARDS[read])]
		story_button.text = tr("OCCASION_READ_FMT") % Fa.digits(read + 1)
	elif read < OccasionPath.PARTS:
		status.text = tr("OCCASION_WIN_FMT") % _chapters[read]["title"]
		story_button.text = tr("OCCASION_WIN_BUTTON")
	else:
		status.text = tr("OCCASION_ALL_READ")
		story_button.text = tr("OCCASION_AGAIN")


func reward_text(r: Dictionary) -> String:
	if r.has("coins"):
		return FestivalRun.reward_text(r)
	if r.has("gems"):
		return FestivalRun.reward_text(r)
	var card: CardDef = PlayerData.content().cards[occasion["card"]]
	return tr("OCCASION_CARD_FMT") % [card.name_fa, Fa.digits(r["copies"][card.rarity] if r["copies"] is Dictionary else r["copies"])]


func _on_part(part: int) -> void:
	if is_instance_valid(reader):
		return
	var s: Dictionary = _state()
	if part >= OccasionPath.open_parts(s):
		Sfx.play("error")
		status.text = tr("OCCASION_LOCKED")
		return
	Sfx.play("select")
	reader = TaleReader.open_chapter(self, tr("OCCASION_" + String(occasion["id"]).to_upper()), _chapters, part, part + 1 < OccasionPath.open_parts(s), tr("OCCASION_NEXT_HINT"))
	reader.finished.connect(_on_read.bind(part))
	reader.next_wanted.connect(func() -> void:
		reader = null
		_on_part(part + 1))


func _on_read(completed: bool, part: int) -> void:
	if not completed:
		return
	var data: SaveData = PlayerData.load(save_path)
	var got: Dictionary = OccasionPath.read(data.missions, data.player, part, now)
	if not got.is_empty() and PlayerData.save(data, save_path) == OK:
		Sfx.play("gem")
		Juice.toast(self, tr("OCCASION_GOT_FMT") % reward_text(got), GOLD)
	_refresh()


func _choose(answer: String) -> void:
	Sfx.play("select" if answer != "" else "back")
	if answer != "" and on_choice.is_valid():
		tree_exited.connect(on_choice.call_deferred.bind(answer)) # بعد از رفتن پوستر، تا پنجره‌ی بعدی جا داشته باشد
	queue_free()


## برگشت اندروید: اول داستان باز، بعد خود پوستر.
func close() -> void:
	if is_instance_valid(reader):
		reader.finish(false)
		reader = null
	else:
		_choose("")


func _process(delta: float) -> void:
	_clock += delta
	var calm: bool = SettingsStore.light()
	if calm:
		return
	var sway: Vector2 = Vector2(sin(_clock * 0.4), cos(_clock * 0.31)) * _wide_now # صحنه و قهرمان جدا تکان می‌خورند: عمق
	_back.position = sway * Vector2(0.018, 0.008)
	_front.position = sway * Vector2(-0.009, -0.004)


func _line(text: String, font_size: int, color: Color) -> Label:
	var l: Label = StoryDialogue.label(font_size, color)
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _wide(key: String, variation: StringName) -> Button:
	var b: Button = Button.new()
	b.text = key
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 34)
	UiMotion.add_press_bounce(b)
	return b
