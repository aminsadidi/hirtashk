class_name ReadyFrame
extends RefCounted
## قاب طلایی درخشان برای ردیفی که آماده‌ی گرفتن است (مأموریت تمام‌شده، صندوق آماده).


## قاب پنل را طلایی می‌کند یا به قاب تم برمی‌گرداند.
static func apply(panel: PanelContainer, on: bool) -> void:
	panel.remove_theme_stylebox_override("panel")
	if not on:
		return
	panel.add_theme_stylebox_override("panel", PlaqueBox.panel("panel_ready", panel.get_theme_stylebox("panel")))
