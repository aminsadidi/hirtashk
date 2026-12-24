class_name HomePopup
extends Control
## پنجره‌ی شناور خانه: پس‌زمینه‌ی تیره‌ی نیمه‌شفاف (لمسش خبر می‌دهد) و قاب وسط؛ هرگز تمام‌صفحه نیست.
## محتوا در [member box] چیده می‌شود. پنهان ساخته می‌شود.

signal dim_pressed

var dim: ColorRect = ColorRect.new()
var center: CenterContainer = CenterContainer.new()
var panel: PanelContainer = PanelContainer.new()
var box: VBoxContainer = VBoxContainer.new()


func _init(popup_name: String = "Popup", width: float = 600.0, gap: int = 10) -> void:
	name = popup_name
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.name = "Dim"
	dim.color = Color(0.02, 0.03, 0.1, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			dim_pressed.emit())
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	box.add_theme_constant_override("separation", gap)
	panel.add_child(box)


## دکمه‌ی تمام‌پهنای پایین پنجره.
func add_button(button_name: String, text_key: String, height: float, action: Callable) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.text = text_key
	button.custom_minimum_size = Vector2(0, height)
	button.pressed.connect(action)
	UiMotion.add_press_bounce(button)
	box.add_child(button)
	return button
