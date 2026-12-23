class_name VictoryCard
extends PictureCard
## «کارت پیروزی»: عکسی از برد با نقاشی پهلوان نبرد، نام بازیکن و نتیجه‌ی سنگرها؛ برای گالری و فرستادن برای دوستان.
## هیچ جایزه‌ای برای ذخیره یا فرستادنش داده نمی‌شود.

const LOGO: Texture2D = preload("res://assets/brand/logo.webp")
const ART_HEIGHT: float = 840.0
## نقاشی‌ها ۲ در ۳ هستند؛ این‌قدر از بالایشان بیرون می‌ماند تا کلاه و تاج بریده نشود.
const ART_TOP: float = -130.0
const WON: Color = Color(1.0, 0.85, 0.4)
const LOST: Color = Color(0.72, 0.74, 0.86)

var _state: MatchState
var _hero: CardInstance
var _player: String


## فقط برای بردی که پهلوانش نقاشی دارد.
static func possible(state: MatchState) -> bool:
	var hero: CardInstance = ResultScreen.battle_hero(state)
	return ResultScreen.outcome(state) == "win" and hero != null and not CardLook.art_path(hero.def_id, "_fg").is_empty()


static func make(state: MatchState, player: String) -> VictoryCard:
	var card: VictoryCard = VictoryCard.new()
	card.name = "VictoryCard"
	card._state = state
	card._hero = ResultScreen.battle_hero(state)
	card._player = player
	card._build(["VICTORYCARD_HINT", "KEYCARD_SAVE", "COMMON_BACK"])
	return card


func _paint(root: Control) -> void:
	_add_back(root, INK)
	var scenery: Texture2D = CardLook.art_for(_hero.def_id, "_bg")
	if scenery != null:
		_hang(_add_art(root, scenery, ART_HEIGHT))
	_hang(_add_art(root, CardLook.art_for(_hero.def_id, "_fg"), ART_HEIGHT))
	_add_fade(root, INK, 430, ART_HEIGHT)
	var floor_rect: ColorRect = ColorRect.new()
	floor_rect.color = INK
	root.add_child(floor_rect)
	_fit(floor_rect, 0, ART_HEIGHT - 1.0, 0)
	_add_frame(root)
	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(logo)
	_fit(logo, 330, 1062, 28)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	root.add_child(box)
	_fit(box, 50, 600, 150)
	_label("RESULT_WIN", 100, box, GOLD).theme_type_variation = &"TitleLabel"
	if not _player.is_empty():
		_label(_player, 58, box, Color.WHITE).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var hero_name: String = (_state.db.cards[_hero.def_id] as CardDef).name_fa
	_label(tr("RESULT_HERO_FMT") % [hero_name, Fa.digits(_hero.power())], 38, box, Color(0.75, 0.95, 0.94))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i: int in _state.locations.size():
		_add_place(row, i)


static func _hang(art: TextureRect) -> void:
	_fit(art, 0, ART_TOP, CARD.y - ART_TOP - CARD.x * 1.5)


## نام سنگر و قدرت دو طرف؛ سنگر برده طلایی است.
func _add_place(row: HBoxContainer, i: int) -> void:
	var loc: LocationState = _state.locations[i]
	var mine: int = RulesEngine.location_power(_state, i, 0)
	var theirs: int = RulesEngine.location_power(_state, i, 1)
	var color: Color = WON if mine > theirs else LOST
	var cell: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.8), 0.8)
	style.border_color = Color(color, 0.7)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(10)
	cell.add_theme_stylebox_override("panel", style)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_stretch_ratio = 1.0
	cell.custom_minimum_size = Vector2(240, 0)
	row.add_child(cell)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	cell.add_child(box)
	var title: String = (_state.db.locations[loc.def_id] as LocationDef).name_fa if loc.revealed else tr("COMMON_HIDDEN_NAME")
	_label(title, 28, box, color)
	_label(tr("VICTORYCARD_SCORE_FMT") % [Fa.digits(mine), Fa.digits(theirs)], 38, box, Color.WHITE)
