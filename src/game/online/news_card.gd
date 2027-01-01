class_name NewsCard
extends LightOffer
## پیامی که چاپار می‌آورد: نقاشی تمام‌صفحه و نامه‌ای که باز می‌شود. پنج پیام: نسخه‌ی تازه، پیام صاحب بازی، هدیه‌ی پشتیبانی، خبر حدس رمز و (فقط یک بار، بی‌هیچ جایزه‌ای) دعوت به نظر دادن در مایکت.

## پس از این تعداد برد و پایان فصل اول؛ وقتی بازیکن بازی را واقعاً شناخته است.
const RATE_WINS: int = 25

const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const SCROLL: Shader = preload("res://assets/shaders/letter_scroll.gdshader")
const INK: Color = Color(0.03, 0.04, 0.13)
const LAPIS: Color = Color(0.09, 0.2, 0.46)
const WORDS: Color = Color(0.24, 0.14, 0.07)
const RUST: Color = Color(0.62, 0.2, 0.12)
const CARDS: String = "res://assets/art/cards/"
## صحنه‌ی هر پیام: زمینه، پیکره، و جایی از پیکره (کسر بلندی) که لبه‌ی نامه رویش می‌آید؛ آخری: چسبیده به چپ یا وسط (شنل بریده‌ی نقاشی از لبه‌ی صفحه بیرون بماند).
const SCENES: Dictionary[String, Array] = {
	"gift": [CARDS + "chapar_t2_bg.jpg", CARDS + "chapar_t2_fg.webp", 0.62, 0.0],
	"note": [CARDS + "chapar_t3_bg.jpg", CARDS + "chapar_t3_fg.webp", 0.66, 0.0],
	"update": [CARDS + "chapar_t4_bg.jpg", CARDS + "chapar_t4_fg.webp", 0.62, 0.5],
	"guess": [CARDS + "javidan_t3_bg.jpg", CARDS + "javidan_t3_fg.webp", 0.66, 0.5],
	"rate": ["res://assets/art/locations/takht_jamshid.jpg", "res://assets/brand/home_hirtashk.webp", 0.7, 0.5],
}
const SIDE: float = 34.0
const OPEN_SECONDS: float = 0.55
## متن بلندتر از این ریزتر می‌شود تا چهره‌ی پیک زیر نامه نرود.
const LONG_TEXT: int = 200

var kind: String = ""
var gift: Dictionary = {}
var _texts: Array[String] = []
var _on_yes: Callable
var _scene: Control
var _figure: TextureRect
var _back: TextureRect
var _fade: TextureRect
var _column: VBoxContainer
var _letter: PanelContainer
var _paper: ShaderMaterial
var _written: Array[CanvasItem] = []
var _prizes: Array[Control] = []
var _closing: bool = false


## open_password: صفحه‌ی حساب را روی فرم تغییر رمز باز می‌کند.
static func due(settings: SettingsStore, save: SaveData, open_password: Callable = Callable()) -> NewsCard:
	if GameNews.fresh_guesses() > 0:
		var text: String = TranslationServer.translate("NEWS_GUESS_TEXT_FMT") % Fa.digits(GameNews.fresh_guesses())
		return _make("guess", ["NEWS_GUESS_TITLE", text, "ACCOUNT_CHANGE_PASS", "NEWS_GUESS_ME"], open_password)
	if not GameNews.next_gift().is_empty():
		return _gift_card(GameNews.next_gift())
	if GameNews.fresh_update():
		var old: bool = GameNews.too_old_online()
		return _make("update", ["NEWS_UPDATE_TITLE", "NEWS_UPDATE_MUST" if old else "NEWS_UPDATE_TEXT", "NEWS_UPDATE_YES", "NEWS_LATER"], GameNews.open_store_page)
	var note: Dictionary = GameNews.fresh_note()
	if not note.is_empty():
		return _make("note", [str(note["title"]), str(note["text"]), "NEWS_SEEN", ""], Callable())
	if not settings.rate_asked and save.story_khan >= StoryData.KHAN_COUNT and save.wins >= RATE_WINS:
		return _make("rate", ["RATE_TITLE", "RATE_TEXT", "RATE_YES", "RATE_NO"], GameNews.open_store_comments)
	return null


static func _make(which: String, texts: Array[String], yes_action: Callable) -> NewsCard:
	var card: NewsCard = NewsCard.new()
	card.kind = which
	card._texts = texts
	card._on_yes = yes_action
	return card


static func _gift_card(g: Dictionary) -> NewsCard:
	var text: String = ""
	if not str(g["note"]).is_empty():
		text = str(g["note"])
	else:
		text = TranslationServer.translate("NEWS_GIFT_TEXT")
	var card: NewsCard = _make("gift", ["NEWS_GIFT_TITLE", text, "NEWS_GIFT_YES", ""], Callable())
	card.gift = g
	return card


