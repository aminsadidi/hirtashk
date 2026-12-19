class_name ReadyFrame
extends RefCounted
## قاب طلایی درخشان برای ردیفی که آماده‌ی گرفتن است (مأموریت تمام‌شده، صندوق آماده).

const BORDER: Color = Color(1.0, 0.78, 0.3)
const WIDTH: int = 4
const GLOW: int = 14


## قاب پنل را طلایی می‌کند یا به قاب تم برمی‌گرداند.
static func apply(panel: PanelContainer, on: bool) -> void:
	panel.remove_theme_stylebox_override("panel")
	if not on:
		return
	var s: StyleBoxFlat = (panel.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	s.border_color = BORDER
	s.set_border_width_all(WIDTH)
	s.shadow_color = Color(BORDER, 0.45)
	s.shadow_size = GLOW
	s.bg_color.a = 1.0 # پس‌زمینه‌ی مات، تا درخشش زیر پنل رنگ آن را کدر نکند
	panel.add_theme_stylebox_override("panel", s)
