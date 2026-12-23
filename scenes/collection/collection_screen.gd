extends SubScreen
## «مجموعه»: شبکه‌ی همه‌ی کارت‌ها با ارتقا، و در تب «دسته» ویرایش دسته‌ی ۱۲ کارتی.

const ERAS: Array = [["", "COLLECTION_ERA_ALL"], ["myth", "CARD_ERA_MYTH"], ["kings", "CARD_ERA_KINGS"], ["modern", "CARD_ERA_MODERN"]]
const ERA_NAMES: Dictionary = CardLook.ERA_KEYS
const RARITY_NAMES: Dictionary = CardLook.RARITY_KEYS
const RARITY_COLORS: Dictionary = {"common": Color(1, 0.96, 0.86), "rare": Color(0.55, 0.78, 1.0),
	"epic": Color(0.85, 0.65, 1.0), "legendary": Color(1, 0.8, 0.3)}
const REASONS: Dictionary = {"not_enough_copies": "COLLECTION_REASON_COPIES", "not_enough_coins": "COLLECTION_REASON_COINS", "max_level": "COLLECTION_REASON_MAX"}
const DIM: Color = Color(0.55, 0.55, 0.62) # تیره، نه شفاف (اتصال حروف)
## هر خانه‌ی شبکه چهره‌ی واقعی کارت را نشان می‌دهد و سطح و نسخه‌ها زیرش می‌آید.
const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const CELL_CARD_SCALE: float = 1.5
const CELL_TEXT_HEIGHT: float = 66.0
const CELL_TOP: float = 12.0
const CELL_BAR: Vector2 = Vector2(120.0, 12.0)
const CELL_BAR_GAP: float = 14.0 # زیر سپر قدرت که از پایین کارت بیرون زده
const CELL_BAR_EDGE: Color = Color(1.0, 0.8, 0.45, 0.55)
## کارت به‌دست‌نیامده: پشت کارت تیره.
## کارت بزرگ بالای پنجره‌ی جزئیات.
const DETAIL_CARD_SCALE: float = 1.9
## «مسیر رده‌ها»: چهار کارت کوچک (سطح ۱، ۴، ۷، ۱۰) زیر کارت بزرگ؛ رده‌های نرسیده کدر.
const TIER_CARD_SCALE: float = 0.62
const TIER_LOCKED: Color = Color(0.42, 0.42, 0.55)
const TIER_NOW: Color = Color(1.0, 0.82, 0.36)
const COPIES_FILL: Color = Color(0.25, 0.8, 0.7)
const COPIES_READY: Color = Color(1.0, 0.8, 0.35)
const ROW_MEDALLION: float = 88.0
## دسته: ۱۲ کارت کوچک در ۶ ستون (دو ردیف).
const DECK_COLUMNS: int = 6
const DECK_CARD_SCALE: float = 0.98
const ABILITY_COLOR: Color = Color(1.0, 0.9, 0.65)
const LOCKED: Color = Color(0.42, 0.42, 0.55, 0.9)
## قرص شمار دسته: لبه‌ی فیروزه‌ای وقتی دسته کامل است، طلایی وقتی هنوز کارت کم دارد.
const COUNT_BG: Color = Color(0.06, 0.06, 0.18)
const COUNT_FULL: Color = Color(0.3, 0.8, 0.75)
const COUNT_SHORT: Color = Color(0.95, 0.68, 0.3)
const SUGGEST_FLASH: Color = Color(1.9, 1.7, 1.2)
const COUNT_FONT: int = 32
const LOCK_SIZE: float = 56.0
const SORT_UP: String = "▲"
const SORT_DOWN: String = "▼"
## کارت قفل: کدر و خاکستری (چهره‌ی کارت دیده می‌شود تا بازیکن بداند چیست).
const LOCKED_CELL: Color = Color(0.5, 0.52, 0.62)

