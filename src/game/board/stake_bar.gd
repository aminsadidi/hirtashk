class_name StakeBar
extends HBoxContainer
## نوار گرو: برچسب گرو، دکمه‌ی رجز و عقب‌نشینی (با پرسش تأیید).

## بازیکن رجز را زد.
signal rajaz_pressed
## بازیکن عقب‌نشینی را تأیید کرد.
signal retreat_confirmed

const PUNCH_COLOR: Color = Color(1.6, 0.7, 0.5)
const DIALOG_SIZE: Vector2i = Vector2i(560, 240)

@onready var _stake_label: Label = %StakeLabel
@onready var _rajaz_button: Button = %RajazButton
@onready var _retreat_button: Button = %RetreatButton
@onready var _dialog: ConfirmationDialog = %RetreatDialog


func _ready() -> void:
	_rajaz_button.pressed.connect(rajaz_pressed.emit)
	_retreat_button.pressed.connect(_dialog.popup_centered)
	_dialog.confirmed.connect(retreat_confirmed.emit)
	_dialog.title = tr("BOARD_RETREAT")
	_dialog.dialog_text = tr("BOARD_RETREAT_CONFIRM")
	_dialog.ok_button_text = tr("COMMON_YES")
	_dialog.cancel_button_text = tr("COMMON_NO")
	_dialog.min_size = DIALOG_SIZE
	_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog.get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiMotion.add_press_bounce(_rajaz_button)
	UiMotion.add_press_bounce(_retreat_button)


## برچسب گرو (با راهنمای گروی بعد اگر رجز در راه است) و فعال بودن دکمه‌ها.
func refresh(session: MatchSession, busy: bool) -> void:
	var text: String = tr("BOARD_STAKE_FMT") % Fa.digits(session.stake_now())
	if session.stake_next() != session.stake_now():
		text += " ← ×" + Fa.digits(session.stake_next())
	if _stake_label.text != text and not _stake_label.text.is_empty():
		_punch_stake()
	_stake_label.text = text
	var running: bool = session.state.phase == MatchState.PHASE_ACTION
	_rajaz_button.disabled = busy or not session.can_rajaz()
	_retreat_button.disabled = busy or not running


## گرو عوض شد (رجز یا دوبرابر شدن نوبت آخر): برچسب می‌کوبد و لحظه‌ای سرخ می‌شود.
func _punch_stake() -> void:
	_stake_label.pivot_offset = _stake_label.size * 0.5
	var tween: Tween = _stake_label.create_tween()
	tween.tween_property(_stake_label, "scale", Vector2(1.5, 1.5), 0.12).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(_stake_label, "modulate", PUNCH_COLOR, 0.12)
	tween.tween_property(_stake_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_stake_label, "modulate", Color.WHITE, 0.5)
