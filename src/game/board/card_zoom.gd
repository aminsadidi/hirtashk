class_name CardZoom
extends Control
## نمای بزرگ کارت: خود کارت درشت با چرخش و کجی آرام (عمق لایه‌ها) و زیرش نام، مشخصات و متن توانایی.
## با لمس هرجا بسته می‌شود.

## با load (نه preload) تا چرخه‌ی board_card ← card_zoom ← board_card پیش نیاید.
const SCENE_PATH: String = "res://scenes/board/card_zoom.tscn"
const GROUP: StringName = &"card_zoom"
const CARD_SCALE: float = 3.3
const ENTER_SECONDS: float = 0.35
const SWAY_SECONDS: float = 2.6
## کارت زیر انگشت می‌چرخد: این‌قدر پیکسل کشیدن یعنی چرخش کامل؛ لمسی کوتاه‌تر از TAP_SLOP یعنی بستن.
const FULL_TURN_PIXELS: float = 170.0
const TAP_SLOP: float = 14.0

var _sway: Tween
var _pressed_at: Vector2 = Vector2.INF
var _moved: bool = false

@onready var _panel: PanelContainer = %Panel
@onready var _name_label: Label = %NameLabel
@onready var _meta_label: Label = %MetaLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _text_label: Label = %TextLabel
@onready var _holder: Control = %CardHolder
@onready var _card: BoardCard = %BigCard


## بزرگ‌نما الان باز است؟
static func is_open(tree: SceneTree) -> bool:
	return tree.get_first_node_in_group(GROUP) != null


## بزرگ‌نمای باز را می‌بندد؛ true اگر بازی بود (مثلاً دکمه‌ی بازگشت اندروید پیش از خروج از تخته).
static func close_open(tree: SceneTree) -> bool:
	var zoom: CardZoom = tree.get_first_node_in_group(GROUP) as CardZoom
	if zoom == null:
		return false
	zoom.close()
	return true


## پنل را روی ریشه‌ی درخت می‌گذارد (یکی در هر زمان). level رده‌ی تصویر کارت را تعیین می‌کند.
static func open(host: Node, def: CardDef, level: int = 1) -> CardZoom:
	if is_open(host.get_tree()):
		return null
	var zoom: CardZoom = (load(SCENE_PATH) as PackedScene).instantiate() as CardZoom
	Sfx.play("zoom")
	host.get_tree().root.add_child(zoom)
	zoom.show_def(def, level)
	return zoom


func _ready() -> void:
	add_to_group(GROUP)
	gui_input.connect(_on_input)


## فیلدها را از تعریف کارت پر می‌کند.
func show_def(def: CardDef, level: int = 1) -> void:
	_name_label.text = def.name_fa
	_meta_label.text = "%s · %s\n%s" % [tr(CardLook.ERA_KEYS.get(def.era, "")), tr(CardLook.KIND_KEYS.get(def.kind, "")), CardLook.home_text(def)]
	_cost_label.text = tr("BOARD_FARR_ONE") % Fa.digits(def.cost)
	_power_label.text = tr("CARD_POWER_FMT") % Fa.digits(def.power)
	AbilityTag.show(AbilityTag.make_before(_text_label), _text_label, def.text_fa)
	_panel.add_theme_stylebox_override("panel", CardLook.framed(_panel.get_theme_stylebox("panel"), def.rarity))
	_card.card_info = BoardCard.face_of(def, level)
	_card.show_info()
	_card.can_be_interacted_with = false
	_card.size = Vector2(100, 140)
	_card.pivot_offset = _card.size / 2.0
	_card.position = (_holder.custom_minimum_size - _card.size) / 2.0
	_card.scale = Vector2.ONE * CARD_SCALE * 0.55
	_card.rotation = -0.25
	var enter: Tween = _card.create_tween().set_parallel()
	enter.tween_property(_card, "scale", Vector2.ONE * CARD_SCALE, ENTER_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enter.tween_property(_card, "rotation", 0.0, ENTER_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_start_sway()
	UiMotion.play_intro([_panel])


## فوراً از گروه خارج می‌شود تا تا پایان فریم جلوی بازشدن بعدی یا بستن دوباره را نگیرد.
func close() -> void:
	remove_from_group(GROUP)
	queue_free()


func _start_sway() -> void:
	_sway = _card.create_tween().set_loops()
	_sway.tween_property(_card, "idle_tilt", Vector2(0.7, -0.35), SWAY_SECONDS).set_trans(Tween.TRANS_SINE)
	_sway.tween_property(_card, "idle_tilt", Vector2(-0.7, 0.35), SWAY_SECONDS).set_trans(Tween.TRANS_SINE)


## کشیدن انگشت کارت را می‌چرخاند؛ لمس ساده پنجره را می‌بندد.
func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.pressed:
			_pressed_at = button.position
			_moved = false
		elif _pressed_at != Vector2.INF:
			_pressed_at = Vector2.INF
			if _moved:
				_start_sway()
			else:
				close()
	elif event is InputEventMouseMotion and _pressed_at != Vector2.INF:
		var by: Vector2 = (event as InputEventMouseMotion).position - _pressed_at
		if not _moved and by.length() > TAP_SLOP:
			_moved = true
			_sway.kill()
		if _moved:
			_card.idle_tilt = (by / FULL_TURN_PIXELS).limit_length(1.0)
