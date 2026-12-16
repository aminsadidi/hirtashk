extends SubScreen
## «مجموعه»: شبکه‌ی همه‌ی کارت‌ها با ارتقا، و در تب «دسته» ویرایش دسته‌ی ۱۲ کارتی.

const ERAS: Array = [["", "COLLECTION_ERA_ALL"], ["myth", "CARD_ERA_MYTH"], ["kings", "CARD_ERA_KINGS"], ["modern", "CARD_ERA_MODERN"]]
const ERA_NAMES: Dictionary = CardLook.ERA_KEYS
const RARITY_NAMES: Dictionary = CardLook.RARITY_KEYS
const RARITY_COLORS: Dictionary = {"common": Color(1, 0.96, 0.86), "rare": Color(0.55, 0.78, 1.0),
	"epic": Color(0.85, 0.65, 1.0), "legendary": Color(1, 0.8, 0.3)}
const REASONS: Dictionary = {"not_enough_copies": "COLLECTION_REASON_COPIES", "not_enough_coins": "COLLECTION_REASON_COINS", "max_level": "COLLECTION_REASON_MAX"}
const DIM: Color = Color(1, 1, 1, 0.55)
const GREEN: Color = Color(0.6, 1.0, 0.8)

## پیشرفت بازیکن (با player زنده)؛ اگر ست نشود از فایل خوانده می‌شود. save_path برای تست.
var save: SaveData
var save_path: String = ""
var db: ContentDb
var cells: Dictionary = {}  # id -> Button (همیشه همه‌ی کارت‌ها؛ فیلتر فقط پنهان می‌کند)
var deck_cells: Array[Button] = []
var deck: Array[String] = []
var _era: String = ""
var _deck_mode: bool = false
var _selected: String = ""
var _era_buttons: Array[Button] = []

@onready var _coins: Label = %Coins
@onready var _cards_tab: Button = %CardsTab
@onready var _deck_tab: Button = %DeckTab
@onready var _era_row: HBoxContainer = %EraRow
@onready var _deck_box: VBoxContainer = %DeckBox
@onready var _deck_grid: GridContainer = %DeckGrid
@onready var _deck_count: Label = %DeckCount
@onready var _save_button: Button = %SaveButton
@onready var _grid: GridContainer = %Grid
@onready var _back: Button = %BackButton
@onready var _overlay: Control = %Overlay
@onready var _panel: PanelContainer = %Panel
@onready var _name: Label = %CardName
@onready var _info: Label = %CardInfo
@onready var _progress: Label = %CardProgress
@onready var _reason: Label = %Reason
@onready var _level_up: Button = %LevelUpButton
@onready var _close: Button = %CloseButton


func _ready() -> void:
	db = PlayerData.content()
	if save == null:
		save = PlayerData.load(save_path)
	deck = save.deck.duplicate()
	_build_eras()
	_build_cells()
	_cards_tab.pressed.connect(_set_mode.bind(false))
	_deck_tab.pressed.connect(_set_mode.bind(true))
	_save_button.pressed.connect(_save_deck)
	_level_up.pressed.connect(_do_level_up)
	_back.pressed.connect(go_back)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_cards_tab, _deck_tab, _save_button, _level_up, _back, _close]:
		UiMotion.add_press_bounce(b)
	_refresh()
	UiMotion.play_intro([%Title, _coins, _back])


func _build_eras() -> void:
	for i: int in ERAS.size():
		var b: Button = Button.new()
		b.text = tr(ERAS[i][1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(_set_era.bind(ERAS[i][0]))
		_era_row.add_child(b)
		_era_buttons.append(b)


func _build_cells() -> void:
	var ids: Array = db.cards.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca: CardDef = db.cards[a]
		var cb: CardDef = db.cards[b]
		return a < b if ca.cost == cb.cost else ca.cost < cb.cost)
	for id: String in ids:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 168)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", get_theme_default_font())  # رقم فارسی خوانا
		b.pressed.connect(_on_cell.bind(id))
		_grid.add_child(b)
		cells[id] = b
	for i: int in SaveData.DECK_SIZE:
		var d: Button = Button.new()
		d.custom_minimum_size = Vector2(0, 84)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.add_theme_font_size_override("font_size", 24)
		d.add_theme_font_override("font", get_theme_default_font())
		d.pressed.connect(_remove_from_deck.bind(i))
		_deck_grid.add_child(d)
		deck_cells.append(d)


