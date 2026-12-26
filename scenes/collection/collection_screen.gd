extends SubScreen
## «مجموعه»: سه برگه؛ همه‌ی کارت‌ها با ارتقا، دسته‌ی ۱۲ کارتی (لمس کارت = عوض کردن) و فرمانده.

const TABS: Array = [["cards", "COLLECTION_TAB_CARDS", "CardsTab"], ["deck", "COLLECTION_TAB_DECK", "DeckTab"], ["commander", "COLLECTION_TAB_COMMANDER", "CommanderTab"]]
const SORTS: Array[String] = ["level_desc", "cost_asc"]
const EMBEDDED_MARGIN: float = 10.0
const NOTE_COLOR: Color = Color(1.0, 0.9, 0.65)

## جایزه‌ی «راه ارتقا» گرفته شد؛ خانه نمایش باز شدنش را نشان می‌دهد.
signal road_taken(type: String, rewards: Dictionary)

## پیشرفت بازیکن (با player زنده)؛ اگر ست نشود از فایل خوانده می‌شود. save_path برای تست.
var save: SaveData
var save_path: String = ""
## فایل تنظیمات (ترتیب فهرست در آن می‌ماند)؛ تست مسیر دیگری می‌دهد.
var settings_path: String = SettingsStore.DEFAULT_PATH
var db: ContentDb
var cells: Dictionary = {}  # id -> CardCell (همیشه همه‌ی کارت‌ها)
var deck: Array[String] = []
## برگه‌ی باز: cards، deck یا commander.
var tab: String = "cards"
## جای کارتی از دسته که دارد عوض می‌شود؛ ۱- یعنی هیچ.
var picking: int = -1
var tabs: SegmentBar
var deck_view: DeckView
var road: RoadBar
var sort_button: Button
var _sort: String = SORTS[0]
var _count: Label
var _sort_row: HBoxContainer
var _pick_head: PanelContainer
var _pick_card: BoardCard
var _pick_text: Label
var _wallet: Control
## تب «فرمانده»: id -> Button (فرمانده‌ها و نامه‌ها، با آخرین ساخت).
var commander_buttons: Dictionary = {}
var letter_buttons: Dictionary = {}
var room: CommanderRoom
## false = تست‌ها ذخیره را خودشان داده‌اند.
var _from_file: bool = false
var _seen_writes: int = -1
var _taps: Array[TapScroll] = [] # نگه‌داشتن مرجع؛ وگرنه اتصال سیگنال با آزاد شدن شیء می‌میرد
## در تست‌ها جایگزین حافظه‌ی گوشی می‌شوند.
var clipboard_write: Callable = DisplayServer.clipboard_set
var clipboard_read: Callable = DisplayServer.clipboard_get

@onready var _coins: Label = %Coins
@onready var _age: Label = %Age
@onready var _scroll: ScrollContainer = %Scroll
@onready var _commander_scroll: ScrollContainer = %CommanderScroll
@onready var _commander_box: VBoxContainer = %CommanderBox
@onready var _title_label: Label = %Title
@onready var _grid: GridContainer = %Grid
@onready var _back: Button = %BackButton
@onready var _detail: CardDetail = %Overlay


func _ready() -> void:
	db = PlayerData.content()
	_from_file = save == null
	_fresh()
	deck = _saved_deck()
	_sort = SORTS[1] if SettingsStore.load_from(settings_path).collection_sort.begins_with("cost") else SORTS[0]
	if embedded: # حاشیه را خود خانه دارد؛ پهنا برای کارت‌های بزرگ‌تر
		var column: Control = _scroll.get_parent()
		column.offset_left = EMBEDDED_MARGIN
		column.offset_right = -EMBEDDED_MARGIN
		column.offset_top = EMBEDDED_MARGIN
		column.offset_bottom = 0.0
	_build_header()
	_build_deck_view()
	_build_pick_head()
	_build_cells()
	_taps.append(TapScroll.attach(_scroll, func() -> Array: return cells.values()))
	TapScroll.pass_through(_commander_scroll)
	_detail.level_up_pressed.connect(_do_level_up)
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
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


