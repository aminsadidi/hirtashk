class_name DeckView
extends VBoxContainer
## برگه‌ی «دسته»: دوازده کارت دسته و دکمه‌ی «ویرایش دسته».
## در ویرایش، کارت‌های دیگر بازیکن پایین می‌آیند: کارت را بزن، همان‌جا «استفاده»، بعد کارتی را که برود از بالا بزن.
## پایین چند ردیف است و بالا و پایین می‌لغزد؛ دسته در ویرایش جمع‌وجورتر می‌شود تا برای انتخاب جا باشد.
## کشیدن کارت دسته روی یکی از پایینی‌ها هم عوضشان می‌کند. بیرون از ویرایش لمس، و در ویرایش نگه‌داشتن = توضیح کارت.

signal slot_picked(slot: int)
## کارت id به جای index دسته بیاید؛ index برابر اندازه‌ی دسته = جای خالی.
signal swap_asked(index: int, id: String)
signal suggest_pressed
signal copy_pressed
signal paste_pressed

const COLUMNS: int = 4
const ROWS: int = 3
const EDIT_COLUMNS: int = 6
const EDIT_ROWS: int = 2
const EDIT_FONT: int = 22
const BAR_ROOM: float = 14.0 # نوار لغزش
const MAX_SCALE: float = 1.42
const MIN_SCALE: float = 0.88
const GAP: float = 10.0
## کمترین جای فهرست پایین: یک ردیف کامل و کمی از بعدی.
const MIN_TRAY: float = 330.0
const SPARE_HEAD: float = 40.0
const BADGE_ROOM: float = 14.0 # نشان هزینه از بالای کارت بیرون می‌زند و لبه‌ی فهرست می‌بریدش
const MAX_GAP: float = 40.0
const NOTE_COLOR: Color = Color(1.0, 0.9, 0.65)
const GHOST_LIFT: float = 1.12
const GHOST_Z: int = 60
## خانه در این جا ورق نمی‌خورد؛ لغزاندن کج انگشت صفحه را عوض نکند.
const OWN_SWIPE: StringName = &"own_swipe"

var slots: SegmentBar
var cells: Array[DeckCell] = []
## id -> DeckCell؛ کارت‌هایی که بیرون دسته‌اند (بقیه پنهان).
var spares: Dictionary = {}
var spare_scroll: ScrollContainer
var spare_note: Label
var hint: Label
var edit_button: Button
var done_button: Button
var suggest_button: Button
var code_button: Button
var copy_button: Button
var paste_button: Button
## انتخاب نیمه‌کاره: جای دسته (۱- = هیچ) یا کارت بیرون دسته ("" = هیچ).
var chosen_index: int = -1
var chosen_id: String = ""
## «استفاده» زده شده و بازی منتظر کارتی است که برود.
var using: bool = false
var editing: bool = false

var _deck: Array[String] = []
var _db: ContentDb
var _col: Collection
var _area: Control
var _grid: GridContainer
var _tray: Panel
var _spare_grid: GridContainer
var _main_row: HBoxContainer
var _code_row: HBoxContainer
var _ghost: Control
var _ghost_card: BoardCard
var _target: DeckCell
var _scale: float = MAX_SCALE
var _spare_scale: float = MAX_SCALE


func _init() -> void:
	name = "DeckView"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var titles: Array = []
	for i: int in SaveData.DECK_SLOTS:
		titles.append([str(i), TranslationServer.translate("COLLECTION_DECK_SLOT_FMT") % Fa.digits(i + 1), "Slot%d" % i])
	slots = SegmentBar.new(titles, 62.0, 28)
	slots.picked.connect(func(key: String) -> void: slot_picked.emit(int(key)))
	add_child(slots)
	hint = HomeUi.label("", 28, NOTE_COLOR)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.clip_text = true # یک خط؛ وگرنه با هر پیام کارت‌ها زیر انگشت جابه‌جا می‌شدند
	add_child(hint)
	_build_area()
	edit_button = _button(self, "COLLECTION_DECK_EDIT", set_editing.bind(true))
	done_button = _button(self, "COLLECTION_DECK_DONE", _finish)
	for b: Button in [edit_button, done_button]:
		b.theme_type_variation = &"PrimaryButton"
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 34)
	_main_row = _row()
	suggest_button = _button(_main_row, "COLLECTION_DECK_SUGGEST", suggest_pressed.emit)
	code_button = _button(_main_row, "DECK_CODE", show_code.bind(true))
	_code_row = _row()
	copy_button = _button(_code_row, "DECK_CODE_COPY", copy_pressed.emit)
	paste_button = _button(_code_row, "DECK_CODE_PASTE", paste_pressed.emit)
	for b: Button in [copy_button, paste_button]:
		b.pressed.connect(show_code.bind(false))
	set_editing(false)


