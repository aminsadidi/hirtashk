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


## پنل را روی ریشه‌ی درخت می‌گذارد (یکی در هر زمان).
static func open(host: Node, def: CardDef) -> CardZoom:
	if is_open(host.get_tree()):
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
		tr(CardLook.ERA_KEYS.get(def.era, "")), tr(CardLook.KIND_KEYS.get(def.kind, "")), tr(CardLook.RARITY_KEYS.get(def.rarity, ""))])
	_cost_label.text = tr("BOARD_FARR_ONE") % Fa.digits(def.cost)
	_power_label.text = tr("CARD_POWER_FMT") % Fa.digits(def.power)
	_text_label.text = def.text_fa
	_panel.add_theme_stylebox_override("panel", CardLook.framed(_panel.get_theme_stylebox("panel"), def.rarity))


## فوراً از گروه خارج می‌شود تا تا پایان فریم جلوی بازشدن بعدی یا بستن دوباره را نگیرد.
func close() -> void:
	remove_from_group(GROUP)
	queue_free()


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close()