func _set_mode(deck_mode: bool) -> void:
	_deck_mode = deck_mode
	_overlay.hide()
	_refresh()


func _set_era(era: String) -> void:
	_era = era
	_refresh()


func _on_cell(id: String) -> void:
	if not _deck_mode:
		_open_detail(id)
	elif not deck.has(id) and deck.size() < SaveData.DECK_SIZE:
		deck.append(id)
		_refresh()


func _remove_from_deck(index: int) -> void:
	if index < deck.size():
		deck.remove_at(index)
		_refresh()


func _save_deck() -> void:
	if not PlayerData.deck_valid(deck, save.player.collection):
		return
	save.deck = deck.duplicate()
	PlayerData.save(save, save_path)
	_refresh()
	_deck_count.text += "  " + tr("COLLECTION_SAVED")


func _open_detail(id: String) -> void:
	_selected = id
	_refresh_detail()
	_overlay.show()
	UiMotion.play_intro([_panel])


func _do_level_up() -> void:
	if save.player.collection.level_up(_selected) == "":
		PlayerData.save(save, save_path)
	_refresh()
	_refresh_detail()


func _refresh_detail() -> void:
	var col: Collection = save.player.collection
	var def: CardDef = db.cards[_selected]
	var lv: int = col.level_of(_selected)
	_name.text = tr("COLLECTION_NAME_FMT") % [def.name_fa, Fa.digits(lv)]
	_name.add_theme_color_override("font_color", RARITY_COLORS[def.rarity])
	_info.text = tr("COLLECTION_INFO_FMT") % [tr(RARITY_NAMES[def.rarity]), tr(ERA_NAMES[def.era]), Fa.digits(def.cost), Fa.digits(def.power)]
	var err: String = col.check_level_up(_selected)
	if err == "max_level":
		_progress.text = tr("COLLECTION_MAX_LEVEL")
	else:
		_progress.text = tr("COLLECTION_PROGRESS_FMT") % [Fa.digits(col.cards[_selected]["copies"]),
			Fa.digits(Collection.COPIES[lv]), Fa.digits(Collection.COINS[lv])]
	_reason.text = tr(REASONS.get(err, ""))
	_level_up.disabled = err != ""


func _refresh() -> void:
	var col: Collection = save.player.collection
	_coins.text = tr("COLLECTION_COINS_FMT") % Fa.digits(col.coins)
	_cards_tab.theme_type_variation = &"" if _deck_mode else &"PrimaryButton"
	_deck_tab.theme_type_variation = &"PrimaryButton" if _deck_mode else &""
	_deck_box.visible = _deck_mode
	for i: int in _era_buttons.size():
		_era_buttons[i].theme_type_variation = &"PrimaryButton" if ERAS[i][0] == _era else &""
	for id: String in cells:
		_refresh_cell(id, col)
	for i: int in deck_cells.size():
		var has: bool = i < deck.size()
		deck_cells[i].text = db.cards[deck[i]].name_fa if has else "—"
		deck_cells[i].disabled = not has
	var valid: bool = PlayerData.deck_valid(deck, col)
	_deck_count.text = "%s/%s" % [Fa.digits(deck.size()), Fa.digits(SaveData.DECK_SIZE)]
	_save_button.disabled = not valid


func _refresh_cell(id: String, col: Collection) -> void:
	var b: Button = cells[id]
	var def: CardDef = db.cards[id]
	b.visible = _era == "" or def.era == _era
	if not col.owns(id):
		b.text = tr("COMMON_HIDDEN_NAME")
		b.add_theme_font_size_override("font_size", 64)
		b.disabled = true
		b.modulate = DIM
		return
	b.add_theme_font_size_override("font_size", 27)
	var lv: int = col.level_of(id)
	var copies: String = tr("COLLECTION_MAX_COPIES") if lv >= Collection.MAX_LEVEL else "%s/%s" % [Fa.digits(col.cards[id]["copies"]), Fa.digits(Collection.COPIES[lv])]
	b.text = tr("COLLECTION_CELL_FMT") % [def.name_fa, Fa.digits(lv), copies]
	b.add_theme_color_override("font_color", RARITY_COLORS[def.rarity])
	b.disabled = _deck_mode and deck.has(id)
	b.modulate = DIM if b.disabled else (GREEN if col.can_level_up(id) and not _deck_mode else Color.WHITE)


## وقتی جزئیات باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _overlay.visible:
		_overlay.hide()
	else:
		super()
