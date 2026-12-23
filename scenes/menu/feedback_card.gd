class_name FeedbackCard
extends Control
## «نظرت را بگو»: سه حال و یک متن کوتاه که بی‌نام به سازنده می‌رسد. اگر نرسید، متن می‌ماند تا دوباره بفرستد.

const PANEL_WIDTH: float = 620.0
## بالای صفحه، تا صفحه‌کلید گوشی رویش نیاید.
const TOP: float = 120.0
const MAX_TEXT: int = 600
const MIN_TEXT: int = 3
const MOODS: Array[String] = ["FEEDBACK_GOOD", "FEEDBACK_OK", "FEEDBACK_BAD"]

var client: OnlineClient
var mood: int = 0
var send_button: Button
var close_button: Button
var edit: TextEdit
var status: Label

var _waiting: bool = false
var _moods: HBoxContainer


func _ready() -> void:
	name = "FeedbackCard"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.86)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -PANEL_WIDTH / 2.0
	panel.offset_right = PANEL_WIDTH / 2.0
	panel.offset_top = TOP
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_label("FEEDBACK_TITLE", 40, box)
	status = _label("FEEDBACK_HINT", 26, box)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_moods = row
	var group: ButtonGroup = ButtonGroup.new()
	for i: int in MOODS.size():
		var b: Button = _button(MOODS[i], row)
		b.name = "Mood%d" % (MOODS.size() - i)
		b.theme_type_variation = &"SmallButton"
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(_on_mood.bind(b, MOODS.size() - i))
		b.modulate.a = 0.6
	edit = TextEdit.new()
	edit.name = "FeedbackEdit"
	edit.placeholder_text = tr("FEEDBACK_PLACEHOLDER")
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 220)
	edit.add_theme_font_size_override("font_size", 28)
	edit.text_changed.connect(_on_text_changed)
	box.add_child(edit)
	send_button = _button("FEEDBACK_SEND", box)
	send_button.name = "FeedbackSend"
	send_button.theme_type_variation = &"PrimaryButton"
	send_button.pressed.connect(submit)
	close_button = _button("COMMON_BACK", box)
	close_button.name = "FeedbackClose"
	close_button.pressed.connect(close)
	if client == null:
		client = OnlineClient.new()
	if client.get_parent() == null:
		add_child(client)
	client.welcomed.connect(_send)
	client.feedback_sent.connect(_on_sent)
	client.error_received.connect(func(code: String, _text: String) -> void: _failed("FEEDBACK_LIMIT" if code == "rate_limited" else "FEEDBACK_FAILED"))
	client.connection_failed.connect(_failed.bind("FEEDBACK_FAILED"))
	client.connection_lost.connect(_failed.bind("FEEDBACK_FAILED"))


func submit() -> void:
	if _waiting:
		return
	if edit.text.strip_edges().length() < MIN_TEXT:
		status.text = "FEEDBACK_EMPTY"
		return
	_waiting = true
	send_button.disabled = true
	status.text = "FEEDBACK_SENDING"
	if client.can_send():
		_send()
	else:
		client.connect_to_server()


func _send() -> void:
	if not _waiting:
		return
	var msg: Dictionary = {"t": "feedback", "mood": mood, "text": edit.text.strip_edges()}
	msg.merge(ErrorReportQueue.phone())
	if not client.send(msg):
		_failed("FEEDBACK_FAILED")


func _on_sent() -> void:
	_waiting = false
	client.disconnect_from_server()
	status.text = "FEEDBACK_THANKS"
	edit.visible = false
	_moods.visible = false
	send_button.visible = false
	Sfx.play("select")


func _failed(key: String) -> void:
	if not _waiting:
		return
	_waiting = false
	send_button.disabled = false
	status.text = key


func close() -> void:
	Sfx.play("back")
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()


func _on_mood(on: bool, b: Button, value: int) -> void:
	b.modulate.a = 1.0 if on else 0.6
	if on:
		mood = value
		Sfx.play("toggle")


func _on_text_changed() -> void:
	if edit.text.length() > MAX_TEXT:
		edit.text = edit.text.left(MAX_TEXT)
		edit.set_caret_line(edit.get_line_count() - 1)
		edit.set_caret_column(edit.get_line(edit.get_line_count() - 1).length())


func _label(key: String, font_size: int, box: Container) -> Label:
	var l: Label = Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	box.add_child(l)
	return l


func _button(key: String, box: Container) -> Button:
	var b: Button = Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(0, 80)
	b.add_theme_font_size_override("font_size", 30)
	UiMotion.add_press_bounce(b)
	box.add_child(b)
	return b