# ───────────────────────── ساختن بخش‌ها ─────────────────────────

func _build_header() -> void:
	var column: Node = _scroll.get_parent()
	tabs = SegmentBar.new(TABS)
	tabs.picked.connect(open_tab)
	column.add_child(tabs)
	column.move_child(tabs, _age.get_index() + 1)
	road = RoadBar.new()
	road.take_pressed.connect(_take_road)
	column.add_child(road)
	column.move_child(road, tabs.get_index() + 1)
	_sort_row = HBoxContainer.new()
	column.add_child(_sort_row)
	column.move_child(_sort_row, road.get_index() + 1)
	_count = HomeUi.label("", 28, NOTE_COLOR)
	_count.name = "OwnedCount"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sort_row.add_child(_count)
	sort_button = Button.new()
	sort_button.name = "SortButton"
	sort_button.flat = true
	sort_button.custom_minimum_size = Vector2(0, 56)
	sort_button.add_theme_font_size_override("font_size", 28)
	sort_button.add_theme_color_override("font_color", HomeUi.TEAL)
	sort_button.pressed.connect(_next_sort)
	UiMotion.add_press_bounce(sort_button)
	_sort_row.add_child(sort_button)


func _build_deck_view() -> void:
	deck_view = DeckView.new()
	var column: Node = _scroll.get_parent()
	column.add_child(deck_view)
	column.move_child(deck_view, _sort_row.get_index() + 1)
	deck_view.slot_picked.connect(_pick_slot)
	deck_view.card_pressed.connect(_start_pick)
	deck_view.suggest_pressed.connect(_suggest_deck)
	deck_view.copy_pressed.connect(_copy_deck_code)
	deck_view.paste_pressed.connect(_paste_deck_code)


## سر برگه‌ی انتخاب: کارتی که می‌رود، یک پرسش روشن و «انصراف».
func _build_pick_head() -> void:
	_pick_head = PanelContainer.new()
	_pick_head.add_theme_stylebox_override("panel", HomeUi.box(HomeUi.CALM, HomeUi.CALM_EDGE, 20, 2))
	var column: Node = _scroll.get_parent()
	column.add_child(_pick_head)
	column.move_child(_pick_head, deck_view.get_index() + 1)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_pick_head.add_child(row)
	var holder: Control = Control.new()
	holder.custom_minimum_size = CardCell.FACE_SIZE + Vector2(10, 12)
	row.add_child(holder)
	_pick_card = CardCell.make_face(holder, 1.0)
	_pick_card.position = Vector2(5, 6)
	_pick_text = HomeUi.label("", 30, HomeUi.CREAM)
	_pick_text.name = "PickText"
	_pick_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pick_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_pick_text)
	var cancel: Button = Button.new()
	cancel.name = "PickCancel"
	cancel.text = "MM_CANCEL"
	cancel.custom_minimum_size = Vector2(150, 72)
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.add_theme_font_size_override("font_size", 28)
	cancel.pressed.connect(_stop_pick)
	UiMotion.add_press_bounce(cancel)
	row.add_child(cancel)


func _build_cells() -> void:
	var ids: Array = db.cards.keys()
	ids.sort()
	for id: String in ids:
		var cell: CardCell = CardCell.new()
		_grid.add_child(cell)
		cell.setup(db.cards[id], maxi(save.player.collection.level_of(id), 1), get_theme_default_font())
		cell.pressed.connect(_on_cell.bind(id))
		cells[id] = cell


# ───────────────────────── ترتیب و برگه‌ها ─────────────────────────

func _next_sort() -> void:
	_sort = SORTS[(SORTS.find(_sort) + 1) % SORTS.size()]
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.collection_sort = _sort
	store.save_to(settings_path)
	Sfx.play("toggle")
	_scroll.scroll_vertical = 0
	_refresh()


