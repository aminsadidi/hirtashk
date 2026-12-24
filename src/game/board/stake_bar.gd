class_name StakeBar
extends HBoxContainer
## نوار گرو: برچسب گرو، دکمه‌ی رجز و عقب‌نشینی (با پرسش تأیید).

## بازیکن رجز را زد.
signal rajaz_pressed
## بازیکن عقب‌نشینی را تأیید کرد.
signal retreat_confirmed

const PUNCH_COLOR: Color = Color(1.6, 0.7, 0.5)
const DIALOG_SIZE: Vector2i = Vector2i(560, 240)
const DIALOG_BUTTON: Vector2i = Vector2i(200, 76)
## پرده‌ی تیره‌ی پشت پرسش عقب‌نشینی، تا صفحه‌ی نبرد عقب برود و پرسش جلو بیاید.
const DIM_COLOR: Color = Color(0.02, 0.02, 0.08, 0.62)
const DIM_LAYER: int = 90

var _dim: ColorRect
## متن پرسش خروج در معمای روز؛ خالی = پرسش عادی عقب‌نشینی.
var _leave_text: String = ""

@onready var _stake_label: Label = %StakeLabel
@onready var _rajaz_button: Button = %RajazButton
@onready var _retreat_button: Button = %RetreatButton
@onready var _dialog: ConfirmationDialog = %RetreatDialog


func _ready() -> void:
	_rajaz_button.pressed.connect(rajaz_pressed.emit)
	_retreat_button.pressed.connect(_ask_retreat)
	_dialog.confirmed.connect(retreat_confirmed.emit)
	_dialog.title = tr("BOARD_RETREAT")
	_dialog.ok_button_text = tr("COMMON_YES")
	_dialog.cancel_button_text = tr("COMMON_NO")
	_dialog.min_size = DIALOG_SIZE
	_dialog.transparent_bg = true # بدون این، گوشه‌های گرد پنل روی مربع تیره‌ی پنجره می‌نشینند
	_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog.get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_dialog_buttons()
	_add_dim()
	UiMotion.add_press_bounce(_rajaz_button)
	UiMotion.add_press_bounce(_retreat_button)


## برچسب گرو (با راهنمای گروی بعد اگر رجز در راه است) و فعال بودن دکمه‌ها.
func refresh(session: MatchSession, busy: bool) -> void:
	var text: String = tr("BOARD_STAKE_FMT") % Fa.digits(session.stake_now())
	_dialog.dialog_text = tr("BOARD_RETREAT_CONFIRM") % Fa.digits(session.stake_now())
	if not _leave_text.is_empty():
		_dialog.dialog_text = _leave_text
	if session.stake_next() != session.stake_now():
		text += " ← ×" + Fa.digits(session.stake_next())
	if _stake_label.text != text and not _stake_label.text.is_empty():
		_punch_stake()
	_stake_label.text = text
	var running: bool = session.state.phase == MatchState.PHASE_ACTION
	_rajaz_button.disabled = busy or not session.can_rajaz()
	_retreat_button.disabled = not running # وسط انتظار حریف هم می‌شود رفت
	if not running:
		_dialog.hide() # نبرد تمام شد؛ پرسش روی صفحه‌ی نتیجه نماند


## معمای روز گرو و رجز ندارد؛ جایشان خالی می‌ماند تا چیدمان نپرد. عقب‌نشینی می‌شود «خروج».
func puzzle_mode() -> void:
	_leave_text = tr("PUZZLE_LEAVE_CONFIRM")
	_stake_label.modulate.a = 0.0
	_rajaz_button.modulate.a = 0.0
	_rajaz_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retreat_button.text = tr("PUZZLE_LEAVE")
	_dialog.title = tr("PUZZLE_LEAVE")


## بازپخش: رجز نیست و دکمه‌ی دوم همیشه «خروج» است.
func replay_mode(leave: Callable) -> void:
	puzzle_mode()
	_stake_label.modulate.a = 1.0
	_retreat_button.hide()
	var exit: Button = _retreat_button.duplicate(0) as Button
	exit.name = "ReplayExit"
	exit.disabled = false
	exit.show()
	_retreat_button.add_sibling(exit)
	exit.pressed.connect(leave)


## گرو عوض شد (رجز یا دوبرابر شدن نوبت آخر): برچسب می‌کوبد و لحظه‌ای سرخ می‌شود.
func _punch_stake() -> void:
	_stake_label.pivot_offset = _stake_label.size * 0.5
	var tween: Tween = _stake_label.create_tween()
	tween.tween_property(_stake_label, "scale", Vector2(1.5, 1.5), 0.12).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(_stake_label, "modulate", PUNCH_COLOR, 0.12)
	tween.tween_property(_stake_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_stake_label, "modulate", Color.WHITE, 0.5)


## «بله» (باختن) سرخ رجز است و «نه» طلایی؛ هر دو درشت و انگشت‌خور، بی قاب فوکوس.
func _style_dialog_buttons() -> void:
	var yes: Button = _dialog.get_ok_button()
	yes.theme_type_variation = &"RajazButton"
	_dialog.add_theme_constant_override("buttons_min_width", DIALOG_BUTTON.x)
	_dialog.add_theme_constant_override("buttons_min_height", DIALOG_BUTTON.y)
	for button: Button in [yes, _dialog.get_cancel_button()]:
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new()) # قاب سفید فوکوس روی لمسی بی‌معناست
		UiMotion.add_press_bounce(button)


func _add_dim() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = DIM_LAYER
	add_child(layer)
	_dim = ColorRect.new()
	_dim.color = DIM_COLOR
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.visible = false
	layer.add_child(_dim)
	_dialog.visibility_changed.connect(func() -> void: _dim.visible = _dialog.visible)


## دکمه‌ی بازگشت اندروید وسط بازی: پنجره‌ی «عقب‌نشینی؟» باز می‌شود (اگر باز است، بسته می‌شود).
## true یعنی بازگشت مصرف شد.
func toggle_retreat_dialog() -> bool:
	if _dialog.visible:
		_dialog.hide()
	else:
		_ask_retreat()
	return true


func _ask_retreat() -> void:
	_dim.modulate.a = 0.0
	_dialog.popup_centered()
	(func() -> void: # پیش‌فرض امن: «نه»؛ شاید همان فریم بسته شده باشد
		if is_instance_valid(_dialog) and _dialog.visible and _dialog.is_inside_tree():
			_dialog.get_cancel_button().grab_focus()).call_deferred()
	_dim.create_tween().tween_property(_dim, "modulate:a", 1.0, 0.2)