## پیشرفت بازیکن (با player زنده)؛ اگر ست نشود از فایل خوانده می‌شود. save_path برای تست.
var save: SaveData
var save_path: String = ""
## فایل تنظیمات (ترتیب فهرست در آن می‌ماند)؛ تست مسیر دیگری می‌دهد.
var settings_path: String = SettingsStore.DEFAULT_PATH
var db: ContentDb
var cells: Dictionary = {}  # id -> Button (همیشه همه‌ی کارت‌ها؛ فیلتر فقط پنهان می‌کند)
var deck_cells: Array[Button] = []
var deck_cards: Array[BoardCard] = []
var deck: Array[String] = []
var _era: String = ""
var _wallet: Control
var _deck_mode: bool = false
var _commander_mode: bool = false
## تب «فرمانده»: id -> Button (فرمانده‌ها و نامه‌ها، با آخرین ساخت).
var commander_buttons: Dictionary = {}
var letter_buttons: Dictionary = {}
var _selected: String = ""
var _era_buttons: Array[Button] = []
## ترتیب فهرست: کلید «level» یا «cost» و جهت؛ پیش‌فرض سطح بالا اول.
var _sort_key: String = "level"
var _sort_desc: bool = true
var sort_buttons: Dictionary = {}  # کلید -> Button
var _sort_row: HBoxContainer
var _sort_caption: Label
var _taps: Array[TapScroll] = [] # نگه‌داشتن مرجع؛ وگرنه اتصال سیگنال با آزاد شدن شیء می‌میرد
var _hint: Label
var slot_buttons: Array[Button] = []
var suggest_button: Button
var copy_button: Button
var paste_button: Button
## در تست‌ها جایگزین حافظه‌ی گوشی می‌شوند.
var clipboard_write: Callable = DisplayServer.clipboard_set
var clipboard_read: Callable = DisplayServer.clipboard_get
## id -> BoardCard درون هر خانه
var cell_cards: Dictionary = {}
var cell_locks: Dictionary = {}  # id -> PadlockIcon روی کارت‌های به‌دست‌نیامده
var cell_bars: Dictionary = {}  # id -> ProgressBar: نوار نسخه‌ها تا ارتقای بعدی زیر هر کارت
var _detail_holder: Control
var _detail_card: BoardCard
var _copies_bar: ProgressBar
var _tier_path: HBoxContainer
var _tier_cards: Array[BoardCard] = []
var _tier_labels: Array[Label] = []
var _ability: Label
var _keyword: Label

@onready var _coins: Label = %Coins
@onready var _cards_tab: Button = %CardsTab
@onready var _deck_tab: Button = %DeckTab
@onready var _commander_tab: Button = %CommanderTab
@onready var _age: Label = %Age
@onready var _scroll: ScrollContainer = %Scroll
@onready var _commander_scroll: ScrollContainer = %CommanderScroll
@onready var _commander_box: VBoxContainer = %CommanderBox
@onready var _era_row: HBoxContainer = %EraRow
@onready var _deck_box: VBoxContainer = %DeckBox
@onready var _deck_grid: GridContainer = %DeckGrid
@onready var _title_label: Label = %Title
var _curve: DeckCurve

@onready var _deck_count: Label = %DeckCount
var _count_pill: PanelContainer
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
	deck = save.deck.filter(func(id: String) -> bool: return db.cards.has(id)) # کارت حذف‌شده از داده، صفحه را نمی‌شکند
	_count_pill = Pill.wrap(_deck_count, COUNT_BG, COUNT_SHORT)
	_count_pill.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_count_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deck_count.add_theme_font_size_override("font_size", COUNT_FONT)
	_curve = DeckCurve.new()
	_count_pill.get_parent().add_child(_curve)
	_count_pill.get_parent().move_child(_curve, 0)
	_load_sort()
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", ABILITY_COLOR)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deck_box.add_child(_hint)
	_deck_box.move_child(_hint, 1)
	_build_slots()
	_build_eras()
	_build_sort_row()
	_build_cells()
	_taps.append(TapScroll.attach(_scroll, func() -> Array: return cells.values()))
	_taps.append(TapScroll.attach(_commander_scroll, func() -> Array: return commander_buttons.values() + letter_buttons.values()))
	_cards_tab.pressed.connect(_set_mode.bind(false))
	_deck_tab.pressed.connect(_set_mode.bind(true))
	_commander_tab.pressed.connect(_set_commander_mode)
	_save_button.pressed.connect(_save_deck)
	_level_up.pressed.connect(_do_level_up)
	_back.pressed.connect(go_back)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_cards_tab, _deck_tab, _commander_tab, _save_button, _level_up, _back, _close]:
		UiMotion.add_press_bounce(b)
	_wallet = WalletPill.wrap(_coins)
	_refresh()
	UiMotion.play_intro([%Title, _wallet, _back])


## سه جای دسته و دکمه‌ی پیشنهاد، بالای کارت‌های دسته.
func _build_slots() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for i: int in SaveData.DECK_SLOTS:
		var b: Button = _slot_button(tr("COLLECTION_DECK_SLOT_FMT") % Fa.digits(i + 1), row)
		b.pressed.connect(_pick_slot.bind(i))
		slot_buttons.append(b)
	suggest_button = _slot_button(tr("COLLECTION_DECK_SUGGEST"), row)
	suggest_button.size_flags_stretch_ratio = 1.5
	suggest_button.pressed.connect(_suggest_deck)
	_deck_box.add_child(row)
	_deck_box.move_child(row, 0)


func _copy_deck_code() -> void:
	clipboard_write.call(tr("DECK_CODE_MESSAGE") % DeckCode.encode(deck))
	Sfx.play("toggle")
	_hint.text = tr("DECK_CODE_COPIED")