## دو دکمه‌ی کد جای دو دکمه‌ی اصلی می‌آیند و پس از کار برمی‌گردند؛ صفحه همیشه یک ردیف دکمه دارد.
func show_code(shown: bool) -> void:
	_code_row.visible = shown and not editing
	_main_row.visible = not shown and not editing


## ویرایش: کارت‌های دیگر پایین می‌آیند و دکمه‌های دیگر کنار می‌روند.
func set_editing(on: bool) -> void:
	editing = on
	slots.visible = not on # جا برای کارت‌ها
	edit_button.visible = not on
	done_button.visible = on
	_tray.visible = on
	for cell: DeckCell in cells:
		cell.touch.any_way = on
	if on:
		_grid.add_to_group(OWN_SWIPE)
	elif _grid.is_in_group(OWN_SWIPE):
		_grid.remove_from_group(OWN_SWIPE)
	_grid.columns = EDIT_COLUMNS if on else COLUMNS
	_area.custom_minimum_size.y = EDIT_ROWS * (_row_height(MIN_SCALE) + GAP) + MIN_TRAY if on else ROWS * (_row_height(MIN_SCALE) + GAP)
	show_code(false)
	if on:
		Sfx.play("tab")
	if _db != null:
		clear_choice()
	_fit()
	if on:
		spare_scroll.scroll_vertical = 0


func _finish() -> void:
	Sfx.play("back")
	set_editing(false)


# ───────────────────────── ساختن ─────────────────────────

## دسته و فهرست پایین در یک جای ساده‌اند تا اندازه‌ی کارت از بلندی همان جا حساب شود.
func _build_area() -> void:
	_area = Control.new()
	_area.layout_direction = Control.LAYOUT_DIRECTION_LTR # جاها دستی حساب می‌شوند؛ خود کارت‌ها راست‌به‌چپ می‌مانند
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.resized.connect(_fit)
	add_child(_area)
	_grid = GridContainer.new()
	_grid.name = "DeckGrid"
	_grid.columns = COLUMNS
	_grid.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_area.add_child(_grid)
	for i: int in SaveData.DECK_SIZE:
		var cell: DeckCell = DeckCell.new()
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(cell)
		_listen(cell)
		cells.append(cell)
	_tray = Panel.new()
	_tray.name = "SpareTray"
	_tray.add_theme_stylebox_override("panel", HomeUi.box(HomeUi.CALM, HomeUi.CALM_EDGE, 18, 2))
	_tray.add_to_group(OWN_SWIPE)
	_area.add_child(_tray)
	spare_note = HomeUi.label("", 26, HomeUi.CREAM)
	spare_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spare_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	spare_note.clip_text = true
	_tray.add_child(spare_note)
	spare_scroll = ScrollContainer.new()
	spare_scroll.name = "SpareScroll"
	spare_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tray.add_child(spare_scroll)
	_spare_grid = GridContainer.new()
	_spare_grid.columns = COLUMNS
	_spare_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL # کارت کم هم از لبه‌ی راست شروع شود
	_spare_grid.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
	_spare_grid.add_theme_constant_override("h_separation", 0)
	_spare_grid.add_theme_constant_override("v_separation", int(GAP))
	spare_scroll.add_child(_spare_grid)
	_ghost = Control.new()
	_ghost.top_level = true
	_ghost.z_index = GHOST_Z
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.hide()
	add_child(_ghost)
	_ghost_card = CardCell.make_face(_ghost, 1.0, true)


func _listen(cell: DeckCell) -> void:
	cell.touch.tapped.connect(_on_tap.bind(cell))
	cell.touch.held.connect(_on_hold.bind(cell))
	cell.touch.drag_started.connect(_on_drag.bind(cell))
	cell.touch.drag_moved.connect(_on_drag_move.bind(cell))
	cell.touch.dropped.connect(_on_drop.bind(cell))


func _row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	return row


