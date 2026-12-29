extends SubScreen
## صفحه‌ی «تماس با ما»: ایمیل و تلفن پشتیبانی (قانون مایکت). بدون نیاز به اینترنت.

const ABOUT_SCENE: String = "res://scenes/menu/about_screen.tscn"
const ICON_DIR: String = "res://assets/ui/icons/"
## هر راه تماس یک کاشی جدا با نشان گرد؛ رنگ‌ها مات‌اند (قانون متن فارسی).
const ROW_BG: Color = Color(0.05, 0.06, 0.17)
const ROW_EDGE: Color = Color(0.25, 0.72, 0.7)
const BADGE_BG: Color = Color(0.13, 0.1, 0.24)
const BADGE_EDGE: Color = Color(0.85, 0.66, 0.3)
const BADGE_SIZE: float = 76.0
const ICON_SIZE: float = 44.0
const PRESS_SCALE: Vector2 = Vector2(0.97, 0.97)

@onready var _email_value: Label = %EmailValue
@onready var _phone_value: Label = %PhoneValue
@onready var _about_button: Button = %AboutButton
@onready var _back_button: Button = %BackButton
@onready var _title: Label = %Title
@onready var _panel: PanelContainer = $Column/Panel
var feedback: FeedbackCard
var _feedback_button: Button


func _ready() -> void:
	_email_value.text = SupportInfo.display(SupportInfo.EMAIL)
	_phone_value.text = SupportInfo.display(SupportInfo.PHONE)
	_about_button.pressed.connect(_open_about)
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_about_button)
	UiMotion.add_press_bounce(_back_button)
	_make_row($Column/Panel/Body/EmailLabel, _email_value, "mail", SupportInfo.link("mailto:", SupportInfo.EMAIL))
	if SupportInfo.PHONE.is_empty():  # تا شماره‌ای نیست، ردیف تلفن هم نیست
		$Column/Panel/Body/PhoneLabel.hide()
		_phone_value.hide()
	else:
		_make_row($Column/Panel/Body/PhoneLabel, _phone_value, "phone", SupportInfo.link("tel:", SupportInfo.PHONE))
	if not OnlineClient.server_url().is_empty():
		_add_feedback_button()
		_add_player_id()
	UiMotion.play_intro([_title, _panel, _about_button, _back_button])


func _add_feedback_button() -> void:
	_feedback_button = Button.new()
	_feedback_button.name = "FeedbackButton"
	_feedback_button.text = "FEEDBACK_TITLE"
	_feedback_button.theme_type_variation = &"PrimaryButton"
	_feedback_button.custom_minimum_size = _about_button.custom_minimum_size
	_feedback_button.pressed.connect(open_feedback)
	UiMotion.add_press_bounce(_feedback_button)
	$Column.add_child(_feedback_button)
	$Column.move_child(_feedback_button, _panel.get_index() + 1)


## شناسه‌ی حساب، تا پشتیبانی بازیکن را پیدا کند؛ با لمس کپی می‌شود.
func _add_player_id() -> void:
	var pid: String = AccountStore.load_from().pid
	if pid.is_empty():
		return
	var button: Button = Button.new()
	button.name = "PlayerId"
	button.flat = true
	button.text = tr("CONTACT_ID_FMT") % pid
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(pid)
		Sfx.play("select")
		button.text = tr("CONTACT_ID_COPIED"))
	$Column.add_child(button)
	$Column.move_child(button, _panel.get_index() + 1)


func open_feedback() -> void:
	Sfx.play("button")
	feedback = FeedbackCard.new()
	add_child(feedback)


## برگشت اول کارت نظر را می‌بندد.
func go_back() -> void:
	if is_instance_valid(feedback) and not feedback.is_queued_for_deletion():
		feedback.close()
		return
	super.go_back()


## عنوان و مقدار یک راه تماس را در کاشی‌ای با نشان گرد آیکن می‌گذارد؛
## اگر uri داشت، زدن روی کاشی برنامه‌ی ایمیل یا شماره‌گیر را باز می‌کند.
func _make_row(label: Label, value: Label, icon: String, uri: String) -> void:
	var body: Node = label.get_parent()
	var index: int = label.get_index()
	var row: PanelContainer = PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box(ROW_BG, ROW_EDGE, 20, 2))
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	row.add_child(line)
	line.add_child(_badge(icon))
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	for text: Label in [label, value]:
		text.reparent(texts, false)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.add_child(row)
	body.move_child(row, index)
	for node: Node in [row, line, texts, label, value]:
		node.owner = self # find_child فقط گره‌های دارای owner را می‌یابد
	if not uri.is_empty():
		row.name = icon.capitalize() + "Row"
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.set_meta("uri", uri)
		row.gui_input.connect(_on_row_input.bind(row))


## لمس روی اندروید به کلیک موشی هم تبدیل می‌شود، پس فقط کلیک را می‌گیریم تا دوبار باز نشود.
func _on_row_input(event: InputEvent, row: Control) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	row.pivot_offset = row.size / 2.0
	if click.pressed:
		Sfx.play("button")
		row.create_tween().tween_property(row, "scale", PRESS_SCALE, 0.06)
		return
	row.create_tween().tween_property(row, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	OS.shell_open(String(row.get_meta("uri")))


func _badge(icon: String) -> PanelContainer:
	var badge: PanelContainer = PanelContainer.new()
	badge.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(BADGE_BG, BADGE_EDGE, int(BADGE_SIZE / 2.0), 3))
	var rect: TextureRect = TextureRect.new()
	rect.texture = load(ICON_DIR + icon + ".png")
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	badge.add_child(rect)
	return badge


func _box(bg: Color, edge: Color, radius: int, border: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


func _open_about() -> void:
	AboutScreen.back_scene = scene_file_path
	ScreenTransition.go(get_tree(), ABOUT_SCENE)