## دسته‌ی دوست روی صفحه می‌آید؛ کارت‌هایی که بازیکن ندارد خالی می‌مانند و نامشان گفته می‌شود.
func _paste_deck_code() -> void:
	var ids: Array[String] = DeckCode.decode(str(clipboard_read.call()))
	if ids.is_empty():
		Sfx.play("error")
		_hint.text = tr("DECK_CODE_BAD")
		return
	var missing: PackedStringArray = []
	deck = []
	for id: String in ids:
		if save.player.collection.cards.has(id):
			deck.append(id)
		else:
			missing.append((db.cards[id] as CardDef).name_fa)
	Sfx.play("card_place")
	_refresh()
	if missing.is_empty():
		_hint.text = tr("DECK_CODE_PASTED")
	else:
		_hint.text = tr("DECK_CODE_MISSING") % [Fa.digits(missing.size()), "، ".join(missing.slice(0, 3)) + ("..." if missing.size() > 3 else "")]


func _slot_button(text: String, row: HBoxContainer) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 60)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 28)
	UiMotion.add_press_bounce(b)
	row.add_child(b)
	return b


## دسته‌ی کامل ذخیره می‌شود؛ دسته‌ی نیمه‌کاره به آخرین نسخه‌ی ذخیره‌شده‌اش برمی‌گردد.
func _pick_slot(slot: int) -> void:
	if slot == save.deck_slot:
		return
	if PlayerData.deck_valid(deck, save.player.collection):
		save.deck = deck.duplicate()
	save.select_deck(slot)
	deck = save.deck.filter(func(id: String) -> bool: return db.cards.has(id))
	PlayerData.save(save, save_path)
	Sfx.play("tab")
	_refresh()


## پیشنهاد فقط روی صفحه می‌آید؛ با «ذخیره» یا رفتن از صفحه ماندگار می‌شود.
func _suggest_deck() -> void:
	deck = DeckBuilder.build(save.player.collection.cards.keys(), db.cards, DeckBuilder.load_strength())
	Sfx.play("card_place")
	_refresh()
	for i: int in deck_cards.size(): # برق کوتاه، یکی پس از دیگری
		deck_cards[i].modulate = SUGGEST_FLASH
		deck_cards[i].create_tween().tween_property(deck_cards[i], "modulate", Color.WHITE, 0.3).set_delay(i * 0.04)
	_hint.text = tr("COLLECTION_DECK_SUGGESTED")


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
	ids.sort()
	var cell_style: StyleBoxEmpty = StyleBoxEmpty.new()
	cell_style.content_margin_top = 140.0 * CELL_CARD_SCALE + CELL_TOP + CELL_BAR_GAP + 4.0 + CELL_BAR.y
	for id: String in ids:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 140.0 * CELL_CARD_SCALE + CELL_TEXT_HEIGHT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", get_theme_default_font())  # رقم فارسی خوانا
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, cell_style)
		TapScroll.ignore_touch(b)
		b.pressed.connect(_on_cell.bind(id))
		_grid.add_child(b)
		cells[id] = b
		cell_cards[id] = _add_cell_card(b, db.cards[id])
		cell_bars[id] = _add_cell_bar(b)
		cell_locks[id] = _add_cell_lock(b)
	_deck_grid.columns = DECK_COLUMNS
	var filled: StyleBoxEmpty = StyleBoxEmpty.new()
	var empty: StyleBoxFlat = StyleBoxFlat.new()
	empty.bg_color = Color(1, 1, 1, 0.04)
	empty.border_color = Color(1, 0.8, 0.45, 0.35)
	empty.set_border_width_all(2)
	empty.set_corner_radius_all(10)
	for i: int in SaveData.DECK_SIZE:
		var d: Button = Button.new()
		d.custom_minimum_size = Vector2(0, 140.0 * DECK_CARD_SCALE)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			d.add_theme_stylebox_override(state, filled)
		d.add_theme_stylebox_override("disabled", empty)
		d.pressed.connect(_remove_from_deck.bind(i))
		_deck_grid.add_child(d)
		deck_cells.append(d)
		var card: BoardCard = BOARD_CARD.instantiate()
		card.theme = CARD_THEME
		card.layout_direction = Control.LAYOUT_DIRECTION_LTR
		d.add_child(card)
		_ignore_mouse(card)
		card.can_be_interacted_with = false
		card.size = Vector2(100, 140)
		card.scale = Vector2.ONE * DECK_CARD_SCALE
		d.resized.connect(func() -> void: card.position = Vector2((d.size.x - 100.0 * DECK_CARD_SCALE) / 2.0, 0.0))
		deck_cards.append(card)


## چهره‌ی کارت بالای خانه؛ لمس را به دکمه می‌سپارد.
func _add_cell_card(cell: Button, def: CardDef) -> BoardCard:
	var card: BoardCard = BOARD_CARD.instantiate()
	card.theme = CARD_THEME
	card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	cell.add_child(card)
	_ignore_mouse(card)
	card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def, "level": maxi(save.player.collection.level_of(def.id), 1)}
	card.show_info()
	card.can_be_interacted_with = false
	card.size = Vector2(100, 140)
	card.scale = Vector2.ONE * CELL_CARD_SCALE
	cell.resized.connect(func() -> void: card.position = Vector2((cell.size.x - 100.0 * CELL_CARD_SCALE) / 2.0, CELL_TOP))
	return card