func _button(row: Container, text: String, action: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(action)
	UiMotion.add_press_bounce(b)
	row.add_child(b)
	return b


func _row_height(s: float) -> float:
	return CardCell.FACE_SIZE.y * s + DeckCell.NAME_HEIGHT


func _fit() -> void:
	var rows: int = EDIT_ROWS if editing else ROWS
	_scale = clampf((_area.size.y / ROWS - _row_height(0.0) - GAP) / CardCell.FACE_SIZE.y, MIN_SCALE, MAX_SCALE)
	if editing:
		_scale = clampf((_area.size.x / EDIT_COLUMNS - GAP) / CardCell.FACE_SIZE.x, MIN_SCALE, _scale)
	_spare_scale = clampf((_spare_width() - GAP * 1.5) / CardCell.FACE_SIZE.x, MIN_SCALE, MAX_SCALE)
	for cell: DeckCell in cells:
		cell.fit(_scale, 0.0, 0.0)
		cell.title.add_theme_font_size_override("font_size", EDIT_FONT if editing else DeckCell.NAME_FONT)
	for id: String in spares:
		(spares[id] as DeckCell).fit(_spare_scale, _spare_width(), BADGE_ROOM)
	var gap: float = GAP if editing else clampf(_area.size.y / ROWS - _row_height(_scale), GAP, MAX_GAP)
	_grid.add_theme_constant_override("v_separation", int(gap))
	_put(_grid, Vector2.ZERO, Vector2(_area.size.x, rows * _row_height(_scale) + (rows - 1) * gap))
	_put(_tray, Vector2(0, _grid.size.y + GAP), Vector2(_area.size.x, maxf(_area.size.y - _grid.size.y - GAP, 0.0)))
	_put(spare_scroll, Vector2(8, SPARE_HEAD), Vector2(_tray.size.x - 16, maxf(_tray.size.y - SPARE_HEAD - 8.0, 0.0)))
	_fit_note()


func _spare_width() -> float:
	return (_area.size.x - 16.0 - BAR_ROOM) / COLUMNS


## اول اندازه، بعد جا: چیزی که راست‌به‌چپ است با بزرگ شدن به چپ رشد می‌کند و جایش می‌پرد.
static func _put(node: Control, at: Vector2, area: Vector2) -> void:
	node.size = area
	node.position = at


## بی‌کارت اضافه، همه‌ی جا مال پیام است.
func _fit_note() -> void:
	_put(spare_note, Vector2(20, 0), Vector2(_tray.size.x - 40, SPARE_HEAD if spare_scroll.visible else _tray.size.y))


# ───────────────────────── نمایش ─────────────────────────

func show_deck(deck: Array[String], slot: int, db: ContentDb, col: Collection) -> void:
	_deck = deck.duplicate()
	_db = db
	_col = col
	slots.select(str(slot))
	for i: int in cells.size():
		cells[i].show_card(deck[i] if i < deck.size() else "", db, col)
	_show_spares()
	copy_button.disabled = deck.size() != SaveData.DECK_SIZE
	clear_choice()


## کارت‌هایی که می‌شود به دسته آورد: داشته و بیرون از دسته؛ ارزان‌ترها اول.
func spare_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_col.cards.keys().filter(func(id: String) -> bool: return _db.cards.has(id) and not _deck.has(id)))
	ids.sort_custom(func(a: String, b: String) -> bool:
		return [(_db.cards[a] as CardDef).cost, a] < [(_db.cards[b] as CardDef).cost, b])
	return ids


func _show_spares() -> void:
	var ids: Array[String] = spare_ids()
	for id: String in spares:
		(spares[id] as DeckCell).visible = ids.has(id)
	for i: int in ids.size():
		if not spares.has(ids[i]):
			var cell: DeckCell = DeckCell.new()
			_spare_grid.add_child(cell)
			cell.touch.drags = false # کشیدن رو به بالا و پایین این‌جا فهرست را می‌لغزاند
			cell.fit(_spare_scale, _spare_width(), BADGE_ROOM)
			_listen(cell)
			cell.use.pressed.connect(use_chosen)
			spares[ids[i]] = cell
		var spare: DeckCell = spares[ids[i]]
		spare.show_card(ids[i], _db, _col)
		if spare.get_index() != i:
			_spare_grid.move_child(spare, i)
	spare_scroll.visible = not ids.is_empty()
	spare_note.text = tr("COLLECTION_NO_SPARE") if ids.is_empty() else tr("COLLECTION_SPARE_FMT") % Fa.digits(ids.size())
	_fit_note()


func clear_choice() -> void:
	chosen_index = -1
	chosen_id = ""
	using = false
	_mark()
	var missing: int = SaveData.DECK_SIZE - _deck.size()
	if missing > 0:
		hint.text = tr("COLLECTION_DECK_HINT_FMT") % Fa.digits(missing)
	else:
		hint.text = tr("COLLECTION_DECK_HINT_EDIT") if editing and spare_scroll.visible else tr("COLLECTION_DECK_HINT_FULL")


func has_choice() -> bool:
	return chosen_index >= 0 or chosen_id != ""


## کارت انتخاب‌شده حلقه‌ی طلایی می‌گیرد و هم‌ردیف‌هایش کم‌نور می‌شوند تا چشم سراغ طرف دیگر برود.
func _mark() -> void:
	for i: int in cells.size():
		cells[i].mark(i == chosen_index, chosen_index >= 0 and i != chosen_index)
	for id: String in spares:
		var spare: DeckCell = spares[id]
		spare.mark(id == chosen_id, using and id != chosen_id)
		spare.use.visible = id == chosen_id and not using


