class_name OccasionPoster
extends LightOffer
## پوستر تمام‌صفحه‌ی مناسبت: نقاشی قهرمان با دوربین آرام، بارش همان روز، نام بزرگ، دلیل تاریخی و پنج بخش داستان.
## در هر مناسبت یک بار خودش باز می‌شود و بعد با کاشی خانه. پاسخ‌ها: "fight"، "shop"، "".

const GOLD: Color = Color(1.0, 0.86, 0.5)
const CREAM: Color = Color(1.0, 0.97, 0.9)
const TEAL: Color = Color(0.62, 0.92, 0.88)
const TITLE_SIZE: int = 96
const TITLE_MIN: int = 60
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
var _back: CinemaLayer
var _hero: CinemaLayer
var _rays: TextureRect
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
	_hero.zoom = 0.9
	_hero.create_tween().tween_property(_hero, "zoom", 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_picture(id: String) -> void:
	var sky: Array = OccasionLook.colors(id)
	var ink: ColorRect = ColorRect.new()
	ink.color = (sky[0] as Color).darkened(0.3)
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.mouse_filter = Control.MOUSE_FILTER_STOP
	_back = CinemaLayer.make(self, OccasionLook.back(id, occasion["card"]), 0.3)
	_back.fx("grade", Color(0.62, 0.62, 0.66).lerp(sky[2], 0.22))
	_rays = TextureRect.new() # هاله‌ی رنگ مناسبت پشت قهرمان
	var g: GradientTexture2D = GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 256
	g.height = 256
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.gradient.colors = PackedColorArray([Color(sky[4], 0.6), Color(sky[2], 0.24), Color(sky[2], 0.0)])
	_rays.texture = g
	_rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.size = Vector2.ONE * size.x * 1.5
	_rays.position = Vector2(size.x * 0.5, size.y * 0.32) - _rays.size * 0.5
	add_child(_rays)
	var behind: CPUParticles2D = OccasionLook.rain(self, id, size, 0.6)
	if behind != null:
		behind.modulate = Color(0.75, 0.75, 0.8, 0.8)
	var art: Texture2D = OccasionLook.figure(id, occasion["card"])
	var width: float = minf(1.08, size.y * 0.66 / (size.x * art.get_height() / art.get_width()))
	_hero = CinemaLayer.make(self, art, 0.9, Vector2(0.5, 0.365), width)
	_hero.name = "Hero"
	_hero.fx("fade_bottom", 1.0)
	_hero.fx("sway", 0.004)
	var shade: TextureRect = TextureRect.new()
	var s: GradientTexture2D = GradientTexture2D.new()
	s.fill_to = Vector2(0, 1)
	s.width = 4
	s.height = 256
	s.gradient = Gradient.new()
	var dark: Color = (sky[0] as Color).darkened(0.35)
	s.gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.42, 0.64, 1.0])
	s.gradient.colors = PackedColorArray([Color(dark, 0.8), Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.9), Color(dark, 0.98)])
	shade.texture = s
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	OccasionLook.rain(self, id, size, 0.5)
	var frame: Panel = Panel.new() # قاب نازک طلایی پوستر
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(GOLD, 0.55)
	line.set_border_width_all(3)
	line.set_corner_radius_all(22)
	frame.add_theme_stylebox_override("panel", line)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)


func _build_words(id: String) -> void:
	var up: String = id.to_upper()
	var close_button: Button = Button.new()
	close_button.name = "PosterClose"
	close_button.text = "COMMON_CLOSE"
	close_button.theme_type_variation = &"GhostButton"
	close_button.add_theme_font_size_override("font_size", 28)
	close_button.pressed.connect(_choose.bind(""))
	add_child(close_button)
	close_button.position = Vector2(SIDE, 52)
	close_button.size = Vector2(150, 64)
	UiMotion.add_press_bounce(close_button)
	var days: Label = _line(tr("OCCASION_LEFT_FMT") % Fa.digits(occasion["left"]) if int(occasion["left"]) > 1 else tr("OCCASION_LAST_DAY"), 30, TEAL)
	days.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(days)
	days.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	days.offset_left = 220
	days.offset_right = -SIDE
	days.offset_top = 58
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Words"
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.anchor_right = 1.0
	column.anchor_top = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = SIDE
	column.offset_right = -SIDE
	column.offset_bottom = -44
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var title: Label = _line(tr("OCCASION_" + up), TITLE_SIZE, GOLD)
	title.name = "PosterTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_constant_override("outline_size", 22)
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	var font: Font = title.get_theme_font("font")
	var side: int = TITLE_SIZE
	while side > TITLE_MIN and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, side).x > size.x - SIDE * 2.0 - 20.0:
		side -= 4
	title.add_theme_font_size_override("font_size", side)
	column.add_child(title)
	column.add_child(Ornament.new())
	column.add_child(_line(tr("OCCASION_WHY_" + up), 30, CREAM))
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	for i: int in OccasionPath.PARTS:
		var b: Button = Button.new()
		b.name = "Part%d" % (i + 1)
		b.custom_minimum_size = MEDAL
		b.text = Fa.digits(i + 1)
		b.add_theme_font_override("font", StoryDialogue.FONT)
		b.add_theme_font_size_override("font_size", 46)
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
	for b: Button in [fight, shop]:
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
			var box: StyleBoxFlat = HomeUi.box(Color(0.96, 0.7, 0.24) if ready else Color(0.05, 0.05, 0.14, 0.85), edge, int(MEDAL.x * 0.5), 5)
			if ready:
				box.shadow_color = Color(1.0, 0.75, 0.3, 0.5)
				box.shadow_size = 14
			medals[i].add_theme_stylebox_override(state, box)
		for part: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			medals[i].add_theme_color_override(part, Color(0.25, 0.1, 0.02) if ready else (GOLD if i < opened else Color(1, 1, 1, 0.45)))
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
	var camera: Vector2 = Vector2.ZERO if calm else Vector2(sin(_clock * 0.4) * 0.016, cos(_clock * 0.31) * 0.008)
	_back.frame(size, camera, 1.04, _clock)
	_hero.frame(size, camera, 1.0, _clock)
	if not calm:
		_rays.modulate.a = 0.85 + 0.15 * sin(_clock * 1.3)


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
	b.custom_minimum_size = Vector2(0, 92)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 34)
	UiMotion.add_press_bounce(b)
	return b
