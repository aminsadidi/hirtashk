class_name BoardCard
extends Card
## کارت تخته: چهره‌ی شیدری (قاب کمیابی، طاق تصویر، ستاره‌ی هزینه، سپر قدرت) با نام و اعداد فارسی.
## متن توانایی روی کارت کوچک دیده نمی‌شود؛ در بزرگ‌نما می‌آید.
## نگه‌داشتن ۰٫۴ ثانیه، راست‌کلیک یا لمس کارت روی تخته، بزرگ‌نمای کارت را باز می‌کند.

const CARD_SIZE: Vector2 = Vector2(100, 140)
const HOLD_SEC: float = 0.4
const MOVE_SLOP: float = 12.0
## کج شدن کارت زیر انگشت: بیشینه‌ی چرخش (رادیان) و حساسیت به سرعت کشیدن.
const MAX_LEAN: float = 0.35
const LEAN_PER_SPEED: float = 0.0009
const LIFT_SCALE: float = 1.12
## چرخش سه‌بعدی خود کارت: بیشینه (رادیان) و فاصله‌ی چشم (همان EYE در card_face.gdshader).
const MAX_TURN: float = 0.34
const EYE: float = 420.0
## برگشتن کارت تازه در راه دست: کمی صبر، بعد نیم‌چرخ و نیم‌چرخ.
const FLIP_WAIT: float = 0.12
const FLIP_HALF: float = 0.13
const COUNT_SECONDS: float = 0.35
const UNAFFORDABLE: Color = Color(0.7, 0.7, 0.78)
const COST_CHEAPER: Color = Color(0.55, 1.0, 0.6)
const COST_SHORT: Color = Color(1.0, 0.45, 0.4)

@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _frame: Panel = %Frame
@onready var _face_art: ColorRect = %FaceArt
@onready var _back_art: ColorRect = %BackArt
@onready var _front: Control = $FrontFace

var _press_pos: Vector2 = Vector2.ZERO
var _press_time: float = 0.0
var _pressing: bool = false
var _last_pos: Vector2 = Vector2.ZERO
var _tilt: Vector2 = Vector2.ZERO
var _tilt_sent: Vector2 = Vector2.ZERO
var _shown_power: int = 0
## کجی آرام وقتی کارت در دست نیست (مثلاً کارت ویترین منوی اصلی که آرام می‌چرخد).
var idle_tilt: Vector2 = Vector2.ZERO
var _was_held: bool = false
## جای نوشته‌های روی کارت وقتی صاف است؛ با چرخش کارت همراه آن جابه‌جا می‌شوند.
var _label_spots: Dictionary[Label, Vector2] = {}
## کارت همیشه کوچک دیده می‌شود (شبکه و دسته)؛ نقاشی کم‌حجم می‌گیرد.
var small_art: bool = false


func _ready() -> void:
	super._ready()
	gui_input.connect(_on_card_input)
	if small_art: # ده‌ها کارت ساکن؛ کار هر فریم فقط برای کارت زیر انگشت است
		set_process(false)


## آنچه show_info برای نشان دادن یک کارت از بازی بیرون از نبرد می‌خواهد.
static func face_of(def: CardDef, level: int = 1) -> Dictionary:
	return {
		"id": def.id, "name_fa": def.name_fa, "text_fa": def.text_fa, "rarity": def.rarity,
		"cost": def.cost, "power": def.power, "level": level, "def": def,
	}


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
	_face_art.material = CardLook.face_material(rarity, era, id, false, SettingsStore.light(), int(card_info.get("level", 1)), small_art)
	_back_art.material = CardLook.face_material(rarity, era, id, true)
	var room: float = (_face_art.material as ShaderMaterial).get_shader_parameter("margin") if _has_figure() else CardLook.MARGIN
	_face_art.position = -Vector2.ONE * room
	_face_art.size = CARD_SIZE + Vector2.ONE * room * 2.0


## پشت کارتی که بازیکن گذاشته (Looks).
func wear_back(look: String) -> void:
	if look != "" and _back_art.material is ShaderMaterial:
		LookArt.dress(_back_art.material as ShaderMaterial, look)


