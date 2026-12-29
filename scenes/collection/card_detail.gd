class_name CardDetail
extends Control
## پنجره‌ی جزئیات کارت در صفحه‌ی کارت‌ها: کارت بزرگ، «مسیر رده‌ها»، توانایی، نوار نسخه‌ها و دکمه‌ی ارتقا.
## قاب و دکمه‌هایش در collection_screen.tscn (گره‌ی Overlay) است.

signal level_up_pressed
signal deck_pressed

const REASONS: Dictionary = {"not_enough_copies": "COLLECTION_REASON_COPIES", "not_enough_coins": "COLLECTION_REASON_COINS", "max_level": "COLLECTION_REASON_MAX"}
const DETAIL_CARD_SCALE: float = 1.74
## «مسیر رده‌ها»: چهار کارت کوچک (سطح ۱، ۴، ۷، ۱۰) زیر کارت بزرگ؛ رده‌های نرسیده کدر.
const TIER_CARD_SCALE: float = 0.62
const TIER_LOCKED: Color = Color(0.42, 0.42, 0.55)
const TIER_NOW: Color = Color(1.0, 0.82, 0.36)
const ABILITY_COLOR: Color = Color(1.0, 0.9, 0.65)

## کارت بزرگ؛ جرقه‌ی ارتقا دور آن می‌زند.
var big_card: BoardCard
var copies_bar: ProgressBar
var tier_cards: Array[BoardCard] = []
## «بگذار در دسته»، کنار «بستن»؛ فقط برای کارتی که داری و بیرون دسته است.
var deck_button: Button

var _def: CardDef
var _holder: Control
var _seal: MasterySeal
var _tier_path: HBoxContainer
var _tier_labels: Array[Label] = []
var _perk: Label
var _show: Tween
var _ability: Label
var _keyword: Label

@onready var _panel: PanelContainer = %Panel
@onready var _name: Label = %CardName
@onready var _info: Label = %CardInfo
@onready var _progress: Label = %CardProgress
@onready var _reason: Label = %Reason
@onready var _level_up: Button = %LevelUpButton
@onready var _close: Button = %CloseButton


func _ready() -> void:
	_level_up.pressed.connect(level_up_pressed.emit)
	_close.pressed.connect(hide)
	_build_deck_button()
	for b: Button in [_level_up, _close, deck_button]:
		UiMotion.add_press_bounce(b)


func open(def: CardDef, save: SaveData, in_deck: bool = false) -> void:
	_def = def
	deck_button.visible = save.player.collection.owns(def.id) and not in_deck
	refresh(save)
	show()
	UiMotion.play_intro([_panel])


func _build_deck_button() -> void:
	var box: Node = _close.get_parent()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_close.reparent(row, false)
	_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_button = Button.new()
	deck_button.name = "DeckButton"
	deck_button.text = "COLLECTION_TO_DECK"
	deck_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_button.pressed.connect(deck_pressed.emit)
	row.add_child(deck_button)


## کارتی که پنجره نشان می‌دهد؛ پیش از نخستین باز شدن خالی.
func card_id() -> String:
	return _def.id if _def != null else ""


func refresh(save: SaveData) -> void:
	if _holder == null:
		_build_extras()
	var col: Collection = save.player.collection
	var def: CardDef = _def
	var owned: bool = col.owns(_def.id)
	var lv: int = col.level_of(_def.id)
	big_card.card_info = BoardCard.face_of(def, maxi(lv, 1))
	big_card.show_info()
	big_card.modulate = Color.WHITE if owned else CardCell.LOCKED_FACE
	_seal.visible = owned
	_seal.show_wins(Mastery.wins(save.missions, _def.id))
	_tier_path.visible = owned # قفل‌شده جا را برای متن راه به‌دست‌آوردن آزاد می‌گذارد
	_perk.visible = owned
	_perk.text = tr("TIER_PERK_HINT")
	_refresh_tier_path(def, lv)
	AbilityTag.show(_keyword, _ability, def.text_fa)
	_ability.visible = not def.text_fa.is_empty()
	_name.text = (tr("COLLECTION_NAME_FMT") % [def.name_fa, Fa.digits(lv)]) if owned else tr("COLLECTION_LOCKED_NAME_FMT") % def.name_fa
	_name.add_theme_color_override("font_color", CardCell.RARITY_COLORS[def.rarity])
	_info.text = tr("COLLECTION_INFO_FMT") % [tr(CardLook.ERA_KEYS[def.era]), tr(CardLook.KIND_KEYS[def.kind])] # هزینه و قدرت روی خود کارت پیداست
	_level_up.visible = owned
	if not owned:
		_progress.text = how_to_get(def)
		_reason.text = tr("COLLECTION_LOCKED_NOT_IN_DECK")
		copies_bar.visible = false
		return
	var err: String = col.check_level_up(_def.id)
	if err == "max_level":
		_progress.text = tr("COLLECTION_MAX_LEVEL")
	else:
		_progress.text = tr("COLLECTION_PROGRESS_FMT") % [Fa.digits(col.cards[_def.id]["copies"]),
			Fa.digits(col.copies_needed(_def.id)), Fa.digits(Collection.COINS[lv])]
	# چرا ارتقا بدهم؟ قدم‌های راه ارتقا همیشه گفته می‌شود؛ اگر نمی‌شود، دلیلش
	_reason.text = tr("ROAD_GAIN_FMT") % Fa.digits(UpgradeRoad.steps_of_next(col, _def.id)) if err == "" else tr(REASONS.get(err, ""))
	_level_up.disabled = err != ""
	copies_bar.visible = err != "max_level"
	if copies_bar.visible:
		var need: int = col.copies_needed(_def.id)
		copies_bar.max_value = need
		copies_bar.value = mini(int(col.cards[_def.id]["copies"]), need)
		copies_bar.add_theme_stylebox_override("fill", CardCell.round_style(CardCell.COPIES_READY if copies_bar.value >= copies_bar.max_value else CardCell.COPIES_FILL))
	UiMotion.nudge(_level_up, err == "")


