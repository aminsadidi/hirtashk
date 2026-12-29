class_name HallScreen
extends SubScreen
## «تالار پهلوان»: صفحه‌ی خود بازیکن؛ نقاشی کارت دلخواه، نام و لقب، آمار، نشان‌ها و نبردهای ضبط‌شده.

const PATH: String = "res://scenes/hall/hall_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const FADED: Shader = preload("res://assets/shaders/faded_page.gdshader")
const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const STAGE_HEIGHT: float = 520.0
const COLUMNS: int = 3
const BADGE: Vector2 = Vector2(190, 214)
const FACE: float = 132.0
const POSTER: Vector2 = Vector2(200, 290)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.45, 0.9, 0.82)
const GREY: Color = Color(0.62, 0.64, 0.74)
const LOSS: Color = Color(1.0, 0.55, 0.5)
const ROW_BG: Color = Color(0.05, 0.09, 0.24, 0.85)

var save: SaveData
var save_path: String = ""
var account_path: String = AccountStore.DEFAULT_PATH
var badges: Dictionary = {} # شناسه‌ی لقب -> Button
var on_open: Callable
var _stage: Control
var _bg: TextureRect
var _fg: TextureRect
var _hero_name: Label
var _title_line: Label
var _poster: LegendPoster
var _faces: Dictionary = {} # مسیر -> [TextureRect]های منتظر همان نقاشی

@onready var _list: VBoxContainer = %List
@onready var _back: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	TapScroll.pass_through(_scroll)
	save = PlayerData.load(save_path)
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	_build_stage()
	_build_stats()
	_build_legends()
	_build_badges()
	_build_battles()
	var warmup: ArtWarmup = ArtWarmup.new()
	warmup.loaded.connect(_show_face)
	add_child(warmup)
	warmup.start(Array(_faces.keys(), TYPE_STRING, "", null))
	UiMotion.play_intro([%Title, _scroll, _back])


func go_back() -> void:
	if is_instance_valid(_poster) and not _poster.is_queued_for_deletion():
		_poster.close() # برگشت اول پوستر را می‌بندد
		return
	super()


# ───────── نقاشی کارت دلخواه ─────────

func _build_stage() -> void:
	_stage = Panel.new()
	_stage.name = "Stage"
	_stage.custom_minimum_size = Vector2(0, STAGE_HEIGHT)
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_list.add_child(_stage)
	_bg = _picture(_stage)
	_fg = _picture(_stage)
	var shade: TextureRect = _picture(_stage)
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(0.02, 0.03, 0.12, 0.0), Color(0.02, 0.03, 0.12, 0.95)])
	var shade_art: GradientTexture2D = GradientTexture2D.new()
	shade_art.gradient = fade
	shade_art.fill_to = Vector2(0, 1)
	shade.texture = shade_art
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_top = 0.5
	var texts: VBoxContainer = VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_END
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", -6)
	_stage.add_child(texts)
	texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	var profile: Dictionary = AccountStore.load_from(account_path).profile
	var who: Label = _label(String(profile.get("name", tr("HALL_GUEST"))), 46, Color.WHITE, texts)
	who.name = "PlayerName"
	who.add_theme_font_override("font", TITLE_FONT)
	_title_line = _label("", 32, GOLD, texts)
	_title_line.name = "TitleLine"
	_hero_name = _label("", 23, TEAL, texts)
	if not profile.is_empty():
		var medal: TextureRect = TextureRect.new()
		medal.texture = LeagueCard.medal_art(League.RANKS[League.index_of(int(profile["rating"]))]["id"])
		medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(medal)
		medal.position = Vector2(12, 12)
		medal.size = Vector2(110, 110)
	for step: int in [-1, 1]: # چپ = بعدی، چون فارسی از راست به چپ ورق می‌خورد
		var arrow: Button = Button.new()
		arrow.name = "Next" if step < 0 else "Prev"
		arrow.text = "‹" if step < 0 else "›"
		arrow.text_direction = Control.TEXT_DIRECTION_LTR # وگرنه نشانه وارونه می‌شود
		arrow.theme_type_variation = &"SmallButton"
		arrow.add_theme_font_size_override("font_size", 44)
		arrow.mouse_filter = Control.MOUSE_FILTER_PASS
		arrow.pressed.connect(turn_page.bind(-step))
		UiMotion.add_press_bounce(arrow)
		_stage.add_child(arrow)
		arrow.anchor_left = 0.0 if step < 0 else 1.0
		arrow.anchor_right = arrow.anchor_left
		arrow.anchor_top = 0.45
		arrow.anchor_bottom = 0.45
		arrow.offset_left = 12.0 if step < 0 else -88.0
		arrow.offset_right = arrow.offset_left + 76.0
		arrow.offset_top = -40.0
		arrow.offset_bottom = 40.0
	var edge: Panel = Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", _box(Color.TRANSPARENT, GOLD, 3, 22))
	_stage.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_hero()