## کارتی که از دسته می‌آید اول پشتش پیداست و در راه دست برمی‌گردد.
func flip_in() -> void:
	if SettingsStore.light():
		return
	show_front = false
	var faces: Control = front_face_texture.get_parent() as Control
	var back: Control = back_face_texture.get_parent() as Control
	for face: Control in [faces, back]:
		face.pivot_offset = CARD_SIZE * 0.5
	var flip: Tween = create_tween()
	flip.tween_interval(FLIP_WAIT)
	flip.tween_property(back, "scale:x", 0.0, FLIP_HALF).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	flip.tween_callback(func() -> void:
		faces.scale.x = 0.0
		show_front = true)
	flip.tween_property(faces, "scale:x", 1.0, FLIP_HALF).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func _has_figure() -> bool:
	return (_face_art.material as ShaderMaterial).get_shader_parameter("has_figure") == true


## وقتی نام جای دیگری درشت نوشته شده، روی چهره تکرار نمی‌شود.
func hide_name() -> void:
	_name_label.text = ""


## هزینه‌ی همین لحظه (با تخفیف کارت‌های قبلی).
func show_cost(cost: int) -> void:
	card_info["cost"] = cost
	_cost_label.text = Fa.digits(cost)


## کارتی که با فرّ مانده بازی نمی‌شود کدر می‌شود و هزینه‌اش سرخ (مثل دکمه‌ی خاموش).
func set_affordable(on: bool) -> void:
	_front.modulate = Color.WHITE if on else UNAFFORDABLE
	var mat: ShaderMaterial = _face_art.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("dim", 0.0 if on else 1.0)
	_cost_label.add_theme_color_override("font_color", (COST_CHEAPER if _is_cheaper() else Color.WHITE) if on else COST_SHORT)


func _is_cheaper() -> bool:
	var def: CardDef = card_info.get("def") as CardDef
	return def != null and int(card_info.get("cost", 0)) < def.cost


## نام کوتاه یک خط درشت؛ نام بلند دو خط می‌شود، نه ریز.
static func name_font_size(card_name: String) -> int:
	return 17 if card_name.length() <= 9 else 16


## قدرت نمایش‌داده‌شده را عوض می‌کند؛ عدد از مقدار قبلی تا مقدار تازه شمرده می‌شود و سپر می‌پرد.
func set_power(power: int) -> void:
	if card_info.get("hidden", false):
		return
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
	if mat != null:
		# تنها وقتی عوض شده به شیدر می‌رود: ۱۲ کارت × هر فریم، یونیفورم‌ها را بی‌دلیل کثیف می‌کرد
		var sent: Vector2 = _tilt if _tilt.length() > 0.002 else Vector2.ZERO
		if sent != _tilt_sent:
			if _tilt_sent == Vector2.ZERO:
				for label: Label in [_name_label, _cost_label, _power_label]:
					_label_spots[label] = label.position
			_tilt_sent = sent
			mat.set_shader_parameter("tilt", sent)
			_turn_plate(mat, sent * MAX_TURN)
	_update_press(delta)


func _turn_plate(mat: ShaderMaterial, turn: Vector2) -> void:
	mat.set_shader_parameter("turn", turn)
	for label: Label in _label_spots:
		var half: Vector2 = label.size / 2.0
		label.position = seen_at(_label_spots[label] + half, turn) - half


## نقطه‌ی at (پیکسل کارت) پس از چرخش کارت کجای صفحه دیده می‌شود؛ وارونه‌ی همان حساب شیدر.
static func seen_at(at: Vector2, turn: Vector2) -> Vector2:
	var middle: Vector2 = CARD_SIZE / 2.0
	var c: Vector2 = at - middle
	var spot: Vector3 = Vector3(cos(turn.x), 0.0, sin(turn.x)) * c.x + Vector3(-sin(turn.x) * sin(turn.y), cos(turn.y), cos(turn.x) * sin(turn.y)) * c.y
	return middle + Vector2(spot.x, spot.y) * EYE / (EYE + spot.z)


func _enter_state(state: DraggableState, from_state: DraggableState) -> void:
	super._enter_state(state, from_state)
	if state == DraggableState.HOLDING:
		_was_held = true
		pivot_offset = size / 2.0
		create_tween().tween_property(self, "scale", original_scale * LIFT_SCALE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


func _update_press(delta: float) -> void:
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
	if def != null and CardZoom.open(self, def, int(card_info.get("level", 1))) != null:
		cancel_drag()
