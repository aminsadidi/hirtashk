class_name LegendPoster
extends PictureCard
## پوستر یک «پیروزی ماندگار»: نقاشی بلند پهلوان، دلیل ماندگاری، تاریخ و نتیجه‌ی سنگرها. در تالار می‌ماند و در گالری ذخیره می‌شود.

const LOGO: Texture2D = preload("res://assets/brand/logo.webp")
const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const ART_BOTTOM: float = 980.0
## این‌قدر از نقاشی بالای پوستر بیرون می‌ماند، تا چهره بالای نوشته‌ها باشد.
const ART_TOP: float = -150.0
const WON: Color = Color(1.0, 0.85, 0.4)
const LOST: Color = Color(0.72, 0.74, 0.86)

var _entry: Dictionary
var _player: String
var _tier: int


static func make(entry: Dictionary, player: String, tier: int) -> LegendPoster:
	var p: LegendPoster = LegendPoster.new()
	p.name = "LegendPoster"
	p._entry = entry
	p._player = player
	p._tier = tier
	p._build(["LEGEND_POSTER_HINT", "KEYCARD_SAVE", "COMMON_BACK"])
	return p


## «۸ دی ۱۴۰۵» از زمان یونیکس به وقت ایران.
static func date_text(at: int) -> String:
	@warning_ignore("integer_division")
	var d: Dictionary = Jalali.from_day((at + 12600) / 86400)
	return TranslationServer.translate("LEGEND_DATE_FMT") % [Fa.digits(d["day"]), TranslationServer.translate("MONTH_%d" % int(d["month"])), Fa.digits(d["year"])]


func _paint(root: Control) -> void:
	_add_back(root, INK)
	for layer: String in ["bg", "fg"]:
		var art: Texture2D = CardLook.tier_art(_entry["hero"], _tier, layer)
		if art != null:
			_fit(_add_art(root, art, ART_BOTTOM), 0, ART_TOP, CARD.y - ART_TOP - CARD.x * 1.5)
	_add_fade(root, INK, 470, 900)
	var floor_rect: ColorRect = ColorRect.new()
	floor_rect.color = INK
	root.add_child(floor_rect)
	_fit(floor_rect, 0, 899, 0)
	_add_frame(root)
	var inner: Panel = Panel.new()
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(GOLD, 0.55)
	line.set_border_width_all(2)
	line.set_corner_radius_all(22)
	inner.add_theme_stylebox_override("panel", line)
	root.add_child(inner)
	_fit(inner, 34, 34, 34)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 2)
	root.add_child(box)
	_fit(box, 60, 500, 138)
	_plain(tr("LEGEND_TITLE"), 34, box, Color(0.6, 0.95, 0.9))
	var why: Label = _plain(tr("LEGEND_WHY_" + String(_entry["why"]).to_upper()), 84, box, GOLD)
	why.add_theme_font_override("font", TITLE_FONT)
	var def: CardDef = ContentDb.shared().cards.get(_entry["hero"])
	var who: String = _player if not _player.is_empty() else tr("HALL_GUEST")
	_plain(tr("LEGEND_LINE_FMT") % [who, def.name_fa if def != null else ""], 40, box, Color.WHITE)
	if not String(_entry["foe"]).is_empty():
		_plain(tr("LEGEND_FOE_FMT") % _entry["foe"], 32, box, Color(0.82, 0.83, 0.92))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for place: Array in _entry["score"]:
		_add_place(row, place)
	_plain(date_text(int(_entry["at"])), 30, box, Color(GOLD, 0.9))
	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(logo)
	_fit(logo, 330, 1058, 44)


func _plain(text: String, font_size: int, box: Container, color: Color) -> Label:
	var l: Label = _label(text, font_size, box, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_color_override("font_outline_color", Color(INK, 0.95))
	l.add_theme_constant_override("outline_size", 10)
	return l


func _add_place(row: HBoxContainer, place: Array) -> void:
	var color: Color = WON if int(place[1]) > int(place[2]) else LOST
	var cell: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.8), 0.8)
	style.border_color = Color(color, 0.7)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(8)
	cell.add_theme_stylebox_override("panel", style)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.custom_minimum_size = Vector2(230, 0)
	row.add_child(cell)
	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 0)
	cell.add_child(inner)
	var loc: LocationDef = ContentDb.shared().locations.get(place[0])
	_plain(loc.name_fa if loc != null else tr("COMMON_HIDDEN_NAME"), 26, inner, color)
	_plain(tr("VICTORYCARD_SCORE_FMT") % [Fa.digits(place[1]), Fa.digits(place[2])], 36, inner, Color.WHITE)
