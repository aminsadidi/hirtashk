class_name EmoteBar
extends Control
## جمله‌های آماده در نبرد آنلاین: دکمه‌ی حباب گفتار، پنجره‌ی جمله‌ها و کلید «ساکت کردن حریف». متن آزاد عمداً نیست.

signal picked(id: int)

const COUNT: int = 8 # با EMOTES در match_room.ts سرور یکی است
## ترتیب در پنجره و رنگ هر جمله: دوستانه لاجوردی، رجز سرخ، افسوس بنفش.
const ORDER: Array[int] = [0, 6, 1, 2, 3, 7, 4, 5]
const FRIENDLY: Color = Color(0.13, 0.24, 0.62)
const TONES: Dictionary = {3: Color(0.6, 0.12, 0.16), 7: Color(0.6, 0.12, 0.16), 4: Color(0.36, 0.18, 0.5)}
const GAP_SECONDS: float = 3.0 # کمی بیشتر از فاصله‌ی سرور تا جمله‌ای بی‌صدا گم نشود
const BUTTON: Vector2 = Vector2(84, 72)
const PANEL_WIDTH: float = 672.0
const GOLD: Color = Color(1.0, 0.8, 0.4)
const DARK: Color = Color(0.05, 0.06, 0.18, 0.97)

var settings_path: String = SettingsStore.DEFAULT_PATH
var muted: bool = false
var button: Button
var panel: PanelContainer
var phrases: Array[Button] = []
var mute_button: Button
var _wait: float = 0.0


static func text_of(id: int) -> String:
	return TranslationServer.translate("EMOTE_%d" % id) if id >= 0 and id < COUNT else ""


func _ready() -> void:
	muted = not SettingsStore.load_from(settings_path).emotes
	size = BUTTON
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = Button.new()
	button.layout_direction = Control.LAYOUT_DIRECTION_LTR
	button.size = BUTTON
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.draw.connect(_draw_bubble)
	button.pressed.connect(toggle)
	UiMotion.add_press_bounce(button)
	add_child(button)
	_build_panel()
	set_process(false)


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.z_index = 45
	var box_style: StyleBoxFlat = StyleBoxFlat.new()
	box_style.bg_color = DARK
	box_style.border_color = GOLD
	box_style.set_border_width_all(2)
	box_style.set_corner_radius_all(26)
	box_style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", box_style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title: Label = Label.new()
	title.name = "Title"
	title.text = tr("EMOTE_TITLE")
	title.theme_type_variation = &"HeadingLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	phrases.resize(COUNT)
	for id: int in ORDER:
		var b: Button = _phrase_button(id)
		b.pressed.connect(_pick.bind(id))
		grid.add_child(b)
		phrases[id] = b
	mute_button = _panel_button("", 26)
	mute_button.pressed.connect(_toggle_mute)
	column.add_child(mute_button)
	_refresh_mute()
	panel.hide()
	add_child(panel)


## تراشه‌ی یک جمله: رنگِ حس جمله، لبه‌ی روشن و فرو رفتن زیر انگشت.
func _phrase_button(id: int) -> Button:
	var b: Button = _panel_button(text_of(id), 32)
	b.custom_minimum_size.y = 84.0
	var tone: Color = TONES.get(id, FRIENDLY)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var chip: StyleBoxFlat = StyleBoxFlat.new()
		chip.bg_color = tone.lightened(0.18) if state == "pressed" else tone
		chip.border_color = tone.lightened(0.45)
		chip.set_border_width_all(2)
		chip.border_width_bottom = 2 if state == "pressed" else 6
		chip.set_corner_radius_all(24)
		b.add_theme_stylebox_override(state, chip)
	b.add_theme_color_override("font_color", Color.WHITE)
	UiMotion.add_press_bounce(b)
	return b


func _panel_button(text: String, font_size: int) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = &"GhostButton"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2((PANEL_WIDTH - 42.0) / 2.0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", font_size)
	return b


func toggle() -> void:
	if panel.visible:
		panel.hide()
		return
	Sfx.play("tab")
	panel.show()
	panel.reset_size()
	panel.global_position = Vector2((get_viewport_rect().size.x - panel.size.x) / 2.0, global_position.y - panel.size.y - 10.0)


func _pick(id: int) -> void:
	panel.hide()
	if _wait > 0.0:
		return
	_wait = GAP_SECONDS
	button.disabled = true
	button.queue_redraw()
	set_process(true)
	picked.emit(id)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		button.disabled = false
		button.queue_redraw()
		set_process(false)


## لمس بیرون پنجره آن را می‌بندد (و همان لمس به بازی هم می‌رسد).
func _input(event: InputEvent) -> void:
	if not panel.visible or not (event is InputEventMouseButton or event is InputEventScreenTouch) or not event.is_pressed():
		return
	var at: Vector2 = event.position
	if not panel.get_global_rect().has_point(at) and not button.get_global_rect().has_point(at):
		panel.hide()


func _toggle_mute() -> void:
	muted = not muted
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.emotes = not muted
	store.save_to(settings_path)
	_refresh_mute()
	button.queue_redraw()


func _refresh_mute() -> void:
	mute_button.text = tr("EMOTE_UNMUTE" if muted else "EMOTE_MUTE")


func _draw_bubble() -> void:
	var tint: Color = Color(GOLD, 0.35) if button.disabled else GOLD
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = DARK
	body.border_color = tint
	body.set_border_width_all(3)
	body.set_corner_radius_all(16)
	var box: Rect2 = Rect2(8, 6, 68, 48)
	button.draw_colored_polygon(PackedVector2Array([Vector2(48, 50), Vector2(66, 50), Vector2(66, 67)]), tint)
	button.draw_style_box(body, box)
	for i: int in 3:
		button.draw_circle(Vector2(27 + i * 15, 30), 4.5, tint)
	if muted:
		button.draw_line(Vector2(12, 56), Vector2(72, 4), Color(1.0, 0.45, 0.4), 4.0, true)