func _ready() -> void:
	name = "NewsCard"
	theme = StoryDialogue.THEME
	z_index = 40
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size if size.y < 100.0 else size
	_build_scene()
	_build_letter()
	resized.connect(_place)
	_column.resized.connect(_place)
	_place.call_deferred()
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	_remember(settings)
	settings.save_to(settings_path)
	_arrive()


func _build_scene() -> void:
	var ink: ColorRect = ColorRect.new()
	ink.color = INK
	ink.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene = Control.new()
	_scene.clip_contents = true
	_scene.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scene)
	_back = _picture(SCENES[kind][0])
	_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_figure = _picture(SCENES[kind][1])
	_figure.name = "Messenger"
	_fade = _picture("")
	var g: GradientTexture2D = GradientTexture2D.new()
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 128
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.85])
	g.gradient.colors = PackedColorArray([Color(INK, 0.0), INK])
	_fade.texture = g


func _picture(path: String) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = ArtPacks.texture(path) if not path.is_empty() else null
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(r)
	return r


func _build_letter() -> void:
	_column = VBoxContainer.new()
	_column.name = "Letter"
	_column.add_theme_constant_override("separation", 16)
	add_child(_column)
	_column.anchor_right = 1.0
	_column.anchor_top = 1.0
	_column.anchor_bottom = 1.0
	_column.offset_left = SIDE
	_column.offset_right = -SIDE
	_column.offset_bottom = -44
	_column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_letter = PanelContainer.new()
	var plain: StyleBoxTexture = StyleBoxTexture.new()
	var dot: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	dot.fill(Color.WHITE)
	plain.texture = ImageTexture.create_from_image(dot)
	plain.content_margin_left = 82
	plain.content_margin_right = 82
	plain.content_margin_top = 76
	plain.content_margin_bottom = 78
	_letter.add_theme_stylebox_override("panel", plain)
	_paper = ShaderMaterial.new()
	_paper.shader = SCROLL
	_letter.material = _paper
	_letter.resized.connect(func() -> void: _paper.set_shader_parameter("room", _letter.size))
	_column.add_child(_letter)
	var words: VBoxContainer = VBoxContainer.new()
	words.add_theme_constant_override("separation", 10)
	_letter.add_child(words)
	_line(tr("NEWS_TAG_" + kind.to_upper()), 24, RUST, words)
	var title: Label = _line(tr(_texts[0]), 46, LAPIS, words)
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_constant_override("line_spacing", -10)
	var hello: String = _hello()
	if not hello.is_empty():
		_line(hello, 28, WORDS, words)
	var text: String = tr(_texts[1])
	_line(text, 28 if text.length() <= LONG_TEXT else 25, WORDS, words).name = "NewsText"
	if kind == "gift":
		_add_prizes(words)
	if kind in ["gift", "note"]:
		_line(tr("NEWS_SIGN"), 26, RUST, words)
	yes = _button(_texts[2], _column)
	yes.theme_type_variation = &"PrimaryButton"
	yes.pressed.connect(_answer.bind(true))
	no = _button(_texts[3], _column)
	no.custom_minimum_size.y = 76
	no.visible = not _texts[3].is_empty()
	no.pressed.connect(_answer.bind(false))
	_written.append_array(words.get_children())


## نامه‌های خودمان با نام بازیکن شروع می‌شوند، اگر نامی برای خودش گذاشته باشد.
func _hello() -> String:
	if not kind in ["gift", "note"]:
		return ""
	var profile: Dictionary = AccountStore.load_from().profile
	return tr("NEWS_HELLO_FMT") % str(profile["name"]) if profile.get("named", false) else tr("NEWS_HELLO")


func _add_prizes(words: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Prizes"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	words.add_child(row)
	for prize: Array in [["coins", "NEWS_GIFT_COINS_FMT", Color(1.0, 0.86, 0.45)], ["gems", "NEWS_GIFT_GEMS_FMT", Color(0.55, 1.0, 0.75)]]:
		var amount: int = int(gift.get(prize[0], 0))
		if amount <= 0:
			continue
		var tile: PanelContainer = PanelContainer.new()
		var look: StyleBoxFlat = StyleBoxFlat.new()
		look.bg_color = Color(0.07, 0.1, 0.28)
		look.border_color = Color(0.85, 0.63, 0.24)
		look.set_border_width_all(3)
		look.set_corner_radius_all(18)
		look.set_content_margin_all(12)
		look.shadow_color = Color(0.3, 0.16, 0.04, 0.45)
		look.shadow_size = 7
		look.shadow_offset = Vector2(0, 4)
		tile.add_theme_stylebox_override("panel", look)
		tile.custom_minimum_size.x = 196
		row.add_child(tile)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		tile.add_child(box)
		var icon: Control = RewardTile.gem() if prize[0] == "gems" else RewardTile.coin()
		icon.custom_minimum_size = Vector2(76, 76)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
		_line(tr(prize[1]) % Fa.digits(amount), 30, prize[2], box)
		tile.set_meta("kind", prize[0])
		_prizes.append(tile)


func _line(text: String, font_size: int, color: Color, box: Container) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(color, 0.0))
	l.add_theme_color_override("font_shadow_color", Color(color, 0.0))
	box.add_child(l)
	return l


