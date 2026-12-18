class_name BoardCard
extends Card
## کارت تخته: چهره‌ی شیدری (قاب کمیابی، طاق تصویر، ستاره‌ی هزینه، سپر قدرت) با نام و اعداد فارسی.
## متن توانایی روی کارت کوچک دیده نمی‌شود؛ در بزرگ‌نما می‌آید.
## نگه‌داشتن ۰٫۴ ثانیه، راست‌کلیک یا لمس کارت روی تخته، بزرگ‌نمای کارت را باز می‌کند.

const HOLD_SEC: float = 0.4
const MOVE_SLOP: float = 12.0
## کج شدن کارت زیر انگشت: بیشینه‌ی چرخش (رادیان) و حساسیت به سرعت کشیدن.
const MAX_LEAN: float = 0.35
const LEAN_PER_SPEED: float = 0.0009
const LIFT_SCALE: float = 1.12
const COUNT_SECONDS: float = 0.35
const UNAFFORDABLE: Color = Color(0.7, 0.7, 0.78)
const COST_SHORT: Color = Color(1.0, 0.45, 0.4)

@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _frame: Panel = %Frame
@onready var _face_art: ColorRect = %FaceArt
@onready var _back_art: ColorRect = %BackArt
@onready var _front: Control = $FrontFace

var _press_id: int = 0
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _last_pos: Vector2 = Vector2.ZERO
var _tilt: Vector2 = Vector2.ZERO
var _shown_power: int = 0
## کجی آرام وقتی کارت در دست نیست (مثلاً کارت ویترین منوی اصلی که آرام می‌چرخد).
var idle_tilt: Vector2 = Vector2.ZERO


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
	_shown_power = int(card_info.get("power", 0))
	var rarity: String = card_info.get("rarity", "")
	_frame.add_theme_stylebox_override("panel", CardLook.framed(_frame.get_theme_stylebox("panel"), rarity))
	var def: CardDef = card_info.get("def") as CardDef
	var era: String = def.era if def != null else ""
	var id: String = card_info.get("id", "")
	_face_art.material = CardLook.face_material(rarity, era, id, false, SettingsStore.light(), int(card_info.get("level", 1)))
	_back_art.material = CardLook.face_material(rarity, era, id, true)


## کارتی که با فرّ مانده بازی نمی‌شود کدر می‌شود و هزینه‌اش سرخ (مثل دکمه‌ی خاموش).
func set_affordable(on: bool) -> void:
	_front.modulate = Color.WHITE if on else UNAFFORDABLE
	var mat: ShaderMaterial = _face_art.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("dim", 0.0 if on else 1.0)
	_cost_label.add_theme_color_override("font_color", Color.WHITE if on else COST_SHORT)


## اندازه‌ی قلم نام تا نام بلند هم در یک خط زیر طاق جا شود.
static func name_font_size(card_name: String) -> int:
	if card_name.length() <= 9:
		return 14
	return 12 if card_name.length() <= 12 else 10


## قدرت نمایش‌داده‌شده را عوض می‌کند؛ عدد از مقدار قبلی تا مقدار تازه شمرده می‌شود و سپر می‌پرد.
func set_power(power: int) -> void:
	card_info["power"] = power
	if not is_inside_tree() or power == _shown_power:
		_shown_power = power
		_power_label.text = Fa.digits(power)
		return
	var tween: Tween = create_tween()
	tween.tween_method(_show_counted_power, _shown_power, power, COUNT_SECONDS)
	_power_label.pivot_offset = _power_label.size / 2.0
	var pop: Tween = create_tween()
	pop.tween_property(_power_label, "scale", Vector2(1.7, 1.7), COUNT_SECONDS * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_power_label, "scale", Vector2.ONE, COUNT_SECONDS).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_shown_power = power


func _show_counted_power(value: int) -> void:
	_power_label.text = Fa.digits(value)


## کارت در دست بالا می‌آید و هنگام کشیدن به سمت حرکت کج می‌شود؛ تصویر درون طاق کمی جابه‌جا می‌شود (عمق سه‌بعدی).
func _process(delta: float) -> void:
	super._process(delta)
	var holding: bool = current_state == DraggableState.HOLDING
	var velocity: Vector2 = (global_position - _last_pos) / maxf(delta, 0.001)
	_last_pos = global_position
	var want: Vector2 = idle_tilt
	if holding:
		want = (velocity * LEAN_PER_SPEED).limit_length(1.0)
		rotation = lerpf(rotation, clampf(want.x * MAX_LEAN, -MAX_LEAN, MAX_LEAN), 0.25)
	_tilt = _tilt.lerp(want, 0.2)
	var mat: ShaderMaterial = _face_art.material as ShaderMaterial
	if mat != null and _tilt.length() > 0.002:
		mat.set_shader_parameter("tilt", _tilt)
	elif mat != null:
		mat.set_shader_parameter("tilt", Vector2.ZERO)


func _enter_state(state: DraggableState, from_state: DraggableState) -> void:
	super._enter_state(state, from_state)
	if state == DraggableState.HOLDING:
		pivot_offset = size / 2.0
		create_tween().tween_property(self, "scale", original_scale * LIFT_SCALE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
		CardZoom.open(self, def, int(card_info.get("level", 1)))
