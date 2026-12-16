extends SubScreen
## صفحه‌ی «تماس با ما»: ایمیل و تلفن پشتیبانی (قانون مایکت). بدون نیاز به اینترنت.

@onready var _email_value: Label = %EmailValue
@onready var _phone_value: Label = %PhoneValue
@onready var _back_button: Button = %BackButton
@onready var _title: Label = %Title
@onready var _panel: PanelContainer = $Column/Panel


func _ready() -> void:
	_email_value.text = SupportInfo.display(SupportInfo.EMAIL)
	_phone_value.text = SupportInfo.display(SupportInfo.PHONE)
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	UiMotion.play_intro([_title, _panel, _back_button])
