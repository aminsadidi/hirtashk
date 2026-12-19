class_name Pill
extends RefCounted
## قرص گرد رنگی دور یک برچسب یا گره، در همان جای آن (مثل گرو در نتیجه و زمان تازه‌شدن مأموریت‌ها).


## گره را در جای خودش داخل قرص می‌گذارد و قرص را برمی‌گرداند. مالک‌ها حفظ می‌شوند تا find_child پیدایش کند.
static func wrap(node: Control, bg: Color, edge: Color) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(26)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 2
	style.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var parent: Node = node.get_parent()
	var owner: Node = node.owner
	var index: int = node.get_index()
	parent.remove_child(node)
	pill.add_child(node)
	parent.add_child(pill)
	parent.move_child(pill, index)
	if owner != null: # جابه‌جایی مالک را پاک می‌کند و find_child از گره بی‌مالک پایین نمی‌رود
		pill.owner = owner
		node.owner = owner
	return pill