## پیکره تا لبه‌ی نامه می‌ایستد؛ نامه‌ی بلند یا گوشی کوتاه، پیکره را کوچک‌تر می‌کند نه چهره را پنهان.
func _place() -> void:
	var edge: float = maxf(_column.position.y, size.y * 0.22)
	var tall: float = clampf((edge + 24.0) / float(SCENES[kind][2]), 420.0, size.x * 1.5)
	var pic: Vector2 = _figure.texture.get_size()
	_figure.size = Vector2(tall * pic.x / pic.y, tall)
	_figure.position = Vector2((size.x - _figure.size.x) * float(SCENES[kind][3]) - (10.0 if is_zero_approx(SCENES[kind][3]) else 0.0), edge + 24.0 - tall * float(SCENES[kind][2]))
	_figure.pivot_offset = _figure.size * Vector2(0.5, 0.6)
	_back.size = Vector2(size.x, edge + 260.0)
	_back.pivot_offset = _back.size * 0.5
	_scene.size = Vector2(size.x, edge + 250.0)
	_fade.position = Vector2(-2, edge - 50.0)
	_fade.size = Vector2(size.x + 4.0, 304.0)


## پیک می‌تازد و می‌رسد، طومار باز می‌شود و نوشته‌ها می‌آیند.
func _arrive() -> void:
	yes.disabled = false
	if SettingsStore.light():
		return
	modulate.a = 0.0
	_paper.set_shader_parameter("open", 0.0)
	for w: CanvasItem in _written:
		w.modulate.a = 0.0
	_back.scale = Vector2.ONE * 1.12
	_figure.scale = Vector2.ONE * 0.8
	_figure.rotation = 0.05
	var t: Tween = create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.22)
	t.parallel().tween_property(_back, "scale", Vector2.ONE * 1.02, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_figure, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_figure, "rotation", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var paper: Tween = create_tween()
	paper.tween_interval(0.3)
	paper.tween_callback(Sfx.play.bind("card_reveal"))
	paper.tween_method(func(v: float) -> void: _paper.set_shader_parameter("open", v), 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i: int in _written.size():
		create_tween().tween_property(_written[i], "modulate:a", 1.0, 0.25).set_delay(0.6 + i * 0.09)
	if kind == "gift":
		paper.tween_callback(Sfx.play.bind("reward"))


func _keys() -> Array[String]:
	return _texts


## دیده شد؛ حتی اگر بازی همین حالا بسته شود دوباره نمی‌آید (هدیه تا گرفتنش می‌ماند).
func _remember(settings: SettingsStore) -> void:
	match kind:
		"update":
			GameNews.mark("seen_version", str(GameNews.data()["latest"]))
		"note":
			GameNews.mark("seen_note", str(GameNews.data()["note"]["id"]))
		"guess":
			GameNews.guesses_told()
		"rate":
			settings.rate_asked = true


func _answer(wants: bool) -> void:
	if kind == "gift":
		if _closing:
			return
		_closing = true
		GameNews.pay_gift(StoryRun.save_path, gift) # اول ذخیره، بعد نمایش
		if not SettingsStore.light():
			_fly_prizes()
			return
	Sfx.play("coins" if kind == "gift" else ("select" if wants else "back"))
	queue_free()
	if wants and _on_yes.is_valid():
		_on_yes.call()


## سکه‌ها و زمردها از نامه به کیسه‌ی بالای صفحه می‌پرند، بعد نامه می‌رود.
func _fly_prizes() -> void:
	yes.disabled = true
	Haptics.buzz(30)
	var purse: Vector2 = Vector2(size.x * 0.62, 30.0)
	var sky: Control = Control.new() # چپ‌به‌راست، وگرنه جاها در زبان فارسی آینه می‌شوند
	sky.layout_direction = Control.LAYOUT_DIRECTION_LTR
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for tile: Control in _prizes:
		var gems: bool = tile.get_meta("kind") == "gems"
		Sfx.play("gem" if gems else "coins")
		var from: Vector2 = tile.get_global_rect().get_center() - global_position
		for i: int in 9:
			var bit: Control = RewardTile.gem() if gems else RewardTile.coin()
			sky.add_child(bit) # اول در صحنه، بعد جا: بیرون از صحنه جهت راست‌به‌چپ حساب می‌شود
			bit.custom_minimum_size = Vector2(46, 46)
			bit.size = Vector2(46, 46)
			bit.position = from - bit.size * 0.5
			var out: Vector2 = bit.position + Vector2.from_angle(TAU * i / 9.0) * 74.0
			var t: Tween = bit.create_tween()
			t.tween_property(bit, "position", out, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(bit, "position", purse, 0.38).set_delay(i * 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(bit, "modulate:a", 0.0, 0.1).set_delay(i * 0.03 + 0.3)
	var leave: Tween = create_tween()
	leave.tween_interval(0.75)
	leave.tween_property(self, "modulate:a", 0.0, 0.22)
	leave.tween_callback(queue_free)