func _show_hero() -> void:
	var hall: Dictionary = Honours.state(save)
	var id: String = hall["fav"]
	if id.is_empty(): # ذخیره‌ی آسیب‌دیده و بی‌کارت
		return
	var tier: int = CardLook.art_tier(save.player.collection.level_of(id))
	_bg.texture = CardLook.tier_art(id, tier, "bg")
	_fg.texture = CardLook.tier_art(id, tier, "fg")
	_title_line.text = tr("HALL_TITLE_" + String(hall["title"]).to_upper()) if hall["title"] != "" else tr("HALL_NO_TITLE")
	_hero_name.text = tr("HALL_WITH_FMT") % (save.player.db.cards[id] as CardDef).name_fa


## کارت دلخواه را یکی جلو یا عقب می‌برد و نگه می‌دارد.
func turn_page(step: int) -> void:
	save = PlayerData.load(save_path) # شاید خریدی تازه بازیابی شده باشد
	var ids: Array[String] = Honours.owned(save.player)
	if ids.is_empty():
		return
	Honours.set_fav(save, ids[posmod(ids.find(Honours.state(save)["fav"]) + step, ids.size())])
	PlayerData.save(save, save_path)
	Sfx.play("card_move")
	_show_hero()
	for art: TextureRect in [_bg, _fg]:
		art.modulate.a = 0.0
		art.create_tween().tween_property(art, "modulate:a", 1.0, 0.25)


# ───────── آمار و نشان‌ها ─────────

func _build_stats() -> void:
	var book: Dictionary = HeroBook.state(save.missions)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_list.add_child(row)
	for item: Array in [["HALL_STAT_BATTLES", book["battles"]], ["HALL_STAT_WON", book["won"]], ["HALL_STAT_BEST", book["best"]]]:
		var cell: PanelContainer = PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.add_theme_stylebox_override("panel", _box(ROW_BG, Color(GOLD, 0.45), 2, 18, 8))
		row.add_child(cell)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", -8)
		cell.add_child(box)
		_label(Fa.digits(item[1]), 40, GOLD, box).add_theme_font_override("font", TITLE_FONT)
		_label(tr(item[0]), 22, GREY, box)


func _build_badges() -> void:
	_heading("HALL_HONOURS")
	var grid: GridContainer = GridContainer.new()
	grid.name = "Badges"
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_list.add_child(grid)
	var now: Dictionary = Honours.stats(save)
	for h: Dictionary in Honours.ALL:
		var b: Button = _badge(h, now)
		badges[h["id"]] = b
		grid.add_child(b)
	_mark_title()


func _badge(h: Dictionary, now: Dictionary) -> Button:
	var done: bool = Honours.earned(h, now)
	var b: Button = Button.new()
	b.name = "Badge_" + String(h["id"])
	b.custom_minimum_size = BADGE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(wear.bind(h["id"]))
	UiMotion.add_press_bounce(b)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -2)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var coin: Panel = Panel.new() # نقاشی در قاب گرد
	coin.custom_minimum_size = Vector2(FACE, FACE)
	coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	coin.add_theme_stylebox_override("panel", _box(Color(0.1, 0.13, 0.34), Color.TRANSPARENT, 0, int(FACE / 2.0)))
	box.add_child(coin)
	for layer: String in ["bg", "fg"]:
		var art: TextureRect = _picture(coin)
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = FADED
		mat.set_shader_parameter("life", 1.0 if done else 0.0)
		art.material = mat
		_await_face(CardLook.tier_art_path(h["art"], 1, layer), art)
	_label(tr("HALL_TITLE_" + String(h["id"]).to_upper()), 25, GOLD if done else GREY, box)
	_label(tr("HALL_EARNED") if done else tr("HALL_PROGRESS_FMT") % [Fa.digits(now[h["stat"]]), Fa.digits(h["need"])], 22, TEAL if done else GREY, box)
	return b


## لقب به‌دست‌آمده را بر نام می‌گذارد؛ لقب بسته راهش را می‌گوید.
func wear(id: String) -> void:
	save = PlayerData.load(save_path) # شاید خریدی تازه بازیابی شده باشد
	var h: Dictionary = Honours.by_id(id)
	if not Honours.set_title(save, id):
		Juice.toast(self, tr("HALL_HOW_" + String(h["stat"]).to_upper()) % Fa.digits(h["need"]), GREY)
		return
	PlayerData.save(save, save_path)
	Sfx.play("select")
	_show_hero()
	_mark_title()


func _mark_title() -> void:
	var worn: String = Honours.state(save)["title"]
	for id: String in badges:
		var on: bool = id == worn
		for look: String in ["normal", "hover", "pressed", "focus"]:
			(badges[id] as Button).add_theme_stylebox_override(look, _box(Color(0.2, 0.15, 0.08, 0.9) if on else ROW_BG, GOLD if on else Color(GREY, 0.4), 4 if on else 2, 18))


func _show_face(path: String, art: Texture2D) -> void:
	for frame: TextureRect in _faces[path]:
		frame.texture = art
		frame.modulate.a = 0.0
		frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.25)


