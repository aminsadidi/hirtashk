class_name LocationZoom
extends Control
## نمای بزرگ یک سنگر رو‌شده: نقاشی، نام و قانونش با خط درشت. با لمس هرجا (یا دکمه‌ی بازگشت) بسته می‌شود.

const GROUP: StringName = &"location_zoom"
const TILE: Vector2 = Vector2(600.0, 380.0)
const NAME_FONT: int = 64
const RULE_FONT: int = 40
const DIM: Color = Color(0.02, 0.02, 0.08, 0.86)


## بازِ دیگری باشد کاری نمی‌کند (null).
static func open(host: Node, location_id: String, name_fa: String) -> LocationZoom:
	if location_id.is_empty() or host.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var zoom: LocationZoom = LocationZoom.new()
	zoom.name = "LocationZoom"
	zoom.z_index = 90
	host.add_child(zoom)
	zoom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zoom._build(location_id, name_fa)
	Sfx.play("zoom")
	return zoom


## نمای باز را می‌بندد؛ true اگر بازی بود.
static func close_open(tree: SceneTree) -> bool:
	var zoom: LocationZoom = tree.get_first_node_in_group(GROUP) as LocationZoom
	if zoom == null:
		return false
	zoom.close()
	return true


func close() -> void:
	remove_from_group(GROUP)
	queue_free()


func _build(location_id: String, name_fa: String) -> void:
	add_to_group(GROUP)
	gui_input.connect(_on_input)
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)
	var tile: ColorRect = ColorRect.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = TILE
	tile.material = LocationLook.tile_material(location_id, TILE)
	(tile.material as ShaderMaterial).set_shader_parameter("margin", 0.0)
	(tile.material as ShaderMaterial).set_shader_parameter("gems", false)
	column.add_child(tile)
	column.add_child(_line("ZoomName", name_fa, NAME_FONT, &"LocationNameLabel"))
	column.add_child(_line("ZoomRule", LocationLook.rule_text(location_id), RULE_FONT, &""))
	UiMotion.play_intro([column])


func _line(node_name: String, text: String, font_size: int, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = TILE.x
	return label


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close()