## نوار باریک نسخه‌ها زیر کارت خانه (پر شدنش یعنی ارتقا آماده است).
func _add_cell_bar(cell: Button) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = CELL_BAR
	var back: StyleBoxFlat = _round_style(Color(0.06, 0.07, 0.18, 0.95))
	back.set_border_width_all(2)
	back.border_color = CELL_BAR_EDGE
	bar.add_theme_stylebox_override("background", back)
	cell.add_child(bar)
	cell.resized.connect(func() -> void: bar.position = Vector2((cell.size.x - CELL_BAR.x) / 2.0, CELL_TOP + 140.0 * CELL_CARD_SCALE + CELL_BAR_GAP))
	return bar


## قفل روی کارت به‌دست‌نیامده (فقط برای کارت‌های قفل دیده می‌شود).
func _add_cell_lock(cell: Button) -> PadlockIcon:
	var lock: PadlockIcon = PadlockIcon.new(LOCK_SIZE)
	cell.add_child(lock)
	cell.resized.connect(func() -> void: lock.position = Vector2((cell.size.x - LOCK_SIZE) / 2.0, CELL_TOP + 140.0 * CELL_CARD_SCALE * 0.5 - LOCK_SIZE / 2.0))
	return lock


func _load_sort() -> void:
	var parts: PackedStringArray = SettingsStore.load_from(settings_path).collection_sort.split("_")
	_sort_key = parts[0]
	_sort_desc = parts[1] == "desc"


## دو دکمه‌ی ترتیب: سطح و هزینه؛ لمس دوباره‌ی دکمه‌ی فعال جهت را برعکس می‌کند.
func _build_sort_row() -> void:
	_sort_row = HBoxContainer.new()
	_sort_row.add_theme_constant_override("separation", 8)
	_sort_row.custom_minimum_size = Vector2(0, 56)
	_era_row.get_parent().add_child(_sort_row)
	_era_row.get_parent().move_child(_sort_row, _deck_box.get_index() + 1) # کنار کارت‌هایی که مرتب می‌کند
	var caption: Label = Label.new()
	caption.text = tr("COLLECTION_SORT_BY")
	caption.add_theme_font_size_override("font_size", 28)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sort_row.add_child(caption)
	_sort_caption = caption
	for key: String in ["level", "cost"]:
		var b: Button = Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(_set_sort.bind(key))
		UiMotion.add_press_bounce(b)
		_sort_row.add_child(b)
		sort_buttons[key] = b
	# در حالت دسته، کد دسته کنار مرتب‌سازی می‌نشیند تا فهرست کارت‌ها کوچک نشود
	copy_button = _slot_button(tr("DECK_CODE_COPY"), _sort_row)
	copy_button.pressed.connect(_copy_deck_code)
	paste_button = _slot_button(tr("DECK_CODE_PASTE"), _sort_row)
	paste_button.pressed.connect(_paste_deck_code)


func _set_sort(key: String) -> void:
	if key == _sort_key:
		_sort_desc = not _sort_desc
	else:
		_sort_key = key
		_sort_desc = key == "level" # سطح: بالا اول؛ هزینه: ارزان اول
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.collection_sort = "%s_%s" % [_sort_key, "desc" if _sort_desc else "asc"]
	store.save_to(settings_path)
	_refresh()


func _refresh_sort_buttons() -> void:
	for key: String in sort_buttons:
		var b: Button = sort_buttons[key]
		var active: bool = key == _sort_key
		var arrow: String = (SORT_DOWN if _sort_desc else SORT_UP) if active else ""
		b.text = tr("COLLECTION_SORT_" + key.to_upper()) + (" " + arrow if active else "")
		b.theme_type_variation = &"PrimaryButton" if active else &""


## کارت‌های در دسترس بالا، قفل‌شده‌ها همیشه پایین؛ درون هر دسته طبق ترتیب انتخابی.
func ordered_ids() -> Array[String]:
	var col: Collection = save.player.collection
	var ids: Array[String] = []
	ids.assign(cells.keys())
	ids.sort_custom(func(a: String, b: String) -> bool:
		var owned_a: bool = col.owns(a)
		if owned_a != col.owns(b):
			return owned_a
		var ca: CardDef = db.cards[a]
		var cb: CardDef = db.cards[b]
		var by_level: int = col.level_of(a) - col.level_of(b)
		var by_cost: int = ca.cost - cb.cost
		var first: int = by_level if _sort_key == "level" else by_cost
		if first != 0:
			return (first > 0) == _sort_desc
		var second: int = by_cost if _sort_key == "level" else -by_level # گره: ارزان‌تر، یا سطح بالاتر
		if second != 0:
			return second < 0
		return a < b)
	return ids


func _apply_order() -> void:
	var ids: Array[String] = ordered_ids()
	for i: int in ids.size():
		_grid.move_child(cells[ids[i]], i)


static func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_ignore_mouse(child)