## قفل‌شده‌ها همیشه پایین؛ در ترتیب سطح، کارت‌های آماده‌ی ارتقا اول می‌آیند.
func ordered_ids() -> Array[String]:
	var col: Collection = save.player.collection
	var by_cost: bool = _sort == SORTS[1] or picking >= 0 # برای چیدن دسته هزینه مهم است
	var ids: Array[String] = []
	ids.assign(cells.keys())
	var keys: Dictionary = {}
	for id: String in ids:
		var cost: int = (db.cards[id] as CardDef).cost
		var ready: int = 0 if col.can_level_up(id) and not by_cost else 1
		var level: int = -col.level_of(id)
		keys[id] = [0 if col.owns(id) else 1, ready, cost if by_cost else level, level if by_cost else cost, id]
	ids.sort_custom(func(a: String, b: String) -> bool: return keys[a] < keys[b])
	return ids


func _apply_order() -> void:
	var ids: Array[String] = ordered_ids()
	for i: int in ids.size():
		if (cells[ids[i]] as Button).get_index() != i: # جابه‌جایی بی‌دلیل، چیدمان همه را از نو حساب می‌کند
			_grid.move_child(cells[ids[i]], i)


## از بیرون (پس از کارت تازه): برگه‌ی دسته.
func open_deck() -> void:
	open_tab("deck")


func open_tab(key: String) -> void:
	tab = key
	picking = -1
	Sfx.play("tab")
	deck_view.show_code(false)
	_detail.hide()
	_scroll.scroll_vertical = 0
	_refresh()


func _on_cell(id: String) -> void:
	if picking < 0:
		_detail.open(db.cards[id], save)
	else:
		_put_card(id)


# ───────────────────────── دسته ─────────────────────────

## کارت‌هایی که می‌شود به دسته آورد: داشته و بیرون از دسته.
func _spare_cards() -> Array:
	return save.player.collection.cards.keys().filter(func(id: String) -> bool: return db.cards.has(id) and not deck.has(id))


## لمس یک کارت دسته: فهرست جایگزین‌ها باز می‌شود. جای خالی همان‌طور پر می‌شود.
func _start_pick(index: int) -> void:
	if _spare_cards().is_empty():
		Sfx.play("error")
		deck_view.hint.text = tr("COLLECTION_NO_SPARE")
		return
	picking = mini(index, deck.size())
	Sfx.play("select")
	_scroll.scroll_vertical = 0
	_refresh()


func _stop_pick() -> void:
	picking = -1
	Sfx.play("back")
	_refresh()


func _put_card(id: String) -> void:
	if deck.has(id) or not save.player.collection.owns(id):
		return
	var at: int = picking
	if at < deck.size():
		deck[at] = id
	else:
		deck.append(id)
	picking = -1
	Sfx.play("card_place")
	_keep()
	_refresh()
	deck_view.flash(at, 1)
	if deck.size() == SaveData.DECK_SIZE:
		deck_view.hint.text = tr("COLLECTION_DECK_SAVED")


## دسته‌ی کامل همان لحظه ذخیره می‌شود؛ دسته‌ی نیمه‌کاره (کد دوستی که کارتش را نداری) تا کامل نشود نه.
func _keep() -> void:
	var wanted: Array[String] = deck.duplicate()
	_fresh()
	if PlayerData.deck_valid(wanted, save.player.collection):
		save.deck = wanted
		PlayerData.save(save, save_path)


func _pick_slot(slot: int) -> void:
	_fresh()
	if slot == save.deck_slot:
		return
	save.select_deck(slot)
	deck = _saved_deck()
	PlayerData.save(save, save_path)
	Sfx.play("tab")
	_refresh()


func _suggest_deck() -> void:
	deck = DeckBuilder.build(save.player.collection.cards.keys(), db.cards, DeckBuilder.load_strength())
	Sfx.play("card_place")
	_keep()
	_refresh()
	deck_view.flash()
	deck_view.hint.text = tr("COLLECTION_DECK_SUGGESTED")


func _copy_deck_code() -> void:
	clipboard_write.call(tr("DECK_CODE_MESSAGE") % DeckCode.encode(deck))
	Sfx.play("toggle")
	deck_view.hint.text = tr("DECK_CODE_COPIED")


