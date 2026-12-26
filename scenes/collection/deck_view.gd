class_name DeckView
extends VBoxContainer
## برگه‌ی «دسته»: سه جای دسته، دوازده کارت بزرگ، یک جمله‌ی راهنما و دو دکمه. لمس کارت = عوض کردنش.

signal slot_picked(slot: int)
signal card_pressed(index: int)
signal suggest_pressed
signal copy_pressed
signal paste_pressed

const COLUMNS: int = 4
const CARD_SCALE: float = 1.42
const GAP: int = 16
const NAME_HEIGHT: float = 34.0
const NAME_FONT: int = 25
const NOTE_COLOR: Color = Color(1.0, 0.9, 0.65)
const SUGGEST_FLASH: Color = Color(1.9, 1.7, 1.2)

var slots: SegmentBar
var cells: Array[Button] = []
var cards: Array[BoardCard] = []
var names: Array[Label] = []
var hint: Label
var suggest_button: Button
var code_button: Button
var copy_button: Button
var paste_button: Button
var _main_row: HBoxContainer
var _code_row: HBoxContainer


func _init() -> void:
	name = "DeckView"
	add_theme_constant_override("separation", 14)
	var titles: Array = []
	for i: int in SaveData.DECK_SLOTS:
		titles.append([str(i), TranslationServer.translate("COLLECTION_DECK_SLOT_FMT") % Fa.digits(i + 1), "Slot%d" % i])
	slots = SegmentBar.new(titles, 62.0, 28)
	slots.picked.connect(func(key: String) -> void: slot_picked.emit(int(key)))
	add_child(slots)
	hint = HomeUi.label("", 28, NOTE_COLOR)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
	_build_grid()
	_main_row = _row()
	suggest_button = _button(_main_row, "COLLECTION_DECK_SUGGEST", suggest_pressed.emit)
	code_button = _button(_main_row, "DECK_CODE", show_code.bind(true))
	_code_row = _row()
	copy_button = _button(_code_row, "DECK_CODE_COPY", copy_pressed.emit)
	paste_button = _button(_code_row, "DECK_CODE_PASTE", paste_pressed.emit)
	for b: Button in [copy_button, paste_button]:
		b.pressed.connect(show_code.bind(false))
	show_code(false)


## دو دکمه‌ی کد جای دو دکمه‌ی اصلی می‌آیند و پس از کار برمی‌گردند؛ صفحه همیشه یک ردیف دکمه دارد.
func show_code(shown: bool) -> void:
	_code_row.visible = shown
	_main_row.visible = not shown


## دوازده جای دسته؛ جای خالی قاب کم‌رنگ با نشان + دارد.
func _build_grid() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.name = "DeckGrid"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP - 6)
	add_child(grid)
	var empty: StyleBoxFlat = HomeUi.box(Color(1, 1, 1, 0.05), Color(1, 0.8, 0.45, 0.45), 14, 3)
	for i: int in SaveData.DECK_SIZE:
		var cell: Button = Button.new()
		cell.custom_minimum_size = Vector2(0, CardCell.FACE_SIZE.y * CARD_SCALE + NAME_HEIGHT)
		cell.layout_direction = Control.LAYOUT_DIRECTION_LTR # جای نام و کارت از لبه‌ی چپ حساب می‌شود
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_font_size_override("font_size", 64)
		for state: String in CardCell.BUTTON_STATES:
			cell.add_theme_stylebox_override(state, empty)
		cell.pressed.connect(card_pressed.emit.bind(i))
		grid.add_child(cell)
		cells.append(cell)
		var card: BoardCard = CardCell.make_face(cell, CARD_SCALE)
		var title: Label = HomeUi.label("", NAME_FONT, HomeUi.CREAM) # نام درشت زیر کارت؛ نام روی چهره برای این اندازه ریز است
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.clip_text = true
		cell.add_child(title)
		cell.resized.connect(func() -> void:
			card.position = Vector2((cell.size.x - CardCell.FACE_SIZE.x * CARD_SCALE) / 2.0, 0.0)
			title.position = Vector2(-GAP / 2.0, CardCell.FACE_SIZE.y * CARD_SCALE + 2.0)
			title.size = Vector2(cell.size.x + GAP, NAME_HEIGHT))
		cards.append(card)
		names.append(title)


func _row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	return row


func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(action)
	UiMotion.add_press_bounce(b)
	row.add_child(b)
	return b


func show_deck(deck: Array[String], slot: int, db: ContentDb, col: Collection) -> void:
	slots.select(str(slot))
	for i: int in cells.size():
		var has: bool = i < deck.size()
		cells[i].self_modulate.a = 0.0 if has else 1.0 # قاب و + فقط در جای خالی
		cells[i].text = "" if has else "+"
		cards[i].visible = has
		names[i].text = (db.cards[deck[i]] as CardDef).name_fa if has else ""
		if has and (cards[i].card_info.get("id", "") != deck[i] or int(cards[i].card_info.get("level", 1)) != col.level_of(deck[i])):
			cards[i].card_info = BoardCard.face_of(db.cards[deck[i]], col.level_of(deck[i]))
			cards[i].show_info()
			cards[i].hide_name()
	copy_button.disabled = deck.size() != SaveData.DECK_SIZE
	var missing: int = SaveData.DECK_SIZE - deck.size()
	hint.text = tr("COLLECTION_DECK_HINT_FULL") if missing <= 0 else tr("COLLECTION_DECK_HINT_FMT") % Fa.digits(missing)


## برق کوتاه روی کارت‌های تازه، یکی پس از دیگری.
func flash(from: int = 0, count: int = SaveData.DECK_SIZE) -> void:
	for i: int in range(from, mini(from + count, cards.size())):
		cards[i].modulate = SUGGEST_FLASH
		cards[i].create_tween().tween_property(cards[i], "modulate", Color.WHITE, 0.35).set_delay((i - from) * 0.04)
