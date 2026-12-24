class_name BookScreen
extends SubScreen
## «دفتر یاد»: صفحه‌ی هر پهلوان با برد گرفتن همراه او رنگ می‌گیرد؛ بالای آن آمار نبردهای بازیکن.

const PATH: String = "res://scenes/book/book_screen.tscn"
const FADED: Shader = preload("res://assets/shaders/faded_page.gdshader")
const COLUMNS: int = 3
const PAGE: Vector2 = Vector2(190, 285)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const GREY: Color = Color(0.62, 0.64, 0.74)

var save: SaveData
var save_path: String = ""
var pages: Dictionary = {} # شناسه -> Button
var _art: Dictionary = {} # مسیر -> نقاشی خوانده‌شده
var _frames: Dictionary = {} # مسیر -> TextureRect منتظر

@onready var _list: VBoxContainer = %List
@onready var _status: Label = %StatusLabel
@onready var _rules: Label = %RulesLabel
@onready var _back: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	TapScroll.pass_through(get_node("%Scroll") as ScrollContainer)
	save = PlayerData.load(save_path)
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	_rules.text = tr("BOOK_RULES_FMT") % Fa.digits(HeroBook.NEED)
	_build()
	var warmup: ArtWarmup = ArtWarmup.new() # نقاشی‌ها یکی‌یکی پدیدار می‌شوند، به جای مکث هنگام باز شدن
	warmup.loaded.connect(_show_art)
	add_child(warmup)
	warmup.start(Array(_frames.keys(), TYPE_STRING, "", null))
	UiMotion.play_intro([%Title, _status, _rules, _scroll, _back])


## پهلوان‌ها به ترتیب دوره و نام؛ سربازهای بی‌نام صفحه ندارند.
static func heroes() -> Array[String]:
	var out: Array[String] = []
	var db: ContentDb = PlayerData.content()
	for era: String in ["myth", "kings", "modern"]:
		var ids: Array = db.cards.keys()
		ids.sort()
		for id: String in ids:
			var def: CardDef = db.cards[id]
			if def.kind == "hero" and def.era == era:
				out.append(id)
	return out


func _build() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	pages.clear()
	_frames.clear()
	var s: Dictionary = HeroBook.state(save.missions)
	var ids: Array[String] = heroes()
	var living: int = ids.filter(func(id: String) -> bool: return HeroBook.alive(s, id)).size()
	_status.text = "%s\n%s" % [tr("BOOK_ALIVE_FMT") % [Fa.digits(living), Fa.digits(ids.size())],
		tr("BOOK_STATS_FMT") % [Fa.digits(s["battles"]), Fa.digits(s["won"]), Fa.digits(s["best"])]]
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_list.add_child(grid)
	for id: String in ids:
		grid.add_child(_page(id, s))


func _page(id: String, s: Dictionary) -> Button:
	var life: float = float(HeroBook.wins_of(s, id)) / HeroBook.NEED
	var waiting: bool = HeroBook.ready(s, id)
	var page: Button = Button.new()
	page.name = "Page_" + id
	page.custom_minimum_size = PAGE
	page.clip_contents = true
	page.layout_direction = Control.LAYOUT_DIRECTION_LTR
	for layer: String in ["bg", "fg"]:
		var art: TextureRect = TextureRect.new()
		var path: String = CardLook.tier_art_path(id, 1, layer)
		art.texture = _art.get(path)
		_frames[path] = art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = FADED
		mat.set_shader_parameter("life", life)
		art.material = mat
		page.add_child(art)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.1, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.7
	page.add_child(shade)
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", GOLD if life >= 1.0 else GREY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.anchor_top = 0.7
	label.add_theme_constant_override("line_spacing", -4)
	var name_fa: String = (PlayerData.content().cards[id] as CardDef).name_fa
	label.text = "%s\n%s" % [name_fa, tr("BOOK_TAKE_FMT") % Fa.digits(HeroBook.COINS) if waiting
		else (tr("BOOK_LIVES") if life >= 1.0 else tr("BOOK_WINS_FMT") % [Fa.digits(HeroBook.wins_of(s, id)), Fa.digits(HeroBook.NEED)])]
	page.add_child(label)
	var edge: Panel = Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.add_theme_stylebox_override("panel", _edge(GOLD if life >= 1.0 else Color(GREY, 0.5), 5 if waiting else 3))
	page.add_child(edge)
	page.disabled = not waiting
	if waiting:
		page.pressed.connect(take.bind(id))
		UiMotion.add_press_bounce(page)
		UiMotion.nudge(page, true)
	pages[id] = page
	return page


func _show_art(path: String, art: Texture2D) -> void:
	_art[path] = art
	var frame: TextureRect = _frames[path]
	frame.texture = art
	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.25)


func take(id: String) -> void:
	save = PlayerData.load(save_path) # شاید خریدی تازه بازیابی شده باشد
	var got: Dictionary = HeroBook.claim(HeroBook.state(save.missions), id, save.player)
	if got.is_empty() or PlayerData.save(save, save_path) != OK:
		return
	Sfx.play("gem" if int(got["gems"]) > 0 else "coin")
	var at: int = _scroll.scroll_vertical
	_build()
	_scroll.set_deferred("scroll_vertical", at)
	Juice.burst(self, pages[id], GOLD)
	if int(got["gems"]) > 0:
		_status.text = tr("BOOK_GEMS_FMT") % Fa.digits(got["gems"])


func _edge(color: Color, width: int) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = color
	b.set_border_width_all(width)
	b.set_corner_radius_all(10)
	return b
