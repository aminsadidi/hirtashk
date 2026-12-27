class_name FarmanUi
extends Control
## رابط انتخاب هدف فرمان روی تخته: درخشش هدف‌ها، کم‌نور شدن بقیه، راهنما، انتخاب سنگر و فهرست نابودشده‌ها.

const GLOW: Color = Color(0.95, 0.78, 0.35)
const DIM: Color = Color(0.45, 0.45, 0.45)
const INFO_SECONDS: float = 6.0 # توضیح فرمان را بشود در آرامش خواند
const HINT_WIDE: float = 560.0
const HINT_WRAP_CHARS: int = 36
const HINT_GAP: float = 12.0

## وضعیت انتخاب هدف یا صف فرمان عوض شد (تخته قفل کشیدن کارت‌ها را از نو می‌سنجد).
signal targeting_changed

var targeting: FarmanTargeting

var _button: FarmanBar
var _renderer: BoardRenderer
var _columns: Array[Node]
var _session: MatchSession
var _busy: bool = false
var _hint: PanelContainer
var _hint_label: Label
var _picker: PanelContainer
var _picker_list: VBoxContainer
var _info_id: int = 0


func setup(button: FarmanBar, renderer: BoardRenderer, columns: Array[Node]) -> void:
	_button = button
	_renderer = renderer
	_columns = columns
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR # مختصات مطلق؛ آینه‌ی RTL جای دکمه‌ها را عوض نکند
	z_index = 30
	_hint = _make_panel()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE # روی دست می‌نشیند؛ لمس کارت‌ها را نگیرد
	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_child(_hint_label)
	_hint.minimum_size_changed.connect(_place_hint, CONNECT_DEFERRED) # ارتفاع متن چندخطی یک فریم بعد معلوم می‌شود
	_picker = _make_panel()
	_picker_list = VBoxContainer.new()
	_picker.add_child(_picker_list)
	_button.activated.connect(_on_button)
	_button.info_requested.connect(_show_info)


## جلسه یا وضعیت عوض شد: حالت انتخاب را با جلسه هماهنگ و دوباره می‌کشد.
func refresh(session: MatchSession, busy: bool) -> void:
	if session != _session:
		_session = session
		targeting = FarmanTargeting.new(session)
	_busy = busy
	targeting.sync()
	if busy:
		targeting.cancel()
	_redraw()


## لغو انتخاب هدف؛ true اگر در حال انتخاب بود.
func cancel_targeting() -> bool:
	if targeting == null or not targeting.is_targeting():
		return false
	targeting.cancel()
	_redraw()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and cancel_targeting():
		get_viewport().set_input_as_handled()


func _on_button() -> void:
	if _busy or _session == null: # لمس زودتر از رسیدن جلسه
		return
	var ready: bool = _session.can_farman() and not targeting.is_targeting()
	targeting.press_button()
	_redraw_and_note()
	if ready and targeting.mode == FarmanTargeting.Mode.IDLE:
		_show_info(tr("FARMAN_NOTHING"))


## فرمان که در صف نشست، چند ثانیه توضیحش و راه برداشتنش دیده می‌شود.
func _redraw_and_note() -> void:
	_redraw()
	if targeting.mode == FarmanTargeting.Mode.QUEUED:
		_show_info(tr("FARMAN_QUEUED_HINT"))


func _on_card(uid: int) -> void:
	targeting.pick_card(uid)
	_redraw_and_note()


func _on_location(loc: int) -> void:
	targeting.pick_location(loc)
	_redraw_and_note()


func _redraw() -> void:
	for child: Node in get_children():
		if child != _hint and child != _picker:
			child.queue_free()
	_hint.hide()
	_picker.hide()
	_reset_dim()
	_button.refresh(_session, _busy, targeting)
	match targeting.mode:
		FarmanTargeting.Mode.PICK_CARD:
			if _session.farman_target_kind() == "chosen_destroyed_card_mine":
				_show_picker()
			else:
				_glow_cards(targeting.cards())
		FarmanTargeting.Mode.PICK_LOCATION:
			_glow_locations(targeting.locations())
	targeting_changed.emit()


func _glow_cards(uids: Array[int]) -> void:
	_say(FarmanBar.description(_session) + "\n" + tr("FARMAN_HINT_CARD"))
	for uid: int in _renderer.cards:
		var card: BoardCard = _renderer.cards[uid] as BoardCard
		if card == null or not is_instance_valid(card):
			continue
		if uids.has(uid):
			_overlay(Rect2(card.global_position, card.size * card.scale), _on_card.bind(uid))
		else:
			_dim(card)