## یک نقاشی شاید هم روی نشان باشد و هم روی چند پوستر.
func _await_face(path: String, frame: TextureRect) -> void:
	if not _faces.has(path):
		_faces[path] = []
	(_faces[path] as Array).append(frame)


# ───────── پیروزی‌های ماندگار ─────────

func _build_legends() -> void:
	_heading("LEGEND_HALL")
	var all: Array[Dictionary] = LegendWin.list(save.missions).filter(func(e: Dictionary) -> bool: return save.player.db.cards.has(e["hero"]))
	if all.is_empty():
		_label(tr("LEGEND_HALL_EMPTY"), 24, GREY, _list).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var shelf: ScrollContainer = ScrollContainer.new()
	shelf.name = "Legends"
	shelf.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	shelf.custom_minimum_size = Vector2(0, POSTER.y)
	shelf.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(shelf)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	shelf.add_child(row)
	for e: Dictionary in all:
		row.add_child(_small_poster(e))


func _small_poster(e: Dictionary) -> Button:
	var b: Button = Button.new()
	b.name = "Legend"
	b.custom_minimum_size = POSTER
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	for look: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(look, _box(ROW_BG, GOLD, 3, 18))
	b.pressed.connect(open_legend.bind(e))
	UiMotion.add_press_bounce(b)
	for layer: String in ["bg", "fg"]:
		_await_face(CardLook.tier_art_path(e["hero"], CardLook.art_tier(save.player.collection.level_of(e["hero"])), layer), _picture(b))
	var shade: TextureRect = _picture(b)
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(0.02, 0.03, 0.12, 0.0), Color(0.02, 0.03, 0.12, 0.95)])
	var shade_art: GradientTexture2D = GradientTexture2D.new()
	shade_art.gradient = fade
	shade_art.fill_to = Vector2(0, 1)
	shade.texture = shade_art
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_top = 0.45
	var texts: VBoxContainer = VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_END
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", -4)
	b.add_child(texts)
	texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	_label(tr("LEGEND_WHY_" + String(e["why"]).to_upper()), 27, GOLD, texts).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(LegendPoster.date_text(int(e["at"])), 21, Color.WHITE, texts)
	var edge: Panel = Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", _box(Color.TRANSPARENT, GOLD, 3, 18))
	b.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b


func open_legend(e: Dictionary) -> void:
	if is_instance_valid(_poster):
		return
	Sfx.play("select")
	var profile: Dictionary = AccountStore.load_from(account_path).profile
	_poster = LegendPoster.make(e, String(profile.get("name", "")), CardLook.art_tier(save.player.collection.level_of(e["hero"])))
	add_child(_poster)


# ───────── نبردهای ضبط‌شده ─────────

func _build_battles() -> void:
	var all: Array[Dictionary] = ReplayStore.all()
	var best: Array[Dictionary] = ReplayStore.best_of(all)
	if not best.is_empty():
		_heading("HALL_BEST")
		for r: Dictionary in best:
			_battle_row(r)
	_heading("HALL_RECENT")
	if all.is_empty():
		_label(tr("HALL_NO_BATTLES"), 25, GREY, _list)
	for r: Dictionary in all.slice(0, ReplayStore.KEEP_RECENT):
		_battle_row(r)


func _battle_row(r: Dictionary) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", _box(ROW_BG, Color(GOLD, 0.45), 2, 18, 12))
	_list.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	var winner: int = int(r["winner"])
	var won: bool = winner == 0
	var foe: String = String(r.get("opponent", ""))
	var top: Label = _label(tr("HALL_WON_FMT" if won else ("HALL_LOST_FMT" if winner == 1 else "HALL_DRAW_FMT")) % foe, 28, GOLD if won else (LOSS if winner == 1 else GREY), texts)
	var hero: CardDef = save.player.db.cards.get(r.get("hero", ""))
	var note: Label = _label(tr("HALL_HERO_FMT") % hero.name_fa if hero != null else tr("HALL_NO_HERO"), 23, GREY, texts)
	for l: Label in [top, note]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
	var b: Button = Button.new()
	b.name = "Watch"
	b.text = "REPLAY_BUTTON"
	b.custom_minimum_size = Vector2(150, 76)
	b.add_theme_font_size_override("font_size", 27)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(watch.bind(r))
	UiMotion.add_press_bounce(b)
	row.add_child(b)


func watch(r: Dictionary) -> void:
	Sfx.play("select")
	ReplaySession.next = r
	ReplaySession.back_to = PATH
	if on_open.is_valid():
		on_open.call(BOARD_SCENE)
		return
	ScreenTransition.go(get_tree(), BOARD_SCENE)


# ───────── ابزار ─────────

func _heading(key: String) -> void:
	var l: Label = _label(tr(key), 34, Color.WHITE, _list)
	l.add_theme_font_override("font", TITLE_FONT)


func _label(text: String, font_size: int, color: Color, parent: Node) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _picture(parent: Node) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


func _box(fill: Color, edge: Color, width: int, radius: int, margin: int = 0) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = fill
	b.draw_center = fill.a > 0.0
	b.border_color = edge
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	return b