func _set_mode(deck_mode: bool) -> void:
	if deck_mode:
		_era = "" # فیلتر دوره در حالت دسته نیست
	_deck_mode = deck_mode
	_commander_mode = false
	Sfx.play("tab")
	_overlay.hide()
	_refresh()


func _set_commander_mode() -> void:
	_deck_mode = false
	_commander_mode = true
	Sfx.play("tab")
	_overlay.hide()
	_refresh()


func _set_era(era: String) -> void:
	_era = era
	Sfx.play("tab")
	_refresh()


func _on_cell(id: String) -> void:
	if not _deck_mode:
		_open_detail(id)
	elif not save.player.collection.owns(id):
		_open_detail(id) # قفل‌شده به دسته نمی‌آید؛ جزئیات و راه به‌دست‌آوردنش را می‌بیند
	elif not deck.has(id) and deck.size() < SaveData.DECK_SIZE:
		deck.append(id)
		Sfx.play("card_place")
		_refresh()


func _remove_from_deck(index: int) -> void:
	if index < deck.size():
		deck.remove_at(index)
		Sfx.play("card_return")
		_refresh()


func _save_deck() -> void:
	if not PlayerData.deck_valid(deck, save.player.collection):
		return
	save.deck = deck.duplicate()
	Sfx.play("select")
	PlayerData.save(save, save_path)
	_refresh()
	_deck_count.text += "  " + tr("COLLECTION_SAVED")


func _open_detail(id: String) -> void:
	_selected = id
	_refresh_detail()
	_overlay.show()
	UiMotion.play_intro([_panel])


func _do_level_up() -> void:
	var old_tier: int = CardLook.art_tier(save.player.collection.level_of(_selected))
	if save.player.collection.level_up(_selected) == "":
		PlayerData.save(save, save_path)
		WalletPill.bump(_wallet)
		_refresh()
		_refresh_detail()
		var new_level: int = save.player.collection.level_of(_selected)
		_celebrate_level_up(CardLook.art_tier(new_level) > old_tier, new_level)
		return
	_refresh()
	_refresh_detail()


## لحظه‌ی ارتقا: حلقه‌ی نور و جرقه دور کارت؛ اگر تصویر رده‌ی تازه باز شد، صحنه‌ی تمام‌صفحه‌ی تبدیل تصویر.
func _celebrate_level_up(new_tier: bool, new_level: int) -> void:
	Juice.flash_ring(self, _detail_card)
	Juice.burst(self, _detail_card)
	if not new_tier: # با رده‌ی تازه صدای صحنه‌ی ارتقا می‌آید
		Sfx.play("power_up")
	if new_tier:
		TierUpScene.open(self, db.cards[_selected], new_level - 1, new_level)


## کارت بزرگ و نوار نسخه‌ها را یک بار به پنجره اضافه می‌کند.
func _build_detail_extras() -> void:
	var box: Control = _name.get_parent() as Control
	_detail_holder = Control.new()
	_detail_holder.custom_minimum_size = Vector2(100, 140) * DETAIL_CARD_SCALE
	_detail_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_detail_holder)
	box.move_child(_detail_holder, 0)
	_detail_card = BOARD_CARD.instantiate()
	_detail_card.theme = CARD_THEME
	_detail_card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_detail_holder.add_child(_detail_card)
	_ignore_mouse(_detail_card)
	_detail_card.can_be_interacted_with = false
	_detail_card.size = Vector2(100, 140)
	_detail_card.scale = Vector2.ONE * DETAIL_CARD_SCALE
	_detail_holder.resized.connect(func() -> void: _detail_card.position = Vector2((_detail_holder.size.x - 100.0 * DETAIL_CARD_SCALE) / 2.0, 0.0))
	_build_tier_path(box)
	_ability = Label.new()
	_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ability.add_theme_color_override("font_color", ABILITY_COLOR)
	box.add_child(_ability)
	box.move_child(_ability, _info.get_index() + 1)
	_keyword = AbilityTag.make_before(_ability)
	_copies_bar = ProgressBar.new()
	_copies_bar.show_percentage = false
	_copies_bar.custom_minimum_size = Vector2(0, 26)
	# لبه‌دار، وگرنه نوار خالی هم‌رنگ پنل است و دیده نمی‌شود.
	var back: StyleBoxFlat = _round_style(Color(0.06, 0.07, 0.18, 0.95))
	back.set_border_width_all(2)
	back.border_color = CELL_BAR_EDGE
	_copies_bar.add_theme_stylebox_override("background", back)
	box.add_child(_copies_bar)
	box.move_child(_copies_bar, _progress.get_index() + 1)


