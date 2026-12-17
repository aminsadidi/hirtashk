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
const KEYWORD_MAX: int = 12 # «پایدار»، «ورود»، «پیوند»؛ دونقطه‌ی دورتر بخشی از متن است
const KEYWORD_BG: Color = Color(0.3, 0.2, 0.04)
const KEYWORD_EDGE: Color = Color(1.0, 0.78, 0.35)
const KEYWORD_TEXT: Color = Color(1.0, 0.86, 0.45)

@onready var _panel: PanelContainer = %Panel
@onready var _name_label: Label = %NameLabel
@onready var _meta_label: Label = %MetaLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _text_label: Label = %TextLabel
@onready var _holder: Control = %CardHolder
@onready var _card: BoardCard = %BigCard


## پنل را روی ریشه‌ی درخت می‌گذارد (یکی در هر زمان).
static func open(host: Node, def: CardDef) -> CardZoom:
	if host.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var zoom: CardZoom = (load(SCENE_PATH) as PackedScene).instantiate() as CardZoom
	host.get_tree().root.add_child(zoom)
	zoom.show_def(def)
	return zoom


func _ready() -> void:
	add_to_group(GROUP)
	gui_input.connect(_on_input)


## فیلدها را از تعریف کارت پر می‌کند.
func show_def(def: CardDef) -> void:
	_name_label.text = def.name_fa
	_meta_label.text = " · ".join([
		tr(CardLook.ERA_KEYS.get(def.era, "")), tr(CardLook.KIND_KEYS.get(def.kind, "")), tr(CardLook.RARITY_KEYS.get(def.rarity, ""))])
	_cost_label.text = tr("BOARD_FARR_ONE") % Fa.digits(def.cost)
	_power_label.text = tr("CARD_POWER_FMT") % Fa.digits(def.power)
	_show_ability(def.text_fa)
	_panel.add_theme_stylebox_override("panel", CardLook.framed(_panel.get_theme_stylebox("panel"), def.rarity))
	_card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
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
	var sway: Tween = _card.create_tween().set_loops()
	sway.tween_property(_card, "idle_tilt", Vector2(0.7, -0.35), SWAY_SECONDS).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_card, "idle_tilt", Vector2(-0.7, 0.35), SWAY_SECONDS).set_trans(Tween.TRANS_SINE)
	UiMotion.play_intro([_panel])


## «کلیدواژه: متن» → کلیدواژه در قرص طلایی بالای متن، بقیه در برچسب متن (مثل برچسب توانایی کارت‌بازی‌های بزرگ).
func _show_ability(text: String) -> void:
	var colon: int = text.find(":")
	if colon <= 0 or colon > KEYWORD_MAX:
		_text_label.text = text
		return
	_text_label.text = text.substr(colon + 1).strip_edges()
	var keyword: Label = Label.new()
	keyword.text = text.substr(0, colon).strip_edges()
	keyword.add_theme_font_size_override("font_size", 28)
	keyword.add_theme_color_override("font_color", KEYWORD_TEXT)
	var column: Node = _text_label.get_parent()
	column.add_child(keyword)
	column.move_child(keyword, _text_label.get_index())
	Pill.wrap(keyword, KEYWORD_BG, KEYWORD_EDGE)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		queue_free()
