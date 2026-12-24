extends SubScreen
## «مجموعه»: شبکه‌ی همه‌ی کارت‌ها با ارتقا، و در تب «دسته» ویرایش دسته‌ی ۱۲ کارتی.

const ERAS: Array = [["", "COLLECTION_ERA_ALL"], ["myth", "CARD_ERA_MYTH"], ["kings", "CARD_ERA_KINGS"], ["modern", "CARD_ERA_MODERN"]]
## دسته: ۱۲ کارت کوچک در ۶ ستون (دو ردیف).
const DECK_COLUMNS: int = 6
const DECK_CARD_SCALE: float = 0.98
const NOTE_COLOR: Color = Color(1.0, 0.9, 0.65)
## قرص شمار دسته: لبه‌ی فیروزه‌ای وقتی دسته کامل است، طلایی وقتی هنوز کارت کم دارد.
const COUNT_BG: Color = Color(0.06, 0.06, 0.18)
const COUNT_FULL: Color = Color(0.3, 0.8, 0.75)
const COUNT_SHORT: Color = Color(0.95, 0.68, 0.3)
const SUGGEST_FLASH: Color = Color(1.9, 1.7, 1.2)
const COUNT_FONT: int = 32
const SORT_UP: String = "▲"
const SORT_DOWN: String = "▼"

## پیشرفت بازیکن (با player زنده)؛ اگر ست نشود از فایل خوانده می‌شود. save_path برای تست.
var save: SaveData
var save_path: String = ""
## فایل تنظیمات (ترتیب فهرست در آن می‌ماند)؛ تست مسیر دیگری می‌دهد.
var settings_path: String = SettingsStore.DEFAULT_PATH
var db: ContentDb
var cells: Dictionary = {}  # id -> CardCell (همیشه همه‌ی کارت‌ها؛ فیلتر فقط پنهان می‌کند)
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
var room: CommanderRoom
## false = تست‌ها ذخیره را خودشان داده‌اند.
var _from_file: bool = false
var _seen_writes: int = -1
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
@onready var _detail: CardDetail = %Overlay


func _ready() -> void:
	db = PlayerData.content()
	_from_file = save == null
	_fresh()
	deck = _saved_deck()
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
	_hint.add_theme_color_override("font_color", NOTE_COLOR)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deck_box.add_child(_hint)
	_deck_box.move_child(_hint, 1)
	_build_slots()
	_build_eras()
	_build_sort_row()
	_build_cells()
	_build_deck_grid()
	_taps.append(TapScroll.attach(_scroll, func() -> Array: return cells.values()))
	TapScroll.pass_through(_commander_scroll)
	_cards_tab.pressed.connect(_set_mode.bind(false))
	_deck_tab.pressed.connect(_set_mode.bind(true))
	_commander_tab.pressed.connect(_set_commander_mode)
	_save_button.pressed.connect(_save_deck)
	_detail.level_up_pressed.connect(_do_level_up)
	_back.pressed.connect(go_back)
	for b: Button in [_cards_tab, _deck_tab, _commander_tab, _save_button, _back]:
		UiMotion.add_press_bounce(b)
	_wallet = WalletPill.wrap(_coins)
	_refresh()
	UiMotion.play_intro([%Title, _wallet, _back])


## فروشگاه، صندوق‌ها و این صفحه هم‌زمان در خانه‌اند: پیش از هر تغییر، ذخیره‌ی تازه خوانده می‌شود
## تا نسخه‌ی کهنه‌ی این صفحه روی خرید یا جایزه‌ی بخش دیگر نوشته نشود.
func _fresh() -> void:
	if _from_file:
		save = PlayerData.load(save_path)
		_seen_writes = PlayerData.writes


## کارت حذف‌شده از داده، صفحه را نمی‌شکند.
func _saved_deck() -> Array[String]:
	return save.deck.filter(func(id: String) -> bool: return db.cards.has(id))


## خانه این صفحه را دوباره نشان می‌دهد: اگر چیزی از بیرون ذخیره شده، سکه و کارت‌ها تازه می‌شوند.
func reload() -> void:
	if not _from_file or _seen_writes == PlayerData.writes:
		return
	var edited: bool = deck != _saved_deck()
	_fresh()
	if not edited:
		deck = _saved_deck()
	_refresh()


## دسته‌ی کاملِ عوض‌شده با رفتن از صفحه هم می‌ماند.
func keep_deck() -> void:
	if deck != save.deck and PlayerData.deck_valid(deck, save.player.collection):
		_save_deck()


## رفتن به برنامه‌ی دیگر: گوشی شاید بازی را همان‌جا ببندد.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		keep_deck()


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
	_fresh()
	if slot == save.deck_slot:
		return
	if PlayerData.deck_valid(deck, save.player.collection):
		save.deck = deck.duplicate()
	save.select_deck(slot)
	deck = _saved_deck()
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
	for id: String in ids:
		var cell: CardCell = CardCell.new()
		_grid.add_child(cell)
		cell.setup(db.cards[id], maxi(save.player.collection.level_of(id), 1), get_theme_default_font())
		cell.pressed.connect(_on_cell.bind(id))
		cells[id] = cell