func _build_tier_path(box: Control) -> void:
	_tier_path = HBoxContainer.new()
	_tier_path.alignment = BoxContainer.ALIGNMENT_CENTER
	_tier_path.add_theme_constant_override("separation", 12)
	_tier_path.layout_direction = Control.LAYOUT_DIRECTION_LTR # از چپ به راست مثل پیشرفت
	box.add_child(_tier_path)
	box.move_child(_tier_path, _detail_holder.get_index() + 1)
	for t: int in CardLook.MAX_TIER:
		var cell: VBoxContainer = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tier_path.add_child(cell)
		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(100, 140) * TIER_CARD_SCALE
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(holder)
		var card: BoardCard = BOARD_CARD.instantiate()
		card.theme = CARD_THEME
		holder.add_child(card)
		_ignore_mouse(card)
		card.can_be_interacted_with = false
		card.size = Vector2(100, 140)
		card.scale = Vector2.ONE * TIER_CARD_SCALE
		_tier_cards.append(card)
		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		cell.add_child(label)
		_tier_labels.append(label)


## سطح اولِ رده‌ی t (۱، ۴، ۷، ۱۰).
static func tier_first_level(t: int) -> int:
	return mini((t - 1) * CardLook.LEVELS_PER_TIER + 1, Collection.MAX_LEVEL)


func _refresh_tier_path(def: CardDef, lv: int) -> void:
	var now: int = CardLook.art_tier(lv)
	for i: int in _tier_cards.size():
		var t: int = i + 1
		var level: int = tier_first_level(t)
		var card: BoardCard = _tier_cards[i]
		if int(card.card_info.get("level", -1)) != level or card.card_info.get("id", "") != def.id:
			card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def, "level": level}
			card.show_info()
		(card.get_parent() as Control).modulate = Color.WHITE if t <= now else TIER_LOCKED
		_tier_labels[i].text = tr("COLLECTION_TIER_LEVEL_FMT") % Fa.digits(level)
		_tier_labels[i].add_theme_color_override("font_color", TIER_NOW if t == now else (Color.WHITE if t < now else TIER_LOCKED))


static func _round_style(color: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(13)
	return s


func _refresh_detail() -> void:
	if _detail_holder == null:
		_build_detail_extras()
	var col: Collection = save.player.collection
	var def: CardDef = db.cards[_selected]
	var owned: bool = col.owns(_selected)
	var lv: int = col.level_of(_selected)
	_detail_card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def, "level": maxi(lv, 1)}
	_detail_card.show_info()
	_detail_card.modulate = Color.WHITE if owned else LOCKED_CELL
	_tier_path.visible = owned # قفل‌شده جا را برای متن راه به‌دست‌آوردن آزاد می‌گذارد
	_refresh_tier_path(def, lv)
	AbilityTag.show(_keyword, _ability, def.text_fa)
	_ability.visible = not def.text_fa.is_empty()
	_name.text = (tr("COLLECTION_NAME_FMT") % [def.name_fa, Fa.digits(lv)]) if owned else tr("COLLECTION_LOCKED_NAME_FMT") % def.name_fa
	_name.add_theme_color_override("font_color", RARITY_COLORS[def.rarity])
	_info.text = tr("COLLECTION_INFO_FMT") % [tr(RARITY_NAMES[def.rarity]), tr(ERA_NAMES[def.era])] # هزینه و قدرت روی خود کارت پیداست
	_level_up.visible = owned
	if not owned:
		_progress.text = how_to_get(def)
		_reason.text = tr("COLLECTION_LOCKED_NOT_IN_DECK")
		_copies_bar.visible = false
		return
	var err: String = col.check_level_up(_selected)
	if err == "max_level":
		_progress.text = tr("COLLECTION_MAX_LEVEL")
	else:
		_progress.text = tr("COLLECTION_PROGRESS_FMT") % [Fa.digits(col.cards[_selected]["copies"]),
			Fa.digits(col.copies_needed(_selected)), Fa.digits(Collection.COINS[lv])]
	_reason.text = tr(REASONS.get(err, ""))
	_level_up.disabled = err != ""
	_copies_bar.visible = err != "max_level"
	if _copies_bar.visible:
		var need: int = col.copies_needed(_selected)
		_copies_bar.max_value = need
		_copies_bar.value = mini(int(col.cards[_selected]["copies"]), need)
		_copies_bar.add_theme_stylebox_override("fill", _round_style(COPIES_READY if _copies_bar.value >= _copies_bar.max_value else COPIES_FILL))
	UiMotion.nudge(_level_up, err == "")


## راه به‌دست‌آوردن کارت قفل‌شده: همه‌ی کارت‌ها از صندوق‌های جایزه‌ی برد می‌افتند؛ شانس هر رده از ChestRoll.ODDS.
static func how_to_get(def: CardDef) -> String:
	var per_mille: int = 0
	for odd: Array in ChestRoll.ODDS:
		if odd[0] == def.rarity:
			per_mille = int(odd[1])
	@warning_ignore("integer_division")
	var text: String = tr_static("COLLECTION_HOW_TO_GET_FMT") % [tr_static(RARITY_NAMES[def.rarity]), Fa.digits(per_mille / 10)]
	if def.rarity == "legendary":
		text += "\n" + tr_static("COLLECTION_PITY_FMT") % Fa.digits(ChestRoll.PITY_LIMIT)
	return text