## راه به‌دست‌آوردن کارت قفل‌شده: همه‌ی کارت‌ها از صندوق‌های جایزه‌ی برد می‌افتند؛ شانس هر رده از ChestRoll.ODDS.
static func how_to_get(def: CardDef) -> String:
	var per_mille: int = 0
	for odd: Array in ChestRoll.ODDS:
		if odd[0] == def.rarity:
			per_mille = int(odd[1])
	@warning_ignore("integer_division")
	var text: String = _tr("COLLECTION_HOW_TO_GET_FMT") % [_tr(CardLook.RARITY_KEYS[def.rarity]), Fa.digits(per_mille / 10)]
	if def.rarity == "legendary":
		text += "\n" + _tr("COLLECTION_PITY_FMT") % Fa.digits(ChestRoll.PITY_LIMIT)
	return text


## سطح اولِ رده‌ی t (۱، ۴، ۷، ۱۰).
static func tier_first_level(t: int) -> int:
	return mini((t - 1) * CardLook.LEVELS_PER_TIER + 1, Collection.MAX_LEVEL)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


## کارت بزرگ و نوار نسخه‌ها را یک بار به پنجره اضافه می‌کند.
func _build_extras() -> void:
	var box: Control = _name.get_parent() as Control
	_holder = Control.new()
	_holder.custom_minimum_size = Vector2(100, 140) * DETAIL_CARD_SCALE
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_holder)
	box.move_child(_holder, 0)
	big_card = CardCell.make_face(_holder, DETAIL_CARD_SCALE)
	_holder.resized.connect(func() -> void: big_card.position = Vector2((_holder.size.x - 100.0 * DETAIL_CARD_SCALE) / 2.0, 0.0))
	_seal = MasterySeal.new() # در جای خالی کنار کارت؛ پنجره بلندتر نمی‌شود
	_holder.add_child(_seal)
	_seal.anchor_top = 0.0
	_seal.anchor_bottom = 1.0
	_seal.offset_right = 190.0
	_build_tier_path(box)
	_ability = Label.new()
	_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ability.add_theme_color_override("font_color", ABILITY_COLOR)
	box.add_child(_ability)
	box.move_child(_ability, _info.get_index() + 1)
	_keyword = AbilityTag.make_before(_ability)
	copies_bar = ProgressBar.new()
	copies_bar.show_percentage = false
	copies_bar.custom_minimum_size = Vector2(0, 26)
	copies_bar.add_theme_stylebox_override("background", CardCell.bar_back())
	box.add_child(copies_bar)
	box.move_child(copies_bar, _progress.get_index() + 1)


## لمس یک رده: کارت بزرگ همان رده می‌شود و ورودش به میدان نشان داده می‌شود؛ حتی رده‌ی نرسیده، تا معلوم باشد ارتقا چه می‌دهد.
func preview(tier: int) -> void:
	if _show != null and _show.is_running():
		return
	big_card.card_info = BoardCard.face_of(_def, tier_first_level(tier))
	big_card.show_info()
	_perk.text = tr("TIER_PERK_%d" % tier)
	Sfx.play("card_reveal")
	_show = TierEntrance.show_off(self, big_card, tier)


func _on_tier_input(event: InputEvent, tier: int) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		preview(tier)


func _build_tier_path(box: Control) -> void:
	_tier_path = HBoxContainer.new()
	_tier_path.alignment = BoxContainer.ALIGNMENT_CENTER
	_tier_path.add_theme_constant_override("separation", 12)
	_tier_path.layout_direction = Control.LAYOUT_DIRECTION_LTR # از چپ به راست مثل پیشرفت
	box.add_child(_tier_path)
	box.move_child(_tier_path, _holder.get_index() + 1)
	_perk = Label.new()
	_perk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perk.add_theme_font_size_override("font_size", 23)
	_perk.add_theme_constant_override("line_spacing", 0)
	_perk.add_theme_color_override("font_color", TIER_NOW)
	box.add_child(_perk)
	box.move_child(_perk, _tier_path.get_index() + 1)
	for t: int in CardLook.MAX_TIER:
		var cell: VBoxContainer = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tier_path.add_child(cell)
		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(100, 140) * TIER_CARD_SCALE
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.gui_input.connect(_on_tier_input.bind(t + 1))
		cell.add_child(holder)
		var card: BoardCard = CardCell.make_face(holder, TIER_CARD_SCALE, true)
		tier_cards.append(card)
		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		cell.add_child(label)
		_tier_labels.append(label)


func _refresh_tier_path(def: CardDef, lv: int) -> void:
	var now: int = CardLook.art_tier(lv)
	for i: int in tier_cards.size():
		var t: int = i + 1
		var level: int = tier_first_level(t)
		var card: BoardCard = tier_cards[i]
		if int(card.card_info.get("level", -1)) != level or card.card_info.get("id", "") != def.id:
			card.card_info = BoardCard.face_of(def, level)
			card.show_info()
		(card.get_parent() as Control).modulate = Color.WHITE if t <= now else TIER_LOCKED
		_tier_labels[i].text = tr("COLLECTION_TIER_LEVEL_FMT") % Fa.digits(level)
		_tier_labels[i].add_theme_color_override("font_color", TIER_NOW if t == now else (Color.WHITE if t < now else TIER_LOCKED))