## دوازده جای دسته؛ جای خالی قاب کم‌رنگ دارد.
func _build_deck_grid() -> void:
	_deck_grid.columns = DECK_COLUMNS
	var filled: StyleBoxEmpty = StyleBoxEmpty.new()
	var empty: StyleBoxFlat = StyleBoxFlat.new()
	empty.bg_color = Color(1, 1, 1, 0.04)
	empty.border_color = Color(1, 0.8, 0.45, 0.35)
	empty.set_border_width_all(2)
	empty.set_corner_radius_all(10)
	for i: int in SaveData.DECK_SIZE:
		var d: Button = Button.new()
		d.custom_minimum_size = Vector2(0, CardCell.FACE_SIZE.y * DECK_CARD_SCALE)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in CardCell.BUTTON_STATES:
			d.add_theme_stylebox_override(state, empty if state == "disabled" else filled)
		d.pressed.connect(_remove_from_deck.bind(i))
		_deck_grid.add_child(d)
		deck_cells.append(d)
		var card: BoardCard = CardCell.make_face(d, DECK_CARD_SCALE)
		d.resized.connect(func() -> void: card.position = Vector2((d.size.x - CardCell.FACE_SIZE.x * DECK_CARD_SCALE) / 2.0, 0.0))
		deck_cards.append(card)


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
		if (cells[ids[i]] as Button).get_index() != i: # جابه‌جایی بی‌دلیل، چیدمان همه را از نو حساب می‌کند
			_grid.move_child(cells[ids[i]], i)


## از بیرون (پس از کارت تازه): برگه‌ی دسته.
func open_deck() -> void:
	_set_mode(true)


func _set_mode(deck_mode: bool) -> void:
	if deck_mode:
		_era = "" # فیلتر دوره در حالت دسته نیست
	_deck_mode = deck_mode
	_commander_mode = false
	Sfx.play("tab")
	_detail.hide()
	_refresh()


func _set_commander_mode() -> void:
	_deck_mode = false
	_commander_mode = true
	Sfx.play("tab")
	_detail.hide()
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
	_fresh()
	if not PlayerData.deck_valid(deck, save.player.collection):
		return
	save.deck = deck.duplicate()
	Sfx.play("select")
	PlayerData.save(save, save_path)
	_refresh()
	_deck_count.text += "  " + tr("COLLECTION_SAVED")


func _open_detail(id: String) -> void:
	_detail.open(db.cards[id], save)


func _do_level_up() -> void:
	_fresh()
	var id: String = _detail.card_id()
	var old_tier: int = CardLook.art_tier(save.player.collection.level_of(id))
	var done: bool = save.player.collection.level_up(id) == ""
	if done:
		PlayerData.save(save, save_path)
		WalletPill.bump(_wallet)
	_refresh()
	_detail.refresh(save)
	if done:
		var new_level: int = save.player.collection.level_of(id)
		_celebrate_level_up(CardLook.art_tier(new_level) > old_tier, new_level)


## لحظه‌ی ارتقا: حلقه‌ی نور و جرقه دور کارت؛ اگر تصویر رده‌ی تازه باز شد، صحنه‌ی تمام‌صفحه‌ی تبدیل تصویر.
func _celebrate_level_up(new_tier: bool, new_level: int) -> void:
	Juice.flash_ring(self, _detail.big_card)
	Juice.burst(self, _detail.big_card)
	if not new_tier: # با رده‌ی تازه صدای صحنه‌ی ارتقا می‌آید
		Sfx.play("power_up")
	if new_tier:
		TierUpScene.open(self, db.cards[_detail.card_id()], new_level - 1, new_level)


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
		var cell: CardCell = cells[id]
		cell.visible = _era == "" or cell.def.era == _era
		cell.refresh(col, _deck_mode, deck.has(id))
	_refresh_sort_buttons()
	_apply_order()
	for i: int in deck_cells.size():
		var has: bool = i < deck.size()
		deck_cells[i].disabled = not has
		deck_cards[i].visible = has
		if has:
			var def: CardDef = db.cards[deck[i]]
			if deck_cards[i].card_info.get("id", "") != def.id:
				deck_cards[i].card_info = BoardCard.face_of(def, save.player.collection.level_of(def.id))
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


## تالار فرمانده را با وضعیت تازه از نو می‌سازد؛ فرمانده‌ای که دیده می‌شد همان می‌ماند.
func _build_commanders() -> void:
	var looked: String = room.seen if room != null else ""
	for child: Node in _commander_box.get_children():
		_commander_box.remove_child(child)
		child.queue_free()
	room = CommanderRoom.make(save, db, looked)
	room.commander_chosen.connect(_pick_commander)
	room.letter_chosen.connect(_pick_letter)
	_commander_box.add_child(room)
	commander_buttons = room.faces
	letter_buttons = room.letters
	_add_note(tr("FARMAN_NOTE"))


func _add_note(text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 25)
	l.add_theme_color_override("font_color", NOTE_COLOR)
	_commander_box.add_child(l)


func _pick_commander(id: String) -> void:
	_fresh()
	if Unlocks.commander_unlocked(id, save.story_khan):
		save.commander = id
		Sfx.play("select")
		_save_choice()


func _pick_letter(id: String) -> void:
	_fresh()
	if Unlocks.letter_unlocked(id, save.story_khan):
		save.letter = id
		Sfx.play("select")
		_save_choice()


func _save_choice() -> void:
	PlayerData.save(save, save_path)
	_refresh()


## وقتی جزئیات باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _detail.visible:
		_detail.hide()
		return
	keep_deck()
	super()