static func tr_static(key: String) -> String:
	return TranslationServer.translate(key)


func _refresh() -> void:
	var col: Collection = save.player.collection
	_coins.text = tr("COLLECTION_COINS_FMT") % Fa.digits(col.coins)
	_age.text = tr("COLLECTION_AGE_FMT") % tr(HirtashkAge.key(save.wins, save.story_khan))
	_cards_tab.theme_type_variation = &"PrimaryButton" if not _deck_mode and not _commander_mode else &""
	_deck_tab.theme_type_variation = &"PrimaryButton" if _deck_mode else &""
	_commander_tab.theme_type_variation = &"PrimaryButton" if _commander_mode else &""
	_deck_box.visible = _deck_mode
	_era_row.visible = not _commander_mode and not _deck_mode
	_sort_row.visible = not _commander_mode
	_sort_caption.visible = not _deck_mode
	copy_button.visible = _deck_mode
	paste_button.visible = _deck_mode
	copy_button.disabled = deck.size() != SaveData.DECK_SIZE
	_title_label.visible = not _deck_mode # در حالت دسته جا برای شبکه‌ی کارت‌ها
	_wallet.visible = not _deck_mode
	_age.visible = not _deck_mode
	_scroll.visible = not _commander_mode
	_commander_scroll.visible = _commander_mode
	if _commander_mode:
		_build_commanders()
	for i: int in _era_buttons.size():
		_era_buttons[i].theme_type_variation = &"PrimaryButton" if ERAS[i][0] == _era else &""
	for id: String in cells:
		_refresh_cell(id, col)
	_refresh_sort_buttons()
	_apply_order()
	for i: int in deck_cells.size():
		var has: bool = i < deck.size()
		deck_cells[i].disabled = not has
		deck_cards[i].visible = has
		if has:
			var def: CardDef = db.cards[deck[i]]
			if deck_cards[i].card_info.get("id", "") != def.id:
				deck_cards[i].card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def, "level": save.player.collection.level_of(def.id)}
				deck_cards[i].show_info()
	for i: int in slot_buttons.size():
		slot_buttons[i].theme_type_variation = &"PrimaryButton" if i == save.deck_slot else &""
	var valid: bool = PlayerData.deck_valid(deck, col)
	_deck_count.text = "%s/%s" % [Fa.digits(deck.size()), Fa.digits(SaveData.DECK_SIZE)]
	var edge: Color = COUNT_FULL if deck.size() == SaveData.DECK_SIZE else COUNT_SHORT
	(_count_pill.get_theme_stylebox("panel") as StyleBoxFlat).border_color = edge
	_deck_count.add_theme_color_override("font_color", edge.lightened(0.6))
	_save_button.disabled = not valid
	_hint.text = tr("COLLECTION_DECK_HINT_FULL") if deck.size() >= SaveData.DECK_SIZE else tr("COLLECTION_DECK_HINT_FMT") % Fa.digits(SaveData.DECK_SIZE - deck.size())
	var costs: Array[int] = []
	for id: String in deck:
		costs.append((db.cards[id] as CardDef).cost)
	_curve.set_costs(costs)


func _refresh_cell(id: String, col: Collection) -> void:
	var b: Button = cells[id]
	var def: CardDef = db.cards[id]
	b.visible = _era == "" or def.era == _era
	var card: BoardCard = cell_cards[id]
	card.show_front = true
	var bar: ProgressBar = cell_bars[id]
	bar.visible = col.owns(id)
	(cell_locks[id] as Control).visible = not col.owns(id)
	if not col.owns(id):
		b.text = tr("COLLECTION_LOCKED_CELL")
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_color_override("font_color", RARITY_COLORS[def.rarity])
		b.disabled = false # لمس جزئیات را باز می‌کند؛ به دسته نمی‌رود
		b.modulate = LOCKED_CELL
		return
	b.add_theme_font_size_override("font_size", 22)
	var lv: int = col.level_of(id)
	if int(card.card_info.get("level", 1)) != lv: # پس از ارتقا یا به‌دست‌آمدن تصویر رده‌ی تازه
		card.card_info["level"] = lv
		card.show_info()
	_fill_cell_bar(bar, col, id, lv)
	var copies: String = tr("COLLECTION_MAX_COPIES") if lv >= Collection.MAX_LEVEL else "%s/%s" % [Fa.digits(col.cards[id]["copies"]), Fa.digits(col.copies_needed(id))]
	b.text = tr("COLLECTION_CELL_FMT") % [Fa.digits(lv), copies]
	var ready: bool = col.can_level_up(id) and not _deck_mode
	if ready: # نوار پر نسخه‌ها را نشان می‌دهد؛ متن فقط خبر ارتقا را می‌دهد
		b.text = tr("COLLECTION_CELL_READY_FMT") % Fa.digits(lv)
	b.add_theme_color_override("font_color", COPIES_READY if ready else RARITY_COLORS[def.rarity])
	b.disabled = _deck_mode and deck.has(id)
	b.modulate = DIM if b.disabled else Color.WHITE # رنگ کردن کل خانه تصویر را گل‌آلود می‌کرد


