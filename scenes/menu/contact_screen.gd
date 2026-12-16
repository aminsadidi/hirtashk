extends SubScreen
## صفحه‌ی «تماس با ما»: ایمیل و تلفن پشتیبانی (قانون مایکت). بدون نیاز به اینترنت.

@onready var _email_value: Label = %EmailValue
@onready var _phone_value: Label = %PhoneValue
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_email_value.text = SupportInfo.display(SupportInfo.EMAIL)
	_phone_value.text = SupportInfo.display(SupportInfo.PHONE)
	_back_button.pressed.connect(go_back)
