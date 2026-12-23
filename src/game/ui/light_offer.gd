class_name LightOffer
extends Control
## پیشنهاد یک‌باره‌ی «جلوه‌های سبک» پس از نبردی که کند بود (FrameWatch). انتخاب با بازیکن است.

const PANEL_WIDTH: float = 580.0

var settings_path: String = SettingsStore.DEFAULT_PATH
var yes: Button
var no: Button


static func wanted(settings: SettingsStore) -> bool:
	return FrameWatch.slow_seen and not settings.light_effects and not settings.light_offered


func _ready() -> void:
	name = "LightOffer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.78)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var keys: Array[String] = _keys()
	_label(keys[0], 40, box)
	_label(keys[1], 28, box)
	yes = _button(keys[2], box)
	yes.theme_type_variation = &"PrimaryButton"
	yes.pressed.connect(_answer.bind(true))
	no = _button(keys[3], box)
	no.pressed.connect(_answer.bind(false))
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	_remember(settings)
	settings.save_to(settings_path)


## عنوان، متن، بله، نه.
func _keys() -> Array[String]:
	return ["LIGHT_OFFER_TITLE", "LIGHT_OFFER_TEXT", "LIGHT_OFFER_YES", "LIGHT_OFFER_NO"]


func _remember(settings: SettingsStore) -> void:
	settings.light_offered = true


## برگشت اندروید: همان «همین‌طور خوب است».
func close() -> void:
	_answer(false)


func _answer(light: bool) -> void:
	if light:
		var settings: SettingsStore = SettingsStore.load_from(settings_path)
		settings.light_effects = true
		settings.save_to(settings_path)
	Sfx.play("toggle" if light else "back")
	queue_free()


func _label(key: String, font_size: int, box: VBoxContainer) -> void:
	var l: Label = Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	box.add_child(l)


func _button(key: String, box: VBoxContainer) -> Button:
	var b: Button = Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(0, 88)
	b.add_theme_font_size_override("font_size", 32)
	UiMotion.add_press_bounce(b)
	box.add_child(b)
	return b