func _fill_cell_bar(bar: ProgressBar, col: Collection, id: String, lv: int) -> void:
	var need: int = maxi(col.copies_needed(id), 1)
	bar.max_value = need
	bar.value = need if lv >= Collection.MAX_LEVEL else mini(int(col.cards[id]["copies"]), need)
	var ready: bool = bar.value >= need
	bar.add_theme_stylebox_override("fill", _round_style(COPIES_READY if ready else COPIES_FILL))


## فهرست فرمانده‌ها و (برای هیرتاشک) نامه‌ها را از نو می‌سازد.
func _build_commanders() -> void:
	for child: Node in _commander_box.get_children():
		_commander_box.remove_child(child)
		child.queue_free()
	commander_buttons.clear()
	letter_buttons.clear()
	_add_head("COLLECTION_COMMANDERS_HEAD")
	_add_note(tr("FARMAN_WHEN"))
	var chosen: String = Unlocks.effective_commander(save)
	for row: Array in Unlocks.COMMANDERS:
		var id: String = row[0]
		var def: CommanderDef = db.commanders[id]
		var b: Button = _choice_button(def.name_fa, CommanderText.describe(id, save), row[1], id == chosen)
		b.disabled = not Unlocks.commander_unlocked(id, save.story_khan)
		b.pressed.connect(_pick_commander.bind(id))
		_add_medallion(b, id, id == chosen, b.disabled)
		commander_buttons[id] = b
	if chosen != "hirtashk":
		return
	_add_head("COLLECTION_LETTERS_HEAD")
	var equipped: String = Unlocks.effective_letter(save)
	for row: Array in Unlocks.LETTERS:
		var id: String = row[0]
		var def: LetterDef = db.letters[id]
		var b: Button = _choice_button(def.name_fa, tr("LETTER_DESC_" + id.to_upper()), row[1], id == equipped)
		b.disabled = not Unlocks.letter_unlocked(id, save.story_khan)
		b.pressed.connect(_pick_letter.bind(id))
		letter_buttons[id] = b


func _add_note(text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", ABILITY_COLOR)
	_commander_box.add_child(l)


func _add_head(key: String) -> void:
	var l: Label = Label.new()
	l.text = tr(key)
	l.theme_type_variation = &"AccentLabel"
	l.add_theme_font_size_override("font_size", 36)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_commander_box.add_child(l)


## دکمه‌ی یک گزینه: نام، توضیح فرمان، و «پس از خوان N» اگر قفل است. قفل‌شده کم‌رنگ می‌شود.
func _choice_button(title: String, desc: String, need_khan: int, equipped: bool) -> Button:
	var b: Button = Button.new()
	var unlocked: bool = save.story_khan >= need_khan
	var tag: String = tr("COLLECTION_EQUIPPED") if equipped else ("" if unlocked else tr("COLLECTION_LOCKED_FMT") % Fa.digits(need_khan))
	b.text = "%s%s\n%s" % [title, "  ·  " + tag if tag != "" else "", desc]
	b.custom_minimum_size = Vector2(0, 104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_font_override("font", get_theme_default_font())
	b.theme_type_variation = &"PrimaryButton" if equipped else &""
	b.modulate = Color.WHITE if unlocked else DIM
	TapScroll.ignore_touch(b)
	_commander_box.add_child(b)
	return b


## مدال فرمانده در ابتدای ردیف (سمت راست)؛ جایش با حاشیه‌ی متن خالی می‌ماند.
func _add_medallion(b: Button, id: String, equipped: bool, locked: bool) -> void:
	var m: CommanderMedallion = CommanderMedallion.make(ROW_MEDALLION)
	m.set_commander(id)
	m.set_state(equipped, locked)
	b.add_child(m)
	b.resized.connect(func() -> void: m.position = Vector2(b.size.x - ROW_MEDALLION - 10.0, (b.size.y - ROW_MEDALLION) * 0.5))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style: StyleBox = b.get_theme_stylebox(state).duplicate()
		style.content_margin_right = ROW_MEDALLION + 16.0
		b.add_theme_stylebox_override(state, style)


func _pick_commander(id: String) -> void:
	if Unlocks.commander_unlocked(id, save.story_khan):
		save.commander = id
		Sfx.play("select")
		_save_choice()


func _pick_letter(id: String) -> void:
	if Unlocks.letter_unlocked(id, save.story_khan):
		save.letter = id
		Sfx.play("select")
		_save_choice()


func _save_choice() -> void:
	PlayerData.save(save, save_path)
	_refresh()


## وقتی جزئیات باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _overlay.visible:
		_overlay.hide()
		return
	if deck != save.deck and PlayerData.deck_valid(deck, save.player.collection):
		_save_deck() # تغییر دسته با رفتن از صفحه گم نشود
	super()
