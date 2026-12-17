class_name BoardCard
extends Card
## کارت تخته: چهره‌ی شیدری (قاب کمیابی، طاق تصویر، ستاره‌ی هزینه، سپر قدرت) با نام و اعداد فارسی.
## متن توانایی روی کارت کوچک دیده نمی‌شود؛ در بزرگ‌نما می‌آید.
## نگه‌داشتن ۰٫۴ ثانیه، راست‌کلیک یا لمس کارت روی تخته، بزرگ‌نمای کارت را باز می‌کند.

const HOLD_SEC: float = 0.4
const MOVE_SLOP: float = 12.0

@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _frame: Panel = %Frame
@onready var _face_art: ColorRect = %FaceArt
@onready var _back_art: ColorRect = %BackArt

var _press_id: int = 0
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false


func _ready() -> void:
	super._ready()
	gui_input.connect(_on_card_input)


## متن‌ها را از card_info پر می‌کند (ارقام فارسی).
func show_info() -> void:
	_name_label.text = card_info.get("name_fa", "")
	_name_label.add_theme_font_size_override("font_size", name_font_size(_name_label.text))
	_text_label.text = card_info.get("text_fa", "")
	_cost_label.text = Fa.digits(card_info.get("cost", 0))
	_power_label.text = Fa.digits(card_info.get("power", 0))
	var rarity: String = card_info.get("rarity", "")
	_frame.add_theme_stylebox_override("panel", CardLook.framed(_frame.get_theme_stylebox("panel"), rarity))
	var def: CardDef = card_info.get("def") as CardDef
	var era: String = def.era if def != null else ""
	var id: String = card_info.get("id", "")
	_face_art.material = CardLook.face_material(rarity, era, id)
	_back_art.material = CardLook.face_material(rarity, era, id, true)


## اندازه‌ی قلم نام تا نام بلند هم در یک خط زیر طاق جا شود.
static func name_font_size(card_name: String) -> int:
	if card_name.length() <= 9:
		return 14
	return 12 if card_name.length() <= 12 else 10


## قدرت نمایش‌داده‌شده را عوض می‌کند.
func set_power(power: int) -> void:
	card_info["power"] = power
	_power_label.text = Fa.digits(power)


func _on_card_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed:
		_open_zoom()
	elif mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
		_start_press()
	elif mouse.button_index == MOUSE_BUTTON_LEFT:
		var tap: bool = _pressing and not _moved() and not can_be_interacted_with
		_pressing = false
		_press_id += 1
		if tap:
			_open_zoom() # کارت روی تخته: لمس ساده


func _start_press() -> void:
	_pressing = true
	_press_pos = get_global_mouse_position()
	_press_id += 1
	var id: int = _press_id
	await get_tree().create_timer(HOLD_SEC).timeout
	if id == _press_id and not _moved():
		_pressing = false
		_open_zoom()


func _moved() -> bool:
	return get_global_mouse_position().distance_to(_press_pos) > MOVE_SLOP


func _open_zoom() -> void:
	var def: CardDef = card_info.get("def") as CardDef
	if def != null:
		CardZoom.open(self, def)
