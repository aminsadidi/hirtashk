class_name BoardCard
extends Card
## کارت آزمایشی بدون تصویر: نام، توانایی، هزینه‌ی فرّ و قدرت؛ قاب به رنگ کمیابی.
## نگه‌داشتن ۰٫۴ ثانیه، راست‌کلیک یا لمس کارت روی تخته، بزرگ‌نمای کارت را باز می‌کند.

const HOLD_SEC: float = 0.4
const MOVE_SLOP: float = 12.0

@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _frame: Panel = %Frame

var _press_pos: Vector2 = Vector2.ZERO
var _press_time: float = 0.0
var _pressing: bool = false
var _was_held: bool = false


func _ready() -> void:
	super._ready()
	gui_input.connect(_on_card_input)


## متن‌ها را از card_info پر می‌کند (ارقام فارسی).
func show_info() -> void:
	if card_info.get("hidden", false):
		_name_label.text = ""
		_text_label.text = tr("COMMON_HIDDEN_NAME")
		_cost_label.text = ""
		_power_label.text = ""
		_frame.add_theme_stylebox_override("panel", CardLook.framed(_frame.get_theme_stylebox("panel"), ""))
		return
	_name_label.text = card_info.get("name_fa", "")
	_text_label.text = card_info.get("text_fa", "")
	_cost_label.text = Fa.digits(card_info.get("cost", 0))
	_power_label.text = Fa.digits(card_info.get("power", 0))
	_frame.add_theme_stylebox_override("panel", CardLook.framed(_frame.get_theme_stylebox("panel"), card_info.get("rarity", "")))


## قدرت نمایش‌داده‌شده را عوض می‌کند.
func set_power(power: int) -> void:
	if card_info.get("hidden", false):
		return
	card_info["power"] = power
	_power_label.text = Fa.digits(power)


## کارت الان در دست بازیکن است (کشیده می‌شود)؟
func is_dragging() -> bool:
	return current_state == DraggableState.HOLDING


## کشیدن را لغو می‌کند و کارت را به جای خودش برمی‌گرداند (بدون رها کردن روی هیچ ظرفی).
func cancel_drag() -> void:
	if not is_dragging():
		return
	change_state(DraggableState.IDLE)
	if card_container != null:
		card_container._holding_cards.erase(self)
	_pressing = false
	return_card()


func _process(delta: float) -> void:
	super._process(delta)
	if not _pressing:
		return
	if _moved():
		_pressing = false # کشیدن است، نه نگه‌داشتن
		return
	_press_time += delta
	if _press_time >= HOLD_SEC:
		_pressing = false
		_open_zoom()


func _notification(what: int) -> void:
	# کارتی که وسط کشیدن/شناور شدن آزاد می‌شود شمارنده‌های ایستای فریم‌ورک را نگه نمی‌دارد (وگرنه کارت‌های بازی بعد کشیده نمی‌شوند).
	if what == NOTIFICATION_PREDELETE:
		if current_state == DraggableState.HOLDING:
			Card.holding_card_count = maxi(0, Card.holding_card_count - 1)
		elif current_state == DraggableState.HOVERING:
			Card.hovering_card_count = maxi(0, Card.hovering_card_count - 1)


func _enter_state(state: DraggableState, from_state: DraggableState) -> void:
	super._enter_state(state, from_state)
	if state == DraggableState.HOLDING:
		_was_held = true


func _can_start_hovering() -> bool:
	return super._can_start_hovering() and not _zoom_open()


func _handle_mouse_pressed() -> void:
	if _zoom_open():
		return
	super._handle_mouse_pressed()


func _on_card_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed:
		_open_zoom()
	elif mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
		_start_press()
	elif mouse.button_index == MOUSE_BUTTON_LEFT:
		var tap: bool = _pressing and not _was_held and not can_be_interacted_with
		_pressing = false
		_was_held = false
		if tap:
			_open_zoom() # کارت قفل‌شده روی تخته: لمس ساده


func _start_press() -> void:
	_pressing = true
	_press_pos = get_global_mouse_position()
	_press_time = 0.0


func _moved() -> bool:
	return get_global_mouse_position().distance_to(_press_pos) > MOVE_SLOP


func _zoom_open() -> bool:
	return is_inside_tree() and CardZoom.is_open(get_tree())


## بزرگ‌نما را باز می‌کند؛ اگر کارت همان لحظه در دست بود، کشیدنش لغو می‌شود (رهاکردن زیر پنل گم می‌شد).
func _open_zoom() -> void:
	var def: CardDef = card_info.get("def") as CardDef
	if def != null and CardZoom.open(self, def) != null:
		cancel_drag()
