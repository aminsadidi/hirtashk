class_name StakeBar
extends HBoxContainer
## نوار گرو: برچسب گرو، دکمه‌ی رجز و عقب‌نشینی (با پرسش تأیید).

## بازیکن رجز را زد.
signal rajaz_pressed
## بازیکن عقب‌نشینی را تأیید کرد.
signal retreat_confirmed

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
	UiMotion.add_press_bounce(_rajaz_button)
	UiMotion.add_press_bounce(_retreat_button)


## برچسب گرو (با راهنمای گروی بعد اگر رجز در راه است) و فعال بودن دکمه‌ها.
func refresh(session: MatchSession, busy: bool) -> void:
	var text: String = tr("BOARD_STAKE_FMT") % Fa.digits(session.stake_now())
	if session.stake_next() != session.stake_now():
		text += " ← ×" + Fa.digits(session.stake_next())
	_stake_label.text = text
	var running: bool = session.state.phase == MatchState.PHASE_ACTION
	_rajaz_button.disabled = busy or not session.can_rajaz()
	_retreat_button.disabled = busy or not running
