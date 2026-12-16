class_name CardZoom
extends Control
## پنل بزرگ کارت وسط صفحه؛ با لمس هرجا بسته می‌شود.

const SCENE: PackedScene = preload("res://scenes/board/card_zoom.tscn")
const GROUP: StringName = &"card_zoom"

@onready var _panel: PanelContainer = %Panel
@onready var _name_label: Label = %NameLabel
@onready var _meta_label: Label = %MetaLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel
@onready var _text_label: Label = %TextLabel


## پنل را روی ریشه‌ی درخت می‌گذارد (یکی در هر زمان).
static func open(host: Node, def: CardDef) -> CardZoom:
	if host.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var zoom: CardZoom = SCENE.instantiate() as CardZoom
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
		CardLook.ERA_FA.get(def.era, ""), CardLook.KIND_FA.get(def.kind, ""), CardLook.RARITY_FA.get(def.rarity, "")])
	_cost_label.text = "فرّ: " + Fa.digits(def.cost)
	_power_label.text = "قدرت: " + Fa.digits(def.power)
	_text_label.text = def.text_fa
	_panel.add_theme_stylebox_override("panel", CardLook.framed(_panel.get_theme_stylebox("panel"), def.rarity))


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		queue_free()