## دسته‌ی دوست روی صفحه می‌آید؛ کارت‌هایی که بازیکن ندارد خالی می‌مانند و نامشان گفته می‌شود.
func _paste_deck_code() -> void:
	var ids: Array[String] = DeckCode.decode(str(clipboard_read.call()))
	if ids.is_empty():
		Sfx.play("error")
		deck_view.hint.text = tr("DECK_CODE_BAD")
		return
	var missing: PackedStringArray = []
	deck = []
	for id: String in ids:
		if save.player.collection.cards.has(id):
			deck.append(id)
		else:
			missing.append((db.cards[id] as CardDef).name_fa)
	Sfx.play("card_place")
	_keep()
	_refresh()
	deck_view.flash()
	if missing.is_empty():
		deck_view.hint.text = tr("DECK_CODE_PASTED")
	else:
		deck_view.hint.text = tr("DECK_CODE_MISSING") % [Fa.digits(missing.size()), "، ".join(missing.slice(0, 3)) + ("..." if missing.size() > 3 else "")]


# ───────────────────────── ارتقا ─────────────────────────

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


func _take_road() -> void:
	_fresh()
	var rewards: Dictionary = UpgradeRoad.claim(save.missions, save.player)
	if rewards.is_empty() or PlayerData.save(save, save_path) != OK:
		return
	_refresh()
	road_taken.emit("pouch_s" if (rewards["cards"] as Array).is_empty() else "pack_s", rewards)


# ───────────────────────── نمایش ─────────────────────────

func _refresh() -> void:
	var col: Collection = save.player.collection
	var choosing: bool = tab == "deck" and picking >= 0
	_coins.text = tr("COLLECTION_COINS_FMT") % Fa.digits(col.coins)
	_age.text = tr("COLLECTION_AGE_FMT") % tr(HirtashkAge.key(save.wins, save.story_khan))
	tabs.select(tab)
	road.visible = tab == "cards"
	_sort_row.visible = tab == "cards"
	deck_view.visible = tab == "deck" and not choosing
	_pick_head.visible = choosing
	_scroll.visible = tab == "cards" or choosing
	_commander_scroll.visible = tab == "commander"
	for node: CanvasItem in [_title_label, _wallet, _age]: # برگه‌ی دسته جا را برای کارت‌ها می‌خواهد
		node.visible = tab != "deck"
	if tab == "commander":
		_build_commanders()
	elif tab == "deck":
		deck_view.show_deck(deck, save.deck_slot, db, col)
	if choosing:
		_show_pick_head()
	if _scroll.visible:
		road.refresh(save.missions, save.player)
		_count.text = tr("COLLECTION_OWNED_FMT") % [Fa.digits(cells.keys().filter(col.owns).size()), Fa.digits(cells.size())]
		sort_button.text = "%s %s" % [tr("COLLECTION_SORT_BY"), tr("COLLECTION_SORT_COST" if _sort == SORTS[1] else "COLLECTION_SORT_LEVEL")]
		for id: String in cells:
			var cell: CardCell = cells[id]
			cell.visible = not choosing or (col.owns(id) and not deck.has(id))
			cell.refresh(col, choosing)
		_apply_order()


func _show_pick_head() -> void:
	var leaving: bool = picking < deck.size()
	(_pick_card.get_parent() as Control).visible = leaving
	if not leaving:
		_pick_text.text = tr("COLLECTION_PICK_EMPTY")
		return
	var def: CardDef = db.cards[deck[picking]]
	_pick_card.card_info = BoardCard.face_of(def, save.player.collection.level_of(def.id))
	_pick_card.show_info()
	_pick_text.text = tr("COLLECTION_PICK_FMT") % def.name_fa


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


## برگشت: اول پنجره‌ی جزئیات، بعد انتخاب جایگزین، بعد خود صفحه.
func go_back() -> void:
	if not close_layer():
		super()


## لایه‌ی باز روی صفحه را می‌بندد؛ false اگر چیزی باز نبود.
func close_layer() -> bool:
	if _detail.visible:
		_detail.hide()
		return true
	if picking >= 0:
		_stop_pick()
		return true
	return false