func _glow_locations(locs: Array[int]) -> void:
	_say(FarmanBar.description(_session) + "\n" + tr("FARMAN_HINT_LOCATION"))
	for i: int in _columns.size():
		var column: LocationColumn = _columns[i] as LocationColumn
		if locs.has(i):
			_overlay(column.get_global_rect(), _on_location.bind(i))
		else:
			_dim(column)


func _show_picker() -> void:
	for child: Node in _picker_list.get_children():
		child.queue_free()
	var title: Label = Label.new()
	title.text = tr("FARMAN_HINT_GRAVE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_picker_list.add_child(title)
	for ci: CardInstance in _session.state.players[0].graveyard:
		if not targeting.cards().has(ci.uid):
			continue
		var item: Button = Button.new()
		var def: CardDef = _session.state.db.cards[ci.def_id] as CardDef
		item.text = tr("FARMAN_GRAVE_ITEM_FMT") % [def.name_fa, Fa.digits(ci.power_base)]
		item.custom_minimum_size = Vector2(380, 64)
		item.pressed.connect(_on_card.bind(ci.uid))
		_picker_list.add_child(item)
	_picker.show()
	_picker.reset_size()
	_picker.position = (size - _picker.size) / 2.0


## درخشش و لمس: دکمه‌ی شفاف با قاب طلایی روی rect.
func _overlay(rect: Rect2, on_tap: Callable) -> void:
	var glow: Button = Button.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(GLOW, 0.18)
	style.border_color = GLOW
	style.set_border_width_all(5)
	style.set_corner_radius_all(14)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		glow.add_theme_stylebox_override(state, style)
	glow.pressed.connect(on_tap)
	# اول افزودن، بعد جا دادن: گره‌ی بیرون از درخت در زبان فارسی راست‌به‌چپ حساب می‌شود و جایش آینه (بیرون از صفحه) می‌شد
	glow.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(glow)
	glow.position = rect.position - global_position
	glow.size = rect.size
	var tween: Tween = glow.create_tween().set_loops()
	tween.tween_property(glow, "modulate:a", 0.45, 0.5)
	tween.tween_property(glow, "modulate:a", 1.0, 0.5)


func _dim(node: CanvasItem) -> void:
	node.modulate = Color(DIM, node.modulate.a)


func _reset_dim() -> void:
	var nodes: Array[Node] = _columns.duplicate()
	for card: Variant in _renderer.cards.values():
		nodes.append(card as Node)
	for node: Node in nodes:
		if is_instance_valid(node):
			(node as CanvasItem).modulate = Color(Color.WHITE, (node as CanvasItem).modulate.a)


func _say(text: String) -> void:
	_hint_label.text = text
	var wide: bool = text.length() > HINT_WRAP_CHARS # متن بلند خط‌به‌خط می‌شود
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_hint_label.custom_minimum_size.x = HINT_WIDE if wide else 0.0
	# برچسب چندخطی ارتفاعش را از عرض فعلی‌اش می‌گیرد؛ با عرض صفر هر حرف یک خط می‌شد و کادری خالی و بسیار بلند می‌ساخت
	_hint_label.size.x = HINT_WIDE if wide else 0.0
	_hint.show()
	_place_hint()


## کادر راهنما اندازه‌ی متن، زیر سنگرها و بالای دکمه‌ها (پیش‌تر زیر دکمه می‌رفت و از صفحه بیرون می‌زد).
func _place_hint() -> void:
	_hint.reset_size()
	var below_board: float = 0.0
	for column: Node in _columns:
		below_board = maxf(below_board, (column as Control).get_global_rect().end.y + HINT_GAP)
	var above_button: float = _button.get_global_rect().position.y - HINT_GAP - _hint.size.y
	_hint.position = Vector2((size.x - _hint.size.x) / 2.0, minf(below_board, above_button) - global_position.y)


## توضیح فرمان با نگه‌داشتن دکمه؛ چند ثانیه می‌ماند.
func _show_info(note: String = "") -> void:
	if _session == null:
		return
	_info_id += 1
	var id: int = _info_id
	_say(FarmanBar.description(_session) + "\n" + (note if note != "" else tr("FARMAN_WHEN")))
	await get_tree().create_timer(INFO_SECONDS).timeout
	if id == _info_id and not targeting.is_targeting():
		_hint.hide()


func _make_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.hide()
	panel.z_index = 5
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.2, 0.94)
	style.border_color = GLOW
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel
