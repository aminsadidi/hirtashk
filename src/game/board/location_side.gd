@tool
class_name LocationSide
extends CardContainer
## یک سمت از یک سنگر: ۴ کارت در شبکه‌ی ۲×۲؛ با خانه‌ی اضافه (معمار تخت جمشید) سه تا در هر ردیف، کمی روی هم.

## وقتی مجموع قدرت کارت‌های این سمت عوض شد.
signal power_changed(total: int)
## وقتی بازیکن کارتی را روی این سمت رها کرد و پذیرفته شد.
signal card_played(card: Card)
## وقتی کارت روی همین سمت رها شد ولی پذیرفته نشد (پر، فرّ کم، نامعتبر).
signal drop_rejected(card: Card)

const MAX_CARDS: int = 4
const MOST_CARDS: int = 6
const SLOT_SIZE: Vector2 = Vector2(100, 140)
const SLOT_GAP: float = 8.0
const SLOT_SHADER: Shader = preload("res://assets/shaders/slot_inlay.gdshader")
## خانه‌های خالی سمت حریف کمی سرخ‌فام‌اند تا دو سمت از هم جدا خوانده شوند.
const OPPONENT_TINT: Color = Color(1.0, 0.55, 0.45)
const GLOW_TIME: float = 0.2

## سمت حریف نباید از بازیکن کارت بپذیرد.
@export var accepts_player_drops: bool = true
## سمت حریف: کارت‌ها از ردیف نزدیک به سنگر (پایین) پر می‌شوند.
@export var fill_from_bottom: bool = false
## (کارت) -> bool؛ اگر تنظیم باشد، رها کردن فقط وقتی true بدهد پذیرفته می‌شود.
var can_drop: Callable
## یک ماده برای هر چهار خانه، تا روشن کردنشان یک تنظیم باشد.
var slot_material: ShaderMaterial
var _glow: float = 0.0
var _capacity: int = MAX_CARDS
## (کارت) -> bool؛ کارت‌های این سمت فقط وقتی true بدهد کشیده می‌شوند (کارت‌های گذاشته‌شده‌ی همین نوبت). بدون آن همه قفل‌اند.
var can_move: Callable


func _ready() -> void:
	super._ready()
	slot_material = ShaderMaterial.new()
	slot_material.shader = SLOT_SHADER
	slot_material.set_shader_parameter("glow", 0.0)
	if not accepts_player_drops:
		slot_material.set_shader_parameter("tint", OPPONENT_TINT)
	for i: int in MOST_CARDS:
		if i >= $Slots.get_child_count():
			var more: Panel = Panel.new()
			more.mouse_filter = Control.MOUSE_FILTER_IGNORE
			more.theme_type_variation = &"SlotPanel"
			$Slots.add_child(more)
		var slot: Control = $Slots.get_child(i)
		slot.size = SLOT_SIZE
		var inlay: ColorRect = ColorRect.new()
		inlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inlay.material = slot_material
		inlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		slot.add_child(inlay)
	_place_slots()


## گنجایش این سمت در همین لحظه: خانه‌ی بسته (آریوبرزن، تنگ پارس) دیده نمی‌شود و خانه‌ی اضافه پیدا می‌شود.
func set_capacity(slots: int) -> void:
	if slots == _capacity:
		return
	_capacity = slots
	_place_slots()
	_update_target_positions()


func _place_slots() -> void:
	for i: int in $Slots.get_child_count():
		var slot: Control = $Slots.get_child(i)
		slot.visible = i < maxi(_capacity, _held_cards.size())
		slot.position = _slot_offset(i)


## خانه‌های خالی هنگام کشیدن کارت طلایی و تپنده می‌شوند.
func set_slot_glow(on: bool) -> void:
	var target: float = 1.0 if on else 0.0
	create_tween().tween_method(_set_glow, _glow, target, GLOW_TIME)


func _set_glow(value: float) -> void:
	_glow = value
	slot_material.set_shader_parameter("glow", value)


## مجموع قدرت کارت‌های پیدای این سمت با پیوند دوره؛ کارت حریف که هنوز رو نشده (شفاف) حساب نمی‌شود تا لو نرود.
func get_total_power() -> int:
	var total: int = 0
	var eras: Dictionary = {}
	for card: Card in _held_cards:
		if card.modulate.a <= 0.0 or card.card_info.get("hidden", false):
			continue
		total += int(card.card_info.get("power", 0))
		var def: CardDef = card.card_info.get("def") as CardDef
		var era: String = def.era if def != null else ""
		eras[era] = int(eras.get(era, 0)) + 1
	eras.erase("")
	return total + (Ongoing.ERA_BOND_POWER if eras.values().any(func(n: int) -> bool: return n >= Ongoing.ERA_BOND_SIZE) else 0)


func update_card_ui() -> void:
	super.update_card_ui()
	power_changed.emit(get_total_power())


## رها کردن بازیکن؛ اعتبارسنجی موتور از راه can_drop.
func check_card_can_be_dropped(cards: Array) -> bool:
	if not accepts_player_drops or cards.size() != 1:
		return false
	var ok: bool = super.check_card_can_be_dropped(cards) and (not can_drop.is_valid() or can_drop.call(cards[0]))
	if not ok and drop_zone != null and drop_zone.check_mouse_is_in_drop_zone():
		drop_rejected.emit(cards[0])
	return ok


## بعد از رهاشدن موفق، Board حرکت را به جلسه می‌دهد.
func move_cards(cards: Array, index: int = -1, with_history: bool = true) -> bool:
	var fresh: bool = cards.any(func(c: Card) -> bool: return not _held_cards.has(c))
	var moved: bool = super.move_cards(cards, index, with_history)
	if moved and fresh:
		card_played.emit(cards[0])
	return moved


func _card_can_be_added(cards: Array) -> bool:
	var new_count: int = 0
	for card: Card in cards:
		if not _held_cards.has(card):
			new_count += 1
	return _held_cards.size() + new_count <= MOST_CARDS


func _update_target_positions() -> void:
	_place_slots()
	for i: int in _held_cards.size():
		_held_cards[i].move(global_position + _slot_offset(i), 0)


## در ردیف فشرده کارت بعدی روی قبلی می‌آید تا سپر قدرت (گوشه‌ی چپ) همه دیده شود.
func _update_target_z_index() -> void:
	for i: int in _held_cards.size():
		_held_cards[i].stored_z_index = i


func _update_card_states() -> void:
	for card: Card in _held_cards:
		card.show_front = true
		card.can_be_interacted_with = can_move.is_valid() and can_move.call(card)
		if card.original_scale != Vector2.ONE: # از دست درشت آمده: با فنر کوچک می‌شود
			card.original_scale = Vector2.ONE
			card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## قفل‌ها را دوباره می‌سنجد (بدون چیدن دوباره‌ی کارت‌ها).
func refresh_locks() -> void:
	_update_card_states()


func get_target_pose_for(card: Card) -> Dictionary:
	var index: int = _held_cards.find(card)
	if index == -1:
		return {}
	return {"position": global_position + _slot_offset(index), "rotation": 0.0}


func _slot_offset(index: int) -> Vector2:
	var per_row: int = 2 if maxi(_capacity, _held_cards.size()) <= MAX_CARDS else 3
	var row: int = floori(index / float(per_row))
	if fill_from_bottom:
		row = 1 - row
	var step: Vector2 = SLOT_SIZE + Vector2(SLOT_GAP, SLOT_GAP)
	return Vector2(index % per_row * step.x / (per_row - 1), row * step.y)