## برق کوتاه روی کارت‌های تازه، یکی پس از دیگری.
func flash(from: int = 0, count: int = SaveData.DECK_SIZE) -> void:
	for i: int in range(from, mini(from + count, cells.size())):
		cells[i].flash((i - from) * 0.04)


# ───────────────────────── انتخاب و کشیدن ─────────────────────────

func _on_tap(cell: DeckCell) -> void:
	var index: int = cells.find(cell)
	if index < 0:
		choose_spare(cell.card_id)
	elif editing:
		choose_index(mini(index, _deck.size()))
	elif cell.card_id != "":
		_on_hold(cell)
	else:
		set_editing(true)


## کارتی از دسته که می‌رود.
func choose_index(index: int) -> void:
	if chosen_id != "":
		swap_asked.emit(index, chosen_id)
	elif index == chosen_index:
		_cancel()
	elif not spare_scroll.visible:
		Sfx.play("error")
	else:
		chosen_index = index
		_mark()
		hint.text = tr("COLLECTION_PICK_EMPTY") if index >= _deck.size() else tr("COLLECTION_PICK_FMT") % (_db.cards[_deck[index]] as CardDef).name_fa
		Sfx.play("select")


## کارتی از پایین: دکمه‌ی «استفاده» روی خودش می‌آید.
func choose_spare(id: String) -> void:
	if id == chosen_id:
		_cancel()
		return
	chosen_id = id
	using = false
	_mark()
	hint.text = tr("COLLECTION_USE_HINT")
	if spares.has(id):
		spare_scroll.ensure_control_visible(spares[id]) # دکمه‌ی «استفاده» پایین کارت زیر لبه نماند
	Sfx.play("select")


func use_chosen() -> void:
	if chosen_id == "":
		return
	if chosen_index >= 0:
		swap_asked.emit(chosen_index, chosen_id)
	elif _deck.size() < SaveData.DECK_SIZE: # جای خالی هست؛ کسی لازم نیست برود
		swap_asked.emit(_deck.size(), chosen_id)
	else:
		using = true
		_mark()
		hint.text = tr("COLLECTION_PICK_OUT_FMT") % (_db.cards[chosen_id] as CardDef).name_fa
		Sfx.play("select")
		for i: int in cells.size(): # موج کوتاه روی دسته: «حالا از این‌ها»
			cells[i].flash(i * 0.03)


func _cancel() -> void:
	Sfx.play("back")
	clear_choice()


## فهرست را تا این کارت می‌لغزاند (کارت از برگه‌ی «کارت‌ها» آمده).
func reveal_spare(id: String) -> void:
	for i: int in 3:
		if is_inside_tree():
			await get_tree().process_frame
	if spares.has(id):
		spare_scroll.ensure_control_visible(spares[id])


func _on_hold(cell: DeckCell) -> void:
	if cell.card_id != "":
		CardZoom.open(self, _db.cards[cell.card_id], _col.level_of(cell.card_id))


func _on_drag(cell: DeckCell) -> void:
	if cell.card_id == "" or not editing or not spare_scroll.visible:
		return
	clear_choice()
	_ghost_card.card_info = cell.card.card_info.duplicate()
	_ghost_card.show_info()
	_ghost_card.scale = Vector2.ONE * _scale * GHOST_LIFT
	_ghost.modulate = Color.WHITE
	_ghost.show()
	cell.card.modulate.a = 0.25
	hint.text = tr("COLLECTION_DRAG_HINT")
	Sfx.play("select")


func _on_drag_move(at: Vector2, cell: DeckCell) -> void:
	if not _ghost.visible:
		return
	_ghost.global_position = at - CardCell.FACE_SIZE * _scale * GHOST_LIFT * Vector2(0.5, 0.75) # بالای انگشت، تا دیده شود
	var over: DeckCell = _partner_at(at, cell)
	if over != _target:
		if _target != null:
			_target.mark(false, false)
		_target = over
		if over != null:
			over.mark(true, false)


## کارت طرف دیگر زیر انگشت؛ null اگر نیست.
func _partner_at(at: Vector2, from: DeckCell) -> DeckCell:
	var others: Array = spares.values() if cells.has(from) else cells
	if cells.has(from) and not spare_scroll.get_global_rect().has_point(at):
		return null
	for other: DeckCell in others:
		if other.is_visible_in_tree() and other.get_global_rect().has_point(at):
			return other
	return null


func _on_drop(at: Vector2, cell: DeckCell) -> void:
	if not _ghost.visible:
		return
	_ghost.hide()
	_target = null
	var over: DeckCell = _partner_at(at, cell)
	clear_choice()
	if over == null:
		Sfx.play("back")
	elif cells.has(cell):
		swap_asked.emit(cells.find(cell), over.card_id)
	else:
		swap_asked.emit(mini(cells.find(over), _deck.size()), cell.card_id)
